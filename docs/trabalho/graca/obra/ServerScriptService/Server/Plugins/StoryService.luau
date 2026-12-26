--!strict
-- #34 Contratos, #35 d20/Passado/Narrador e a conversa com os moradores. O servidor decide tudo; o cliente só mostra.
-- Cada chave desliga só a sua parte: Contracts (contratos), Friendship (missões de amizade, em Story/Friend) e D20 (o dado).
-- A votação em grupo fica em Story/Vote; idioma, distância, grupo e prêmio, em Story/Common.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local Story = require(Shared.Configs.Story)
local Flags = require(Shared.Configs.Flags)
local Talents = require(Shared.Configs.Talents)
local Cards = require(Shared.Configs.Cards)
local Dice = require(Shared.Logic.Dice)
local Rules = require(Shared.Logic.StoryRules)
local FriendRules = require(Shared.Logic.FriendRules)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Bus = require(Core.EventBus)
local C = require(script.Parent.Parent.Story.Common)
local Vote = require(script.Parent.Parent.Story.Vote)
local Friend = require(script.Parent.Parent.Story.Friend)

local S = {}
type Option = { id: string, label: string }
local TALK_RADIUS = 16 -- de quão longe do morador a conversa ainda vale
local VOTE_RADIUS = 45 -- quem do grupo é chamado para votar
local VOTE_KEEP = 60 -- quem se afastar mais do que isto no meio da votação perde a vez
local DIE_SECONDS = 3.2 -- o dado na tela, até o resultado valer
local rng = Random.new()
function S.roll(): number return rng:NextInteger(1, 20) end
local hunts: { [Player]: { [string]: any } } = {} -- criatura do contrato de cada um; em grupo, a mesma para todos
local live: { [Player]: any } = {} -- a aventura que já foi retomada
local emitPast: ((...any) -> ())? = nil
local emitFinished: ((...any) -> ())? = nil
local ENDINGS = { "fight", "capture", "talk" }

local function L(t: any, pl: Player): string return C.text(t, pl) end
local function narrate(pl: Player, key: string) C.say(pl, L((Story.Narrator :: any)[key], pl)) end
local function contractsOn(): boolean return Flags.isOn("Contracts") end
local function contract(cid: string): any return (Story.Contracts :: any)[cid] end
-- a fala educada de quando esta parte do jogo está desligada
local function closed(pl: Player, npc: string): string
	local n = (Story.Npcs :: any)[npc]
	return L(n.off and n.off.contracts or n.greet, pl)
end

local function cstate(slot: any, id: string): any
	local c = slot.contracts[id]
	if not c then c = { state = "none", clues = {} } slot.contracts[id] = c end
	if not c.clues then c.clues = {} end
	return c
end
local function stateOf(pl: Player, cid: string): string
	local slot = Data.slot(pl)
	local st = slot and slot.contracts[cid]
	return if st then st.state else "none"
end

-- ===== o dado =====
-- de onde vem o bônus, em palavras: "+2 Pescador  +1 Espírito"
local function bonusText(pl: Player, slot: any, b: Dice.Bonus): string
	local parts = {}
	if b.past > 0 then table.insert(parts, ("+%d %s"):format(b.past, L((Story.Past :: any)[slot.trainer.past], pl))) end
	local attr = b.attr and (Talents.Attributes :: any)[b.attr]
	if b.talents > 0 and attr then table.insert(parts, ("+%d %s"):format(b.talents, L(attr, pl))) end
	if #parts > 0 then return L({ pt = "Seu bônus: ", en = "Your bonus: " }, pl) .. table.concat(parts, "  ") end
	-- quem ainda não tem Talento nenhum não sabe o que é isso: a linha só aparece quando serve
	if attr and #slot.trainer.talents == 0 then return "" end
	return if attr then L({ pt = "Talentos de " .. attr.pt .. " ajudam aqui", en = attr.en .. " Talents help here" }, pl) else L({ pt = "Sem bônus aqui", en = "No bonus here" }, pl)
