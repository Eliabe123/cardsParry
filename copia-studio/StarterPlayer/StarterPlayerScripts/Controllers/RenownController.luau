--!strict
-- Os momentos da Patente: o cartão da escada depois da aula, o nome novo, a marca, a Prova perdida e o recado cumprido.
-- Ouve o remoto "Renown" (Plugins/RenownService) e espera a pessoa estar livre: nada aparece em cima de luta, conversa ou cena.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Input = require(Lib.Input)
local Fire = require(Lib.PixelFlame)
local Sense = require(Lib.WorldSense)
local Pixel = require(Lib.Pixel)
local Gen = require(Lib.SpriteGen)
local PathScreen = require(Lib.PathScreen)
local C = require(RS.Shared.Configs.Renown)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Gear = require(RS.Shared.Configs.Gear)
local Journey = require(RS.Shared.Configs.Journey)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local R = require(RS.Shared.Logic.RenownRules)
local N = require(RS.Shared.Logic.NoteRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Pavio = require(script.Parent.PavioController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local GOLD = Color3.fromRGB(255, 226, 150)
local CLOSE = 25 -- "falta pouco" para o Pavio avisar

local queue: { any } = {}
local shown: ScreenGui? = nil -- o cartão ou o aviso grande que está na tela
local function say(t: any): string return Text.pick(t) end
local function free(): boolean
	return not Interact.blocked() and lp:GetAttribute("Cinema") == nil and lp:GetAttribute("StepParty") == nil and lp:GetAttribute("Telling") == nil and not PathScreen.opened()
end
local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, size: number, color: Color3?, more: any?): TextLabel
	local props: any = { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), TextSize = size, TextColor3 = color or T.text, TextXAlignment = MID, ZIndex = 5 }
	if more then for k, v in more do props[k] = v end end
	return UI.label(parent, text, props)
end
local function flame(parent: Instance, x: number, y: number, w: number, h: number)
	Fire.ui(UI.frame(parent, { Name = "Flame", Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, ZIndex = 5 }), UDim2.fromScale(1, 1), UDim2.new(), Journey.Flames[1].colors, 6)
end
local function screen(name: string): ScreenGui
	local g = UI.gui(name, 48)
	UI.scaleToFit(g, 820, 400)
	return g
end
-- o meio da tela, sem passar por cima dos botões do Roblox
local function middle(g: ScreenGui, w: number, h: number): UDim2
	local view = UI.view(g)
	local _, top = UI.topbar(g)
	return UDim2.new(0.5, -w / 2, 0, math.floor(math.max(math.min(math.max(8, top + 2), view.Y - h - 4), (view.Y - h) / 2)))
end

-- ===== o nome novo: uma faixa que passa =====
local function gained(d: any): string
	local out = {}
	if d.gold then table.insert(out, ("%d %s"):format(d.gold, if Text.lang == "pt" then "de ouro" else "gold")) end
	if d.seals then table.insert(out, ("%d %s"):format(d.seals, if Text.lang == "pt" then "Selos" else "Seals")) end
	if d.relic and Gear.Relics[d.relic] then table.insert(out, say(Gear.Relics[d.relic].name)) end
	if d.look and Cosmetics.Items[d.look] then
		local it = Cosmetics.Items[d.look]
		table.insert(out, (if it.kind == "frame" then (if Text.lang == "pt" then "moldura " else "frame: ") else (if Text.lang == "pt" then "título " else "title: ")) .. say(it.name))
	end
	if d.card then table.insert(out, if Text.lang == "pt" then "uma carta brilhante" else "a shiny card") end
	return table.concat(out, " · ")
