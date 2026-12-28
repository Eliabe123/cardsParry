--!strict
-- O que se desenha no Poço: as portas de pedra que sobem do chão, a corda com o bolo escrito, a parede que passa na queda, o céu que cresce na subida
-- e o desenho de cada regra. Só desenho e movimento: quem decide quando é Controllers/WellController, e quem decide o quê é o servidor.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Sfx = require(script.Parent.Sfx)
local Gen = require(script.Parent.SpriteGen)
local Animator = require(script.Parent.SpriteAnimator)
local Input = require(script.Parent.Input)
local W = require(RS.Shared.Configs.Well)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local Wanted = require(RS.Shared.Configs.Wanted)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local M = {}
local rgb = Color3.fromRGB
local MID = Enum.TextXAlignment.Center
local WHITE, GOLD, RED = Color3.new(1, 1, 1), rgb(255, 208, 92), rgb(255, 120, 104)
M.GOLD, M.RED = GOLD, RED
local HALF = Vector2.new(0.5, 0.5)
local ROPE = { rgb(206, 166, 112), rgb(164, 122, 78) }
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function stage(n: number): any local s: any = W.Stages[1] for _, x in W.Stages do if n >= x.from then s = x end end return s end
M.stage = stage

-- ===== silhueta: o desenho de verdade em um tom só. Os claros (olho, dente, brasa) ficam acesos =====
function M.silhouette(parent: Instance, spec: any, size: number, pos: UDim2, z: number, body: Color3, light: Color3, mirror: boolean?): any
	local hold = UI.frame(parent, { Name = "Vulto", Size = UDim2.fromOffset(size, size), AnchorPoint = HALF, Position = pos, BackgroundTransparency = 1, ZIndex = z })
	local an: any = Animator.new(hold, spec, mirror)
	local pal: { [string]: Color3 } = {}
	for k, c in Gen.palette(spec) do pal[k] = if c.R * 0.3 + c.G * 0.59 + c.B * 0.11 > 0.94 then light else body end
	an:destroy() -- o quadro que já nasceu colorido sai; os próximos usam a paleta de sombra
	an.pals.normal = pal
	an:_show()
	return an:track()
end
-- quem espera atrás da porta, como desenho
function M.who(d: any): { any }
	if d.boss and Enemies.Bosses[d.boss] then return { { kind = "creature", species = Enemies.Bosses[d.boss].species } } end
	if d.twist == "voce" then
		local HD: any = require(script.Parent.Parent.Controllers.HD2D)
		return { { kind = "trainer", appearance = HD.appearanceOf(Players.LocalPlayer) } }
	end
	local p = d.twist and Wanted.Posters[d.twist]
	local sp = d.species or (p and p.species) or "gotinha"
	if not Cards.Species[sp] then sp = "gotinha" end
	local one = { kind = "creature", species = sp }
	return if d.twist == "gemeas" or d.twist == "espelho" then { one, one } else { one }
end
function M.elementOf(d: any): string?
	local sp = d.species or (d.boss and Enemies.Bosses[d.boss] and Enemies.Bosses[d.boss].species) or (d.twist and Wanted.Posters[d.twist] and Wanted.Posters[d.twist].species)
	return d.element or (sp and Cards.Species[sp] and Cards.Species[sp].element) or nil
end
-- o ícone de um prêmio ou de um acontecimento
function M.icon(name: string): string return if Icons.has(name) then name elseif name == "keep" then "gift" else "star" end
M.EventIcon = { chest = "chest", fisher = "hook", trade = "rockhand" } :: { [string]: string }

