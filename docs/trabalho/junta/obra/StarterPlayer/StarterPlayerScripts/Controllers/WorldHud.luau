--!strict
-- Painel do mundo: nível, XP e bolsa; o objetivo da vez com seta e distância; o Faro (carta que aponta pista, Elite ou espécie seguida);
-- o nome do lugar ao entrar nele;
-- e as marcas no mundo ("!" em quem tem contrato, brilho nas pistas).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local Sense = require(Lib.WorldSense)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Story = require(RS.Shared.Configs.Story)
local W = require(RS.Shared.Configs.World)
local Enemies = require(RS.Shared.Configs.Enemies)
local Cards = require(RS.Shared.Configs.Cards)
local CM = require(RS.Shared.Logic.CombatMath)
local Rules = require(RS.Shared.Logic.WorldRules)
local Friend = require(RS.Shared.Logic.FriendRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local Daily = require(RS.Shared.Logic.DailyRules)
local Journey = require(RS.Shared.Configs.Journey)
local Fire = require(Lib.PixelFlame)
local JR = require(RS.Shared.Logic.JourneyRules)
local B = require(RS.Shared.Configs.BalanceConfig)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Music = require(script.Parent.Music)
local T = UI.T
local lp = Players.LocalPlayer
local H = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local BOSSES = { "boss1", "boss2", "boss3" }

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function flat(a: Vector3, b: Vector3): number return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude end

-- a área mais perto que serve, na hora e no clima de agora (ou em qualquer hora). Já dentro dela, a seta some: é só procurar
local function area(from: Vector3, fits: (any, string) -> boolean): (Vector3?, any)
	for _, when in { Rules.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm"), "day", "night" } do
		local best, bd = nil :: any, math.huge
		for _, z in W.Zones do local d = flat(z.center, from) if d < bd and fits(z, when) then best, bd = z, d end end
		if best then return if bd < best.radius * 0.6 then nil else best.center, best end
	end
	return nil, nil
end
local function fire(from: Vector3): Vector3
	local best = W.Fires.village.pos
	for _, f in W.Fires do if flat(f.pos, from) < flat(best, from) then best = f.pos end end
	return best
end
-- onde se cumpre o pedido de um amigo
local function where(s: any, need: any, from: Vector3): Vector3?
	if need.pos then return need.pos end
	if need.kind == "cook" then return fire(from) end
	if need.kind == "weapon" then return Sense.npc("brasa") end
	local function serves(id: string): boolean return (not need.species or id == need.species) and (not need.element or Cards.Species[id].element == need.element) end
	-- a carta já é sua, só falta pôr no deck: isso se faz na fogueira
	if need.kind == "bring" then for _, c in s.cards do if serves(c.species) then return fire(from) end end end
	return (area(from, function(z, when) for id in Rules.table(z, when) do if serves(id) then return true end end return false end))
end
-- o que fazer agora: (título, linha de baixo, ponto no mapa)
-- pedido de amizade aceito. done = só os que já dá para contar a quem pediu
local function favor(s: any, done: boolean, from: Vector3): (string?, string?, Vector3?)
	for npc, n in Story.Npcs do
		local f = s.friendship[npc]
		local q = if type(f) == "table" and f.quest and not Friend.blocked(s, npc) then (Friend.next(s, npc)) else nil
		if q and Friend.ready(s, npc, os.time()) then return Text.pick(q.title), L("Conte para ", "Go tell ") .. n.name, Sense.npc(npc) end
		if q and not done then
			local have, total = Friend.progress(s, npc, os.time())
			return L("Pedido: ", "Request: ") .. n.name, Text.pick(q.task) .. (if total > 1 then ("  %d/%d"):format(have, total) else ""), where(s, q.need, from)
		end
	end
	return nil, nil, nil
end
-- a Memória do Dia de hoje ainda paga prêmio e dá para encarar? (o dia é o do servidor: Plugins/DailyService)
local STRETCH = 2 -- níveis acima do seu que até quem está começando ainda vence (medido: 60% ou mais em todas as regras)
local function memory(s: any): boolean
	if not Flags.isOn("DailyMemory") or not Unlocks.has(s, "daily") then return false end
	local ok, now = pcall(function() return workspace:GetServerTimeNow() end)
	local day = math.floor((if ok and type(now) == "number" and now > 1e6 then now else os.time()) / 86400)
	return s.daily.lastClaim ~= day and s.trainer.level >= Daily.today(day).level - STRETCH
end
-- caminho pedido no Menu ("Ver o caminho"): a seta leva até a fogueira ou a banca. Devolve nil quando a pessoa chegou
function H.way(to: string, from: Vector3): (string?, string?, Vector3?)
	if to == "stall" then
		local at = Sense.npc("brasa")
		if flat(at, from) < 10 then return nil, nil, nil end
		return "Dona Brasa", L("Siga a seta até a banca", "Follow the arrow to the stall"), at
	end
	local at, name = W.Fires.village.pos, W.Fires.village.name
	for _, f in W.Fires do if flat(f.pos, from) < flat(at, from) then at, name = f.pos, f.name end end
	if flat(at, from) < 10 then return nil, nil, nil end
	return Text.pick(name), L("Siga a seta para descansar", "Follow the arrow to rest"), at
end
function H.goal(s: any, from: Vector3): (string?, string?, Vector3?)
	-- a chama do Chefe está na mão: nada é mais importante do que levar para casa
	if Flags.isOn("Lume") and JR.carrying(s) then return Text.pick(Journey.Carry.title), Text.pick(Journey.Carry.task), Journey.Pos end
	for _, want in { "hunt", "ready", "active" } do
		for _, cid in Story.Order do
			local ct, st = Story.Contracts[cid], s.contracts[cid]
			if st and (st.state == want or (want == "ready" and st.state == "rolling")) then
				local title = Text.pick(ct.title)
				if want == "hunt" then return title, L("Enfrente ", "Face ") .. Text.pick(Cards.Species[ct.target.species].name), ct.site end
				if want == "ready" then return title, L("Decida com ", "Decide with ") .. Story.Npcs[ct.npc].name, Sense.npc(ct.npc) end
				local n, best, bd = 0, nil :: Vector3?, math.huge
				for i, clue in ct.clues do
					if st.clues[tostring(i)] then n += 1
					else local d = flat(clue.pos, from) if d < bd then best, bd = clue.pos, d end end
				end
				return title, L("Pistas: ", "Clues: ") .. n .. "/" .. #ct.clues, best
			end
		end
	end
	local ft, fs, fp = favor(s, true, from)
	if ft then return ft, fs, fp end
	for _, cid in Story.Order do
		local ct, st = Story.Contracts[cid], s.contracts[cid]
		if (not st or st.state == "none") and s.trainer.level >= ct.level then return if (ct :: any).hook then Text.pick((ct :: any).hook) else L("Precisam de você", "Someone needs you"), L("Fale com ", "Talk to ") .. Story.Npcs[ct.npc].name, Sense.npc(ct.npc) end
	end
	for _, b in BOSSES do
		if (s.stats.bossWins[b] or 0) < 1 then
			local def = Enemies.Bosses[b]
			local nm = Text.pick((def :: any).name or Cards.Species[def.species].name)
			-- o Chefe aceita o desafio antes, mas só mandamos para lá quem está quase no nível dele
			local need = math.max(def.needLevel, def.level - 1)
			if s.trainer.level >= need and Enemies.canFace(b, s.trainer.level, s.stats.bossWins) then return nm, L("Chefe: ", "Boss: ") .. Text.pick(W.Bosses[b].name), W.Bosses[b].pos end
			ft, fs, fp = favor(s, false, from) -- o pedido de um amigo ocupa a espera até o próximo Chefe
			if ft then return ft, fs, fp end
			-- regra nova por dia e prêmio de verdade: é a melhor coisa para fazer enquanto o nível não vem
			if memory(s) then return L("Memória do Dia", "Daily Memory"), L("Regra nova hoje, na fogueira", "New rule today, at the campfire"), fire(from) end
			local up = ("%s %d/%d"):format(L("Nível", "Level"), s.trainer.level, need)
			-- quem tem pedido novo; sem nenhum, onde treinar
			for _, cid in Story.Order do
				local npc = Story.Contracts[cid].npc
				if Flags.isOn("Friendship") and Friend.next(s, npc) and not Friend.blocked(s, npc) then
					return L("O Chefe que espere", "The Boss can wait"), up .. ". " .. Story.Npcs[npc].name .. L(" tem um pedido", " has a favor to ask"), Sense.npc(npc)
				end
			end
			local at, z = area(from, function(z) return z.level[1] <= s.trainer.level and z.top >= s.trainer.level end)
			return L("O Chefe que espere", "The Boss can wait"), up .. "  " .. nm .. (if z then L(". Treino: ", ". Train at: ") .. Text.pick(z.name) else ""), at
		end
	end
	ft, fs, fp = favor(s, false, from)
	if ft then return ft, fs, fp end
	return L("Memória do Dia", "Daily Memory"), if memory(s) then L("Regra nova hoje, na fogueira", "New rule today, at the campfire") else L("Lute na fogueira", "Fight at the campfire"), fire(from)
end

-- para onde a seta aponta agora (o Pavio vai na frente, nesta direção)
H.aimed = nil :: Vector3?
function H.target(): Vector3? return H.aimed end
-- lugar logo abaixo do painel, para a plaquinha de outra tela (HappeningsController): desce com ele e sai com ele. arrow = a mesma seta em pixel
H.below = nil :: Frame?
H.arrow = nil :: ((Instance, number, UDim2) -> (Frame, (Vector3, Vector3) -> ()))?
-- o lugar e o que esperar dele: os níveis que a pessoa vai encontrar de verdade (a área acompanha quem chega) e a hora que muda as espécies
function H.place(p: Vector3, level: number): (string?, string?)
	for id, b in W.Bosses do if flat(p, b.pos) < 38 then return Text.pick(b.name), Text.pick(b.sub) end end
	if flat(p, W.Village.center) < W.Village.radius then return Text.pick(W.Village.name), L("Aqui ninguém ataca você", "Nobody attacks you here") end
	local best, bk = nil :: any, 1
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z, k end end
	if not best then return nil, nil end
	local lo, hi = Rules.zoneLevel(best, Enemies.wildLevel, level)
	local when = Rules.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm")
	return Text.pick(best.name), (if lo == hi then L("Criaturas nível ", "Creatures level ") .. lo else L(("Criaturas nível %d a %d"):format(lo, hi), ("Creatures level %d to %d"):format(lo, hi)))
		.. (if when == "night" then L("  ·  noite", "  ·  night") elseif when == "storm" then L("  ·  tempestade", "  ·  storm") else "")
end

-- o lugar para a trilha: covil de Chefe, vila ou região
function H.zone(p: Vector3): string?
	for _, b in W.Bosses do if flat(p, b.pos) < 38 then return "lair" end end
	if flat(p, W.Village.center) < W.Village.radius then return "village" end
	local best, bk = nil :: string?, 1
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z.id, k end end
	return best
end
-- Faro: o que está mais perto entre pista aberta, Elite e espécie seguida. Devolve o nome e onde está.
-- skip = pista que a seta do objetivo já mostra
function H.sniff(s: any, from: Vector3, skip: Vector3?): (string?, Vector3?)
	local pings: { Rules.Ping } = {}
	for _, c in CollectionService:GetTagged("Clue") do
		if not c:IsA("BasePart") then continue end
		local cs = s.contracts[c:GetAttribute("ContractId") :: string]
		if not cs or cs.state ~= "active" or cs.clues[tostring(c:GetAttribute("ClueIndex"))] then continue end
		if skip and flat(c.Position, skip) < 3 then continue end
		table.insert(pings, { kind = "clue", dist = flat(c.Position, from), id = c })
	end
	local tracked = s.album.tracked
	for _, c in CollectionService:GetTagged("Creature") do
		if not c:IsA("BasePart") or c:GetAttribute("Boss") or c:GetAttribute("Engaged") or c:GetAttribute("Leaving") or c:GetAttribute("Nap") or Sense.foreign(c) then continue end
		local wanted = tracked ~= nil and c:GetAttribute("Species") == tracked
		if wanted or c:GetAttribute("Elite") then table.insert(pings, { kind = if wanted then "tracked" else "elite", dist = flat(c.Position, from), id = c }) end
	end
	local best = Rules.radar(pings, B.Map.RadarRange)
	if not best then return nil, nil end
	local at = best.id :: BasePart
	local name = if best.kind == "clue" then L("Pista", "Clue") elseif best.kind == "elite" then Sense.eliteName(at:GetAttribute("Elite") :: string) else Text.pick(Cards.Species[tracked].name)
	return name, at.Position
end

function H.start()
	-- a mochila, a lista e os gestos do Roblox não têm uso aqui e tapariam o botão Menu
	task.spawn(function()
		for _ = 1, 10 do
			local ok = pcall(function() for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do StarterGui:SetCoreGuiEnabled(t, false) end end)
			if ok then return end
			task.wait(0.5)
		end
	end)
	local gui = UI.gui("WorldHud", 5)
	UI.scaleToFit(gui, 820, 400)
	local col = UI.frame(gui, { Size = UDim2.fromOffset(196, 134), BackgroundTransparency = 1 })
	-- quando outra tela abre, o painel sai pela esquerda e volta com ela fechando. Na luta some na hora: a cortina cobre
	local at = UDim2.new()
	local up = true
	local function show(on: boolean, now: boolean?)
		up = on
		UI.show(col, on, at, UDim2.fromOffset(-215, 0), now)
	end
	local function dock()
		local _, h = UI.topbar(gui)
		at = UDim2.fromOffset(8, math.max(8, h + 2))
		if up then UI.tween(col, 0, { Position = at }) end
	end
	col.Visible = false
	up = false
	dock()
	pcall(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(dock) end)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(dock) end)
	-- nível, XP e bolsa
	local st = UI.panel(col, { Size = UDim2.fromOffset(170, 44), BackgroundTransparency = 0.15 })
	local badge = UI.frame(st, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = T.accent })
	UI.px(badge, Color3.fromRGB(255, 232, 168))
	local lv = UI.label(badge, "1", { Size = UDim2.fromScale(1, 1), Font = T.fontPixel, TextSize = 13, TextColor3 = T.bg, TextXAlignment = Enum.TextXAlignment.Center })
	Icons.put(st, "coin", 15, UDim2.fromOffset(46, 6), 2)
	local bag = UI.label(st, "", { Size = UDim2.fromOffset(50, 18), Position = UDim2.fromOffset(65, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	Icons.put(st, "seal", 15, UDim2.fromOffset(118, 6), 2)
	local sealsL = UI.label(st, "", { Size = UDim2.fromOffset(30, 18), Position = UDim2.fromOffset(137, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	local xp = UI.bar(st, T.parry, { Position = UDim2.fromOffset(46, 26), Size = UDim2.fromOffset(116, 11) })
	-- objetivo
	local ob = UI.panel(col, { Size = UDim2.fromOffset(196, 44), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 0.15, Visible = false })
	-- seta em pixel, em oito direções: dois desenhos (reta e na diagonal) girados de 90 em 90 graus
	local function newArrow(parent: Instance, size: number, pos: UDim2): (Frame, (Vector3, Vector3) -> ())
		local f = UI.frame(parent, { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1 })
		local straight, diagonal = Icons.put(f, "north", size, UDim2.new()), Icons.put(f, "northeast", size, UDim2.new())
		return f, function(from: Vector3, target: Vector3)
			local cf = workspace.CurrentCamera.CFrame
			local to = target - from
			local ahead = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			if ahead.Magnitude < 0.01 then return end
			local step = math.floor(math.deg(math.atan2(to:Dot(cf.RightVector), to:Dot(ahead.Unit))) / 45 + 0.5) % 8
			straight.Visible, diagonal.Visible = step % 2 == 0, step % 2 == 1
			f.Rotation = math.floor(step / 2) * 90
		end
	end
	-- o capítulo e as três chamas do Lume: para que serve tudo isto
	local ch = UI.label(ob, "", { Size = UDim2.fromOffset(132, 14), Position = UDim2.fromOffset(8, 4), Font = T.fontBold, TextSize = 11, TextColor3 = T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local pips: { { box: Frame, on: boolean? } } = {}
	for i in Journey.Flames do pips[i] = { box = UI.frame(ob, { Size = UDim2.fromOffset(11, 15), Position = UDim2.fromOffset(139 + i * 14, 3), BackgroundTransparency = 1 }) } end
	local ASH = { Color3.fromRGB(88, 82, 112), Color3.fromRGB(62, 57, 84), Color3.fromRGB(62, 57, 84) }
	local function pip(i: number, on: boolean)
		local q = pips[i]
		if q.on == on then return end
		q.on = on
		q.box:ClearAllChildren()
		Fire.ui(q.box, UDim2.fromScale(1, 1), UDim2.new(), if on then Journey.Flames[i].colors else ASH, 2)
	end
	local arrow, aim = newArrow(ob, 28, UDim2.fromOffset(6, 24))
	local ot = UI.label(ob, "", { Size = UDim2.fromOffset(152, 18), Position = UDim2.fromOffset(42, 20), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	ot:SetAttribute("TextOwn", true)
	local titled = ""
	local os_ = UI.label(ob, "", { Size = UDim2.fromOffset(152, 80), Position = UDim2.fromOffset(42, 38), TextSize = 12, TextYAlignment = Enum.TextYAlignment.Top })
	-- Faro: só aparece com a carta certa no deck e com algo por perto
	local rd = UI.panel(col, { Size = UDim2.fromOffset(196, 30), Position = UDim2.fromOffset(0, 100), BackgroundTransparency = 0.15, Visible = false })
	UI.tint(rd, T.trap)
	local _, sniff = newArrow(rd, 20, UDim2.fromOffset(10, 5))
	local rt = UI.label(rd, "", { Size = UDim2.fromOffset(152, 20), Position = UDim2.fromOffset(42, 5), TextSize = 12, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local below = UI.frame(col, { Name = "Below", Size = UDim2.fromOffset(196, 50), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 1 })
	H.below, H.arrow = below, newArrow
	-- nome do lugar
	local zone = UI.frame(gui, { Size = UDim2.fromOffset(420, 64), Position = UDim2.new(0.5, -210, 0.17, 0), BackgroundTransparency = 0.35, BackgroundColor3 = T.bg, Visible = false, ZIndex = 0 })
	UI.new("UIGradient", zone, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) })
	local zn = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 36), Font = T.fontPixel, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5 })
	local line = UI.frame(zone, { Size = UDim2.fromOffset(0, 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 39), BackgroundColor3 = T.accent })
	local zs = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 44), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6 })
	local zoneToken = 0
	local function banner(name: string, sub: string)
		zoneToken += 1
		local my = zoneToken
		zn.Text, zs.Text = name, sub
		-- em tela estreita o nome fica à direita do painel do objetivo, que acaba em 208
		local sc = gui:FindFirstChildOfClass("UIScale")
		local mid = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1) / 2
		zone.Position = UDim2.new(0.5, math.max(0, 344 - mid) - 210, 0.17, 0)
		zone.Visible = true
		zone.BackgroundTransparency = 1
		UI.tween(zone, 0.35, { BackgroundTransparency = 0.12 }) -- escuro o bastante para o nome de uma criatura atrás não se misturar
		lp:SetAttribute("Naming", true) -- e as criaturas calam o nome delas enquanto isso
		for _, l in { zn, zs } do l.TextTransparency = 1 l.TextStrokeTransparency = 1 UI.tween(l, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.5 }) end
		line.Size = UDim2.fromOffset(0, 2) line.BackgroundTransparency = 0
		UI.tween(line, 0.5, { Size = UDim2.fromOffset(260, 2) })
		Sfx.play("reveal", 0.02, 0.35, 0.7)
		task.delay(2.6, function()
			if my ~= zoneToken then return end
			for _, l in { zn, zs } do UI.tween(l, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
			UI.tween(line, 0.35, { BackgroundTransparency = 1 })
			UI.tween(zone, 0.35, { BackgroundTransparency = 1 })
			task.wait(0.35)
			if my == zoneToken then zone.Visible = false lp:SetAttribute("Naming", nil) end
		end)
	end

	local goalPos: Vector3? = nil
	local radarPos: Vector3? = nil
	local radarName = ""
	local lastGoal = ""
	local lastGold = nil :: number?
	local function refresh()
		local s = Data.slot()
		if not s then return end
		local tr = s.trainer
		lv.Text = tostring(tr.level)
		bag.Text = Text.num(s.gold) sealsL.Text = Text.num(s.seals)
		if tr.level >= B.Progression.MaxLevel then xp.set(1) else xp.set(tr.xp / CM.xpForLevel(tr.level)) end
		if lastGold and s.gold > lastGold then bag.TextColor3 = T.accent UI.tween(bag, 1.2, { TextColor3 = T.text }) end
		lastGold = s.gold
	end
	Data.onChange(refresh)

	-- marcas nas pistas abertas
	local marks: { [Instance]: { part: Part, dot: Frame, spark: number } } = {}
	local function clueMark(c: BasePart)
		local p = Instance.new("Part")
		p.Name = "ClueMark" p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one p.Position = c.Position + Vector3.new(0, 2, 0)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(2.4, 2.4) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.Adornee = p bb.Parent = p
		local dot = UI.frame(bb, { Size = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = T.trap })
		UI.frame(dot, { Size = UDim2.fromScale(0.6, 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1) })
		local l = Instance.new("PointLight") l.Color = T.trap l.Range = 10 l.Brightness = 1.6 l.Parent = p
		p.Parent = workspace
		marks[c] = { part = p, dot = dot, spark = 0 }
	end

	-- há lugar para o painel agora? No celular a faixa do narrador ocupa este canto: ele dá a vez
	local function fit()
		local telling = lp:GetAttribute("Telling") ~= nil
		local fight = lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil
		local free = not Interact.blocked()
		show(free and Data.slot() ~= nil and not (telling and UI.view(gui).X < 1060), fight)
		if not free and zone.Visible then
			zoneToken += 1
			if not fight then UI.leave(zone, -20) end
			zone.Visible = false
			lp:SetAttribute("Naming", nil)
		end
	end
	-- na mesma hora em que a outra tela abre ou fecha, sem esperar a volta do laço
	for _, a in { "Dialog", "MenuOpen", "InBattle", "Arena", "Cinema", "Telling" } do lp:GetAttributeChangedSignal(a):Connect(fit) end

	local lastPlace, placeAt = "", 0
	local chapter = nil :: number?
	task.spawn(function()
		while true do
			task.wait(0.25)
			local s, p = Data.slot(), rootPos()
			local free = not Interact.blocked()
			local telling = lp:GetAttribute("Telling") ~= nil
			fit()
			if not s or not p then continue end
			-- pistas
			for _, c in CollectionService:GetTagged("Clue") do
				local cs = s.contracts[c:GetAttribute("ContractId") :: string]
				local on = cs ~= nil and cs.state == "active" and not cs.clues[tostring(c:GetAttribute("ClueIndex"))]
				if on and not marks[c] and c:IsA("BasePart") then clueMark(c) end
				if not on and marks[c] then
					Fx.burst(marks[c].part.Position, T.trap, 14, 9, { up = true, life = 0.7 })
					marks[c].part:Destroy() marks[c] = nil
				end
			end
			for c, m in marks do if not c.Parent then m.part:Destroy() marks[c] = nil end end
			if not free then continue end
			-- objetivo
			local a, b, g = nil :: string?, nil :: string?, nil :: Vector3?
			local way = lp:GetAttribute("Way")
			if way then
				a, b, g = H.way(way :: string, p)
				if not a then lp:SetAttribute("Way", nil) end
			end
			if not a then a, b, g = H.goal(s, p) end
			ob.Visible = a ~= nil and s.tutorialDone == true
			goalPos = g
			H.aimed = if ob.Visible then g else nil
			arrow.Visible = g ~= nil
			-- capítulo: o nome no canto e, quando muda, no meio da tela com o porquê
			local part = JR.now(s)
			local lit = JR.lit(s)
			local C = if part then Journey.Chapters[part.chapter] else nil
			ch.Text = if C and part then (L("CAPÍTULO ", "CHAPTER ") .. part.chapter .. "  ·  " .. Text.pick(C.name)) else Text.pick(Journey.End.name)
			for i in pips do pip(i, i <= lit or (i == lit + 1 and JR.carrying(s) ~= nil and os.clock() % 1.2 < 0.6)) end -- a que está na mão pisca
			local chap = if part then part.chapter else 0
			if ob.Visible and chap ~= chapter and not telling and not zone.Visible then
				if chapter ~= nil or chap == 1 then banner(if C then (L("Capítulo ", "Chapter ") .. chap .. ": " .. Text.pick(C.name)) else Text.pick(Journey.End.name), Text.pick(if C then C.why else Journey.End.why)) end
				chapter = chap
			end
			-- título com voz é mais comprido que os antigos: a letra desce um ponto antes de cortar palavra
			local sized = (a or "") .. UI.textScale
			if sized ~= titled then
				titled = sized
				local px = math.floor(13 * UI.textScale + 0.5)
				while px > 11 and TextService:GetTextSize(a or "", px, T.fontBold, Vector2.new(4000, 40)).X > 150 do px -= 1 end
				ot.TextSize = px
			end
			ot.Text = a or ""
			os_.Text = (b or "") .. (if g then ("  ·  %d m"):format(math.floor(flat(p, g) * 0.28 + 0.5)) else "")
			-- o painel cresce com o texto: pedido de amigo passa de uma linha
			local tall = 44 + math.clamp(os_.TextBounds.Y, 16, 80)
			ob.Size = UDim2.fromOffset(196, tall)
			local key = (a or "") .. (b or "")
			if key ~= lastGoal then
				if lastGoal ~= "" and ob.Visible then
					UI.tint(ob, T.accent) UI.tint(ob, T.edge, 1.5)
					Sfx.play("reveal", 0.02, 0.4)
				end
				lastGoal = key
			end
			-- Faro
			local rn, rp: Vector3? = nil, nil
			if s.tutorialDone == true and Sense.carries("radar") then rn, rp = H.sniff(s, p, if a then g else nil) end
			radarPos = rp
			rd.Visible = rp ~= nil
			local under = if ob.Visible then 56 + tall else 50
			rd.Position = UDim2.fromOffset(0, under)
			below.Position = UDim2.fromOffset(0, if rd.Visible then under + 36 else under)
			if rn and rp then
				rt.Text = rn .. ("   %d m"):format(math.floor(flat(p, rp) * 0.28 + 0.5))
				if rn ~= radarName then UI.tint(rd, T.accent) UI.tint(rd, T.trap, 1.2) Sfx.play("hover", 0.02, 1.2) end
			end
			radarName = rn or ""
			Music.place(H.zone(p))
			-- lugar: precisa ficar um instante nele para o nome aparecer
			local zname, zsub = H.place(p, s.trainer.level)
			if zname and zname ~= lastPlace then
				placeAt += 0.25
				if placeAt >= 0.75 and not telling then lastPlace = zname placeAt = 0 banner(zname, zsub or "") end
			else placeAt = 0 end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local here = if ob.Visible or rd.Visible then rootPos() else nil
		if here and ob.Visible and goalPos then aim(here, goalPos) end
		if here and rd.Visible and radarPos then sniff(here, radarPos) end
		for c, m in marks do
			m.part.Position = (c :: BasePart).Position + Vector3.new(0, 2 + math.sin(t * 2.4) * 0.35, 0)
			m.dot.Rotation = 45 + math.sin(t * 1.2) * 20
			if t > m.spark then m.spark = t + 1.1 if (workspace.CurrentCamera.CFrame.Position - m.part.Position).Magnitude < 90 then Fx.burst(m.part.Position, T.trap, 3, 4, { up = true, life = 0.8 }) end end
		end
	end)
end
return H