end
-- em grupo, quem tem o maior bônus fala por todos
local function speaker(team: { Player }, cid: string): (Player, any, Dice.Bonus)
	local who, slot, best = team[1], Data.slot(team[1]), nil :: Dice.Bonus?
	for _, pl in team do
		local s = Data.slot(pl)
		local b = s and Dice.bonus(s, cid)
		if b and (not best or b.total > best.total) then who, slot, best = pl, s, b end
	end
	return who, slot, best or { total = 0, past = 0, talents = 0 }
end
-- o botão de um final. A segunda linha é o preço da escolha; a terceira, a conta do dado
local function endingLabel(pl: Player, team: { Player }, cid: string, k: string): string
	local e = contract(cid).endings[k]
	local head, cost = L(e.label, pl), L(e.cost, pl)
	if not e.d20 then return head .. "\n" .. cost end
	local who, slot, b = speaker(team, cid)
	local why = bonusText(pl, slot, b)
	if #team > 1 and b.total > 0 then why = ("+%d  ·  "):format(b.total) .. L({ pt = who.DisplayName .. " fala pelo grupo", en = who.DisplayName .. " speaks for the party" }, pl) end
	if not Flags.isOn("D20") then return head .. "\n" .. cost .. "\n" .. L({ pt = "Sem dado hoje: vale o que você sabe", en = "No die today: what you know counts" }, pl) end
	return (("%s  ·  d20: %s\n%s\n%s"):format(head, L({ pt = ("%d ou mais"):format(Dice.need(e.d20, b.total)), en = ("%d or more"):format(Dice.need(e.d20, b.total)) }, pl), cost, why):gsub("\n$", ""))
end

-- quem vota: gente do grupo, perto do morador, livre, com o mesmo contrato pronto. Quem já fez ajuda, mas não vota.
local function voters(pl: Player, cid: string): { Player }
	local out = {}
	local pos = C.npcPos(contract(cid).npc)
	for _, o in C.team(pl) do
		if o == pl or not o:GetAttribute("InBattle") and stateOf(o, cid) == "ready" and not Vote.of(o) and C.near(o, pos, VOTE_RADIUS) then table.insert(out, o) end
	end
	return out
end

-- ===== a conversa =====
local huntReady: () -> boolean
local ensureHunt: (pl: Player, cid: string) -> ()

-- pose = o gesto do rosto ao lado da fala; sem ela a tela usa o de sempre
local function send(pl: Player, slot: any, npc: string, text: string, opts: { Option }, title: string?, note: string?, pose: string?)
	table.insert(opts, { id = "close", label = L({ pt = "Sair", en = "Leave" }, pl) })
	local on = Friend.on()
	Router.send("StoryView", pl, {
		npc = npc, name = (Story.Npcs :: any)[npc].name, text = text, title = title, note = note, options = opts, pose = pose,
		friend = if on then FriendRules.level(slot, npc) else nil, points = if on then FriendRules.state(slot, npc).points else nil,
	})
end
-- O que o morador diz quando não há contrato para tratar. O fim do contrato dele vem antes, uma vez; depois, o que mudou no mundo e na pessoa.
-- arrived = a pessoa acabou de chegar: "Voltar", dentro da conversa, repete a mesma fala
local greeting: { [Player]: { npc: string, line: any } } = {}
local function hello(pl: Player, slot: any, npc: string, arrived: boolean?, usual: any, fresh: boolean): any
	local now = greeting[pl]
	if not arrived and now and now.npc == npc then return now.line end
	local n = (Story.Npcs :: any)[npc]
	local losses, bosses = 0, 0
	for _, k in slot.stats.bossLosses do losses += k end
	for _, k in slot.stats.bossWins do if k > 0 then bosses += 1 end end
	local card = slot.cards[slot.vanguard or ""]
	local doing: string? = nil
	for _, p in CollectionService:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == npc then doing = p:GetAttribute("Doing") :: string? end end
	local f = FriendRules.state(slot, npc)
	local ctx = { losses = losses, bosses = bosses, level = slot.trainer.level, weather = RS:GetAttribute("Weather") :: string?, doing = doing, element = if card then Cards.Species[card.species].element else nil }
	local key = if fresh then nil else Rules.hello(npc, ctx, f)
	if not fresh then Rules.helloSaid(f, key, ctx) Data.touch(pl) end
	local line = if key then n.hello[key] else usual
	greeting[pl] = { npc = npc, line = line }
	return line