-- ===== o desenho de cada regra dos cinco andares (Logic/DailyRules): dois símbolos, para entender sem ler =====
local RULE: { [string]: { string } } = {
	semfrasco = { "flask", "no" }, furia = { "attack", "x2" }, compasso = { "music", "+1" }, casca = { "parry", "heart" }, reflexo = { "eye", "parry" }, mare = { "Water", "Fire" },
}
function M.rule(parent: Instance, id: string, size: number, pos: UDim2, z: number): Frame
	local r = RULE[id] or { "star", "" }
	local f = UI.frame(parent, { Name = "Regra", Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = T.trap:Lerp(T.ink, 0.72), ZIndex = z })
	UI.px(f, T.trap:Lerp(T.ink, 0.2), if size > 40 then 3 else 2, z + 3)
	local u = size / 12
	local no = r[2] == "no"
	Icons.put(f, r[1], math.floor(u * 7.6), if no then UDim2.fromOffset(u * 2.2, u * 2.2) else UDim2.fromOffset(u * 1.2, u * 1.2), z + 1)
	if no then for _, a in { 45, -45 } do UI.frame(f, { Size = UDim2.new(0.94, 0, 0, u * 1.3), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.5), Rotation = a, BackgroundColor3 = RED, ZIndex = z + 2 }) end
	elseif Icons.has(r[2]) then Icons.put(f, r[2], math.floor(u * 6), UDim2.new(1, -u * 7, 1, -u * 7), z + 2)
	elseif r[2] ~= "" then UI.label(f, r[2], { Own = true, Size = UDim2.fromOffset(u * 9, u * 5), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -u * 0.6, 1, -u * 0.6), Font = T.fontPixel, TextSize = math.max(11, u * 3.6), TextColor3 = GOLD, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z + 2 }) end
	return f
end

-- ===== portas =====
-- as pedras da moldura { x, y, largura, altura }, em fração da porta; a boca escura fica no meio
local BRICKS = { { 0, 0.2, 0.15, 0.2 }, { 0, 0.41, 0.13, 0.19 }, { 0, 0.61, 0.15, 0.2 }, { 0, 0.82, 0.13, 0.18 }, { 0.85, 0.2, 0.15, 0.2 }, { 0.87, 0.41, 0.13, 0.19 }, { 0.85, 0.61, 0.15, 0.2 }, { 0.87, 0.82, 0.13, 0.18 }, { 0.02, 0.05, 0.24, 0.16 }, { 0.27, 0, 0.22, 0.13 }, { 0.51, 0, 0.22, 0.13 }, { 0.74, 0.05, 0.24, 0.16 } }
local PLATE = 62 -- a placa do prêmio, embaixo da boca
export type Slot = { b: TextButton, hold: Frame, leaves: { Frame }, light: Frame, ans: { any }, hands: Frame, open: number, pop: UIScale, sunk: boolean?, zz: TextLabel?, x: number }
export type Room = { slots: { Slot }, rope: TextButton, ropeHold: Frame, ropeHands: Frame, step: (number) -> (), hover: (number?) -> (), close: (number?) -> (), ready: (number) -> boolean, alive: boolean, over: number? }

local function keyCap(b: Instance, text: string, at: UDim2)
	local cap = UI.frame(b, { Name = "Tecla", Size = UDim2.fromOffset(22, 22), AnchorPoint = HALF, Position = at, BackgroundColor3 = rgb(255, 244, 214), ZIndex = 12 })
	UI.corner(cap, 4)
	UI.label(cap, text, { Own = true, Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextSize = 14, TextColor3 = T.ink, TextXAlignment = MID, ZIndex = 13 })