end
local function banner(rank: number, head: string, sub: string, quiet: boolean?)
	local g = screen("RenownBanner")
	shown = g
	local view = UI.view(g)
	local _, top = UI.topbar(g)
	local w = math.min(400, view.X - 220)
	-- o painel do mundo mora à esquerda (até 204): a faixa fica ao lado dele
	local x = math.max(212, math.floor((view.X - w) / 2))
	local f = UI.panel(g, { Name = "Band", Size = UDim2.fromOffset(w, 90), Position = UDim2.fromOffset(x, math.max(8, top + 4)), BackgroundColor3 = T.panel, ZIndex = 3 })
	UI.tint(f, GOLD)
	flame(f, 12, 22, 26, 42)
	flame(f, w - 38, 22, 26, 42)
	label(f, head, 44, 8, w - 88, 28, 22, GOLD, { Font = T.fontPixel, TextWrapped = false, TextScaled = true })
	label(f, say(C.Ranks[rank].say), 44, 38, w - 88, 18, 12, T.text, { TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	label(f, sub, 44, 58, w - 88, 28, 11, T.accent, { Font = T.fontBold, TextYAlignment = TOP })
	UI.enter(f, UDim2.fromOffset(0, -130), nil, 0.35)
	if not quiet then
		Sfx.play("perfect", 0.02, 0.9)
		task.delay(0.18, Sfx.play, "good", 0.02, 0.8)
	else Sfx.play("reveal", 0.02, 0.7) end
	task.delay(3.4, function()
		if not g.Parent then return end
		UI.leave(f, UDim2.fromOffset(0, -130))
		f.Visible = false
		task.wait(0.4)
		g:Destroy()
		if shown == g then shown = nil end
	end)
end

-- ===== o cartão da escada (uma vez) e o da Prova perdida =====
local function card(name: string, w: number, h: number): (ScreenGui, Frame, () -> ())
	local g = screen(name)
	shown = g
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(g, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.3, { BackgroundTransparency = 0.3 })
	local f = UI.panel(g, { Name = "Card", Size = UDim2.fromOffset(w, h), Position = middle(g, w, h), Active = true, ZIndex = 3 })
	UI.tint(f, T.accent)
	local function close()
		if shown ~= g then return end
		shown = nil
		lp:SetAttribute("Dialog", nil)
		g:Destroy()
	end
	-- uma luta que chegue por cima leva o cartão embora
	local conn = lp:GetAttributeChangedSignal("InBattle"):Connect(function() if lp:GetAttribute("InBattle") ~= nil then close() end end)
	g.Destroying:Once(function() conn:Disconnect() end)
	return g, f, close
end
local function ladderCard()
	local _, f, close = card("RenownCard", 580, 290)
	label(f, say(C.Text.cardTitle), 10, 8, 560, 30, 22, GOLD, { Font = T.fontPixel, TextScaled = true, TextWrapped = false })
	label(f, say(C.Text.cardBody), 40, 40, 500, 36, 14, T.text, { TextYAlignment = TOP })
	-- os oito degraus sobem da esquerda para a direita; a pessoa está no primeiro
	local mine = R.rank(Data.slot())
	for i, r in C.Ranks do
		local x, h = 10 + (i - 1) * 70, 14 + i * 11
		local step = UI.frame(f, { Name = "Step_" .. i, Size = UDim2.fromOffset(64, h), Position = UDim2.fromOffset(x + 3, 186 - h), BackgroundColor3 = if i <= mine then T.main elseif i == 8 then Color3.fromRGB(150, 122, 60) else T.panel2, ZIndex = 4 })
		UI.px(step, if i <= mine or i == 8 then GOLD else T.edge)
		label(f, say(r.name), x, 190, 70, 30, 11, if i <= mine or i == 8 then GOLD else T.dim, { TextYAlignment = TOP, Font = T.fontBold })
		if i == mine then Icons.put(f, "trainer", 22, UDim2.fromOffset(x + 24, 186 - h - 24), 6) end
		if i == 8 then flame(f, x + 26, 186 - h - 30, 18, 28) end
		if not Sense.less() then
			step.Visible = false
			task.delay(0.25 + i * 0.09, function()
				if not step.Parent then return end
				UI.enter(step, UDim2.fromOffset(0, 16), nil, 0.2)
				Sfx.play("hover", 0, 0.8 + i * 0.08)
			end)
		end
	end
	label(f, say(C.Text.cardHint), 10, 222, 560, 16, 11, T.dim)
	local b = UI.button(f, say(C.Text.go), function()
		close()
		Net.fire("RenownSeen", true)
	end, { Name = "Go", Size = UDim2.fromOffset(180, 44), Position = UDim2.fromOffset(200, 240), TextSize = 17, ZIndex = 6 })
	UI.main(b)
	b:SetAttribute("PadFirst", true)
	Input.enters(b, function() close() Net.fire("RenownSeen", true) end)
	Sfx.play("reveal", 0.02, 0.8)
end
local function lostCard(rank: number)
	local t = C.Trials[rank]
	if not t then return end
	local _, f, close = card("RenownLost", 380, 170)
	label(f, say(C.Text.trialLost), 10, 10, 360, 26, 18, GOLD, { Font = T.fontPixel, TextScaled = true, TextWrapped = false })
	PathScreen.portrait(f, t.show, 12, 44, 64)
	label(f, say(t.name), 86, 44, 282, 18, 14, T.text, { Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Left })
	label(f, say(C.Text.trialAgain), 86, 64, 282, 46, 12, T.dim, { TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = TOP })
	UI.button(f, say(C.Text.later), close, { Name = "Later", Size = UDim2.fromOffset(130, 44), Position = UDim2.fromOffset(40, 116), ZIndex = 6 })
	local b = UI.button(f, say(C.Text.again), function() close() Net.fire("RankTrial", true) end, { Name = "Again", Size = UDim2.fromOffset(160, 44), Position = UDim2.fromOffset(190, 116), ZIndex = 6 })
	UI.main(b)
	b:SetAttribute("PadFirst", true)
	Input.backs(b, close)
end

local function toast(text: string, color: Color3?)
	UI.toast(text, color or T.accent, 3.2)
end
local function handle(d: any)
	if d.s == "up" then
		banner(d.rank, say(R.name(d.rank)):upper(), gained(d))
		if d.rank == C.NotesRank and Flags.isOn("Notes") then task.delay(1.2, function() toast(say(C.Text.opened), GOLD) end) end
	elseif d.s == "mark" then
		toast(if d.n == 1 then say(C.Text.step1):format(d.gold) else say(C.Text.step):format(d.gold, d.seals))
		Sfx.play("good", 0.02, 0.7)
	elseif d.s == "ready" then
		toast(say(C.Text.readyToast):format(say(R.name(d.rank))), GOLD)
		Sfx.play("seal", 0.02, 0.6)
	elseif d.s == "lost" then lostCard(d.rank)
	elseif d.s == "done" then
		local def = N.ById[d.id]
		local head = if d.kind == "weekly" then say(C.Text.doneWeek):format(d.gold, d.seals) elseif d.kind == "job" then say(C.Text.doneJob):format(d.gold) else say(C.Text.done):format(d.gold)
		toast(head .. (if def then "\n" .. say(def.text) else ""), if d.kind == "weekly" then GOLD else T.good)
		Sfx.play(if d.kind == "weekly" then "perfect" else "good", 0.02, 0.7)
	elseif d.s == "no" then
		local t = (C.Text :: any)[d.why]
		if t then toast(say(t), T.bad) Sfx.play("bad", 0.02, 0.5) end
	end
end

-- ===== a estátua do último nome: só na tela de quem chegou lá =====
local STATUE = Vector3.new(-13, 0, 17)
local statue: Folder? = nil
local function block(at: Vector3, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Slate p.Color = color p.Size = size p.Position = at
	p.Parent = statue
	return p
end
local function build(s: any)
	local f = Instance.new("Folder") f.Name = "RenownStatue" f.Parent = workspace
	statue = f
	block(STATUE + Vector3.new(0, 0.4, 0), Vector3.new(4.4, 0.8, 3.4), Color3.fromRGB(98, 100, 126))
	local top = block(STATUE + Vector3.new(0, 1.6, 0), Vector3.new(3.2, 1.6, 2.4), Color3.fromRGB(140, 142, 168))
	-- o mesmo desenho do Treinador, em pedra
	local spec: any = { kind = "trainer", appearance = s.trainer.appearance or {} }
	local pal = {}
	for ch, c in Gen.palette(spec) do local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11 pal[ch] = Color3.new(0.3 + l * 0.6, 0.3 + l * 0.6, 0.36 + l * 0.62) end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(5, 5) bb.StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0) bb.MaxDistance = 160 bb.LightInfluence = 0.6 bb.Adornee = top bb.Parent = top
	Pixel.render(Gen.grid(spec, "stand", "open", 1), pal, UI.frame(bb, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }))
	local plaque = Instance.new("BillboardGui")
	plaque.Name = "Plaque" plaque.Size = UDim2.fromOffset(150, 20) plaque.StudsOffsetWorldSpace = Vector3.new(0, 6.6, 0) plaque.MaxDistance = 70 plaque.Adornee = top plaque.Parent = top
	UI.label(plaque, say(R.name(R.Max)):upper(), { Own = true, Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextSize = 13, TextColor3 = GOLD, TextXAlignment = MID, TextStrokeTransparency = 0.3 })
end
function M.statue()
	local s = Data.slot()
	local want = s ~= nil and Flags.isOn("Renown") and R.rank(s) >= R.Max
	if want and not statue then build(s)
	elseif not want and statue then statue:Destroy() statue = nil end
end

-- uma volta do laço: o que estiver na fila sai quando dá
function M.step()
	local s = Data.slot()
	if not s or not Flags.isOn("Renown") or s.tutorialDone ~= true or not free() or shown ~= nil then return end
	if type(s.renown) == "table" and s.renown.seen ~= true then ladderCard() return end
	local d = table.remove(queue, 1)
	if d then handle(d) end
end

function M.start()
	Net.on("Renown", function(d: any)
		if type(d) ~= "table" or not Flags.isOn("Renown") then return end
		-- várias marcas de uma vez (save antigo) viram um aviso só
		if d.s == "mark" then
			for _, q in queue do if q.s == "mark" then q.n += d.n q.gold += d.gold q.seals += d.seals return end end
		end
		if d.s == "no" then handle(d) return end
		-- o nome novo passa na frente das marcas
		table.insert(queue, if d.s == "up" or d.s == "lost" then 1 else #queue + 1, d)
	end)
	-- levantou do fogo com o nome perto: o Pavio avisa (uma vez por visita)
	lp:GetAttributeChangedSignal("Resting"):Connect(function()
		local s = Data.slot()
		if lp:GetAttribute("Resting") ~= nil or not s or not Flags.isOn("Renown") then return end
		local nx = R.next(s)
		if nx and (nx.ready or nx.togo <= CLOSE) then task.delay(1.5, function() Pavio.say("bye") end) end
	end)
	task.spawn(function()
		local calm = 0
		while true do
			task.wait(0.3)
			M.statue()
			-- um respiro depois de a tela de antes fechar
			calm = if free() and shown == nil then calm + 0.3 else 0
			if calm >= 0.6 then M.step() end
		end
	end)
end
return M
