--!strict
-- #34 Contratos, #28 Amizade, #35 d20/Passado/Narrador. O servidor decide tudo; o cliente só mostra.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local Story = require(Shared.Configs.Story)
local Text = require(Shared.Configs.Text)
local W = require(Shared.Configs.World)
local Gear = require(Shared.Configs.Gear)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Bus = require(Core.EventBus)
local Cards = require(Shared.Configs.Cards)

local S = { Flag = "Contracts" }
local rng = Random.new()
function S.roll(): number return rng:NextInteger(1, 20) end
local hunts: { [Player]: { [string]: any } } = {} -- criatura viva do contrato de cada um, por contrato
local npcPart: { [string]: BasePart } = {}
-- onde o NPC está AGORA (de noite ele anda até a fogueira)
local function npcPos(id: string): Vector3
	local p = npcPart[id]
	return if p and p.Parent then p.Position else W.Npcs[id].pos
end

local function L(t: any, pl: Player?): string
	local s = Data.account(pl :: Player)
	local lang = s and s.settings and s.settings.language or "pt"
	return t[lang] or t.pt
end
local function narrate(pl: Player, key: string) Router.send("Narrator", pl, { text = L(Story.Narrator[key], pl) }) end
local function say(pl: Player, text: string) Router.send("Narrator", pl, { text = text }) end

local function friendOf(slot: any, npc: string): any
	slot.friendship[npc] = slot.friendship[npc] or { points = 0, claimed = 0, lastTalk = 0 }
	return slot.friendship[npc]
end
local function friendLevel(f: any): number
	local lv = 0
	for i, need in Story.FriendLevels do if f.points >= need then lv = i end end
	return lv
end
-- from: de quem veio (a carta abre em cena); sem from é entrega atrasada, só um aviso
local function give(pl: Player, slot: any, r: any, from: any?)
	if r.gold then slot.gold += r.gold end
	if r.seals then slot.seals += r.seals end
	if r.relic then slot.flags["relic_" .. r.relic] = true end
	-- carta única de amizade ou contrato: só entra se ele ainda não conseguiu essa espécie por aqui
	if r.card and not slot.flags["card_" .. r.card] then
		slot.flags["card_" .. r.card] = true
		local card = Data.newCard(r.card, { origin = "story" })
		Data.addCard(pl, card, "story", true)
		if from then Router.send("CardGift", pl, { species = r.card, sync = card.sync, shiny = card.shiny, from = L(from, pl) }) return end
		local nm = Cards.Species[r.card].name
		task.delay(3, function() if pl.Parent then say(pl, L({ pt = "Carta nova: " .. nm.pt .. "!", en = "New card: " .. nm.en .. "!" }, pl)) end end)
	end
end
local function addFriend(pl: Player, slot: any, npc: string, pts: number)
	local f = friendOf(slot, npc)
	f.points += pts
	local lv = friendLevel(f)
	while f.claimed < lv do
		f.claimed += 1
		local r = Story.Npcs[npc].rewards[f.claimed]
		give(pl, slot, r, { pt = "Presente de " .. Story.Npcs[npc].name, en = "A gift from " .. Story.Npcs[npc].name })
		say(pl, ("%s: %s %d!"):format(Story.Npcs[npc].name, L({ pt = "amizade nível", en = "friendship level" }, pl), f.claimed))
	end
end

local function cstate(slot: any, id: string): any
	local c = slot.contracts[id]
	if not c then c = { state = "none", clues = {} } slot.contracts[id] = c end
	return c
end
local function pastBonus(slot: any, cid: string): number
	local p = Story.Past[slot.trainer.past]
	return p and p.bonus[cid] or 0
end

local ensureHunt: (pl: Player, cid: string) -> ()