end
local function plateOf(b: Instance, d: any, w: number, y: number, z: number, guard: boolean)
	local ev, pz = d.event and W.Events[d.event], d.prize and W.Prizes[d.prize]
	local f = UI.frame(b, { Name = "Premio", Size = UDim2.fromOffset(w - 4, PLATE), Position = UDim2.fromOffset(2, y), BackgroundColor3 = if guard then rgb(92, 62, 30) elseif ev then T.panel2 else rgb(58, 42, 30), ZIndex = z })
	UI.px(f, if guard then GOLD else rgb(150, 112, 70), 2, z + 1)
	local under = { Size = UDim2.new(1, -6, 0, 20), Position = UDim2.fromOffset(3, 39), Font = T.fontBold, TextSize = 13, TextColor3 = rgb(255, 236, 196), TextXAlignment = MID, TextWrapped = false, ZIndex = z + 2 }
	if ev then
		UI.label(f, "?", { Own = true, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 3), Font = T.fontPixel, TextSize = 20, TextColor3 = GOLD, TextXAlignment = MID, ZIndex = z + 2 })
		UI.label(f, Text.pick(ev.door), { Size = UDim2.new(1, -8, 0, 32), Position = UDim2.fromOffset(4, 27), TextSize = 12, TextXAlignment = MID, ZIndex = z + 2 })
	elseif pz then
		Icons.put(f, M.icon(pz.icon), 32, UDim2.new(0.5, -16, 0, 6), z + 2)
		UI.label(f, Text.pick(pz.name), under)
	else -- sem prêmio de porta (Guardião): quem paga é o patamar
		Icons.put(f, "seal", 30, UDim2.new(0.5, -34, 0, 7), z + 2)
		Icons.put(f, "heart", 30, UDim2.new(0.5, 4, 0, 7), z + 2)
		UI.label(f, L("Patamar", "Landing"), under)
	end