end
local function view(pl: Player, npc: string, arrived: boolean?)
	local slot = Data.slot(pl)
	local n = (Story.Npcs :: any)[npc]
	if not slot or not n then return end
	local opts: { Option } = {}
	local text = L(n.greet, pl)
	local pose: string? = nil
	local title: string?, note: string? = nil, nil -- nome do contrato e, ao lado, em que pé ele está
	local function say(line: any) text, pose = L(line, pl), line.pose end
	local cid = Rules.pick(slot, npc)
	local deciding = false
	if cid and not contractsOn() then
		if cstate(slot, cid).state ~= "done" then text = closed(pl, npc) end
	elseif cid then
		local ct = contract(cid)
		local st = cstate(slot, cid)
		if st.state == "none" then
			if slot.trainer.level >= ct.level then
				title = L(ct.title, pl)
				say(ct.intro)
				-- em cima, o que a pessoa responde; embaixo, o que o botão faz
				local accept = L({ pt = "Aceitar contrato", en = "Accept contract" }, pl)
				table.insert(opts, { id = "accept", label = if ct.yes then L(ct.yes, pl) .. "\n" .. accept else accept })
			else
				-- a primeira visita é o cumprimento; depois ele comenta o que mudou, e o que falta de nível vem junto, na voz dele
				say(hello(pl, slot, npc, arrived, n.greet, slot.friendship[npc] == nil))
				text ..= "\n" .. L(n.soonLevel or { pt = "(Volte no nível %d.)", en = "(Come back at level %d.)" }, pl):format(ct.level)
			end
		elseif st.state == "active" then
			local n0 = 0 for _ in st.clues do n0 += 1 end
			title = L(ct.title, pl)
			note = ("%s %d/%d"):format(L({ pt = "Pistas", en = "Clues" }, pl), n0, #ct.clues)
			say(ct.search)
		elseif st.state == "ready" then
			deciding = true
			title = L(ct.title, pl)
			note = L({ pt = "Nenhuma escolha é a certa", en = "No choice is the right one" }, pl)
			say(Rules.byPast(ct.ready, slot.trainer.past))
			pose = pose or ct.ready.pose
			local team = voters(pl, cid) -- com o grupo por perto, o número do botão já é o da votação
			for _, k in ENDINGS do if ct.endings[k] then table.insert(opts, { id = "end_" .. k, label = endingLabel(pl, team, cid, k) }) end end
		elseif st.state == "rolling" then
			deciding = true
			title = L(ct.title, pl)
			text = L({ pt = "O dado ainda está rolando...", en = "The die is still rolling..." }, pl)
		elseif st.state == "hunt" then
			ensureHunt(pl, cid)
			title = L(ct.title, pl)
			say(ct.hunt)
		else
			-- tudo resolvido: cada final tem a sua fala; a do narrador aparece na hora em que o contrato acaba
			local e = ct.endings[st.ending or ""]
			say(hello(pl, slot, npc, arrived, e and e.after or n.greet, not st.heard))
			st.heard = true
		end
	end
	if not deciding then table.insert(opts, Friend.option(pl, slot, npc)) end
	send(pl, slot, npc, text, opts, title, note, pose)
end
S.view = view

-- ===== fim do contrato =====
-- tira do mapa a criatura que era só dela (a que está em luta sai pela própria luta)
local function dropHunt(pl: Player, cid: string)
	local c = hunts[pl] and hunts[pl][cid]
	if c and c.ownerId == pl.UserId and c.part.Parent and Registry.WorldSpawns then Registry.WorldSpawns.remove(c.id) end
	if c and not (c.part.Parent and c.ownerId == pl.UserId) then hunts[pl][cid] = nil end
end
local function finish(pl: Player, cid: string, ending: string)
	local slot = Data.slot(pl)
	local ct = contract(cid)
	local e = ct and ct.endings[ending]
	if not slot or not e then return end
	local st = cstate(slot, cid)
	if st.state == "done" then return end -- cada contrato paga uma vez só
	local lucky = if ending == "talk" and st.outcome and st.outcome.roll == 20 and ct.nat20 then ct.nat20.seals or 0 else 0
	st.state = "done" st.ending = ending st.doneAt = os.time() st.outcome = nil
	dropHunt(pl, cid)
	local origin = "contract:" .. cid
	C.give(pl, e.rewards, origin)
	if lucky > 0 then C.give(pl, { seals = lucky }, origin) end
	Friend.points(slot, ct.npc, e.friend or 0)
	if e.flag then slot.flags[e.flag] = true end
	Router.send("StoryDone", pl, { id = cid, ending = ending, title = L(ct.title, pl) .. "  ·  " .. L(e.label, pl), text = L(e.done or ct.later, pl), gain = C.prize(pl, e.rewards, lucky) })
	-- qualquer final deixa a mesma carta; ela vem depois do aviso, porque as telas passam na ordem em que chegam
	if ct.card then C.give(pl, { card = ct.card }, origin, ct.title) end
	C.keep(pl)
	if emitFinished then emitFinished(pl, cid, ending) end
end

-- ===== a caçada =====
huntReady = function(): boolean local WS = Registry.WorldSpawns return WS ~= nil and WS.ready() end
-- a caçada foi vencida: fecha para todos os presentes que estão nela (captura para quem capturou, luta para os outros)
local function huntWon(cid: string, result: string, b: any)
	if result ~= "Victory" and result ~= "Captured" or not b then return end
	for _, p in b.participants do
		local pl = p.player
		if not p.gone and pl.Parent and stateOf(pl, cid) == "hunt" then
			finish(pl, cid, if b.captured and b.captured[p.userId] and contract(cid).endings.capture then "capture" else "fight")
		end
	end
end
-- a criatura ainda serve para esta pessoa? é dela, ou de alguém do grupo dela
local function usable(pl: Player, c: any): boolean
	if not c or not c.part.Parent then return false end
	if c.ownerId == pl.UserId then return true end
	local owner = Players:GetPlayerByUserId(c.ownerId)
	return owner ~= nil and C.together(pl, owner)
end
-- own: quer a própria, mesmo com um amigo atrás de outra
local function startHunt(pl: Player, cid: string, own: boolean?)
	local slot = Data.slot(pl)
	if not slot then return end
	local st = cstate(slot, cid)
	if st.state == "done" then return end
	st.state = "hunt" st.outcome = nil
	Data.touch(pl)
	hunts[pl] = hunts[pl] or {}
	if usable(pl, hunts[pl][cid]) then return end -- só uma criatura por contrato
	-- alguém do grupo já está atrás dela: é a mesma criatura para todos
	for _, o in if own then {} else C.team(pl) do
		local theirs = if o ~= pl and hunts[o] and stateOf(o, cid) == "hunt" then hunts[o][cid] else nil
		if theirs and usable(pl, theirs) then hunts[pl][cid] = theirs return end
	end
	if not huntReady() then return end -- o mapa ainda não chegou: o relógio de baixo tenta de novo
	local ct = contract(cid)
	local t = ct.target
	local c = Registry.WorldSpawns.spawnNow(t.species, ct.site, t.level, t.elite)
	c.part:SetAttribute("ContractId", cid)
	c.part:SetAttribute("Owner", pl.UserId)
	c.ownerId = pl.UserId
	c.extraOnEnd = function(result: string, b: any) huntWon(cid, result, b) end
	hunts[pl][cid] = c
end
ensureHunt = function(pl: Player, cid: string)
	if stateOf(pl, cid) == "hunt" then startHunt(pl, cid) end
end

-- a criatura é de um amigo que ficou longe: quem chegou nela sozinho precisa da sua
local function stranded(pl: Player, c: any): boolean
	if not c or c.engaged or c.ownerId == pl.UserId or not C.near(pl, c.part.Position, 40) then return false end
	local owner = Players:GetPlayerByUserId(c.ownerId)
	local r = owner and C.root(owner)
	return r == nil or not C.near(pl, (r :: BasePart).Position, 45)
end

-- ===== o d20 =====
-- o resultado já está gravado em st.outcome: aqui ele só acontece
local function settle(team: { Player }, cid: string)
	local lost = {}
	for _, pl in team do
		local slot = Data.slot(pl)
		local st = slot and slot.contracts[cid]
		if not st or st.state ~= "rolling" then continue end
		local o = st.outcome
		if not o then st.state = "ready" continue end -- save antigo: parou no meio do dado sem o resultado gravado
		if o.ok then finish(pl, cid, o.k)
		else table.insert(lost, pl) end
	end
	for _, pl in lost do C.say(pl, L(contract(cid).failed or Story.Narrator.failed, pl)) end
	for _, pl in lost do startHunt(pl, cid) end
end
-- conversar: um dado só para o grupo, à vista de todos, com o bônus de quem tem o maior
local function talk(team: { Player }, cid: string, k: string)
	local e = contract(cid).endings[k]
	local who, _, bonus = speaker(team, cid)
	local dice = Flags.isOn("D20")
	local roll = if dice then S.roll() else nil
	local need = Dice.need(e.d20, bonus.total)
	local ok = if roll then Dice.passes(roll, need) else Dice.steady(e.d20, bonus.total)
	for _, pl in team do
		local slot = Data.slot(pl)
		if not slot then continue end
		-- gravado antes de aparecer na tela: sair e voltar não rola de novo
		local st = cstate(slot, cid)
		st.state = "rolling"
		st.outcome = { k = k, ok = ok, roll = roll }
		C.keep(pl)
		if roll then Router.send("D20Roll", pl, { roll = roll, need = need, ok = ok, who = if #team > 1 then who.DisplayName else nil }) end
	end
	if not roll then return settle(team, cid) end
	-- 1 e 20 têm cena própria; o narrador espera o dado parar para não contar o resultado antes
	local ct = contract(cid)
	local nat = if roll == 1 then "nat1" elseif roll == 20 then "nat20" else nil
	if nat and not ct[nat] then task.delay(1.7, function() for _, pl in team do if pl.Parent then narrate(pl, nat) end end end) end
	local slots = {}
	for _, pl in team do slots[pl] = Data.slot(pl) end
	task.delay(DIE_SECONDS, function()
		local here = {}
		-- quem saiu ou trocou de aventura no meio do dado recebe o resultado quando voltar a ela
		for _, pl in team do if pl.Parent and Data.slot(pl) == slots[pl] then table.insert(here, pl) end end
		if nat and ct[nat] then for _, pl in here do if stateOf(pl, cid) == "rolling" then Router.send("StoryScene", pl, { kind = "nat", contract = cid, npc = ct.npc, nat = nat }) end end end
		settle(here, cid)
	end)
end

-- ===== a decisão =====
local function hasSeal(team: { Player }): boolean
	for _, pl in team do local s = Data.slot(pl) if s and s.seals >= 1 then return true end end
	return false
end
local function apply(team: { Player }, cid: string, k: string)
	local e = contract(cid).endings[k]
	local ready = {}
	for _, pl in team do if stateOf(pl, cid) == "ready" then table.insert(ready, pl) end end
	if #ready == 0 or not e then return end
	if e.d20 then return talk(ready, cid, k) end
	for _, pl in ready do startHunt(pl, cid) end

end
local function needSeal(pl: Player) C.say(pl, L({ pt = "Você precisa de pelo menos 1 Selo.", en = "You need at least 1 Seal." }, pl)) end
local function decide(pl: Player, cid: string, k: string)
	local ct = contract(cid)
	local e = ct.endings[k]
	if not e or stateOf(pl, cid) ~= "ready" then return end
	local running = Vote.of(pl)
	if running then
		if running.contract == cid then S.vote(pl, cid, k) end
		return
	end
	-- a criatura do contrato precisa de um mapa com criaturas; sem ele, a escolha espera
	if not huntReady() then C.say(pl, closed(pl, ct.npc)) return end
	local team = voters(pl, cid)
	if e.capture and not hasSeal(team) then return needSeal(pl) end
	if #team < 2 then return apply(team, cid, k) end
	local options = {}
	for _, id in ENDINGS do
		local en = ct.endings[id]
		if not en then continue end
		local full = en.label
		if en.d20 and Flags.isOn("D20") then
			local _, _, b = speaker(team, cid)
			local need = Dice.need(en.d20, b.total)
			full = { pt = ("%s  ·  d20: %d ou mais"):format(en.label.pt, need), en = ("%s  ·  d20: %d or more"):format(en.label.en, need) }
		end
		-- a segunda linha é o preço da escolha: quem não falou com o morador também sabe no que vota
		table.insert(options, { id = id, label = { pt = full.pt .. "\n" .. en.cost.pt, en = full.en .. "\n" .. en.cost.en }, short = en.label })
	end
	local slots = {}
	for _, o in team do slots[o] = Data.slot(o) end
	Vote.open({
		contract = cid, title = ct.title, options = options, voters = team, starter = pl, first = k, text = C.text,
		roll = function(): number return S.roll() end,
		valid = function(o: Player): boolean
			-- quem abriu a pergunta caiu do servidor: os outros terminam sem ele
			local mate = pl.Parent == nil or C.together(o, pl)
			return contractsOn() and mate and not o:GetAttribute("InBattle") and Data.slot(o) == slots[o] and stateOf(o, cid) == "ready" and C.near(o, C.npcPos(ct.npc), VOTE_KEEP)
		end,
		finish = function(here: { Player }, pick: string?)
			if pick then return apply(here, cid, pick) end
			for _, o in here do C.say(o, L({ pt = "Ninguém decidiu. A pergunta continua no ar.", en = "Nobody decided. The question still hangs in the air." }, o)) end
		end,
	})
end
-- voto de quem está na votação (o botão da tela e o da conversa caem aqui)
function S.vote(pl: Player, cid: string, k: string): boolean
	local s = Vote.of(pl)
	local e = contract(cid) and contract(cid).endings[k]
	if not s or not e then return false end
	if e.capture and not hasSeal(s.voters) then needSeal(pl) return false end
	return Vote.cast(pl, cid, k)
end

local function choose(pl: Player, d: any)
	local slot = Data.slot(pl)
	local npc, opt = d.npc :: string, d.opt :: string
	if not slot or not (Story.Npcs :: any)[npc] or pl:GetAttribute("InBattle") or opt == "close" then return end
	if not C.near(pl, C.npcPos(npc), TALK_RADIUS) then return end
	if opt == "talk_npc" or opt == "friend" or opt == "friend_yes" then
		local text, opts, title = Friend.answer(pl, slot, npc, opt)
		if text and opts then send(pl, slot, npc, text, opts, title) end
		return
	end
	local cid = Rules.pick(slot, npc)
	if cid and contractsOn() then
		local st = cstate(slot, cid)
		if opt == "accept" then
			if st.state == "none" and slot.trainer.level >= contract(cid).level then
				st.state = "active"
				C.say(pl, L(contract(cid).go or Story.Narrator.accept, pl), L(contract(cid).title, pl))
				Data.touch(pl)
				return -- a janela já fechou no aparelho: a pessoa sai andando, e o narrador diz onde procurar
			end
		elseif opt:sub(1, 4) == "end_" then return decide(pl, cid, opt:sub(5)) end
	end
	view(pl, npc)
end
S.choose = choose -- os cenários de teste usam a mesma porta que o jogador

-- ===== pistas =====
-- uma pista de um vale para todos do grupo que estão no mesmo contrato, onde quer que estejam
function S.investigate(pl: Player, cid: string, i: number)
	local ct = contract(cid)
	if not ct or not ct.clues[i] or pl:GetAttribute("InBattle") or stateOf(pl, cid) ~= "active" then return end
	if not contractsOn() then C.say(pl, closed(pl, ct.npc)) return end
	local key = tostring(i)
	for _, o in C.team(pl) do
		local slot = Data.slot(o)
		if not slot or stateOf(o, cid) ~= "active" then continue end
		local st = cstate(slot, cid)
		if st.clues[key] then continue end
		st.clues[key] = true
		local n = 0 for _ in st.clues do n += 1 end
		Router.send("ClueFound", o, { text = L(Rules.byPast(ct.clues[i].text, slot.trainer.past), o), n = n, total = #ct.clues, by = if o ~= pl then pl.DisplayName else nil })
		if n >= #ct.clues then st.state = "ready" C.say(o, L(ct.enough or Story.Narrator.ready, o)) end
		Data.touch(o)
	end
end

-- ===== entrar, trocar de aventura, sair =====
-- O dado que ficou rolando mostra o resultado que já estava gravado, a caçada volta ao mapa e as cartas antigas são entregues
function S.resume(pl: Player)
	local slot = Data.slot(pl)
	if not slot then return end
	for cid, ct in Story.Contracts do
		local st = slot.contracts[cid]
		if not st then continue end
		if st.state == "rolling" then settle({ pl }, cid) end
		if st.state == "hunt" and contractsOn() then startHunt(pl, cid) end
		if st.state == "done" then
			if ct.card then C.give(pl, { card = ct.card }, "contract:" .. cid) end
			if type(st.doneAt) ~= "number" then st.doneAt = os.time() end -- save de antes: a consequência tardia começa a contar agora
		end
	end
	for id, n in Story.Npcs do
		local f = slot.friendship[id]
		-- o número vem do save: o laço para na lista de prêmios, senão um valor absurdo prende o servidor
		if type(f) == "table" then for i = 1, math.min(f.claimed or 0, #(n :: any).rewards) do local r = (n :: any).rewards[i] if r and r.card then C.give(pl, { card = r.card }, "friendship:" .. id) end end end
	end
	live[pl] = slot
end
-- as criaturas desta pessoa saem do mapa; quem dividia a caçada ganha outra no segundo seguinte
local function forget(pl: Player)
	live[pl] = nil
	greeting[pl] = nil
	Vote.leave(pl)
	for cid in table.clone(hunts[pl] or {}) do dropHunt(pl, cid) end
	hunts[pl] = nil
end

-- ===== uma vez por segundo =====
local function tick(pl: Player)
	local slot = Data.slot(pl)
	if not slot or not live[pl] then return end
	if live[pl] ~= slot then forget(pl) S.resume(pl) end -- aventura nova, criada agora
	Friend.tick(pl, slot)
	local on = contractsOn()
	for _, cid in Story.Order do
		local st = slot.contracts[cid]
		local c = hunts[pl] and hunts[pl][cid]
		if st and st.state == "hunt" and on then
			if not huntReady() then continue end
			-- o dono saiu, o grupo se desfez ou o amigo venceu sozinho
			if not usable(pl, c) then startHunt(pl, cid)
			elseif stranded(pl, c) then
				hunts[pl][cid] = nil
				startHunt(pl, cid, true)
			end
		elseif c then dropHunt(pl, cid) end
		-- consequência tardia: longe dali, tempo depois, uma vez só
		if on and Rules.lateReady(cid, st, os.time()) and not pl:GetAttribute("InBattle") and not Vote.of(pl) then
			local place = Rules.latePlace(cid)
			if C.near(pl, place.pos, place.radius) then
				st.lateShown = true
				C.keep(pl)
				Router.send("StoryLate", pl, { id = cid, ending = st.ending, title = L(contract(cid).title, pl) .. "  ·  " .. L({ pt = "tempos depois", en = "some time later" }, pl), text = L(Rules.lateText(cid, st.ending), pl), pos = place.pos })
			end
		end
	end
end

function S.init()
	for _, n in { "StoryView", "StoryDone", "StoryScene", "StoryLate", "StoryVote", "StoryVoteState", "Narrator", "StoryChoose", "SetPast", "CutsceneSeen", "ClueFound", "CardGift", "D20Roll" } do Router.declare(n) end
end

function S.start()
	emitPast = Bus.claim("PastChosen")
	emitFinished = Bus.claim("ContractFinished")
	Friend.start()
	local function reg(name: string, validate: (Player, any) -> boolean, handler: (Player, any) -> (), flag: string?)
		Router.register(name, { limit = { MaxRequests = 6, WindowSeconds = 1 }, validate = validate, handler = handler, flag = flag })
	end
	local function word(v: any, max: number): boolean return type(v) == "string" and #v > 0 and #v <= max end
	reg("StoryChoose", function(_, d) return type(d) == "table" and word(d.npc, 24) and word(d.opt, 24) end, choose)
	reg("StoryVote", function(_, d) return type(d) == "table" and word(d.contract, 40) and word(d.opt, 24) end, function(pl, d) S.vote(pl, d.contract, d.opt) end, "Contracts")
	reg("CutsceneSeen", function(_, d) return type(d) == "table" and word(d.id, 11) end, function(pl, d)
		local slot = Data.slot(pl)
		if not slot or not (Story.Cutscenes :: any)[d.id] then return end
		slot.flags["cut_" .. d.id] = true
		Data.touch(pl)
	end)
	reg("SetPast", function(_, d) return type(d) == "table" and word(d.id, 24) end, function(pl, d)
		local slot = Data.slot(pl)
		local past = (Story.Past :: any)[d.id]
		if not slot or slot.trainer.past ~= "" or not past then return end
		slot.trainer.past = d.id
		Data.touch(pl)
		if emitPast then emitPast(pl, d.id) end
	end)

	Players.PlayerRemoving:Connect(forget)
	local function resumeWhenReady(pl: Player)
		local t = os.clock()
		while os.clock() - t < 30 and not huntReady() do task.wait(0.5) end
		if pl.Parent then S.resume(pl) end
	end
	Bus.on("PlayerDataLoaded", resumeWhenReady)
	-- trocou de aventura: some a criatura da antiga e volta a da nova
	Bus.on("SlotChanged", function(pl: Player)
		forget(pl)
		resumeWhenReady(pl)
	end)
	for _, pl in Players:GetPlayers() do if Data.get(pl) then task.spawn(resumeWhenReady, pl) end end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in Players:GetPlayers() do
				local ok, err = pcall(tick, pl)
				if not ok then warn("[StoryService] " .. tostring(err)) end
			end
		end
	end)

	-- NPCs e pistas viram ProximityPrompts
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		local function prompt(at: BasePart, text: string, hold: number, reach: number): ProximityPrompt
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = text pp.ObjectText = "" pp.HoldDuration = hold pp.MaxActivationDistance = reach pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
			return pp
		end
		for _, p in CollectionService:GetTagged("NpcSpot") do
			local id = p:GetAttribute("NpcId") :: string
			if not (Story.Npcs :: any)[id] then continue end
			local pp = prompt(p, (Story.Npcs :: any)[id].name, 0, 12)
			pp.Parent = p
			pp.Triggered:Connect(function(pl) if not pl:GetAttribute("InBattle") and C.near(pl, p.Position, TALK_RADIUS) then view(pl, id, true) end end)
		end
		for cid, ct in Story.Contracts do
			for i, clue in ct.clues do
				local p = Instance.new("Part")
				p.Name = "Clue_" .. cid .. i p.Size = Vector3.new(2, 2, 2) p.Anchored = true p.CanCollide = false p.Transparency = 1 p.Position = clue.pos
				p:SetAttribute("ContractId", cid) p:SetAttribute("ClueIndex", i)
				CollectionService:AddTag(p, "Clue")
				local pp = prompt(p, "Investigar", 0.4, 9)
				pp.KeyboardKeyCode = Enum.KeyCode.F pp.GamepadKeyCode = Enum.KeyCode.ButtonY -- outra tecla: uma pista perto do NPC não toma o lugar da conversa
				pp.Parent = p
				p.Parent = workspace.World
				pp.Triggered:Connect(function(pl) if C.near(pl, clue.pos, TALK_RADIUS) then S.investigate(pl, cid, i) end end)
			end
		end
	end)
end
return S
