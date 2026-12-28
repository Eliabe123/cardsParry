--!strict
-- Os dez passos da Jornada na tela (2D): a faixa do passo novo, o mapinha que se completa, "Olhe / Sua vez" das pedras, a largada e o relógio da
-- corrida, a pergunta do vento com o dado e o cartão do prêmio. Quem decide é o servidor (StepService, mensagem Step); o que acontece no
-- lugar (peças, balões, luz) é do StepWorld; o painel do objetivo é do WorldHud. Daqui também sai o "espera, tenho uma tela aberta" (StepAct wait).
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Input = require(Lib.Input)
local Pixel = require(Lib.Pixel)
local Die = require(Lib.Die)
local Sense = require(Lib.WorldSense)
local Steps = require(RS.Shared.Configs.Steps)
local R = require(RS.Shared.Logic.StepRules)
local Dice = require(RS.Shared.Logic.Dice)
local Story = require(RS.Shared.Configs.Story)
local Talents = require(RS.Shared.Configs.Talents)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Hud = require(script.Parent.WorldHud)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local W = 286 -- largura de tudo o que mora no alto: cabe entre o painel do objetivo e o botão Menu no celular
local HURRY = 5 -- segundos finais da corrida: o relógio muda de forma
local TILT = UDim2.fromOffset(0, -150) -- de onde o que mora no alto chega
-- as notas das quatro pedras (Lib/StepArt): dó, mi, sol e ré. "note" é a nota afinada do Sfx, e 919 é a frequência da gravação dela
M.Midi = { 72, 76, 79, 74 }
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function calm(): boolean return Sense.less() end
local function sing(k: number, vol: number) Sfx.play("note", 0, vol, 440 * 2 ^ (((M.Midi[k] or 72) + 12 - 69) / 12) / 919) end -- uma oitava acima do catavento, que canta junto lá fora

local gui: ScreenGui
local gen = 0 -- muda quando tudo precisa sumir: quem estava no meio de um desenho desiste
local cur: string? = nil -- o passo que o servidor começou para esta pessoa
local curSlot: any = nil
local began = -math.huge

local function free(): boolean return not Interact.blocked() and lp:GetAttribute("Cinema") == nil and lp:GetAttribute("Telling") == nil end

-- ===== o lugar no alto da tela: um de cada vez, embaixo dos avisos rápidos =====
type Top = { f: Frame, w: number, y: number }
local top: Top? = nil
local function roof(): number
	local y = 8
	local pg = lp:FindFirstChild("PlayerGui")
	local t = pg and pg:FindFirstChild("Toasts") :: ScreenGui?
	if t then for _, f in t:GetChildren() do if f:IsA("Frame") then y = math.max(y, f.Position.Y.Offset + f.Size.Y.Offset + 8) end end end
	if lp:GetAttribute("Naming") then y = math.max(y, math.ceil(UI.view(gui).Y * 0.17) + 70) end -- o nome do lugar está na tela
	return y
end
local function spot(w: number, y: number): UDim2 return UDim2.new(0.5, UI.shift(gui, w) - w / 2, 0, y) end
local function raise(name: string, w: number, h: number, sound: string?): Frame
	local old = top
	if old then old.f:Destroy() end
	local y = roof()
	local f = UI.panel(gui, { Name = name, Size = UDim2.fromOffset(w, h), BackgroundTransparency = 0.08 })
	top = { f = f, w = w, y = y }
	UI.enter(f, TILT, sound, nil, spot(w, y))
	return f
end
local function lower(f: Frame, quick: boolean?)
	local t = top
	if t and t.f == f then top = nil end
	if not f.Parent then return end
	if not quick then UI.leave(f, UDim2.fromOffset(0, -70)) end
	f:Destroy()
end

-- ===== a fila do que se mostra uma vez: pedaço do mapa, cartão do prêmio e faixa do passo novo =====
type Job = { name: string, from: number, till: number, run: (() -> boolean) -> (), hold: (() -> boolean)? }
local jobs: { Job } = {}
local showing = "" -- o que está na tela agora
local strip: any = nil -- faixa viva: pedras ou corrida. Enquanto ela existe, a fila espera
local running = false
local function pump()
	if running then return end
	running = true
	task.spawn(function()
		while #jobs > 0 do
			local j, now = jobs[1], os.clock()
			if now > j.till then table.remove(jobs, 1) continue end
			if now < j.from or strip or not free() or lp:GetAttribute("StepFilm") or j.hold and j.hold() then task.wait(0.1) continue end
			table.remove(jobs, 1)
			local mine = gen
			showing = j.name
			local ok, err = pcall(j.run, function(): boolean return mine == gen and free() end)
			if not ok then warn("[StepView] " .. j.name .. ": " .. tostring(err)) end
			local t = top
			if t and mine == gen and not (strip and strip.f == t.f) then lower(t.f, not free()) end -- a faixa viva pode ter tomado o lugar
			showing = ""
		end
		running = false
	end)
end
local function queue(name: string, after: number, life: number, run: (() -> boolean) -> (), wait_: (() -> boolean)?)
	local now = os.clock()
	table.insert(jobs, { name = name, from = now + after, till = now + life, run = run, hold = wait_ })
	pump()
end
-- espera olhando se ainda vale: falso = pare
local function hold(secs: number, alive: () -> boolean): boolean
	local till = os.clock() + secs
	while os.clock() < till do
		if not alive() then return false end
		task.wait(math.min(0.1, till - os.clock()))
	end
	return alive()
end
local function tallOf(text: string, size: number, font: Enum.Font, w: number): number return TextService:GetTextSize(text, math.floor(size * UI.textK(gui) + 0.5), font, Vector2.new(w, 1000)).Y end