end
local function guards(d: any): boolean return d ~= nil and (d.kind == "guard" or d.twist ~= nil or d.boss ~= nil) end
local function door(g: Instance, d: any, i: number, w: number, h: number, x: number, floorY: number, n: number, onPick: (number) -> ()): Slot
	local guard = guards(d)
	local s = stage(n + 1)
	local el = M.elementOf(d)
	local bright: Color3 = if d.event then s.glow elseif el and Cards.Elements[el] then Cards.Elements[el] else s.glow
	local elite = d.elite and Enemies.Elites[d.elite]
	-- a janela por onde ela sobe: embaixo dela é chão
	local hold = UI.frame(g, { Name = "Vao" .. i, Size = UDim2.fromOffset(w + 20, h + 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, floorY + 6), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 })
	local b = UI.new("TextButton", hold, { Name = "Porta", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, h + 30), BackgroundTransparency = 1, ZIndex = 4 })
	b:SetAttribute("Porta", i)
	local hh = h - PLATE - 2 -- a parte da boca
	local mouth = UI.frame(b, { Name = "Boca", Size = UDim2.fromOffset(w * 0.8, hh * 0.92), Position = UDim2.fromOffset(w * 0.1, hh * 0.08), BackgroundColor3 = bright:Lerp(T.ink, 0.62), ClipsDescendants = true, ZIndex = 4 })
	-- a luz de dentro, que cresce quando a porta entreabre
	local light = UI.frame(mouth, { Name = "Luz", Size = UDim2.fromScale(1.4, 1.2), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.6), BackgroundColor3 = bright, BackgroundTransparency = 0.35, ZIndex = 4 })
	UI.new("UIGradient", light, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) })
	local ans = {}
	local zz: TextLabel? = nil
	local fig = math.min(w * 0.7, hh * 0.8)
	if d.event then
		local size = math.floor(fig * 0.7)
		Icons.put(mouth, M.EventIcon[d.event] or "star", size, UDim2.new(0.5, -size // 2, 0.62, -size // 2), 5)
		if d.event == "chest" then zz = UI.label(mouth, "Z", { Own = true, Size = UDim2.fromOffset(20, 20), Position = UDim2.fromScale(0.62, 0.3), Font = T.fontPixel, TextSize = 14, TextColor3 = WHITE, ZIndex = 6 }) end
	else
		local who = M.who(d)
		local two = #who > 1
		for k, spec in who do
			ans[k] = M.silhouette(mouth, spec, if two then fig * 0.72 else fig, UDim2.fromScale(if two then (if k == 1 then 0.3 else 0.7) else 0.5, 0.6), 5, bright:Lerp(T.ink, 0.9), bright:Lerp(WHITE, 0.6), k == 1)
		end
	end
	-- as duas folhas de pedra: fechadas deixam ver só o vulto
	local leaves = {}
	for k = 1, 2 do
		local f = UI.frame(mouth, { Name = "Folha", Size = UDim2.fromScale(0.18, 1), AnchorPoint = Vector2.new(k - 1, 0), Position = UDim2.fromScale(k - 1, 0), BackgroundColor3 = s.stone:Lerp(s.dark, 0.42), ZIndex = 7 })
		UI.frame(f, { Size = UDim2.new(0, 3, 1, 0), Position = if k == 1 then UDim2.new(1, -3, 0, 0) else UDim2.new(), BackgroundColor3 = s.stone:Lerp(WHITE, 0.18), ZIndex = 8 })
		for q = 1, 3 do UI.frame(f, { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromScale(0, q * 0.25), BackgroundColor3 = s.dark, ZIndex = 8 }) end
		leaves[k] = f
	end
	local base: Color3 = if elite then s.stone:Lerp(elite.color, 0.42) elseif guard then s.stone:Lerp(GOLD, 0.4) else s.stone:Lerp(WHITE, 0.1)
	for k, q in BRICKS do
		local f = UI.frame(b, { Name = "Pedra", Size = UDim2.fromOffset(w * q[3] - 1, hh * q[4] - 1), Position = UDim2.fromOffset(w * q[1], hh * q[2]), BackgroundColor3 = base:Lerp(s.dark, (k * 7 % 4) * 0.09), ZIndex = 8 })
		UI.frame(f, { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, ZIndex = 9 })
		UI.frame(f, { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = T.ink, BackgroundTransparency = 0.6, ZIndex = 9 })
	end
	if el and not d.event then
		local badge = UI.frame(b, { Name = "Elemento", Size = UDim2.fromOffset(30, 30), AnchorPoint = HALF, Position = UDim2.fromOffset(17, hh * 0.19 + 6), BackgroundColor3 = T.ink, ZIndex = 10 })
		UI.px(badge, bright, 2, 11)
		Icons.put(badge, el, 20, UDim2.fromOffset(5, 5), 11)
	end
	if d.level and not d.event then
		local lv = UI.label(b, L("Nv ", "Lv ") .. d.level, { Name = "Nivel", Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(w - 3, hh * 0.19 + 6), Font = T.fontBold, TextSize = 13, TextWrapped = false, TextXAlignment = MID, BackgroundColor3 = T.ink, BackgroundTransparency = 0.1, ZIndex = 10 })
		UI.new("UIPadding", lv, { PaddingRight = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5) })
	end
	if elite then
		local tag = UI.frame(b, { Name = "Elite", Size = UDim2.fromOffset(w - 6, 20), Position = UDim2.fromOffset(3, hh - 21), BackgroundColor3 = (elite.color :: Color3):Lerp(T.ink, 0.6), ZIndex = 11 })
		UI.px(tag, elite.color, 2, 12)
		Icons.put(tag, "star", 14, UDim2.fromOffset(4, 3), 12)
		UI.label(tag, if Text.lang == "en" then elite.en .. " Elite" else "Elite " .. elite.pt, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(20, 0), Font = T.fontBold, TextSize = 11, TextWrapped = false, TextXAlignment = MID, ZIndex = 12 })
	end
	plateOf(b, d, w, h - PLATE, 9, guard)
	if Input.mode() == "keys" then keyCap(b, tostring(i), UDim2.fromOffset(w / 2, 11)) end
	local hands = UI.frame(b, { Name = "Maos", Size = UDim2.new(1, 0, 0, 60), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(0, h - PLATE - (if elite then 24 else 4)), BackgroundTransparency = 1, ZIndex = 14 })
	UI.new("UIListLayout", hands, { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder })
	b.MouseEnter:Connect(function() b:SetAttribute("Over", true) end)
	b.MouseLeave:Connect(function() b:SetAttribute("Over", nil) end)
	b.Activated:Connect(function() onPick(i) end)
	return { b = b, hold = hold, leaves = leaves, light = light, ans = ans, hands = hands, open = 0, pop = UI.new("UIScale", b, { Scale = 1 }), zz = zz, x = x }
end