local function view(pl: Player, npc: string, line: string?)
	local slot = Data.slot(pl)
	if not slot then return end
	local n = Story.Npcs[npc]
	local f = friendOf(slot, npc)
	local opts: { { id: string, label: string } } = {}
	local text = L(n.greet, pl)
	local title: string?, note: string? = nil, nil -- nome do contrato e, ao lado, em que pé ele está
	local cid: string? = nil
	for _, id in Story.Order do if Story.Contracts[id].npc == npc then cid = id end end
	local ct = cid and Story.Contracts[cid]
	local st = cid and cstate(slot, cid)
	if ct and st then
		if st.state == "none" then
			if slot.trainer.level >= ct.level then
				title = L(ct.title, pl)
				text = L(ct.intro, pl)
				table.insert(opts, { id = "accept", label = L({ pt = "Aceitar contrato", en = "Accept contract" }, pl) })
			else
				text ..= "\n" .. L({ pt = ("(Volte no nível %d.)"):format(ct.level), en = ("(Come back at level %d.)"):format(ct.level) }, pl)
			end
		elseif st.state == "active" then
			local n0 = 0 for _ in st.clues do n0 += 1 end
			title = L(ct.title, pl)
			note = ("%s %d/%d"):format(L({ pt = "Pistas", en = "Clues" }, pl), n0, #ct.clues)
			text = L(ct.search, pl)
		elseif st.state == "ready" then
			title = L(ct.title, pl)
			note = L({ pt = "Nenhuma escolha é a certa", en = "No choice is the right one" }, pl)
			text = L(ct.ready, pl)
			for _, k in { "fight", "capture", "talk" } do
				local e = ct.endings[k]
				local extra = ""
				if k == "talk" then extra = (" [d20 ≥ %d]"):format(e.d20 - pastBonus(slot, cid :: string)) end
				table.insert(opts, { id = "end_" .. k, label = L(e.label, pl) .. extra .. "\n" .. L(e.cost, pl) })
			end
		elseif st.state == "rolling" then
			title = L(ct.title, pl)
			text = L({ pt = "O dado ainda está rolando...", en = "The die is still rolling..." }, pl)
		elseif st.state == "hunt" then
			ensureHunt(pl, cid :: string)
			title = L(ct.title, pl)
			text = L(ct.hunt, pl)
		else
			-- cada final tem a sua fala; a do narrador (later) aparece na hora em que o contrato acaba
			local e = ct.endings[st.ending or ""]
			text = L(e and e.after or ct.later, pl)
		end
	end
	if (os.time() - f.lastTalk) > 600 then table.insert(opts, { id = "talk_npc", label = L({ pt = "Conversar (amizade +1)", en = "Chat (friendship +1)" }, pl) }) end
	table.insert(opts, { id = "close", label = L({ pt = "Sair", en = "Leave" }, pl) })
	Router.send("StoryView", pl, { npc = npc, name = n.name, text = line or text, title = title, note = note, options = opts, friend = friendLevel(f), points = f.points })
end

local function finish(pl: Player, cid: string, ending: string, forcedFail: boolean?)
	local slot = Data.slot(pl)
	if not slot then return end
	local ct = Story.Contracts[cid]
	local e = ct.endings[ending]
	local st = cstate(slot, cid)
	if st.state == "done" then return end -- cada contrato paga uma vez só
	st.state = "done" st.ending = ending
	if hunts[pl] then hunts[pl][cid] = nil end
	give(pl, slot, e.rewards)
	if ct.card then give(pl, slot, { card = ct.card }, ct.title) end -- qualquer final deixa a mesma carta
	addFriend(pl, slot, ct.npc, e.friend)
	slot.flags[e.flag] = true
	Data.save(pl, false) Data.push(pl)
	Router.send("StoryDone", pl, { id = cid, ending = ending, title = L(ct.title, pl) .. "  ·  " .. L(e.label, pl), text = L(e.done or ct.later, pl) })
end

local function startHunt(pl: Player, cid: string)
	local slot = Data.slot(pl)
	if not slot then return end
	local ct = Story.Contracts[cid]
	local st = cstate(slot, cid)
	if st.state == "done" then return end
	st.state = "hunt"
	hunts[pl] = hunts[pl] or {}
	local alive = hunts[pl][cid]
	if alive and alive.part.Parent then return end -- só uma criatura por contrato
	local WS = Registry.WorldSpawns
	if not WS then return finish(pl, cid, "talk") end
	local t = ct.target
	local c = WS.spawnNow(t.species, ct.site + Vector3.new(0, 0, 0), t.level, t.elite)
	c.part:SetAttribute("ContractId", cid)
	c.ownerId = pl.UserId
	hunts[pl][cid] = c
	c.extraOnEnd = function(result: string, b: any)
		if b and b.captured and b.captured[pl.UserId] then finish(pl, cid, "capture")
		elseif result == "Victory" or result == "Captured" then finish(pl, cid, "fight") end
	end
	Data.touch(pl)
end
ensureHunt = function(pl: Player, cid: string)
	local slot = Data.slot(pl)
	if slot and cstate(slot, cid).state == "hunt" then startHunt(pl, cid) end
end

-- Ao entrar: o dado que ficou rolando volta para a escolha, a caçada volta ao mapa e cartas de amizade antigas são entregues
function S.resume(pl: Player)
	local slot = Data.slot(pl)
	if not slot then return end
	for _, cid in Story.Order do
		local st = slot.contracts[cid]
		if st and st.state == "rolling" then st.state = "ready" end
		if st and st.state == "hunt" then startHunt(pl, cid) end
		if st and st.state == "done" and Story.Contracts[cid].card then give(pl, slot, { card = Story.Contracts[cid].card }) end
	end
	for id, n in Story.Npcs do
		local f = slot.friendship[id]
		if f then for i = 1, f.claimed do if n.rewards[i] and n.rewards[i].card then give(pl, slot, { card = n.rewards[i].card }) end end end
	end
end

function S.init()
	for _, n in { "StoryView", "StoryDone", "Narrator", "StoryOpen", "StoryChoose", "SetPast", "ClueFound", "CardGift" } do Router.declare(n) end
end

function S.start()
	local function reg(name: string, validate: (Player, any) -> boolean, handler: (Player, any) -> ())
		Router.register(name, { limit = { MaxRequests = 6, WindowSeconds = 1 }, validate = validate, handler = handler })
	end
	local function choose(pl: Player, d: any)
		local slot = Data.slot(pl)
		local n = Story.Npcs[d.npc]
		if not slot or not n or pl:GetAttribute("InBattle") then return end
		local pos = (pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
		local np = npcPos(d.npc)
		if not pos or (Vector3.new(pos.Position.X, 0, pos.Position.Z) - Vector3.new(np.X, 0, np.Z)).Magnitude > 16 then return end
		local cid: string? = nil
		for _, id in Story.Order do if Story.Contracts[id].npc == d.npc then cid = id end end
		local opt: string = d.opt
		if opt == "close" then return end
		if opt == "talk_npc" then
			local f = friendOf(slot, d.npc)
			if os.time() - f.lastTalk > 600 then
				f.lastTalk = os.time()
				addFriend(pl, slot, d.npc, 1)
				Data.touch(pl) Data.push(pl)
				-- a primeira conversa reconhece quem tem o mesmo ofício; depois ela muda com a amizade
				f.talks = (f.talks or 0) + 1
				local p = Story.Past[slot.trainer.past]
				local line = if f.talks == 1 and p and p.who == n.name then n.known else n.chat[(f.talks - 1) % #n.chat + 1]
				view(pl, d.npc, L(line, pl))
				return
			end
		elseif opt == "accept" and cid then
			local st = cstate(slot, cid)
			if st.state == "none" and slot.trainer.level >= Story.Contracts[cid].level then st.state = "active" narrate(pl, "accept") Data.touch(pl) Data.push(pl) end
		elseif opt:sub(1, 4) == "end_" and cid then
			local st = cstate(slot, cid)
			local k = opt:sub(5)
			local ct = Story.Contracts[cid]
			local e = ct.endings[k]
			if st.state ~= "ready" or not e then return end
			if e.d20 then
				st.state = "rolling" -- um dado por vez: sem isto dava para rolar várias vezes antes do resultado
				local roll = S.roll()
				local need = e.d20 - pastBonus(slot, cid)
				local ok = roll >= need or roll == 20
				if roll == 1 then ok = false end
				Router.send("D20Roll", pl, { roll = roll, need = need, ok = ok })
				-- o narrador espera o dado parar: antes ele contava o resultado com o dado ainda rolando
				task.delay(1.7, function() if pl.Parent then if roll == 1 then narrate(pl, "nat1") elseif roll == 20 then narrate(pl, "nat20") end end end)
				task.delay(3.2, function()
					if not pl.Parent or st.state ~= "rolling" then return end
					if ok then finish(pl, cid, k) else say(pl, L({ pt = "Falhou. Outro caminho se abre: a luta.", en = "Failed. Another path opens: the fight." }, pl)) startHunt(pl, cid) end
				end)
				return
			end
			if k == "capture" and slot.seals < 1 then say(pl, L({ pt = "Você precisa de pelo menos 1 Selo.", en = "You need at least 1 Seal." }, pl)) return end
			startHunt(pl, cid)
			return
		end
		view(pl, d.npc)
	end
	S.choose = choose -- os cenários de teste usam a mesma porta que o jogador
	reg("StoryChoose", function(_, d) return type(d) == "table" and type(d.npc) == "string" and type(d.opt) == "string" end, choose)
	Router.declare("D20Roll")
	reg("CutsceneSeen", function(_, d) return type(d) == "table" and type(d.id) == "string" and #d.id < 12 end, function(pl, d)
		local slot = Data.slot(pl)
		if not slot or not Story.Cutscenes[d.id] then return end
		slot.flags["cut_" .. d.id] = true
		Data.touch(pl)
	end)
	reg("SetPast", function(_, d) return type(d) == "table" and type(d.id) == "string" end, function(pl, d)
		local slot = Data.slot(pl)
		if not slot or slot.trainer.past ~= "" or not Story.Past[d.id] then return end
		slot.trainer.past = d.id
		Data.touch(pl) Data.push(pl)
		say(pl, L({ pt = "Seu passado: ", en = "Your past: " }, pl) .. L(Story.Past[d.id], pl))
	end)

	Players.PlayerRemoving:Connect(function(pl) hunts[pl] = nil end)
	local function resumeWhenReady(pl: Player)
		local t = os.clock()
		while os.clock() - t < 30 and not (Registry.WorldSpawns and Registry.WorldSpawns.ready()) do task.wait(0.5) end
		if pl.Parent then S.resume(pl) end
	end
	Bus.on("PlayerDataLoaded", resumeWhenReady)
	for _, pl in Players:GetPlayers() do if Data.get(pl) then task.spawn(resumeWhenReady, pl) end end

	-- NPCs e pistas viram ProximityPrompts
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		for _, p in CollectionService:GetTagged("NpcSpot") do
			local id = p:GetAttribute("NpcId") :: string
			npcPart[id] = p
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = Story.Npcs[id].name pp.ObjectText = "" pp.HoldDuration = 0 pp.MaxActivationDistance = 12 pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
			pp.Parent = p
			pp.Triggered:Connect(function(pl) view(pl, id) end)
		end
		for cid, ct in Story.Contracts do
			for i, clue in ct.clues do
				local p = Instance.new("Part")
				p.Name = "Clue_" .. cid .. i p.Size = Vector3.new(2, 2, 2) p.Anchored = true p.CanCollide = false p.Transparency = 1 p.Position = clue.pos
				p:SetAttribute("ContractId", cid) p:SetAttribute("ClueIndex", i)
				CollectionService:AddTag(p, "Clue")
				local pp = Instance.new("ProximityPrompt")
				pp.ActionText = L({ pt = "Investigar", en = "Investigate" }, nil) pp.ObjectText = "" pp.HoldDuration = 0.4 pp.MaxActivationDistance = 9 pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
				pp.KeyboardKeyCode = Enum.KeyCode.F pp.GamepadKeyCode = Enum.KeyCode.ButtonY -- outra tecla: uma pista perto do NPC não toma o lugar da conversa
				pp.Parent = p
				p.Parent = workspace.World
				pp.Triggered:Connect(function(pl) S.investigate(pl, cid, i) end)
			end
		end
	end)
end

function S.investigate(pl: Player, cid: string, i: number)
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") then return end
	local ct = Story.Contracts[cid]
	local st = cstate(slot, cid)
	if st.state ~= "active" then return end
	if st.clues[tostring(i)] then return end
	st.clues[tostring(i)] = true
	local n = 0 for _ in st.clues do n += 1 end
	Router.send("ClueFound", pl, { text = L(ct.clues[i].text, pl), n = n, total = #ct.clues })
	if n >= #ct.clues then st.state = "ready" narrate(pl, "ready") end
	Data.touch(pl) Data.push(pl)
end
S.view = view
return S