-- ===== passo novo: o nome, o porquê e o desenho do verbo =====
local VERB: { [string]: string } = { fuga = "torch", socorro = "tea", mapa = "map", arvore = "uptree", pedras = "foot", ninho = "vane", corrida = "ring", vento = "Wind", bau = "chest", melodia = "music" }
-- cada desenho se mexe do jeito do verbo dele
local MOVE: { [string]: (Frame, UIScale, number) -> () } = {
	fuga = function(f, p, t) p.Scale = 1 + math.abs(math.sin(t * 9)) * 0.12 f.Rotation = math.sin(t * 7) * 5 end,
	socorro = function(f, _, t) f.Rotation = math.sin(t * 14) * 9 * math.max(0, math.sin(t * 2.2)) end,
	mapa = function(f, _, t) f.Rotation = math.sin(t * 3) * 14 end,
	arvore = function(f, _, t) f.Rotation = math.sin(t * 2.4) * 7 end,
	pedras = function(_, p, t) p.Scale = if t * 1.8 % 1 < 0.2 then 0.86 else 1 end,
	corrida = function(_, p, t) p.Scale = 0.8 + (t * 0.9 % 1) * 0.4 end,
	vento = function(f, p, t) f.Rotation = math.sin(t * 2) * 10 p.Scale = 1 + math.sin(t * 4) * 0.08 end,
	bau = function(f, _, t) f.Rotation = if t % 1.2 < 0.35 then math.sin(t * 60) * 5 else 0 end,
	melodia = function(f, p, t) f.Rotation = math.sin(t * 5) * 9 p.Scale = 1 + math.abs(math.sin(t * 5)) * 0.1 end,
	ninho = function(f, _, t) f.Rotation = math.sin(t * 11) * 12 end,
}
local mover: { f: Frame, p: UIScale, id: string, at: number }? = nil
local function banner(id: string, alive: () -> boolean)
	if cur ~= id then return end -- acabou antes de a tela ficar livre
	local d = Steps.ById[id]
	local why = Text.pick(d.why)
	local tall = tallOf(why, 12, T.font, W - 74)
	local f = raise("NewStep", W, math.max(58, 38 + tall), "open")
	UI.tint(f, T.accent)
	local box = UI.frame(f, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = T.bg })
	UI.px(box, T.accent)
	local pic = UI.frame(box, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
	Icons.put(pic, VERB[id] or "star", 34, UDim2.new(), 3, Hud.NoteColors[d.note or 1])
	local p = UI.new("UIScale", pic, { Scale = 1 }) :: UIScale
	if not calm() then mover = { f = pic, p = p, id = id, at = os.clock() } end
	UI.label(f, Text.pick(d.title), { Size = UDim2.fromOffset(W - 70, 22), Position = UDim2.fromOffset(62, 6), Font = T.fontBold, TextSize = 17, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 })
	UI.label(f, why, { Size = UDim2.fromOffset(W - 74, tall + 4), Position = UDim2.fromOffset(62, 29), TextSize = 12, TextYAlignment = TOP, ZIndex = 2 })
	Sfx.play("reveal", 0.02, 0.5, 0.85)
	task.delay(0.16, function() Sfx.play("reveal", 0.02, 0.5, 1.27) end)
	hold(3.4, alive)
	mover = nil
end

-- ===== o mapa rasgado: cinco pedaços, desenhados por uma criança com pressa =====
local PEN: { [string]: Color3 } = { d = rgb(72, 54, 62), n = rgb(66, 132, 72), t = rgb(134, 84, 48), r = rgb(206, 52, 48), s = rgb(232, 150, 96) }
local DOODLE: { [string]: { string } } = {
	arrow = { "...dd....", "...dd....", "....d....", "....dd...", "....d....", "...dd....", "d...d...d", "dd..dd.dd", ".dd.d.dd.", "..ddddd..", "...ddd...", "....d...." },
	tree = { "....nnnn......", "..nn.nn.nn....", ".n.nn..n..n...", "n..n.nn.nn.n..", "n.nn..n...nn..", ".n..nn.nn.n...", "..nnn.n.nn....", "....tt.t......", "....t..t......", "....t..t......", "...tt..t......", "...t...tt.....", "..tt....t....." },
	other = { ".....n........", "....n.n.......", "....n..n......", "...n.nn.n.....", "..n......n....", "...nn.nnn.....", "..n..n...n....", ".n.nn..nn.n...", "n..........n..", ".nnnn.nnnnn...", "....t.t.......", "....t..t......", ".....tt.t....." },
	nilo = { "....d...ss...d....", ".....d..ss..d.....", "......dddddd......", "........dd........", ".......d..d.......", "....nnnnnnnnnn....", "..nn..n.nn..n.nn..", ".n.nn...n.nn...n.n", "n...n.nn...n.nn..n", "n.n...n..nn....n.n", ".n..nn.nn..n.nn.n.", "..nnn.n...nn.nnn..", ".....nntttnnn.....", ".......t.tt.......", ".......t..t.......", "......tt..t.......", "......t...tt......", ".....tt....t......" },
	cross = { "rr........rr", "rrr......rrr", ".rrr....rrr.", "..rrr..rrr..", "...rrrrrr...", "....rrrr....", "....rrrr....", "...rrrrrr...", "..rrr..rrr..", ".rrr....rrr.", "rrr......rrr", "rr........rr" },
}
M.Doodle = DOODLE
local MW, MH = 212, 132 -- o papel inteiro; os quatro cantos são cortados no meio, onde entra o quinto
local CX, CY = 72, 78 -- o pedaço do meio
-- x e y do canto, tom do papel, inclinação com que cada um assenta
local PIECE = {
	{ x = 0, y = 0, tone = rgb(240, 226, 190), tilt = -1.5 }, { x = 1, y = 0, tone = rgb(232, 216, 178), tilt = 1 },
	{ x = 0, y = 1, tone = rgb(234, 219, 180), tilt = 1.2 }, { x = 1, y = 1, tone = rgb(241, 228, 194), tilt = -1 },
	{ x = 0.5, y = 0.5, tone = rgb(246, 235, 204), tilt = 0 },
}
local HAND = Enum.Font.Kalam
local function scrawl(p: Instance, s: string, x: number, y: number, w: number, tilt: number, color: Color3?)
	UI.label(p, s, { Own = true, Size = UDim2.fromOffset(w, 18), Position = UDim2.fromOffset(x, y), Font = HAND, TextSize = 14, TextColor3 = color or PEN.d, TextXAlignment = MID, TextWrapped = false, Rotation = tilt, ZIndex = 6 })
end
local function sketch(p: Instance, name: string, x: number, y: number, px: number, tilt: number, z: number?): Frame
	local g = DOODLE[name]
	local f = UI.frame(p, { Name = "Doodle_" .. name, Size = UDim2.fromOffset(#g[1] * px, #g * px), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, Rotation = tilt, ZIndex = z or 5 })
	Pixel.render(g, PEN, f)
	return f
end
-- um pedaço de papel com o rabisco dele. Tudo o que está dentro gira junto
local function piece(sheet: Instance, i: number): Frame
	local q = PIECE[i]
	local w, h = if i == 5 then CX else MW / 2, if i == 5 then CY else MH / 2
	local at = if i == 5 then UDim2.fromScale(0.5, 0.5) else UDim2.fromOffset(q.x * MW / 2 + w / 2, q.y * MH / 2 + h / 2)
	local f = UI.frame(sheet, { Name = "Piece" .. i, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Rotation = q.tilt, BackgroundTransparency = 1, ZIndex = if i == 5 then 4 else 3 })
	local function paper(x: number, y: number, pw: number, ph: number) UI.frame(f, { Size = UDim2.fromOffset(pw, ph), Position = UDim2.fromOffset(x, y), BackgroundColor3 = q.tone, ZIndex = 2 }) end
	local edge = q.tone:Lerp(rgb(120, 86, 58), 0.45)
	if i == 5 then
		paper(0, 0, w, h)
		for k = 0, 8 do UI.frame(f, { Size = UDim2.fromOffset(4, if k % 2 == 0 then 3 else 1), Position = UDim2.fromOffset(k * 8, 0), BackgroundColor3 = edge, ZIndex = 3 }) UI.frame(f, { Size = UDim2.fromOffset(4, if k % 2 == 0 then 1 else 3), Position = UDim2.new(0, k * 8, 1, -2), BackgroundColor3 = edge, ZIndex = 3 }) end
	else
		-- em L: falta o canto de dentro, que é do pedaço do meio
		local bx, by = CX / 2 - 3, CY / 2 - 3
		paper(0, if q.y == 0 then 0 else by, w, h - by)
		paper(if q.x == 0 then 0 else bx, if q.y == 0 then h - by else 0, w - bx, by)
		for k = 0, 7 do
			local bite = if (k + i) % 3 == 0 then 4 elseif k % 2 == 0 then 2 else 1
			UI.frame(f, { Size = UDim2.fromOffset(9, bite), Position = UDim2.new(0, k * 13, q.y, if q.y == 0 then 0 else -bite), BackgroundColor3 = edge, ZIndex = 3 })
			if k < 5 then UI.frame(f, { Size = UDim2.fromOffset(bite, 9), Position = UDim2.new(q.x, if q.x == 0 then 0 else -bite, 0, k * 13), BackgroundColor3 = edge, ZIndex = 3 }) end
		end
	end
	if i == 1 then
		scrawl(f, L("NORTE", "NORTH"), 3, 3, 54, -5)
		sketch(f, "arrow", 26, 23, 3, 8) -- o norte aponta para baixo
	elseif i == 2 then
		sketch(f, "tree", 48, 3, 3, 3)
		scrawl(f, L("árvore", "tree"), 38, 44, 60, 4)
	elseif i == 3 then
		sketch(f, "other", 6, 4, 3, -7)
		scrawl(f, L("OUTRA árvore", "ANOTHER tree"), 2, 46, 100, 2)
	elseif i == 4 then
		scrawl(f, L("NÃO pisar", "Do NOT step"), 18, 38, 84, -4, PEN.r)
		UI.frame(f, { Size = UDim2.fromOffset(66, 2), Position = UDim2.fromOffset(28, 56), Rotation = -3, BackgroundColor3 = PEN.r, ZIndex = 5 })
	else
		sketch(f, "nilo", 9, 4, 3, 0)
		scrawl(f, L("SOCORRO", "HELP"), 0, 58, CX, -3)
	end
	return f
end
local function chart(i: number, alive: () -> boolean)
	local f = raise("Chart", MW + 24, MH + 24, "page")
	local sheet = UI.frame(f, { Name = "Sheet", Size = UDim2.fromOffset(MW, MH), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.bg, BackgroundTransparency = 0.35, ZIndex = 2 })
	for k = 1, i - 1 do piece(sheet, k) end
	if not hold(0.35, alive) then return end
	local p = piece(sheet, i)
	local home, tilt = p.Position, p.Rotation
	if not calm() then
		p.Position = home - UDim2.fromOffset(if i % 2 == 0 then -40 else 40, 120)
		p.Rotation = tilt + (if i % 2 == 0 then -250 else 250)
		UI.tween(p, 0.45, { Position = home, Rotation = tilt }, Enum.EasingStyle.Quad)
	end
	Sfx.play("open", 0.03, 0.35, 1.4)
	if not hold(0.42, alive) then return end
	-- "toc": encaixou
	Sfx.play("seal", 0.02, 0.8, 1.8)
	Sfx.play("page", 0.02, 2)
	local s = UI.new("UIScale", sheet, { Scale = if calm() then 1 else 1.06 }) :: UIScale
	UI.tween(s, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	if i < Steps.ById.mapa.total then hold(1.75, alive) return end
	if not hold(0.5, alive) then return end
	-- o quinto: o X na árvore e um tremor de alegria
	local x = sketch(sheet, "cross", MW / 2 - 18, MH / 2 - 14, 3, 6, 9)
	local xs = UI.new("UIScale", x, { Scale = if calm() then 1 else 2.6 }) :: UIScale
	UI.tween(xs, 0.14, { Scale = 1 })
	Sfx.play("hit", 0.02, 0.7, 1.2)
	Sfx.play("good", 0.02, 0.5, 1.2)
	UI.tint(f, T.accent)
	local t0 = os.clock()
	while os.clock() - t0 < 1.1 do
		if not alive() then return end
		sheet.Rotation = if calm() then 0 else math.sin((os.clock() - t0) * 34) * 3.5 * (1 - (os.clock() - t0) / 1.1)
		task.wait(1 / 30)
	end
	sheet.Rotation = 0
	hold(0.7, alive)
end

-- ===== o cartão do prêmio =====
-- desenhos que saem do cartão e pousam na barra de nível e na bolsa
local function fly(from: Vector2, kind: string, icon: string, n: number, alive: () -> boolean, landed: () -> ())
	local goal = Hud.purse[kind]
	if not goal then landed() return end
	local sc = gui:FindFirstChildOfClass("UIScale")
	local k, zero = if sc then sc.Scale else 1, gui.AbsolutePosition or Vector2.zero
	local a = (goal.AbsolutePosition - zero + goal.AbsoluteSize / 2) / k
	for i = 1, n do
		task.delay((i - 1) * 0.06, function()
			if not alive() then return end
			local f = UI.frame(gui, { Name = "Fly", Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(from.X, from.Y), BackgroundTransparency = 1, ZIndex = 20 })
			Icons.put(f, icon, 18, UDim2.new(), 21)
			local turn = i / n * math.pi * 2
			UI.tween(f, 0.16, { Position = UDim2.fromOffset(from.X + math.cos(turn) * 22, from.Y + math.sin(turn) * 16) })
			task.wait(0.17)
			UI.tween(f, 0.34, { Position = UDim2.fromOffset(a.X, a.Y) }, Enum.EasingStyle.Sine)
			task.wait(0.33)
			f:Destroy()
			if not alive() then return end
			Sfx.play("reveal", 0.01, 0.28, 1.3 + i * 0.09)
			if i == 1 then landed() end
		end)
	end
end
local mine = 0 -- o prazo que esta tela pôs em HapEnd: a janela de Lembrança espera o cartão
local function card(d: any, alive: () -> boolean)
	local def = Steps.ById[d.id]
	local gold, seals, xp, ups = tonumber(d.gold) or 0, tonumber(d.seals) or 0, tonumber(d.xp) or 0, tonumber(d.ups) or 0
	-- a fala do resultado do vento
	local opt = def.options and d.how == "answer" and def.options[d.i]
	local said = if opt then Text.pick(opt.good) else nil
	local quote = if said then tallOf(said, 13, T.fontBold, W - 24) + 6 else 0
	local vane = tonumber(d.vane)
	local h = 38 + quote + 32 + (if vane then 56 else 0) + (if ups > 0 then 24 else 0) + 4
	local f = raise("StepDone", W, h, "open")
	UI.tint(f, T.accent)
	Icons.put(f, "check", 20, UDim2.fromOffset(10, 9), 3)
	UI.label(f, Text.pick(def.title), { Size = UDim2.fromOffset(W - 46, 22), Position = UDim2.fromOffset(36, 8), Font = T.fontBold, TextSize = 16, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 })
	local y = 34
	if said then
		UI.label(f, said, { Size = UDim2.fromOffset(W - 24, quote), Position = UDim2.fromOffset(12, y), Font = T.fontBold, TextSize = 13, TextYAlignment = TOP, ZIndex = 2 })
		y += quote
	end
	-- XP, ouro e Selos: desenho e número
	local gifts = {}
	for _, g in { { "xp", "star", xp, T.parry }, { "gold", "coin", gold, T.accent }, { "seals", "seal", seals, rgb(255, 150, 150) } } do if (g[3] :: number) > 0 then table.insert(gifts, g) end end
	local each = (W - 20) / math.max(1, #gifts)
	for i, g in gifts do
		local x = 10 + (i - 1) * each
		Icons.put(f, g[2] :: string, 22, UDim2.fromOffset(x + 2, y + 3), 3)
		UI.label(f, ("+%d%s"):format(g[3] :: number, if g[1] == "xp" then " XP" else ""), { Size = UDim2.fromOffset(each - 30, 26), Position = UDim2.fromOffset(x + 28, y + 1), Font = T.fontBold, TextSize = if #gifts > 2 then 15 else 17, TextColor3 = g[4] :: Color3, TextWrapped = false, ZIndex = 3 })
	end
	local giftY = y + 14
	y += 32
	local note: (() -> ())? = nil
	local have, got = {} :: { [number]: boolean }, 0
	if vane then
		-- as cinco notas; a que voltou acende no lugar dela
		local s = Data.slot()
		local on = if s then R.vanes(s) else {}
		UI.frame(f, { Size = UDim2.fromOffset(W - 24, 1), Position = UDim2.fromOffset(12, y), BackgroundColor3 = T.line, ZIndex = 2 })
		for i = 1, 5 do
			local box = UI.frame(f, { Name = "Note" .. i, Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2 + (i - 3) * 46, y + 20), BackgroundTransparency = 1, ZIndex = 3 })
			local kind = Steps.Melody[i]
			local lit = on[i] == true and i ~= vane
			local pic = Icons.put(box, "note" .. kind, 28, UDim2.fromOffset(1, 1), 3, if lit then Hud.NoteColors[kind] else rgb(70, 64, 96))
			if i == vane then
				note = function()
					pic:Destroy()
					Icons.put(box, "note" .. kind, 28, UDim2.fromOffset(1, 1), 4, Hud.NoteColors[kind])
					local p = UI.new("UIScale", box, { Scale = if calm() then 1 else 1.9 }) :: UIScale
					UI.tween(p, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
					sing(kind, 0.6)
				end
			end
		end
		for i = 1, 5 do have[i] = on[i] == true or i == vane if have[i] then got += 1 end end
		local count = { L("Uma nota da voz voltou", "One note of the voice is back"), L("2 de 5 notas. Parece um espirro.", "2 of 5 notes. Sounds like a sneeze."), L("3 de 5: já dá para cantarolar", "3 of 5: now you can hum it"), L("4 de 5: falta só uma!", "4 of 5: just one to go!"), L("5 de 5: a voz inteira voltou!", "5 of 5: the whole voice is back!") }
		UI.label(f, count[math.clamp(got, 1, 5)], { Size = UDim2.fromOffset(W - 20, 16), Position = UDim2.fromOffset(10, y + 38), TextSize = 12, TextColor3 = T.dim, TextXAlignment = MID, TextWrapped = false, ZIndex = 2 })
		y += 56
	end
	if ups > 0 then
		UI.label(f, L("Nível ", "Level ") .. tostring(d.level) .. "!", { Size = UDim2.fromOffset(W - 20, 20), Position = UDim2.fromOffset(10, y), Font = T.fontBold, TextSize = 16, TextColor3 = T.good, TextXAlignment = MID, TextWrapped = false, ZIndex = 2 })
	end
	Hud.hold(4)
	Sfx.play("good", 0.02, 0.6)
	if hold(0.6, alive) then
		local sc = gui:FindFirstChildOfClass("UIScale")
		local zero = gui.AbsolutePosition or Vector2.zero
		local base = (f.AbsolutePosition - zero) / (if sc then sc.Scale else 1)
		for i, g in gifts do
			local n = if calm() then 1 elseif g[1] == "seals" then math.min(3, seals) else 6
			fly(base + Vector2.new(10 + (i - 1) * each + 13, giftY), g[1] :: string, g[2] :: string, n, alive, function()
				Hud.release()
				local goal = Hud.purse[if g[1] == "xp" then "level" else g[1] :: string]
				if goal and not calm() and not goal:FindFirstChildOfClass("UIScale") then
					local p = UI.new("UIScale", goal, { Scale = 1.35 }) :: UIScale
					UI.tween(p, 0.25, { Scale = 1 }, Enum.EasingStyle.Back).Completed:Once(function() p:Destroy() end)
				end
			end)
		end
		if note and hold(0.55, alive) then
			note()
			-- e a voz até aqui, na ordem. Na última quem canta é o pico (StepWorld)
			if got > 1 and got < 5 then
				task.spawn(function()
					if not hold(0.75, alive) then return end
					for i = 1, 5 do
						if have[i] then sing(Steps.Melody[i], 0.45) if not hold(0.24, alive) then return end end
					end
				end)
			end
		end
		hold(if said then 2.2 elseif vane then 1.6 else 1.7, alive)
	end
	Hud.release()
end
local function keepWaiting(secs: number)
	local mark = tonumber(lp:GetAttribute("HapEnd")) or 0
	if mark ~= mine and mark > os.clock() then return end -- outro fim está na tela: o prazo é dele
	mine = os.clock() + secs
	lp:SetAttribute("HapEnd", mine)
end
local function release() if mine > os.clock() and lp:GetAttribute("HapEnd") == mine then mine = os.clock() lp:SetAttribute("HapEnd", mine) end end

-- ===== pedras e melodia: "Olhe", "Sua vez" e os lugares da sequência =====
type Tune = { kind: string, f: Frame, word: TextLabel, icon: Frame, slots: { Frame }, turn: number, of: number, box: Frame }
local function endStrip(quick: boolean?)
	local s = strip
	if not s then return end
	strip = nil
	if s.big then s.big:Destroy() end
	lower(s.f, quick)
end
local function word(s: Tune, icon: string, text: string, color: Color3)
	s.word.Text, s.word.TextColor3 = text, color
	s.icon:ClearAllChildren()
	Icons.put(s.icon, icon, 28, UDim2.new(), 3)
	UI.tint(s.f, color)
end
local function slots(s: Tune, n: number)
	s.box:ClearAllChildren()
	table.clear(s.slots)
	s.of = n
	for i = 1, n do
		local b = UI.frame(s.box, { Name = "Slot" .. i, Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(75 + (i - (n + 1) / 2) * 30, 17), BackgroundColor3 = T.bg, ZIndex = 2 })
		UI.px(b, T.line)
		s.slots[i] = b
	end
end
local function jump(f: Frame, from: number, secs: number)
	local p = f:FindFirstChildOfClass("UIScale") or UI.new("UIScale", f)
	p.Scale = if calm() then 1 else from
	UI.tween(p, secs, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function tune(d: any)
	local s = strip :: Tune?
	if d.what == "show" then
		if type(d.seq) ~= "table" or not free() then return end
		if not s or s.kind ~= "tune" then
			endStrip(true)
			local f = raise("Tune", W, 50, "open")
			local n: Tune = { kind = "tune", f = f, slots = {}, turn = 0, of = 0,
				icon = UI.frame(f, { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(23, 25), BackgroundTransparency = 1, ZIndex = 2 }),
				word = UI.label(f, "", { Name = "Word", Size = UDim2.fromOffset(84, 24), Position = UDim2.fromOffset(44, 13), Font = T.fontBold, TextSize = 17, TextWrapped = false, ZIndex = 2 }),
				box = UI.frame(f, { Size = UDim2.fromOffset(150, 34), Position = UDim2.fromOffset(130, 8), BackgroundTransparency = 1, ZIndex = 2 }) }
			strip, s = n, n
		end
		local v = s :: Tune
		v.turn += 1
		local my = v.turn
		v.f.BackgroundColor3 = T.panel
		word(v, "eye", L("Olhe", "Watch"), T.parry)
		slots(v, #d.seq)
		if d.why ~= "new" then UI.sound("open") end
		-- cada lugar pulsa junto com a pedra: mostra o ritmo, nunca qual é
		for k = 1, #d.seq do
			task.delay((tonumber(d.lead) or 0.8) + (k - 1) * (tonumber(d.gap) or 0.55), function()
				if strip ~= v or v.turn ~= my or not v.slots[k] then return end
				UI.tint(v.slots[k], WHITE) UI.tint(v.slots[k], T.line, 0.45)
				jump(v.slots[k], 1.2, 0.3)
			end)
		end
		return
	end
	if not s or s.kind ~= "tune" then return end
	if d.what == "play" then
		s.turn += 1
		word(s, "foot", L("Sua vez", "Your turn"), T.accent)
		jump(s.icon, 1.6, 0.3)
		Sfx.play("reveal", 0.02, 0.35, 1.5)
		if s.slots[1] then UI.tint(s.slots[1], T.accent) end
	elseif d.what == "good" then
		local b = s.slots[d.k]
		if not b or not Hud.NoteColors[d.i] then return end
		b:ClearAllChildren()
		UI.px(b, Hud.NoteColors[d.i])
		Icons.put(b, "note" .. d.i, 20, UDim2.fromOffset(3, 3), 3, Hud.NoteColors[d.i])
		jump(b, 1.7, 0.3)
		if s.slots[d.k + 1] then UI.tint(s.slots[d.k + 1], T.accent) end
	elseif d.what == "bad" then
		-- murcha: encolhe, perde a cor e volta com a próxima mostra
		s.turn += 1
		word(s, "foot", L("De novo", "Again"), T.dim)
		s.f.BackgroundColor3 = T.bg
		for i, b in s.slots do
			UI.tint(b, T.line)
			if not calm() then UI.tween(b, 0.3, { Rotation = if i % 2 == 0 then 14 else -14, Position = b.Position + UDim2.fromOffset(0, 5) }) end
			for _, c in b:GetChildren() do if c.Name == "Icon" then c:Destroy() end end
		end
	elseif d.what == "touch" then
		s.turn += 1
		word(s, "check", L("Isso!", "Yes!"), T.good)
		for i, b in s.slots do task.delay(i * 0.06, function() if b.Parent then jump(b, 1.35, 0.25) end end) end
	end
end

-- ===== corrida: largada, relógio e argolas =====
type Race = { kind: string, f: Frame, lead: number, go: number, till: number, secs: number, fill: Frame, bar: Frame, blocks: { Frame }, rings: { Frame }, left: number, count: number, big: TextLabel?, over: boolean }
local function race(d: any)
	if d.what == "race" then
		if not free() then return end
		endStrip(true)
		local now, secs, lead, of = os.clock(), tonumber(d.secs) or 20, tonumber(d.lead) or 1, tonumber(d.of) or 3
		local f = raise("Race", W, 50, "open")
		UI.tint(f, T.accent)
		Icons.put(f, "clock", 24, UDim2.fromOffset(9, 13), 3)
		local bar = UI.frame(f, { Name = "Clock", Size = UDim2.fromOffset(144, 14), Position = UDim2.fromOffset(40, 18), BackgroundColor3 = T.bg, ZIndex = 2 })
		UI.px(bar, T.edge, 2, 4)
		local fill = UI.frame(bar, { Name = "Fill", Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = T.parry, ZIndex = 3 })
		local rings = {}
		for i = 1, of do
			rings[i] = UI.frame(f, { Name = "Ring" .. i, Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W - 8 - (of - i) * 28 - 14, 25), BackgroundTransparency = 1, ZIndex = 3 })
			Icons.put(rings[i], "ring", 24, UDim2.new(), 3, rgb(86, 80, 112))
		end
		local big = UI.label(gui, "", { Name = "Start", Own = true, Size = UDim2.fromOffset(200, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, UI.shift(gui, 200), 0, math.max(UI.view(gui).Y * 0.3, (top :: Top).y + 90)), Font = T.fontPixel, TextSize = 44, TextColor3 = T.accent, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, TextXAlignment = MID, TextWrapped = false, ZIndex = 5 })
		UI.new("UIScale", big, { Scale = 1 })
		local s: Race = { kind = "race", f = f, lead = lead, go = now + lead, till = now + lead + secs, secs = secs, fill = fill, bar = bar, blocks = {}, rings = rings, left = 99, count = 9, big = big, over = false }
		strip = s
		return
	end
	local s = strip :: Race?
	if not s or s.kind ~= "race" then return end
	if d.what == "good" then
		local r = s.rings[d.k]
		if not r then return end
		r:ClearAllChildren()
		Icons.put(r, "ring", 24, UDim2.new(), 3, T.accent)
		Icons.put(r, "check", 12, UDim2.fromOffset(6, 6), 4)
		jump(r, 1.8, 0.3)
	elseif d.what == "late" then
		-- sai com graça: o tempo que vem é maior
		s.over = true
		if s.big then s.big:Destroy() s.big = nil end
		local f, secs = s.f, tonumber(d.secs) or 0
		for _, c in f:GetChildren() do if c.Name ~= "Px" and c.Name ~= "Hi" and c:IsA("GuiObject") then c:Destroy() end end
		UI.tint(f, T.edge)
		Icons.put(f, "clock", 24, UDim2.fromOffset(12, 13), 3)
		UI.label(f, (if secs > s.secs then L("O vento dá mais tempo: %d s", "The wind gives you more time: %d s") else L("De novo, com calma: %d s", "Again, nice and easy: %d s")):format(secs), { Size = UDim2.fromOffset(W - 52, 34), Position = UDim2.fromOffset(44, 8), Font = T.fontBold, TextSize = 14, ZIndex = 2 })
		task.delay(2.4, function() if strip == s then endStrip() end end)
	elseif d.what == "touch" then
		s.over = true
		task.delay(0.5, function() if strip == s then endStrip() end end)
	end
end
local function tickRace(s: Race)
	if s.over then return end
	local now = os.clock()
	-- 3, 2, 1, VAI! dentro do lead; as quatro notas da largada quem toca é o StepWorld, no mesmo compasso
	if s.big then
		local lead = s.go - now
		local n = if lead > 0 then math.clamp(math.ceil(lead / s.lead * 3), 1, 3) else 0
		if n ~= s.count then
			s.count = n
			s.big.Text = if n > 0 then tostring(n) else L("VAI!", "GO!")
			s.big.TextColor3 = if n > 0 then T.accent else T.good
			jump(s.big :: any, 1.5, 0.22)
		end
		if lead < -0.6 then s.big:Destroy() s.big = nil end
	end
	if now > s.till + 3 then endStrip() return end -- o fim se perdeu na rede
	local left = math.clamp(s.till - now, 0, s.secs)
	if left > HURRY then s.fill.Size = UDim2.new(left / s.secs, -4, 1, -4) return end
	-- os últimos segundos: a barra lisa vira blocos altos, e um cai por segundo
	if s.fill.Visible then
		s.fill.Visible = false
		s.bar.BackgroundTransparency = 1
		for _, c in s.bar:GetChildren() do if c.Name == "Px" then c:Destroy() end end
		for i = 1, HURRY do
			local b = UI.frame(s.bar, { Name = "Block", Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14 + (i - 1) * 29, 7), BackgroundColor3 = T.break_:Lerp(T.bad, 1 - (i - 1) / (HURRY - 1)), ZIndex = 3 })
			UI.px(b, WHITE, 2, 4)
			s.blocks[i] = b
		end
		UI.tint(s.f, T.bad)
	end
	local n = math.ceil(left)
	if n < s.left then
		s.left = n
		for i = n + 1, HURRY do
			local b = s.blocks[i]
			if b and b.Visible and b.Name == "Block" then b.Name = "Gone" UI.tween(b, 0.22, { Position = b.Position + UDim2.fromOffset(0, 18), Rotation = 40, BackgroundTransparency = 1 }).Completed:Once(function() b:Destroy() end) end
		end
		if n > 0 then
			Sfx.play("click", 0.01, 0.9, 1 + (HURRY - n) * 0.12)
			if s.blocks[n] then jump(s.blocks[n], 1.25, 0.25) end
		end
	end
end

-- ===== a pergunta do vento =====
type Ask = { g: ScreenGui, f: Frame, btns: { TextButton }, conns: { RBXScriptConnection }, at: number, sent: boolean }
local ask: Ask? = nil
local asked = false -- o servidor perguntou e a janela ainda não abriu
local rolling: ScreenGui? = nil
local ours = false -- "Dialog" está ligado por causa desta tela
local function claim(on: boolean)
	if on == ours then return end
	ours = on
	lp:SetAttribute("Dialog", if on then true else nil)
end
local function shut(quick: boolean?)
	local a = ask
	if not a then return end
	ask = nil
	for _, c in a.conns do c:Disconnect() end
	if not quick then
		UI.leave(a.f, 40, nil, "close")
		a.f:Destroy()
		task.delay(UI.OUT + 0.05, function() a.g:Destroy() end)
	else a.g:Destroy() end
	if not rolling then claim(false) end
end
-- a chance em palavras e de onde vem o bônus, com as mesmas contas do servidor
local function odds(s: any, o: Steps.Option): (string, number?)
	if not o.d20 or not o.attr then return L("Sempre dá certo. Prêmio menor.", "Always works. Smaller prize."), nil end
	local b = Dice.byAttr(s, o.attr)
	local from = {}
	if b.past > 0 then table.insert(from, ("+%d %s"):format(b.past, Text.pick((Story.Past :: any)[s.trainer.past]))) end
	local attr = (Talents.Attributes :: any)[o.attr]
	if b.talents > 0 then table.insert(from, ("+%d %s"):format(b.talents, Text.pick(attr))) end
	local why = if #from > 0 then table.concat(from, "  ") elseif #s.trainer.talents > 0 then L("Talentos de " .. attr.pt .. " ajudam", attr.en .. " Talents help") else nil
	if not Flags.isOn("D20") then return (if Dice.steady(o.d20, b.total) then L("Você sabe o bastante", "You know enough") else L("Falta jeito para isto", "You lack the knack")) .. (if why then "  ·  " .. why else ""), nil end
	local need, n = Dice.need(o.d20, b.total), 0
	for r = 1, 20 do if Dice.passes(r, need) then n += 1 end end
	return L("Chance de %d em 20", "%d in 20 chance"):format(n) .. (if why then "  ·  " .. why else ""), need
end
M.odds = odds
local function answer(i: number)
	local a = ask
	if not a or a.sent or os.clock() - a.at < Steps.Ask.read + 0.1 then return end
	a.sent = true
	for k, b in a.btns do if k ~= i then UI.off(b, true) else UI.gold(b, true) b.Active = false end end
	UI.sound("click")
	Net.fire("StepAct", { id = "vento", what = "answer", i = i })
	-- o servidor não respondeu: dá para tentar de novo
	task.delay(2.5, function()
		if ask ~= a then return end
		a.sent = false
		for _, b in a.btns do UI.off(b, false) UI.gold(b, false) end
	end)
end
local function refuse()
	if not ask or ask.sent then return end
	shut()
	Net.fire("StepAct", { id = "vento", what = "close" })
end
local ICON = { "talk", "music", "heart" } -- na ordem de Steps.ById.vento.options
local function openAsk()
	local s, d = Data.slot(), Steps.ById.vento
	if ask or not s or not d.options then return end
	asked = false
	claim(true)
	local g = UI.gui("StepAsk", 45)
	UI.scaleToFit(g, 820, 400)
	local ROW, AW = 54, 470
	local h = 70 + #d.options * (ROW + 6) + 6
	local f = UI.panel(g, { Name = "Ask", Size = UDim2.fromOffset(AW, h), AnchorPoint = Vector2.new(0.5, 1), Active = true })
	UI.tint(f, T.parry)
	-- quem pergunta não tem rosto: um redemoinho que respira
	local face = UI.frame(f, { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(12, 10), BackgroundColor3 = T.bg, ZIndex = 2 })
	UI.px(face, T.parry)
	local swirl = UI.frame(face, { Size = UDim2.fromOffset(38, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3 })
	Icons.put(swirl, "Wind", 38, UDim2.new(), 3)
	UI.label(f, L("O VENTO", "THE WIND"), { Size = UDim2.fromOffset(200, 16), Position = UDim2.fromOffset(74, 10), Font = T.fontBold, TextSize = 12, TextColor3 = T.parry, TextWrapped = false, ZIndex = 2 })
	UI.label(f, Text.pick(d.say.ask[1]), { Size = UDim2.fromOffset(AW - 140, 32), Position = UDim2.fromOffset(74, 27), Font = Enum.Font.Merriweather, TextSize = 24, TextWrapped = false, ZIndex = 2 })
	local a: Ask = { g = g, f = f, btns = {}, conns = {}, at = os.clock(), sent = false }
	ask = a
	local x = UI.button(f, "X", refuse, { Name = "Close", TextSize = 18, Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(AW - 52, 8), ZIndex = 3 })
	Input.backs(x, refuse)
	for i, o in d.options do
		local b = UI.button(f, "", function() answer(i) end, { Name = "Answer" .. i, Size = UDim2.fromOffset(AW - 24, ROW), Position = UDim2.fromOffset(12, 70 + (i - 1) * (ROW + 6)), ZIndex = 2 })
		if i == 1 then b:SetAttribute("PadFirst", true) end
		a.btns[i] = b
		Icons.put(b, ICON[i] or "talk", 28, UDim2.new(0, 10, 0.5, -15), 3)
		UI.label(b, Text.pick(o.label), { Size = UDim2.fromOffset(230, 20), Position = UDim2.fromOffset(48, 6), Font = T.fontBold, TextSize = 15, TextWrapped = false, ZIndex = 3 })
		local line, need = odds(s, o)
		UI.label(b, line, { Name = "Odds", Size = UDim2.fromOffset(if need then AW - 24 - 48 - 62 else AW - 24 - 56, 17), Position = UDim2.fromOffset(48, 28), TextSize = 12, TextColor3 = if need then T.accent else T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
		-- o que vale: ouro e Selo, em desenho
		local give = o.give or d.give
		local px = AW - 24 - (if need then 62 else 8)
		for _, q in { { "seal", give.seals or 0 }, { "coin", give.gold or 0 } } do
			if (q[2] :: number) > 0 then
				local t = tostring(q[2])
				px -= #t * 9 + 24
				Icons.put(b, q[1] :: string, 15, UDim2.fromOffset(px, 8), 3)
				UI.label(b, t, { Size = UDim2.fromOffset(#t * 9 + 5, 18), Position = UDim2.fromOffset(px + 18, 6), Font = T.fontBold, TextSize = 13, TextWrapped = false, ZIndex = 3 })
			end
		end
		if need then
			local die = UI.frame(b, { Name = "Die", Size = UDim2.fromOffset(46, 30), Position = UDim2.new(1, -54, 0.5, -16), BackgroundColor3 = T.bg, ZIndex = 3 })
			UI.px(die, T.accent, 2, 3)
			UI.label(die, need .. "+", { Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextSize = 15, TextColor3 = T.accent, TextXAlignment = MID, TextWrapped = false, ZIndex = 4 })
		end
		if Input.mode() == "keys" then UI.label(b, tostring(i), { Size = UDim2.fromOffset(9, 13), Position = UDim2.fromOffset(38, 34), Font = T.fontBold, TextSize = 11, TextColor3 = T.dim, TextWrapped = false, ZIndex = 4 }) end
		table.insert(a.conns, Input.onPressed("Slot" .. i, function() if ask == a then answer(i) end end))
	end
	table.insert(a.conns, RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if not calm() then swirl.Rotation = math.sin(t * 1.7) * 12 end
	end))
	UI.enter(f, UDim2.fromOffset(0, h + 16), "open", nil, UDim2.new(0.5, 0, 1, -10))
	Sfx.play("open", 0.02, 0.6, 0.6)
end
-- a frase de quando o dado não ajudou: embaixo do dado, num instante, e sai
local function mutter(text: string, icon: string?, life: number?, still: (() -> boolean)?)
	queue("said", 0, life or 6, function(alive)
		if still and not still() then return end
		local tall = tallOf(text, 14, T.fontBold, W - 56)
		local f = raise("Said", W, math.max(44, tall + 22), nil)
		UI.tint(f, T.parry)
		Icons.put(f, icon or "Wind", 26, UDim2.new(0, 10, 0.5, -13), 3)
		UI.label(f, text, { Size = UDim2.new(1, -52, 1, 0), Position = UDim2.fromOffset(44, 0), Font = T.fontBold, TextSize = 14, ZIndex = 2 })
		hold(2.4, alive)
	end)
end
local function roll(d: any)
	local g = UI.gui("StepDie", 66)
	UI.scaleToFit(g, 820, 400)
	rolling = g -- antes de fechar a janela: a tela continua sendo nossa
	shut(true)
	claim(true)
	task.spawn(function()
		local ok, err = pcall(Die.roll, g, d.roll, d.need, d.ok, {
			need = L("Precisa de %d ou mais", "Needs %d or more"):format(d.need),
			good = L("%d! Deu certo!", "%d! It worked!"):format(d.roll),
			bad = L("%d. Não foi desta vez.", "%d. Not this time."):format(d.roll),
		})
		if not ok then warn("[StepView] dado: " .. tostring(err)) end
		if rolling ~= g then return end
		rolling = nil
		g:Destroy()
		claim(false)
	end)
end
local function dropDie()
	local g = rolling
	if not g then return end
	rolling = nil
	g:Destroy()
	claim(false)
end

-- ===== limpar =====
-- live = só o que é da rodada, da corrida ou da pergunta; o cartão e a faixa seguem na fila
local function clearLive(quick: boolean?)
	asked = false
	endStrip(quick)
	shut(quick)
	dropDie()
end
local function wipe()
	gen += 1
	table.clear(jobs)
	clearLive(true)
	local t = top
	if t then lower(t.f, true) end
	for _, f in gui:GetChildren() do if f.Name == "Fly" then f:Destroy() end end
	mover = nil
	release()
	Hud.release()
end

-- ===== "espera, tenho uma tela aberta" =====
-- o servidor só sabe de luta e fogueira; conversa, menu, filme e narração quem conta é a tela. A pergunta do vento não conta: é o próprio passo
local HOLDS = { "Dialog", "MenuOpen", "Cinema", "Telling" }
local told, toldAt = false, -math.huge
local function report()
	if not cur or lp:GetAttribute("InBattle") ~= nil then return end -- na luta o servidor já espera, e não escuta
	local on = false
	for _, a in HOLDS do if lp:GetAttribute(a) ~= nil and not (a == "Dialog" and ours) then on = true end end
	-- abrir avisa na hora; fechar espera um instante, porque uma tela costuma puxar outra
	if on == told then return end
	local gap = if on then 0.35 else 0.5
	if os.clock() - toldAt < gap then return end
	told, toldAt = on, os.clock()
	Net.fire("StepAct", { id = cur, what = "wait", on = on })
end

-- ===== mensagens =====
local back = false -- a roda parou no meio e ainda não recomeçou
local function hear(d: any)
	if type(d) ~= "table" or type(d.id) ~= "string" then return end
	local def = Steps.ById[d.id]
	if not def then return end
	local w = d.what
	if w == "show" or w == "start" or w == "done" then back = false end
	if w == "start" then
		local s = Data.slot()
		clearLive(true)
		cur, curSlot, began = d.id, s and s.id, os.clock()
		told, toldAt = false, -math.huge -- o servidor começa sem espera
		if d.fresh then queue("start", 0.5, 40, function(alive) banner(d.id, alive) end) end
		report()
	elseif w == "touch" then
		if def.kind == "paper" then queue("map", 0, 8, function(alive) chart(math.clamp(tonumber(d.i) or 1, 1, def.total), alive) end)
		elseif def.kind == "tune" then tune(d) elseif def.kind == "race" then race(d) end
	elseif w == "show" or w == "play" then tune(d)
	elseif w == "good" or w == "bad" then if def.kind == "race" then race(d) else tune(d) end
	elseif w == "race" or w == "late" then race(d)
	elseif w == "ask" then
		asked = true
		if free() then openAsk() end
	elseif w == "roll" then if type(d.roll) == "number" and type(d.need) == "number" then roll(d) end
	elseif w == "hat" then
		shut()
		local o = def.options and def.options[d.i]
		if o and o.bad then mutter(Text.pick(o.bad)) end
	elseif w == "off" or w == "lost" then
		clearLive()
		if w == "off" and d.why == "gone" then cur = nil end
		if w == "off" and d.why == "close" then mutter(L("O vento espera. Chame quando quiser.", "The wind can wait. Call it when you like.")) end
		-- uma tela interrompeu a roda: ao fechar, conta onde se recomeça
		if w == "off" and d.why == "busy" and def.kind == "tune" then
			back = true
			mutter(L("Volte ao meio para continuar", "Go back to the middle to go on"), "foot", 90, function() return back end)
		end
	elseif w == "done" then
		cur = nil
		asked = false
		shut()
		local s = strip
		if s then task.delay(0.9, function() if strip == s then endStrip() end end) end -- a última pedra ainda brilha na faixa
		-- depois de uma luta, primeiro a Lembrança que o painel da vitória prometeu ("Escolher"); o cartão vem com a festa do mapa,
		-- e a Lembrança que é prêmio do próprio passo, depois dos dois
		local fought, since = def.kind == "fight", os.clock()
		local function choosing(): boolean return fought and R.fromFight(Data.slot(), d.id) and os.clock() - since < 60 end
		Hud.hold(if fought then 60 else 7)
		if not fought then keepWaiting(20) end -- na luta, o painel da vitória já segura; prender aqui deixava a pessoa esperando sem nada na tela
		-- 0,4: dá tempo de a câmera do fim (StepWorld) ligar o Cinema antes
		queue("done", 0.4, 90, function(alive)
			keepWaiting(20)
			card(d, alive)
			local up = top
			if up and fought and lp:GetAttribute("StepParty") then lower(up.f, not free()) end -- o cartão já foi lido; a festa ainda não acabou
			local t = os.clock()
			while fought and lp:GetAttribute("StepParty") and alive() and os.clock() - t < 14 do keepWaiting(2) task.wait(0.1) end
			release()
		end, choosing)
	end
end

-- para os testes
function M.now(): any return { cur = cur, showing = showing, strip = strip, ask = ask, jobs = #jobs, told = told, rolling = rolling ~= nil } end
M.hear = hear

function M.start()
	gui = UI.gui("Steps", 7)
	UI.scaleToFit(gui, 820, 400)
	Net.on("Step", hear)
	local function busy()
		report()
		if free() then return end
		-- luta, conversa, cena ou menu por cima: a faixa sai na hora; o servidor recomeça a rodada depois
		if strip then endStrip(true) end
		local t = top
		if t then lower(t.f, true) end
		if lp:GetAttribute("InBattle") ~= nil then shut(true) dropDie() end
	end
	for _, a in { "Dialog", "MenuOpen", "Cinema", "Telling", "InBattle", "Arena" } do lp:GetAttributeChangedSignal(a):Connect(busy) end
	task.spawn(function()
		local lost = 0
		while true do
			task.wait(0.25)
			local s = Data.slot()
			-- outra aventura, ou o passo acabou e a notícia se perdeu: nada fica na tela
			if s and s.id ~= curSlot then
				local early = os.clock() - began < 3 and cur ~= nil and R.current(s) == cur -- o começo do passo chegou antes do save novo
				if curSlot ~= nil and not early then cur = nil wipe() end
				curSlot = s.id
			end
			lost = if cur and s and R.current(s) ~= cur then lost + 0.25 else 0
			if lost > 3 then cur = nil lost = 0 clearLive() end
			report()
			if asked and not ask and cur == "vento" and free() then openAsk() end
			if #jobs == 0 and showing == "" and mine > os.clock() then release() end
			local t = top
			if t then
				local y = roof()
				if y ~= t.y then t.y = y UI.tween(t.f, 0.18, { Position = spot(t.w, y) }) end
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local s = strip
		if s and s.kind == "race" then tickRace(s) end
		local m = mover
		if m and MOVE[m.id] then MOVE[m.id](m.f, m.p, os.clock() - m.at) end
	end)
end
return M