-- monta a escolha inteira. o: portas entre x0 e x1, de top até o chão em floorY; a corda sempre em ropeX
function M.room(g: ScreenGui, msg: any, o: { x0: number, x1: number, top: number, floorY: number, ropeX: number, calm: boolean, pick: (number) -> (), rope: () -> () }): Room
	local doors, n = msg.doors, msg.n or 1
	local count = #doors
	local guard = guards(doors[1])
	local h = math.min(232, o.floorY - o.top)
	local w = math.floor(math.max(104, math.min(h * 0.66, (o.x1 - o.x0 - (count - 1) * 12) / math.max(1, count))))
	local wide = count * w + (count - 1) * 12 + (if guard then 196 else 0)
	local x = (o.x0 + o.x1 - wide) / 2 + w / 2
	local R: Room = { slots = {}, alive = true } :: any
	-- porta ainda subindo não vale toque: um dedo que já estava na tela escolhia sem querer
	function R.ready(i: number): boolean return R.alive and R.slots[i] ~= nil and R.slots[i].b:GetAttribute("Pronta") == true end
	for i, d in doors do
		local s = door(g, d, i, w, h, x, o.floorY, n, function(k) if R.ready(k) then o.pick(k) end end)
		R.slots[i] = s
		-- sobe do chão em trancos, uma depois da outra, com poeira e som de pedra
		task.delay((i - 1) * 0.12, function()
			if not s.b.Parent or not R.alive then return end
			Sfx.play("rumble", 0.03, 0.55, 1.5 + i * 0.12)
			Sfx.play("break_", 0.03, 0.4, 0.55 + i * 0.05)
			for k = 1, 6 do
				if not s.b.Parent or not R.alive then return end
				local left = (1 - k / 6) ^ 2
				s.b.Position = UDim2.new(0.5, if k % 2 == 0 and not o.calm then 2 else 0, 1, (h + 36) * left - 6)
				if not o.calm then M.puff(g, UDim2.fromOffset(s.x + math.random(-w // 2, w // 2), o.floorY - 2), stage(n + 1).stone, 2) end
				task.wait(0.045)
			end
			if not s.b.Parent or not R.alive then return end
			s.b.Position = UDim2.new(0.5, 0, 1, -6)
			Sfx.play("hit", 0.03, 0.7, 0.55)
			s.b:SetAttribute("Pronta", true)
		end)
		x += w + 12
	end
	-- Guardião: uma porta só, e a regra dele escrita ao lado
	if guard then
		local d = doors[1]
		local p = d.twist and Wanted.Posters[d.twist]
		local boss = d.boss and Enemies.Bosses[d.boss]
		local f = UI.panel(g, { Name = "Guardiao", Size = UDim2.fromOffset(190, 136), Position = UDim2.fromOffset(x - w / 2 - 4, o.floorY - h + 18), BackgroundColor3 = rgb(44, 32, 26), BackgroundTransparency = 0.05, ZIndex = 5 })
		UI.tint(f, GOLD)
		UI.label(f, L("GUARDIÃO", "GUARDIAN"), { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 7), Font = T.fontPixel, TextSize = 15, TextColor3 = GOLD, TextXAlignment = MID, TextWrapped = false, ZIndex = 6 })
		UI.label(f, if p then Text.pick(p.name) elseif boss then L("Eco: ", "Echo: ") .. Text.pick(boss.name or Cards.Species[boss.species].name) else "", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 32), Font = T.fontBold, TextSize = 14, TextXAlignment = MID, TextWrapped = false, ZIndex = 6 })
		UI.label(f, if p then Text.pick(p.rule) else L("Meia vida, e o mesmo mau humor.", "Half the health, all of the temper."), { Size = UDim2.new(1, -20, 1, -64), Position = UDim2.fromOffset(10, 56), TextSize = 13, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6 })
		UI.enter(f, UDim2.fromOffset(0, -30), nil, 0.3)
	end
	-- a corda: desce do alto, no mesmo lugar sempre, com o bolo escrito
	local rh = UI.frame(g, { Name = "Corda", Size = UDim2.fromOffset(112, 200), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(o.ropeX, -210), BackgroundTransparency = 1, ZIndex = 5 })
	for i = 0, 16 do UI.frame(rh, { Name = "Fio", Size = UDim2.fromOffset(8, 13), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, if i % 2 == 0 then 1 else -1, 0, i * 12 - 100), BackgroundColor3 = ROPE[i % 2 + 1], ZIndex = 5 }) end
	local gold = msg.pot and msg.pot.gold or 0
	local rb = UI.button(rh, "", function() if R.alive then o.rope() end end, { Name = "Subir", Size = UDim2.fromOffset(110, 66), Position = UDim2.fromOffset(1, 96), BackgroundColor3 = rgb(38, 92, 62), ZIndex = 6 })
	UI.tint(rb, ROPE[1])
	UI.label(rb, L("Subir com", "Climb with"), { Name = "Topo", Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 7), Font = T.fontBold, TextSize = 13, TextXAlignment = MID, TextWrapped = false, ZIndex = 8 })
	local row = UI.frame(rb, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 28), BackgroundTransparency = 1, ZIndex = 8 })
	UI.new("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	Icons.put(row, "coin", 20, UDim2.new(), 8).LayoutOrder = 1
	UI.label(row, tostring(gold), { Name = "Bolo", Own = true, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Font = T.fontBold, TextSize = 24, TextColor3 = GOLD, TextWrapped = false, LayoutOrder = 2, ZIndex = 8 })
	local kept = math.floor(gold * W.Keep)
	if gold > kept then
		UI.label(rh, L("Se cair: ", "If you fall: ") .. kept, { Name = "Metade", Size = UDim2.fromOffset(112, 20), Position = UDim2.fromOffset(0, 165), Font = T.fontBold, TextSize = 12, TextColor3 = RED, TextXAlignment = MID, TextWrapped = false, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, ZIndex = 6 })
	end
	if Input.mode() == "keys" then keyCap(rb, Input.keyName("Aim"), UDim2.fromOffset(100, 4)) end
	local rhands = UI.frame(rh, { Name = "Maos", Size = UDim2.new(1, 0, 0, 40), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(0, 94), BackgroundTransparency = 1, ZIndex = 14 })
	UI.new("UIListLayout", rhands, { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2) })
	R.rope, R.ropeHold, R.ropeHands = rb, rh, rhands
	local hung = false
	task.delay(0.25, function()
		if not rh.Parent or not R.alive then return end
		Sfx.play("dodge", 0.03, 0.7, 0.6)
		UI.tween(rh, 0.42, { Position = UDim2.fromOffset(o.ropeX, 0) }, Enum.EasingStyle.Back)
		task.delay(0.45, function() hung = true end)
	end)

	local pointed: number? = nil
	function R.hover(i: number?) pointed = i end
	function R.step(dt: number)
		local now = os.clock()
		local over = pointed
		for i, s in R.slots do if s.b:GetAttribute("Over") then over = i end end
		if over ~= R.over then
			R.over = over
			local s = over and R.slots[over]
			if s then
				Sfx.play("break_", 0.03, 0.22, 1.5)
				for _, a in s.ans do a:play("cast") end
			end
		end
		for i, s in R.slots do
			if s.sunk then continue end
			local k = s.open + ((if over == i then 1 else 0) - s.open) * (1 - math.exp(-14 * dt))
			if math.abs(k - s.open) > 0.002 then
				s.open = k
				s.leaves[1].Position = UDim2.fromScale(-0.15 * k, 0)
				s.leaves[2].Position = UDim2.fromScale(1 + 0.15 * k, 0)
				s.light.BackgroundTransparency = 0.35 - 0.35 * k
				s.pop.Scale = 1 + 0.03 * k
			end
			local zz = s.zz
			if zz then local a = (now * 0.8 + i) % 1 zz.Position = UDim2.fromScale(0.58 + a * 0.12, 0.36 - a * 0.26) zz.TextTransparency = a end
		end
		if hung then rh.Rotation = math.sin(now * 1.5) * (if o.calm then 0.6 else 1.6) end
	end
	-- some tudo; i = a porta escolhida, que fica para engolir a tela
	function R.close(i: number?)
		if not R.alive then return end
		R.alive = false
		for k, s in R.slots do
			s.b.Active = false
			if k == i then continue end
			s.sunk = true
			UI.tween(s.b, 0.25, { Position = UDim2.new(0.5, 0, 1, h + 30) })
		end
		rb.Active = false
		if i then UI.tween(rh, 0.25, { Position = UDim2.fromOffset(o.ropeX, -310) }) end
	end
	return R
end

-- a mãozinha de quem aponta. at = Maos da porta ou da corda
function M.hand(at: Frame, who: string, name: string, me: boolean)
	local f = UI.frame(at, { Name = "Mao_" .. who, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = if me then rgb(96, 70, 26) else T.ink, BackgroundTransparency = 0.08, ZIndex = 14 })
	Icons.put(f, "hand", 14, UDim2.fromOffset(3, 2), 15)
	UI.label(f, name, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(20, 0), Font = T.fontBold, TextSize = 11, TextWrapped = false, ZIndex = 15 })
	UI.new("UIPadding", f, { PaddingRight = UDim.new(0, 5) })
	local pop = UI.new("UIScale", f, { Scale = 1.5 })
	UI.tween(pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- poeira em quadradinhos, na tela
function M.puff(g: Instance, at: UDim2, color: Color3, n: number)
	for _ = 1, n do
		local s = math.random(4, 9)
		local f = UI.frame(g, { Name = "Po", Size = UDim2.fromOffset(s, s), AnchorPoint = HALF, Position = at, BackgroundColor3 = color:Lerp(WHITE, math.random() * 0.3), ZIndex = 12 })
		UI.tween(f, 0.4, { Position = at + UDim2.fromOffset(math.random(-26, 26), -math.random(4, 26)), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }).Completed:Once(function() f:Destroy() end)
	end
end

-- ===== a queda e a subida: a parede do poço passando pela tela inteira =====
local THINGS = { "sock", "k_pebble", "coin", "hook", "gift", "music" } -- o que já caiu lá dentro
export type Dive = { open: () -> (), kill: () -> (), up: boolean, born: number, gone: boolean }
-- up = subir pela corda: a parede desce e o céu cresce no meio até tomar a tela. from = de onde a boca engole, em medida de projeto
function M.dive(n: number, up: boolean, from: Vector2?, calm: boolean, less: boolean): Dive
	local g = UI.gui("WellDive", 88)
	UI.scaleToFit(g, 820, 400)
	local v = UI.view(g)
	local s = stage(if up then n else n + 1)
	local full = UDim2.fromOffset(v.X + 40, v.Y + 40)
	local cover = UI.frame(g, { Name = "Tampa", Size = UDim2.fromOffset(6, 10), AnchorPoint = HALF, Position = if from then UDim2.fromOffset(from.X, from.Y) else UDim2.fromScale(0.5, 0.5), BackgroundColor3 = s.dark, ClipsDescendants = true, Active = true, ZIndex = 1 })
	UI.tween(cover, if calm then 0.2 else 0.32, { Size = full, Position = UDim2.fromScale(0.5, 0.5) })
	-- as fileiras de pedra têm sempre o tamanho da tela; a tampa só mostra um pedaço delas enquanto cresce
	local inner = UI.frame(cover, { Size = full, AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 1 })
	local RH = 58
	local rows: { Frame } = {}
	local across = if less then 5 else 8
	local bw = (v.X + 40) / across
	for r = 1, math.ceil((v.Y + 40) / RH) + 2 do
		local f = UI.frame(inner, { Size = UDim2.new(1, 0, 0, RH), BackgroundTransparency = 1, ZIndex = 1 })
		for c = 0, across do
			local side = math.abs((c + 0.5) / across - 0.5) * 2 -- no meio é mais escuro: o poço é fundo
			UI.frame(f, { Size = UDim2.fromOffset(bw - 4, RH - 4), Position = UDim2.fromOffset((c - (if r % 2 == 0 then 0 else 0.5)) * bw, 2), BackgroundColor3 = s.stone:Lerp(s.dark, math.clamp(0.88 - side * 0.75 + ((r * 3 + c * 5) % 3) * 0.06, 0, 0.95)), ZIndex = 1 })
		end
		rows[r] = f
	end
	-- na descida, coisas perdidas passam para cima; na subida, o céu
	local things: { { f: Frame, x: number, y: number, v: number, r: number } } = {}
	if up then
		local sky = UI.frame(cover, { Name = "Ceu", Size = UDim2.fromOffset(10, 10), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, ZIndex = 3 })
		for _, q in { { 1, 0.46 }, { 0.46, 1 }, { 0.8, 0.8 } } do UI.frame(sky, { Size = UDim2.fromScale(q[1], q[2]), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = if calm then rgb(128, 158, 196) else rgb(206, 236, 255), ZIndex = 3 }) end
		TweenService:Create(sky, TweenInfo.new(W.Dive - 0.1, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { Size = UDim2.fromOffset(v.X * 1.7, v.X * 1.7) }):Play()
		for i = 0, math.ceil(v.Y / 24) + 1 do UI.frame(cover, { Name = "Fio", Size = UDim2.fromOffset(12, 25), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, if i % 2 == 0 then 2 else -2, 0, i * 24), BackgroundColor3 = ROPE[i % 2 + 1], ZIndex = 4 }) end
	else
		if not less then
			for i = 1, 3 do
				local size = 36 + (i * 13) % 22
				local f = UI.frame(cover, { Name = "Perdido", Size = UDim2.fromOffset(size, size), AnchorPoint = HALF, Position = UDim2.fromOffset(-100, -100), BackgroundTransparency = 1, ZIndex = 4 })
				Icons.put(f, THINGS[(n + i * 2) % #THINGS + 1], size, UDim2.new(), 4)
				table.insert(things, { f = f, x = (0.18 + (i * 0.31 + n * 0.17) % 0.66) * v.X, y = v.Y + 20 + i * 90, v = 520 + i * 90, r = (if calm then 0 else 70) * i })
			end
		end
		-- a luz da vez, embaixo: o andar novo chegando
		local lit = UI.frame(cover, { Name = "Fundo", Size = UDim2.fromScale(1, 0.5), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = s.glow, BackgroundTransparency = 0.45, ZIndex = 2 })
		UI.new("UIGradient", lit, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) }) })
	end
	local D: Dive = { up = up, born = os.clock(), gone = false } :: any
	local y = 0
	local conn = RunService.RenderStepped:Connect(function(dt: number)
		y = (y + dt * (if calm then 260 else 760) * (if up then 1 else -1)) % (RH * 2)
		for i, f in rows do f.Position = UDim2.fromOffset(0, (i - 3) * RH + y) end
		for _, q in things do q.y -= q.v * dt q.f.Position = UDim2.fromOffset(q.x, q.y) q.f.Rotation += q.r * dt end
	end)
	g.Destroying:Once(function() conn:Disconnect() end)
	-- abre no andar novo: a parede fica para trás, para cima; na subida, o clarão do céu se desfaz
	function D.open()
		if D.gone then return end
		D.gone = true
		cover.Active = false
		if up then
			inner:Destroy()
			for _, f in cover:GetDescendants() do if f:IsA("Frame") then UI.tween(f, 0.28, { BackgroundTransparency = 1 }) end end
			UI.tween(cover, 0.28, { BackgroundTransparency = 1 })
		else UI.tween(cover, 0.26, { Position = UDim2.new(0.5, 0, -0.5, -40) }) end
		task.delay(0.32, function() g:Destroy() end)
	end
	function D.kill() D.gone = true g:Destroy() end
	return D
end
return M
