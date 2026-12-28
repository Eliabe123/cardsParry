--!strict
-- O Poço por dentro: tudo o que a pessoa vê do primeiro andar até o painel do fim (Configs/Well). O servidor (Plugins/WellService) manda "Well";
-- aqui uma fila mostra uma coisa de cada vez, e nada do que chega se perde. A arena e as pessoas são do CombatController, que só espera.
-- O pulo, a queda da praça e a volta são de Controllers/WellWorld, avisado por onBack.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Icons = require(Lib.Icons)
local Sfx = require(Lib.Sfx)
local Input = require(Lib.Input)
local Animator = require(Lib.SpriteAnimator)
local Doors = require(Lib.WellDoors)
local Scene = require(Lib.ArenaScene)
local Sense = require(Lib.WorldSense)
local StepArt = require(Lib.StepArt)
require(Lib.WorldPoses)
local W = require(RS.Shared.Configs.Well)
local Road = require(RS.Shared.Configs.Road)
local Keeps = require(RS.Shared.Configs.Keepsakes)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Daily = require(RS.Shared.Logic.DailyRules)
local Text = require(RS.Shared.Configs.Text)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Combat = require(script.Parent.CombatController)
local Keepsake = require(script.Parent.KeepsakeController)
local T = UI.T
local lp = Players.LocalPlayer
local M = {}
local rgb = Color3.fromRGB
local MID = Enum.TextXAlignment.Center
local HALF = Vector2.new(0.5, 0.5)
local SERIF = Enum.Font.Merriweather
local WHITE, GOLD, RED = Color3.new(1, 1, 1), Doors.GOLD, Doors.RED
local BACK = Enum.EasingStyle.Back
local ROPE_X = 62 -- da beira direita até a corda
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function calm(): boolean return Data.settings().reducedFlash == true end
local function less(): boolean return Sense.less() end
-- chaves de número chegam da rede ora como número, ora como texto
local function has(t: any, k: number): boolean return type(t) == "table" and (t[k] == true or t[tostring(k)] == true) end
local function nameOf(id: any): string
	for _, p in Players:GetPlayers() do if p.UserId == tonumber(id) then return p.DisplayName end end
	return if type(id) == "string" and tonumber(id) == nil then id else L("Alguém", "Somebody")
end

type Pot = { gold: number, seals: number, mats: { [string]: number } }
local EMPTY: Pot = { gold = 0, seals = 0, mats = {} }
local down = false -- a descida está acontecendo para esta tela
local floorN, pot = 0, EMPTY
local leader: any = nil
local owed: number? = nil -- grito de um andar sem luta, onde a tela já é da conversa: ele chega no andar seguinte
local hush = 0 -- até quando a fila espera: o nome do andar está batendo
local last: any = nil -- último "over", enquanto o painel existe
local backs: { (string, any) -> () } = {}
-- quem ouve o painel do fim fechar: fn(how, data). data = a mensagem "over" inteira, com again = true quando a pessoa escolheu descer de novo
function M.onBack(fn: (string, any) -> ()) table.insert(backs, fn) end

-- ===== peças =====
local function gui(name: string, order: number): ScreenGui
	local g = UI.gui(name, order)
	UI.scaleToFit(g, 820, 400)
	return g
end
local function say(p: Instance, text: string, size: number, at: UDim2, box: UDim2, z: number, o: any?): TextLabel
	local q = { Size = box, Position = at, TextSize = size, TextXAlignment = MID, ZIndex = z } :: any
	for k, v in o or {} do q[k] = v end
	return UI.label(p, text, q)
end
local function pop(o: Instance, from: number, secs: number)
	local s = o:FindFirstChildOfClass("UIScale") or UI.new("UIScale", o)
	s.Scale = from
	UI.tween(s, secs, { Scale = 1 }, BACK)
end
-- o bolo canta mais agudo a cada andar: uma escala maior que sobe sem parar
local MAJOR = { 0, 2, 4, 5, 7, 9, 11 }
local function degree(n: number): number return StepArt.tone(60 + MAJOR[(n - 1) % 7 + 1] + 12 * math.min(2, (n - 1) // 7)) end
local function spill(g: Instance, at: UDim2, color: Color3, n: number, far: number)
	if calm() then return end
	for i = 1, if less() then n // 2 else n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local r = far * (0.6 + math.random() * 0.6)
		local f = UI.frame(g, { Name = "Fagulha", Size = UDim2.fromOffset(6, 6), AnchorPoint = HALF, Position = at, BackgroundColor3 = if i % 3 == 0 then WHITE else color, ZIndex = 30 })
		UI.tween(f, 0.55, { Position = at + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }).Completed:Once(function() f:Destroy() end)
	end
end
-- relógio: barra com o número, à vista desde o começo; só aperta nos últimos 5 s. left() = segundos que faltam
local function clock(p: Instance, at: UDim2, w: number, secs: number, born: number, z: number): (number) -> ()
	local f = UI.frame(p, { Name = "Relogio", Size = UDim2.fromOffset(w, 20), AnchorPoint = Vector2.new(0.5, 0), Position = at, BackgroundTransparency = 1, ZIndex = z })
	Icons.put(f, "clock", 18, UDim2.fromOffset(0, 1), z)
	local track = UI.frame(f, { Size = UDim2.new(1, -52, 0, 8), Position = UDim2.fromOffset(24, 6), BackgroundColor3 = T.ink, ZIndex = z })
	local bar = UI.frame(track, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD, ZIndex = z + 1 })
	local num = UI.label(f, "", { Size = UDim2.fromOffset(26, 20), Position = UDim2.new(1, -26, 0, 0), Font = T.fontBold, TextSize = 14, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.3, TextStrokeColor3 = T.ink, ZIndex = z + 1 })
	local was = -1
	return function(now: number)
		local left = math.max(0, secs - (now - born))
		bar.Size = UDim2.fromScale(math.clamp(left / math.max(1, secs), 0, 1), 1)
		local n = math.ceil(left)
		if n == was then return end
		was = n
		num.Text = tostring(n)
		if n > 5 then return end
		bar.BackgroundColor3 = RED num.TextColor3 = RED
		if n > 0 then Sfx.play("note", 0, 0.5, StepArt.tone(if n % 2 == 0 then 72 else 67)) pop(num, 1.5, 0.18) end
	end
end
-- a trouxa do bolo: cresce e treme mais quanto mais cheia
local function sackSize(gold: number): number return math.floor(48 + math.min(40, math.sqrt(math.max(0, gold)) * 1.4)) end

-- ===== fila =====
type Show = { s: string, gui: ScreenGui?, close: () -> (), step: ((number, number) -> ())?, next: ((string) -> number)?, data: any }
local queue: { { m: any, at: number } } = {}
local now_: Show? = nil
local dive: Doors.Dive? = nil
local slam: ScreenGui? = nil
local shout: ScreenGui? = nil
local ask: ScreenGui? = nil
local waiting: { m: any, at: number }? = nil -- o nome do andar espera a arena aparecer
local SHOW: { [string]: (any, number) -> Show } = {}
local pump: () -> ()
local function finish(sc: Show)
	if now_ ~= sc then return end
	now_ = nil
	sc.close()
	pump()
end
function pump()
	if now_ or #queue == 0 then return end
	if os.clock() < hush then task.delay(hush - os.clock() + 0.02, pump) return end
	local e = table.remove(queue, 1) :: any
	-- a escolha que o servidor já encerrou não se abre mais: quem vem atrás dela na fila é a resposta
	local after = queue[1] and queue[1].m.s
	if after and (e.m.s == "pick" or e.m.s == "event" and after == "eventEnd") then pump() return end
	local ok, sc = pcall(SHOW[e.m.s], e.m, e.at)
	if ok then now_ = sc else warn("[Well] " .. tostring(sc)) pump() end
end
-- o que já está na tela dá lugar ao que chegou: espera o tempo que ele pedir (a carta escolhida ainda voa), nunca mais que isso
local function push(m: any)
	table.insert(queue, { m = m, at = os.clock() })
	local sc = now_
	if not sc then pump() return end
	local wait = if sc.next then sc.next(m.s) else 0
	if wait > 0 then task.delay(wait, finish, sc) end
end
-- stay = o fim de um acontecimento acaba de ser lido: o baú que roncava já virou luta, e a frase ainda está na tela
local function clearScenes(stay: boolean?)
	local ending: any = nil
	if stay then for _, e in queue do if e.m.s == "eventEnd" then ending = e end end end
	table.clear(queue)
	local sc = now_
	if stay and sc and sc.s == "eventEnd" then return end
	now_ = nil
	if sc then sc.close() end
	if ending then table.insert(queue, ending) pump() end
end
local function clearAll()
	clearScenes()
	waiting, leader, hush, owed = nil, nil, 0, nil
	if dive then dive.kill() dive = nil end
	if slam then slam:Destroy() slam = nil end
	if shout then shout:Destroy() shout = nil end
	down, floorN, pot = false, 0, EMPTY
end

-- ===== alguém do grupo pulou: ficar ou ir =====
local function shutAsk()
	local g = ask
	if not g then return end
	ask = nil
	local f = g:FindFirstChild("Aviso") :: Frame?
	if f then UI.leave(f, UDim2.fromOffset(0, -90)) f.Visible = false end
	task.delay(0.4, function() g:Destroy() end)
end
local function openAsk(m: any)
	if ask then ask:Destroy() ask = nil end
	-- no meio de uma cena, de uma conversa ou de uma escolha ninguém é puxado para o poço: fica, sem perguntar
	local talk = lp:GetAttribute("Dialog")
	if lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Telling") ~= nil or talk ~= nil and talk ~= "Well" then Net.fire("WellAct", { what = "stay" }) return end
	local g = gui("WellAsk", 60)
	ask = g
	local wide = 322
	local f = UI.panel(g, { Name = "Aviso", Size = UDim2.fromOffset(wide, 92), Position = UDim2.new(0.5, -wide / 2 + UI.shift(g, wide), 0, 10), BackgroundColor3 = T.panel, Active = true })
	UI.tint(f, W.Stages[1].glow)
	Icons.put(f, "well", 40, UDim2.fromOffset(12, 12), 3)
	UI.label(f, L(("%s vai pular no poço. Você vai junto."):format(tostring(m.by)), ("%s is jumping into the well. You're coming along."):format(tostring(m.by))), { Size = UDim2.new(1, -170, 0, 48), Position = UDim2.fromOffset(60, 8), Font = T.fontBold, TextSize = 14, ZIndex = 3 })
	local b = UI.button(f, L("Ficar", "Stay"), function()
		if ask ~= g then return end
		Net.fire("WellAct", { what = "stay" })
		Sfx.play("close")
		shutAsk()
	end, { Name = "Ficar", Size = UDim2.fromOffset(94, 44), Position = UDim2.new(1, -104, 0, 10), ZIndex = 3 })
	local tick = clock(f, UDim2.fromOffset(wide / 2, 64), wide - 28, m.secs or W.Ready, os.clock(), 3)
	local c1 = Input.onPressed("Cancel", function() if ask == g and b.Active then b.Active = false Net.fire("WellAct", { what = "stay" }) shutAsk() end end)
	local born = os.clock()
	local c2 = RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if ask == g then tick(t) end
		if ask == g and t - born > (m.secs or W.Ready) + 0.2 then shutAsk() end
	end)
	g.Destroying:Once(function() c1:Disconnect() c2:Disconnect() end)
	UI.enter(f, UDim2.fromOffset(0, -110), "open")
	Sfx.play("rumble", 0.02, 0.6, 1.3)
end

-- ===== o andar bate na tela =====
local function bang(m: any)
	if slam then slam:Destroy() end
	local g = gui("WellFloor", 92)
	slam = g
	local v = UI.view(g)
	local st = Doors.stage(m.n)
	local guard = m.kind == "guard"
	local hold = UI.frame(g, { Name = "Batida", Size = UDim2.fromOffset(math.min(520, v.X - 20), 150), AnchorPoint = HALF, Position = UDim2.fromOffset(v.X / 2, v.Y * 0.45), BackgroundTransparency = 1 })
	-- a faixa escura atrás: o número lê bem em qualquer lugar do poço
	local band = UI.frame(hold, { Name = "Faixa", Size = UDim2.new(0, 0, 0, 92), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.42), BackgroundColor3 = T.ink, BackgroundTransparency = 0.25 })
	UI.new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	UI.tween(band, 0.18, { Size = UDim2.new(0, v.X, 0, 92) })
	local num = UI.label(hold, tostring(m.n), { Name = "Numero", Own = true, Size = UDim2.fromOffset(200, 74), AnchorPoint = HALF, Position = UDim2.new(0.5, 0, 0, 52), Font = T.fontPixel, TextSize = 66, TextColor3 = if guard then GOLD else st.glow:Lerp(WHITE, 0.35), TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, TextXAlignment = MID, TextWrapped = false, ZIndex = 4 })
	local sc = UI.new("UIScale", num, { Scale = if calm() then 1.4 else 3.4 })
	UI.tween(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Quart)
	local name = UI.label(hold, if m.name then Text.pick(m.name) else "", { Name = "Nome", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 92), Font = SERIF, TextSize = 19, TextColor3 = WHITE, TextStrokeTransparency = 0.1, TextStrokeColor3 = T.ink, TextXAlignment = MID, TextWrapped = false, ZIndex = 4, Visible = false })
	local rule = m.rule and Daily.byId(m.rule)
	local row: Frame? = nil
	if rule then
		local r = UI.frame(hold, { Name = "RegraDaVez", Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), BackgroundColor3 = T.ink, BackgroundTransparency = 0.2, ZIndex = 4, Visible = false })
		Doors.rule(r, rule.id, 24, UDim2.fromOffset(2, 2), 5)
		UI.label(r, Text.pick(rule.name), { Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(34, 0), Font = T.fontBold, TextSize = 14, TextWrapped = false, ZIndex = 5 })
		UI.new("UIPadding", r, { PaddingRight = UDim.new(0, 10) })
		row = r
	end
	-- a porta era a do Gole: ele já foi bebido
	local sip: Frame? = nil
	if m.sip then
		local r = UI.frame(hold, { Name = "Gole", Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if rule then 154 else 122), BackgroundColor3 = T.ink, BackgroundTransparency = 0.2, Visible = false, ZIndex = 4 })
		Icons.put(r, Doors.icon(W.Prizes.sip.icon), 22, UDim2.fromOffset(5, 3), 5)
		UI.label(r, Text.pick(W.Prizes.sip.name) .. ": " .. Text.pick(W.Prizes.sip.line), { Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(34, 0), Font = T.fontBold, TextSize = 14, TextColor3 = T.good, TextWrapped = false, ZIndex = 5 })
		UI.new("UIPadding", r, { PaddingRight = UDim.new(0, 10) })
		sip = r
	end
	Sfx.play("dodge", 0.02, 0.5, 0.7)
	task.delay(0.14, function()
		if slam ~= g then return end
		Sfx.play("hit", 0.02, 1, 0.5) Sfx.play("anvil", 0.02, 0.4, 0.6)
		Sfx.play("note", 0, 0.8, degree(m.n))
		Combat.thump(if calm() then 0.3 else 0.9)
		for k = -1, 1, 2 do Doors.puff(hold, UDim2.new(0.5, k * 50, 0, 84), st.stone, if less() then 2 else 5) end
		name.Visible = true
		UI.enter(name, UDim2.fromOffset(0, 14), nil, 0.16)
		if row then row.Visible = true UI.enter(row, UDim2.fromOffset(0, 18), nil, 0.2) end
		if sip then sip.Visible = true UI.enter(sip, UDim2.fromOffset(0, 18), nil, 0.26) Sfx.play("good", 0.02, 0.7, 1.2) end
	end)
	task.delay(1.05, function()
		if slam ~= g then return end
		UI.leave(hold, -46, 0.24)
		hold.Visible = false
	end)
	task.delay(1.35, function()
		if slam ~= g then return end
		slam = nil
		g:Destroy()
	end)
end
-- o Pavio, lá de cima: as letras caem, menores a cada vez; o papel cai balançando. Some se um golpe estiver vindo
local function shouts(n: number)
	local s = W.Shouts[n]
	if not s then return end
	if shout then shout:Destroy() end
	local g = gui("WellShout", 9)
	shout = g
	local v = UI.view(g)
	local text = Text.pick(s.text)
	local born = os.clock()
	local moves: { (number) -> () } = {}
	local long = 3.4
	if s.paper then
		long = 5.2
		local f = UI.frame(g, { Name = "Papel", Size = UDim2.fromOffset(188, 96), AnchorPoint = HALF, Position = UDim2.fromOffset(0, -120), BackgroundColor3 = rgb(236, 220, 184) })
		UI.px(f, rgb(150, 118, 78), 2, 3)
		UI.frame(f, { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = rgb(206, 184, 142), ZIndex = 2 })
		say(f, text, 13, UDim2.fromOffset(9, 4), UDim2.new(1, -18, 1, -8), 3, { Font = SERIF, TextColor3 = rgb(70, 42, 30) })
		table.insert(moves, function(t)
			local a = t / long
			f.Position = UDim2.fromOffset(v.X * 0.5 + math.sin(t * 1.9) * (if calm() then 14 else 62), -60 + (v.Y + 130) * a)
			f.Rotation = math.sin(t * 1.9 + 0.7) * (if calm() then 2 else 9)
		end)
		Sfx.play("page", 0.02, 0.7, 0.8)
	else
		-- em linhas; cada letra cai um tiquinho depois da outra, para um instante no ar e segue para o fundo
		local size = math.max(12, 28 - n * 2)
		local step = size * 0.68
		local max = math.floor(v.X * 0.62 / step)
		local lines, line = {}, ""
		for word in text:gmatch("%S+") do
			if line ~= "" and (utf8.len(line) or #line) + (utf8.len(word) or #word) + 1 > max then table.insert(lines, line) line = word else line = if line == "" then word else line .. " " .. word end
		end
		table.insert(lines, line)
		for r, l in lines do
			local len = utf8.len(l) or #l
			local i = 0
			for _, code in utf8.codes(l) do
				i += 1
				local ch = utf8.char(code)
				if ch == " " then continue end
				local x0 = v.X / 2 + (i - (len + 1) / 2) * step
				local home, late = 104 + (r - 1) * (size + 6), i * 0.018 + r * 0.08
				local f = UI.label(g, ch, { Name = "Letra", Own = true, Size = UDim2.fromOffset(size + 6, size + 8), AnchorPoint = HALF, Position = UDim2.fromOffset(x0, -40), Font = T.fontBold, TextSize = size, TextColor3 = rgb(255, 214, 150), TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, TextXAlignment = MID, TextWrapped = false })
				table.insert(moves, function(t)
					local a = t - late
					if a < 0.5 then f.Position = UDim2.fromOffset(x0, -40 + (home + 40) * math.clamp(a / 0.5, 0, 1) ^ 2)
					elseif a < 2.3 then f.Position = UDim2.fromOffset(x0, home + (a - 0.5) * 5)
					else
						local d = (a - 2.3)
						f.Position = UDim2.fromOffset(x0, home + 9 + d * d * 620)
						f.Rotation = if calm() then 0 else d * (if i % 2 == 0 then 160 else -160)
						f.TextTransparency = math.clamp(d * 1.4, 0, 1)
						f.TextStrokeTransparency = math.clamp(0.2 + d * 1.4, 0, 1)
					end
				end)
			end
		end
		Sfx.play("talk", 0.05, math.max(0.2, 1.1 - n * 0.08), 1.3)
	end
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - born
		if t > long or now_ or Combat.peek().defense then conn:Disconnect() if shout == g then shout = nil end g:Destroy() return end
		for _, f in moves do f(t) end
	end)
	g.Destroying:Once(function() conn:Disconnect() end)
end
local function arrive(m: any)
	waiting = nil
	local d = dive
	dive = nil
	if d then d.open() end
	bang(m)
	if m.kind == "event" then Scene.wellAt(m.n) hush = os.clock() + 1.3 end
	-- num acontecimento e num Guardião a tela já tem dono (a janela, o cartaz): o recado de cima cai no andar seguinte
	if m.kind ~= "fight" then if W.Shouts[m.n] then owed = m.n end return end
	local n = if W.Shouts[m.n] then m.n else owed or m.n
	owed = nil
	task.delay(2.6, function() if down and floorN == m.n and not now_ then shouts(n) end end) -- depois do "Seu turno"
end

-- ===== a faixa da luta: andar, bolo e o prêmio que está em jogo =====
local strip: { els: any, prize: string?, others: number }? = nil
local function band(els: any, prize: string?, others: number)
	strip = { els = els, prize = prize, others = others }
	local old = els.root:FindFirstChild("WellBand")
	if old then old:Destroy() end
	local many = others > 0
	local f = UI.panel(els.root, { Name = "WellBand", Size = if many then UDim2.fromOffset(160, 28) else UDim2.fromOffset(88, if prize then 84 else 56), Position = if many then UDim2.new(1, -166, 0, 8 + others * 37) else UDim2.new(1, -94, 0, 6), BackgroundTransparency = 0.12 })
	local function put(icon: string, text: string, i: number, color: Color3)
		local x, y = if many then 6 + (i - 1) * 52 else 7, if many then 5 else 5 + (i - 1) * 25
		Icons.put(f, icon, 18, UDim2.fromOffset(x, y + (if many then 0 else 2)), 3)
		if text ~= "" then UI.label(f, text, { Name = "N" .. i, Size = if many then UDim2.fromOffset(if i == 2 then 46 else 30, 18) else UDim2.new(1, -32, 0, 22), Position = UDim2.fromOffset(x + 21, y), Font = T.fontBold, TextSize = if many then 13 else 16, TextColor3 = color, TextWrapped = false, ZIndex = 3 }) end
	end
	put("well", tostring(floorN), 1, WHITE)
	put("coin", tostring(pot.gold), 2, GOLD)
	local pz = prize and W.Prizes[prize]
	if pz then
		if many then Icons.put(f, Doors.icon(pz.icon), 20, UDim2.new(1, -25, 0, 4), 3)
		else
			Icons.put(f, Doors.icon(pz.icon), 20, UDim2.fromOffset(6, 57), 3)
			UI.label(f, Text.pick(pz.name), { Size = UDim2.new(1, -31, 0, 22), Position = UDim2.fromOffset(28, 56), TextSize = 11, TextColor3 = T.dim, ZIndex = 3 })
		end
	end
end

-- ===== venceu o andar: o que caiu voa para o bolo =====
SHOW.clear = function(m: any, _: number): Show
	local g = gui("WellClear", 44)
	local v = UI.view(g)
	local before = pot
	pot = m.pot or pot
	local got = m.got or EMPTY
	local from = UDim2.fromOffset(v.X * 0.56, v.Y * 0.42)
	local at = Vector2.new(v.X - ROPE_X, 118)
	local size = sackSize(before.gold)
	local box = UI.frame(g, { Name = "Bolo", Size = UDim2.fromOffset(110, 120), AnchorPoint = HALF, Position = UDim2.fromOffset(at.X, at.Y), BackgroundTransparency = 1, ZIndex = 4 })
	local sack = UI.frame(box, { Name = "Trouxa", Size = UDim2.fromOffset(80, 80), AnchorPoint = HALF, Position = UDim2.fromOffset(55, 42), BackgroundTransparency = 1, ZIndex = 4 })
	Icons.put(sack, "sack", 80, UDim2.new(), 4)
	local sc = UI.new("UIScale", sack, { Scale = size / 80 })
	local num = say(box, tostring(before.gold), 24, UDim2.fromOffset(0, 86), UDim2.new(1, 0, 0, 28), 5, { Own = true, Font = T.fontBold, TextColor3 = GOLD, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, TextWrapped = false })
	UI.enter(box, UDim2.fromOffset(130, 0), nil, 0.18)
	Combat.wellBoost({ heal = if m.prize == "sip" then W.Prizes.sip.heal else nil, ap = if m.prize == "spark" then W.Prizes.spark.ap else nil, over = if m.prize == "spark" then W.Prizes.spark.over else nil, up = function(id) return has(m.up, id) end })
	-- moedas, Selos e materiais, um atrás do outro; cada moeda carrega a sua parte
	local fly = {}
	for _ = 1, math.clamp((got.gold or 0) // 8 + 2, 3, if less() then 4 else 9) do table.insert(fly, "coin") end
	for _ = 1, math.min(3, got.seals or 0) do table.insert(fly, "seal") end
	for el, n in got.mats or {} do for _ = 1, math.min(2, n) do table.insert(fly, el) end end
	local shake, shown = 0, before.gold
	local quick = m.prize == "keep" -- as cartas já vêm atrás
	local gap = math.min(0.045, (if quick then 0.18 else 0.36) / #fly) -- bolo cheio cai mais depressa, não por mais tempo
	for i, icon in fly do
		local p = UI.frame(g, { Name = "Voa", Size = UDim2.fromOffset(24, 24), AnchorPoint = HALF, Position = from, BackgroundTransparency = 1, ZIndex = 8 })
		Icons.put(p, if Icons.has(icon) then icon else "star", 24, UDim2.new(), 8)
		local out = UDim2.fromOffset(v.X * 0.56 + math.random(-90, 60), v.Y * 0.42 + math.random(-60, 30))
		UI.tween(p, 0.2, { Position = out })
		task.delay(0.2 + i * gap, function()
			if not g.Parent then return end
			UI.tween(p, 0.24, { Position = UDim2.fromOffset(at.X, at.Y - 10) }, Enum.EasingStyle.Quad).Completed:Once(function()
				p:Destroy()
				if not num.Parent then return end
				shown = math.floor(before.gold + (pot.gold - before.gold) * i / #fly + 0.5)
				num.Text = tostring(shown)
				UI.tween(sc, 0.08, { Scale = sackSize(shown) / 80 })
				shake = 1
				Sfx.play(if icon == "coin" then "note" else "seal", 0, 0.45, degree(math.max(1, m.n)) * (1 + i * 0.012))
			end)
		end)
	end
	local pz = m.prize and m.prize ~= "keep" and W.Prizes[m.prize]
	local card: Frame? = nil
	if pz then
		card = UI.panel(g, { Name = "Ganhou", Size = UDim2.fromOffset(230, 64), AnchorPoint = HALF, Position = UDim2.fromOffset(v.X * 0.46, v.Y * 0.3), BackgroundColor3 = rgb(58, 42, 30), ZIndex = 5 })
		UI.tint(card :: Frame, GOLD)
		Icons.put(card :: Frame, Doors.icon(pz.icon), 40, UDim2.fromOffset(12, 12), 6)
		UI.label(card :: Frame, Text.pick(pz.name), { Size = UDim2.new(1, -70, 0, 24), Position = UDim2.fromOffset(62, 9), Font = T.fontBold, TextSize = 17, TextColor3 = GOLD, TextWrapped = false, ZIndex = 6 })
		UI.label(card :: Frame, Text.pick(pz.line), { Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(62, 34), TextSize = 13, TextWrapped = false, ZIndex = 6 })
		pop(card :: Frame, 0.4, 0.22)
		Sfx.play("reveal", 0.02, 0.8, 1.1)
	end
	local born = os.clock()
	local sc_: Show = { s = "clear", gui = g, data = m, close = function() UI.leave(box, UDim2.fromOffset(0, -130), 0.2) box.Visible = false if card then UI.leave(card, -40, 0.16) card.Visible = false end task.delay(0.24, function() g:Destroy() end) end } :: any
	-- quanto mais cheia, mais ela treme
	local full = math.clamp(pot.gold / 400, 0.08, 1)
	sc_.step = function(dt: number, now: number)
		shake = math.max(0, shake - dt * 3)
		if not calm() then sack.Rotation = math.sin(now * 38) * (full * 3 + shake * 6) end
		if now - born > (if quick then 0.65 else 0.9) then finish(sc_) end
	end
	return sc_
end

-- ===== escolher uma Lembrança: a mesma mesa do mapa =====
SHOW.pick = function(m: any, at: number): Show
	local g = gui("WellPick", 46)
	local v = UI.view(g)
	local secs = m.secs or W.Pick
	local tick = clock(g, UDim2.new(0.5, 0, 0, 1), 220, secs, at, 6)
	local row = UI.frame(g, { Name = "Quem", Size = UDim2.new(1, -266, 0, 26), Position = UDim2.new(0, 258, 1, -32), BackgroundTransparency = 1, ZIndex = 6 }) -- ao lado da vida
	UI.new("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) })
	local took: number? = nil
	local mine: string? = nil
	Keepsake.shut()
	local list = {}
	for _, id in m.options or {} do if Keeps.Items[id] then table.insert(list, id) end end
	Keepsake.deal(list, {}, {
		title = L("Perdidos e achados", "Lost and found"),
		sub = L("Escolha uma. Ela vale até o fim desta descida.", "Pick one. It lasts until this dive ends."),
		take = function(id: string) took, mine = os.clock(), id Net.fire("WellAct", { what = "pick", id = id }) end,
		goal = Vector2.new(128, v.Y - 60), -- voa para o painel da pessoa
	})
	local sc: Show = { s = "pick", gui = g, data = m } :: any
	-- quem já escolheu aparece com a Lembrança e o certo
	function sc.data.who(id: any, item: string)
		if tonumber(id) == lp.UserId then
			if not took then took = os.clock() - 1 Keepsake.shut() end
			return
		end
		if row:FindFirstChild("Q" .. tostring(id)) then return end
		local k = Keeps.Items[item]
		local f = UI.frame(row, { Name = "Q" .. tostring(id), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = T.ink, BackgroundTransparency = 0.1, ZIndex = 6 })
		Icons.put(f, "check", 16, UDim2.fromOffset(5, 5), 7)
		if k then Icons.put(f, k.icon, 18, UDim2.fromOffset(24, 4), 7) end
		UI.label(f, nameOf(id), { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(46, 0), Font = T.fontBold, TextSize = 12, TextWrapped = false, ZIndex = 7 })
		UI.new("UIPadding", f, { PaddingRight = UDim.new(0, 8) })
		pop(f, 1.4, 0.2)
		Sfx.play("good", 0.03, 0.5, 1.2)
	end
	sc.next = function(): number return if took then math.max(0.01, took + 0.62 - os.clock()) else 0.01 end
	sc.close = function()
		if not took then Keepsake.shut() end
		if mine and Keeps.Items[mine] then Sfx.play("seal", 0.02, 0.5, 1.2) end
		g:Destroy()
	end
	sc.step = function(_: number, now: number)
		tick(now)
		if took and now - took > 1.2 and not g:FindFirstChild("Espera") then say(g, L("Esperando o grupo escolher...", "Waiting for the party to pick..."), 14, UDim2.new(0.5, -150, 0, 24), UDim2.fromOffset(300, 24), 6, { Name = "Espera", Font = T.fontBold, TextXAlignment = MID, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, TextWrapped = false }) end
		if now - at > secs + 6 or (took and #queue > 0 and now - took > 1.2) then if now - at > secs + 6 then Keepsake.shut() end finish(sc) end
	end
	return sc
end

-- ===== patamar: o lugar muda diante dos olhos, e a placa diz a regra dos próximos cinco =====
SHOW.land = function(m: any, _: number): Show
	local g = gui("WellLand", 44)
	local v = UI.view(g)
	local st = Doors.stage(m.n + 1)
	Scene.wellAt(m.n + 1)
	Combat.wellPose("idle")
	Combat.wellBoost({ heal = m.heal, life = m.life })
	Sfx.play("rumble", 0.02, 0.9, 0.8) Sfx.play("reveal", 0.02, 0.8, 0.7)
	for i = 0, 3 do task.delay(i * 0.11, function() if g.Parent then Sfx.play("note", 0, 0.5, StepArt.tone(60 + ({ 0, 4, 7, 12 })[i + 1])) end end) end
	local place = say(g, Text.pick(st.name), 24, UDim2.new(0.5, -240, 0, 54), UDim2.fromOffset(480, 34), 4, { Name = "Lugar", Font = SERIF, TextColor3 = st.glow:Lerp(WHITE, 0.4), TextStrokeTransparency = 0.1, TextStrokeColor3 = T.ink, TextWrapped = false })
	UI.enter(place, UDim2.fromOffset(0, -20), nil, 0.3)
	local rule = m.rule and Daily.byId(m.rule)
	local h = 144
	local f = UI.panel(g, { Name = "Placa", Size = UDim2.fromOffset(410, h), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(v.X / 2, 88), BackgroundColor3 = rgb(74, 50, 32), Visible = false, ZIndex = 5 })
	UI.tint(f, rgb(196, 148, 90))
	for k = 0, 1 do UI.frame(f, { Name = "Tabua", Size = UDim2.new(1, -8, 0, 2), Position = UDim2.new(0, 4, (k + 1) / 3, 0), BackgroundColor3 = rgb(56, 36, 24), ZIndex = 5 }) end
	UI.label(f, L("NOS PRÓXIMOS CINCO ANDARES", "FOR THE NEXT FIVE FLOORS"), { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 7), Font = T.fontBold, TextSize = 12, TextColor3 = rgb(236, 196, 140), TextXAlignment = MID, TextWrapped = false, ZIndex = 6 })
	if rule then
		Doors.rule(f, rule.id, 76, UDim2.fromOffset(16, 34), 6)
		UI.label(f, Text.pick(rule.name), { Size = UDim2.new(1, -120, 0, 26), Position = UDim2.fromOffset(106, 30), Font = T.fontBold, TextSize = 20, TextColor3 = WHITE, TextWrapped = false, ZIndex = 6 })
		UI.label(f, Text.pick(rule.desc), { Size = UDim2.new(1, -120, 0, 54), Position = UDim2.fromOffset(106, 56), TextSize = 13, TextColor3 = rgb(255, 236, 210), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6 })
	end
	local foot = UI.frame(f, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 1, -31), BackgroundTransparency = 1, ZIndex = 6 })
	UI.new("UIListLayout", foot, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	local heal = m.heal or 0
	for i, e in { { "heart", ("+%d%%"):format(heal * 100 + 0.5) }, { "flask", "+" .. (m.flask or 1) }, { "seal", "+" .. (m.seals or 0) } } do
		Icons.put(foot, e[1], 20, UDim2.new(), 6).LayoutOrder = i * 2
		UI.label(foot, e[2], { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Font = T.fontBold, TextSize = 14, TextColor3 = T.good, TextWrapped = false, LayoutOrder = i * 2 + 1, ZIndex = 6 })
	end
	local born = os.clock()
	local dropped = false
	local sc: Show = { s = "land", gui = g, data = m } :: any
	-- um toque passa adiante
	local pass = UI.new("TextButton", g, { Name = "Passar", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false, Size = UDim2.new(1, 0, 1, -60), Position = UDim2.fromOffset(0, 60), ZIndex = 1 })
	local function skip() if os.clock() - born > 1.4 then finish(sc) end end
	pass.Activated:Connect(skip)
	local conn = Input.onPressed("Confirm", skip)
	sc.close = function()
		conn:Disconnect()
		pass.Visible = false
		UI.leave(f, -200, 0.22) UI.leave(place, -40, 0.2)
		f.Visible = false place.Visible = false
		task.delay(0.3, function() g:Destroy() end)
	end
	sc.step = function(_: number, now: number)
		if not dropped and now - born > 0.65 then
			dropped = true
			f.Visible = true
			UI.enter(f, UDim2.fromOffset(0, -260), nil, 0.34)
			task.delay(0.3, function() if g.Parent then Sfx.play("hit", 0.02, 0.8, 0.6) Combat.thump(0.5) end end)
		end
		if now - born > 4 then finish(sc) end
	end
	return sc
end

-- ===== a escolha =====
SHOW.doors = function(m: any, at: number): Show
	local g = gui("WellRoom", 44)
	local v = UI.view(g)
	pot = m.pot or pot
	Combat.wellPose("idle")
	leader = m.leader or leader
	local lead = leader == nil or tonumber(leader) == lp.UserId
	if m.life then Combat.wellBoost({ life = m.life, quiet = true }) end
	local secs = m.secs or W.Choose
	local room: Doors.Room
	local sent = 0
	local sure = 0 -- a corda pede dois toques: subir acaba a descida
	local sc: Show = { s = "doors", gui = g, data = m } :: any
	local function hint(who: any, i: number)
		for _, o in g:GetDescendants() do if o.Name == "Mao_" .. tostring(who) then o:Destroy() end end
		local to = if i == 0 then room.ropeHands else room.slots[i] and room.slots[i].hands
		if to then Doors.hand(to, tostring(who), nameOf(who), tonumber(who) == lp.UserId) Sfx.play("click", 0.05, 0.6, 1.2) end
	end
	sc.data.hint = hint
	local function choose(i: number)
		if not room.alive or os.clock() - sent < 2 then return end -- o servidor não respondeu em 2 s: pode pedir de novo
		if not lead and i ~= 0 then hint(lp.UserId, i) Net.fire("WellAct", { what = "hint", i = i }) return end
		if i == 0 and #m.doors > 0 and os.clock() - sure > 3 then
			sure = os.clock()
			UI.gold(room.rope, true)
			local t = room.rope:FindFirstChild("Topo") :: TextLabel?
			-- quem não escolhe aponta a corda para o grupo, e no segundo toque sobe sozinho com o bolo dele
			if not lead then hint(lp.UserId, 0) Net.fire("WellAct", { what = "hint", i = 0 }) end
			if t then t.Text = if lead then L("Subir mesmo?", "Climb out?") else L("Subir só eu?", "Just me?") end
			pop(room.rope, 1.12, 0.2)
			Sfx.play("bell1", 0, 0.4, 0.8)
			task.delay(3, function()
				if not room.rope.Parent or not room.alive or os.clock() - sure < 2.9 then return end
				UI.gold(room.rope, false)
				if t then t.Text = L("Subir com", "Climb with") end
			end)
			return
		end
		sent = os.clock()
		Sfx.play("click")
		Net.fire("WellAct", if i == 0 then { what = if lead then "rope" else "solo" } else { what = "door", i = i })
	end
	local bw, bh = UI.topbar(g)
	local x1 = v.X - ROPE_X - 60
	local top = math.max(56, bh + 4)
	local floorY = v.Y - 114 - math.clamp(v.Y - 114 - 232 - top, 0, 44) -- em tela alta as portas sobem e deixam a cabeça de quem escolhe à vista
	room = Doors.room(g, m, { x0 = 6, x1 = x1, top = math.max(top, floorY - 232), floorY = floorY, ropeX = v.X - ROPE_X, calm = calm(), pick = choose, rope = function() choose(0) end })
	if room.slots[1] then room.slots[1].b:SetAttribute("PadFirst", true) end
	-- o que está sendo pedido, em cima, com o relógio
	local x0 = math.max(6, bw + 6)
	local wide = math.min(300, x1 - x0)
	local cx = math.clamp((6 + x1) / 2, x0 + wide / 2, x1 - wide / 2)
	local one = #m.doors == 1
	local function asks(): string return if lead then (if one then L("Só tem esta porta", "Only one door") else L("Qual porta?", "Which door?")) else L(("%s escolhe. Aponte uma!"):format(nameOf(leader)), ("%s decides. Point at one!"):format(nameOf(leader))) end
	local title = say(g, asks(), 17, UDim2.fromOffset(cx - wide / 2, 6), UDim2.fromOffset(wide, 24), 8, { Name = "Pergunta", Font = T.fontBold, TextStrokeTransparency = 0.1, TextStrokeColor3 = T.ink, TextWrapped = false })
	UI.enter(title, UDim2.fromOffset(0, -30), nil, 0.25)
	local tick = clock(g, UDim2.fromOffset(cx, 31), math.min(220, wide), secs, at, 8)
	local conns = { Input.onPressed("Aim", function() choose(0) end) }
	for i = 1, #m.doors do table.insert(conns, Input.onPressed("Slot" .. i, function() if room.ready(i) then choose(i) end end)) end
	sc.step = function(dt: number, now: number)
		if not room.alive then return end
		tick(now)
		-- no controle, a moldura do foco também entreabre a porta
		local sel = GuiService.SelectedObject
		local over: number? = nil
		if sel then for i, s in room.slots do if s.b == sel then over = i end end end
		room.hover(over)
		room.step(dt)
	end
	-- quem liderava saiu: a mesma escolha passa para outra pessoa, sem as portas subirem de novo
	function sc.data.lead() lead = leader == nil or tonumber(leader) == lp.UserId sent = 0 title.Text = asks() if lead then Sfx.play("bell1", 0, 0.6, 1.2) end end
	-- a porta escolhida engole a tela; a corda leva para cima
	sc.data.go = function(e: any): Vector2?
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		title.Visible = false
		local s = e.i and room.slots[e.i]
		room.close(if s then e.i else nil)
		if s then
			for k = 1, 2 do UI.tween(s.leaves[k], 0.16, { Position = UDim2.fromScale(if k == 1 then -0.24 else 1.24, 0) }) end
			s.light.BackgroundTransparency = 0
			UI.tween(s.pop, 0.3, { Scale = 1.5 })
			local p, h = s.hold.Position, s.hold.Size.Y.Offset
			return Vector2.new(p.X.Offset, p.Y.Offset - h * 0.62)
		end
		UI.tween(room.ropeHold, 0.3, { Position = UDim2.fromOffset(v.X - ROPE_X, -260) })
		return nil
	end
	sc.close = function()
		for _, c in conns do c:Disconnect() end
		room.close(nil)
		for _, s in room.slots do for _, a in s.ans do a:untrack() end end
		task.delay(0.36, function() for _, s in room.slots do for _, a in s.ans do a:destroy() end end g:Destroy() end)
	end
	return sc
end

-- ===== andares sem luta =====
local function portrait(p: Instance, m: any): ((number) -> (), { any })
	local ans = {}
	local st = Doors.stage(m.n or floorN)
	UI.new("UIGradient", p, { Rotation = 90, Color = ColorSequence.new(st.dark, st.stone) })
	-- a água, embaixo
	local water = UI.frame(p, { Name = "Agua", Size = UDim2.new(1, 0, 0, 26), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = st.glow:Lerp(st.dark, 0.55), ZIndex = 4 })
	local shine = {}
	for i = 1, 4 do shine[i] = UI.frame(water, { Size = UDim2.fromOffset(18 + i * 5, 2), Position = UDim2.fromOffset(12 + i * 24, 3 + i * 5), BackgroundColor3 = st.glow, BackgroundTransparency = 0.4, ZIndex = 5 }) end
	local move: (number) -> ()
	if m.id == "fisher" then
		local who = Road.Meets[m.who or ""] or Road.Meets.nilo
		local h = UI.frame(p, { Size = UDim2.fromOffset(132, 132), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.44, 0, 1, -12), BackgroundTransparency = 1, ZIndex = 6 })
		local a = Animator.new(h, { kind = "trainer", appearance = who.app } :: any):track()
		a:setBase("fish")
		ans[1] = a
		local bob = UI.frame(p, { Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0.88, 0, 1, -24), BackgroundColor3 = RED, ZIndex = 7 })
		move = function(now) bob.Position = UDim2.new(0.88, 0, 1, -24 + math.floor(math.sin(now * 2) * 2 + 0.5)) end
	elseif m.id == "trade" then
		local rock = UI.frame(p, { Size = UDim2.fromOffset(112, 112), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), BackgroundTransparency = 1, ZIndex = 6 })
		Icons.put(rock, "rockhand", 112, UDim2.new(), 6)
		local arm = UI.frame(p, { Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(0.5, 0.9), Position = UDim2.new(0.84, 0, 0.62, 0), BackgroundTransparency = 1, ZIndex = 7 })
		Icons.put(arm, "hand", 52, UDim2.new(), 7)
		move = function(now) arm.Rotation = math.sin(now * 5) * (if calm() then 6 else 18) end
	else
		local chest = UI.frame(p, { Size = UDim2.fromOffset(108, 108), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.46, 0, 1, -14), BackgroundTransparency = 1, ZIndex = 6 })
		Icons.put(chest, "chest", 108, UDim2.new(), 6)
		local zs = {}
		for i = 1, 3 do zs[i] = UI.label(p, "Z", { Own = true, Size = UDim2.fromOffset(24, 24), Position = UDim2.new(), Font = T.fontPixel, TextSize = 12 + i * 3, TextColor3 = WHITE, ZIndex = 7 }) end
		local snore = -1
		move = function(now)
			local breath = math.sin(now * 2.2)
			chest.Size = UDim2.fromOffset(108 + breath * 3, 108 - breath * 5)
			for i, z in zs do local a = (now * 0.35 + i / 3) % 1 z.Position = UDim2.fromScale(0.64 + a * 0.2, 0.46 - a * 0.4) z.TextTransparency = a * a end
			local k = math.floor(now * 0.35)
			if k ~= snore then snore = k Sfx.play("growl", 0.05, 0.25, 0.6) end
		end
	end
	return function(now: number)
		for i, s in shine do s.Position = UDim2.fromOffset(12 + i * 24 + math.sin(now * 1.3 + i) * 5, 3 + i * 5) end
		move(now)
	end, ans
end
local function eventBox(m: any): (ScreenGui, Frame, (number) -> (), { any })
	local ev = W.Events[m.id]
	local g = gui("WellEvent", 44)
	local v = UI.view(g)
	local wide = math.min(570, v.X - 24)
	local f = UI.panel(g, { Name = "Acontece", Size = UDim2.fromOffset(wide, 172), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(v.X / 2, math.max(58, v.Y / 2 - 116)), BackgroundColor3 = T.bg, BackgroundTransparency = 0.04 })
	UI.tint(f, Doors.stage(m.n or floorN).glow)
	local art = UI.frame(f, { Name = "Quadro", Size = UDim2.fromOffset(176, 156), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
	local move, ans = portrait(art, m)
	UI.label(f, Text.pick(ev.title), { Size = UDim2.new(1, -204, 0, 26), Position = UDim2.fromOffset(194, 8), Font = SERIF, TextSize = 20, TextColor3 = GOLD, TextWrapped = false, ZIndex = 3 })
	UI.enter(f, UDim2.fromOffset(0, -260), nil, 0.32)
	return g, f, move, ans
end
SHOW.event = function(m: any, at: number): Show
	local ev = W.Events[m.id]
	local g, f, move, ans = eventBox(m)
	Combat.wellPose("idle")
	leader = m.leader or leader
	if m.life then Combat.wellBoost({ life = m.life, quiet = true }) end
	local lead = leader == nil or tonumber(leader) == lp.UserId
	UI.label(f, Text.pick(ev.text), { Name = "Conta", Size = UDim2.new(1, -204, 0, 52), Position = UDim2.fromOffset(194, 36), TextSize = 14, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3 })
	local tick = clock(f, UDim2.new(0.5, 93, 0, 92), 220, m.secs or W.Decide, at, 3)
	local sent = 0
	local conns = {}
	local sc: Show = { s = "event", gui = g, data = m } :: any
	local w = (f.Size.X.Offset - 204 - 8) / 2
	for i, o in ev.options do
		local off = has(m.off, i)
		local function go()
			if off or os.clock() - sent < 2 or not g.Parent then return end
			sent = os.clock()
			Sfx.play("click")
			Net.fire("WellAct", { what = "event", i = i })
		end
		local b = UI.button(f, Text.pick(o.label), go, { Name = "Escolha" .. i, Size = UDim2.fromOffset(w, 48), Position = UDim2.new(0, 194 + (i - 1) * (w + 8), 1, -57), TextSize = 14, ZIndex = 3 })
		if i == 1 then UI.main(b) b:SetAttribute("PadFirst", true) end
		if off then UI.off(b, true) end
		table.insert(conns, Input.onPressed("Slot" .. i, go))
	end
	local whose = say(f, L("Quem lidera escolhe.", "The leader decides."), 12, UDim2.new(0, 194, 1, -74), UDim2.new(1, -204, 0, 16), 4, { TextColor3 = T.dim, Visible = not lead })
	function sc.data.lead() whose.Visible = leader ~= nil and tonumber(leader) ~= lp.UserId end
	sc.step = function(_: number, now: number) tick(now) move(now) end
	sc.next = function(): number return 0.01 end
	sc.close = function()
		for _, c in conns do c:Disconnect() end
		f.Name = "Foi"
		for _, a in ans do a:untrack() a:destroy() end
		g:Destroy()
	end
	Sfx.play("open", 0.02, 0.8, 0.9)
	return sc
end
SHOW.eventEnd = function(m: any, _: number): Show
	local ev = W.Events[m.id]
	local o = ev.options[m.i or 1]
	local good = m.good ~= false
	local g, f, move, ans = eventBox(m)
	f.Position = UDim2.new(f.Position.X.Scale, f.Position.X.Offset, 0, f.Position.Y.Offset)
	UI.label(f, Text.pick(if good then o.good else o.bad or o.good), { Name = "Conta", Size = UDim2.new(1, -204, 0, 66), Position = UDim2.fromOffset(194, 36), Font = SERIF, TextSize = 16, TextColor3 = if good then WHITE else RED, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3 })
	local row = UI.frame(f, { Size = UDim2.new(1, -204, 0, 44), Position = UDim2.new(0, 194, 1, -54), BackgroundTransparency = 1, ZIndex = 3 })
	UI.new("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	local function chip(icon: string, text: string, color: Color3)
		local c = UI.frame(row, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = T.panel2, ZIndex = 4 })
		UI.px(c, color, 2, 5)
		Icons.put(c, icon, 24, UDim2.fromOffset(6, 5), 5)
		-- a folga da direita é do texto: na caixa, ela empurraria a borda para dentro
		local l = UI.label(c, text, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(if text ~= "" then 35 else 30, 0), Font = T.fontBold, TextSize = 13, TextWrapped = false, ZIndex = 5 })
		UI.new("UIPadding", l, { PaddingRight = UDim.new(0, if text ~= "" then 9 else 6) })
		pop(c, 1.5, 0.22)
	end
	-- o que veio: Lembranças novas (lista de ids, em got ou got.keeps), e a vida, o AP e o Overdrive que a escolha promete
	local got = if type(m.got) == "table" then m.got elseif good then { heal = o.act == "heal" and o.amount or nil, ap = o.act == "spark" and o.ap or nil, over = o.act == "spark" and o.over or nil, door = o.act == "door" } else {}
	local list = got.keeps or got
	local n = 0
	for _, id in list do
		local k = type(id) == "string" and Keeps.Items[id]
		if k then n += 1 chip(k.icon, if n <= 1 or #list == 1 then Text.pick(k.name) else "", k.color) end
	end
	if got.heal then chip("heart", ("+%d%%"):format(got.heal * 100 + 0.5), T.good) end
	if got.ap then chip("overdrive", ("+%d AP"):format(got.ap), T.accent) end
	if got.door then chip("well", L("+1 porta", "+1 door"), GOLD) end
	if not good then chip("star", "Elite!", RED) end
	Combat.wellBoost({ heal = got.heal, ap = got.ap, over = got.over, life = m.life })
	Sfx.play(if good then "good" else "growl", 0.02, 1, if good then 1 else 0.7)
	if not good then Combat.thump(1.2) end
	Combat.wellPose(if good then "victory" else "idle")
	local born = os.clock()
	local sc: Show = { s = "eventEnd", gui = g, data = m } :: any
	sc.step = function(_: number, now: number) move(now) if now - born > (if good then 2.1 else 1.9) then finish(sc) end end
	sc.close = function()
		UI.leave(f, -220, 0.2)
		f.Visible = false
		for _, a in ans do a:untrack() end
		task.delay(0.26, function() for _, a in ans do a:destroy() end g:Destroy() end)
	end
	return sc
end

-- ===== o fim =====
local function time(sec: number): string return ("%d:%02d"):format(sec // 60, sec % 60) end
local over: ScreenGui? = nil
local function back(again: boolean)
	local g, data = over, last
	if not g or not data then return end
	over, last = nil, nil
	Sfx.play(if again then "good" else "close")
	data.again = again or nil
	Combat.wellLeave(function()
		g:Destroy()
		if lp:GetAttribute("Dialog") == "Well" then lp:SetAttribute("Dialog", nil) end
		for _, fn in backs do task.spawn(function() local ok, e = pcall(fn, data.how, data) if not ok then warn("[Well] " .. tostring(e)) end end) end
	end)
end
local function openOver(m: any)
	clearAll()
	if over then over:Destroy() end
	last = m
	local g = gui("WellOver", 60)
	over = g
	lp:SetAttribute("Dialog", "Well")
	Combat.wellHud(false)
	local fell = m.how == "fell"
	local paid, lost = m.paid or EMPTY, m.lost or EMPTY
	local lostGold = lost.gold or 0
	local st = Doors.stage(math.max(1, m.n or 1))
	local veil = UI.frame(g, { Name = "Veu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = if fell then st.dark else rgb(24, 34, 58), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.3, { BackgroundTransparency = 0.25 })
	local f = UI.panel(g, { Name = "Fim", Size = UDim2.fromOffset(540, 300), AnchorPoint = HALF, Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.bg, ZIndex = 2 })
	UI.tint(f, if m.record then GOLD elseif fell then st.glow else T.edge)
	UI.enter(f, UDim2.fromOffset(0, if fell then -380 else 380), "open", 0.34)
	local pad = math.max(0, UI.topbar(g) + 6 - (UI.view(g).X - 540) / 2) -- o título foge dos botões do Roblox
	say(f, if fell then L("O POÇO CUSPIU VOCÊ", "THE WELL SPAT YOU OUT") elseif m.how == "rope" then L("VOCÊ SUBIU COM O BOLO", "YOU CLIMBED OUT WITH THE POT") else L("FIM DA DESCIDA", "END OF THE DIVE"), 18, UDim2.fromOffset(pad, 10), UDim2.new(1, -pad, 0, 26), 3, { Font = T.fontPixel, TextColor3 = if fell then st.glow:Lerp(WHITE, 0.3) else GOLD, TextWrapped = false })
	-- esquerda: o fundo desta vez
	local left = UI.frame(f, { Name = "Fundo", Size = UDim2.fromOffset(170, 132), Position = UDim2.fromOffset(14, 42), BackgroundColor3 = T.panel, ZIndex = 3 })
	UI.px(left, T.line, 2, 4)
	say(left, L("Fundo desta vez", "Floor reached"), 13, UDim2.fromOffset(4, 6), UDim2.new(1, -8, 0, 18), 4, { TextColor3 = T.dim, TextWrapped = false })
	local num = say(left, "0", 58, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 62), 4, { Name = "Andar", Own = true, Font = T.fontPixel, TextColor3 = WHITE, TextWrapped = false })
	local rec = say(left, if m.record then L("NOVO RECORDE!", "NEW RECORD!") else L("Seu fundo: ", "Your deepest: ") .. (m.best or m.n or 0), if m.record then 16 else 13, UDim2.fromOffset(4, 98), UDim2.new(1, -8, 0, 24), 4, { Name = "Recorde", Font = T.fontBold, TextColor3 = if m.record then GOLD else T.dim, TextWrapped = false, Visible = not m.record })
	-- direita: o bolo sendo contado
	local right = UI.frame(f, { Name = "Bolo", Size = UDim2.fromOffset(330, 132), Position = UDim2.fromOffset(196, 42), BackgroundColor3 = T.panel, ZIndex = 3 })
	UI.px(right, T.line, 2, 4)
	local sack = UI.frame(right, { Name = "Trouxa", Size = UDim2.fromOffset(76, 76), AnchorPoint = HALF, Position = UDim2.fromOffset(52, 48), BackgroundTransparency = 1, ZIndex = 4 })
	Icons.put(sack, "sack", 76, UDim2.new(), 4)
	local ss = UI.new("UIScale", sack, { Scale = 0.6 })
	local gold = UI.label(right, "0", { Name = "Ouro", Own = true, Size = UDim2.new(1, -110, 0, 44), Position = UDim2.fromOffset(102, 8), Font = T.fontBold, TextSize = 38, TextColor3 = GOLD, TextWrapped = false, ZIndex = 5 })
	local stay = UI.label(right, L(("%d ficou no poço"):format(lostGold), ("%d stayed in the well"):format(lostGold)), { Name = "Ficou", Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(104, 52), Font = T.fontBold, TextSize = 13, TextColor3 = RED, TextWrapped = false, ZIndex = 5, Visible = false })
	local row = UI.frame(right, { Name = "Resto", Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 1, -38), BackgroundTransparency = 1, ZIndex = 4 })
	UI.new("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	local k = 0
	local function small(icon: string, text: string)
		k += 1
		Icons.put(row, if Icons.has(icon) then icon else "star", 18, UDim2.new(), 5).LayoutOrder = k * 2
		UI.label(row, text, { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Font = T.fontBold, TextSize = 13, TextWrapped = false, LayoutOrder = k * 2 + 1, ZIndex = 5 })
	end
	if (paid.seals or 0) > 0 then small("seal", "+" .. paid.seals) end
	for el, n in paid.mats or {} do if n > 0 and k < 4 then small(el, "+" .. n) end end
	small("clock", time(math.floor(m.secs or 0)))
	if (m.xp or 0) > 0 then small("star", "+" .. m.xp .. " XP") end
	-- a primeira vez em cada fundo
	local firsts = table.clone(m.firsts or {})
	if m.keep and m.keep.ready then table.insert(firsts, 1, { keep = true }) end -- a descida também conta para a próxima Lembrança do mapa
	local shelf = UI.frame(f, { Name = "Primeiras", Size = UDim2.new(1, -28, 0, 42), Position = UDim2.fromOffset(14, 182), BackgroundTransparency = 1, ZIndex = 3 })
	UI.new("UIListLayout", shelf, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	local chips = {}
	for i, e in firsts do
		if i > 3 then break end
		local each = math.min(3, #firsts)
		local c = UI.frame(shelf, { Name = "Primeira", Size = UDim2.fromOffset(if each == 1 then 330 else (512 - (each - 1) * 8) // each, 42), BackgroundColor3 = rgb(66, 48, 22), ZIndex = 4, LayoutOrder = i })
		UI.px(c, GOLD, 2, 5)
		Icons.put(c, if e.keep then "k_echo" elseif e.seals then "seal" else "gift", 26, UDim2.fromOffset(8, 8), 5)
		local item = e.id and (Cosmetics.Items :: any)[e.id]
		UI.label(c, if e.keep then L("O vale lembrou de algo", "The vale remembered") else L("1ª vez no andar ", "First time on floor ") .. e.at, { Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(37, 4), TextSize = 11, TextColor3 = T.dim, TextWrapped = false, ZIndex = 5 })
		UI.label(c, if e.keep then L("Escolha lá em cima", "Pick it up top") elseif e.seals then L(("+%d Selo"):format(e.seals), ("+%d Seal"):format(e.seals)) elseif item then Text.pick(item.name) else L("Visual novo", "New look"), { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(37, 19), Font = T.fontBold, TextSize = 12, TextColor3 = GOLD, TextWrapped = false, ZIndex = 5 })
		c.Visible = false
		chips[i] = c
	end
	if #firsts == 0 then say(shelf, if fell then L("O bolo caiu, o XP não. Tenta outra vez?", "The pot fell, the XP didn't. Another go?") else L("O poço ainda está roncando.", "The well is still snoring."), 14, UDim2.new(), UDim2.fromScale(1, 1), 4, { Font = SERIF, TextColor3 = T.dim }) end
	-- os dois caminhos
	local b1 = UI.button(f, L("Descer de novo", "Go down again"), function() back(true) end, { Name = "Descer", Size = UDim2.fromOffset(250, 48), Position = UDim2.fromOffset(276, 240), TextSize = 17, ZIndex = 3 })
	UI.main(b1)
	b1:SetAttribute("PadFirst", true)
	UI.button(f, L("Voltar", "Back"), function() back(false) end, { Name = "Voltar", Size = UDim2.fromOffset(250, 48), Position = UDim2.fromOffset(14, 240), TextSize = 15, ZIndex = 3 })
	local conns = {}
	local born = os.clock()
	table.insert(conns, Input.onPressed("Confirm", function() if over == g and os.clock() - born > 0.8 then local on = GuiService.SelectedObject back(not (on and on.Name == "Voltar")) end end)) -- no controle o A vale o botão em foco
	table.insert(conns, Input.onPressed("Cancel", function() if over == g and os.clock() - born > 0.8 then back(false) end end))
	-- a conta: 0,4 s andar, depois o bolo cheio; na queda metade se solta e pinga no poço; por fim o recorde
	local n, all = math.max(0, m.n or 0), (paid.gold or 0) + lostGold
	local step, drip, party, count = -1, false, false, -1
	table.insert(conns, RunService.RenderStepped:Connect(function()
		local t = os.clock() - born
		local a = math.clamp((t - 0.35) / 0.6, 0, 1)
		local at = math.floor(n * a + 0.001)
		if at ~= step then step = at num.Text = tostring(at) if at > 0 then Sfx.play("note", 0, 0.45, degree(at)) end end
		local b = math.clamp((t - 0.9) / 0.6, 0, 1)
		local loss = if lostGold > 0 then math.clamp((t - 1.75) / 0.6, 0, 1) else 0
		local cur = math.floor(all * b - lostGold * loss + 0.5)
		if cur ~= count then
			count = cur
			gold.Text = tostring(cur)
			ss.Scale = sackSize(cur) / 80
		end
		if not calm() and t < 2.6 then sack.Rotation = math.sin(t * 40) * (if b > 0 and b < 1 then 5 elseif loss > 0 and loss < 1 then 9 else 0) end
		if lostGold > 0 and t > 1.75 and not drip then
			drip = true
			stay.Visible = true
			pop(stay, 1.3, 0.2)
			Sfx.play("break_", 0.02, 0.8, 0.8)
			for i = 1, if less() then 4 else 10 do
				local c = UI.frame(right, { Name = "Pinga", Size = UDim2.fromOffset(16, 16), AnchorPoint = HALF, Position = UDim2.fromOffset(30 + (i * 17) % 46, 62), BackgroundTransparency = 1, ZIndex = 12 })
				Icons.put(c, "coin", 16, UDim2.new(), 12)
				task.delay(i * 0.05, function()
					if not c.Parent then return end
					UI.tween(c, 0.5, { Position = c.Position + UDim2.fromOffset((i % 3 - 1) * 14, 250), Rotation = 200 }).Completed:Once(function() c:Destroy() end)
					Sfx.play("note", 0, 0.3, StepArt.tone(72 - i * 2))
				end)
			end
		end
		if t > (if lostGold > 0 then 2.5 else 1.6) and not party then
			party = true
			sack.Rotation = 0
			if m.record then
				rec.Visible = true
				pop(rec, 2, 0.24)
				pop(num, 1.5, 0.3)
				spill(f, UDim2.fromOffset(99, 100), GOLD, 26, 130)
				for i = 0, 4 do task.delay(i * 0.09, function() if over == g then Sfx.play("note", 0, 0.7, StepArt.tone(({ 67, 72, 76, 79, 84 })[i + 1])) end end) end
				Sfx.play("perfect", 0.02, 0.7)
			end
			for i, c in chips do
				task.delay(0.25 + i * 0.22, function()
					if over ~= g then return end
					c.Visible = true
					pop(c, 0.5, 0.24)
					Sfx.play("reveal", 0.01, 0.7, 0.9 + i * 0.14)
				end)
			end
		end
	end))
	g.Destroying:Once(function() for _, c in conns do c:Disconnect() end end)
	Sfx.play(if fell then "bad" else "good", 0.02, 0.8, if fell then 0.8 else 1)
end

-- ===== o que chega do servidor =====
local ON: { [string]: (any) -> () } = {}
ON.ask = openAsk
ON.jump = function(m: any)
	shutAsk()
	-- a queda é da Vila. O painel ou a arena da descida anterior saem agora
	if over then over:Destroy() over, last = nil, nil if lp:GetAttribute("Dialog") == "Well" then lp:SetAttribute("Dialog", nil) end end
	clearAll()
	if Combat.wellHolding() then Combat.wellLeave() end
	down, leader = true, m.leader
end
ON.floor = function(m: any)
	down, floorN, pot = true, m.n, m.pot or pot
	clearScenes(true)
	if m.kind == "event" then arrive(m) return end
	-- numa luta, o número bate quando a arena aparece; se ela demorar, bate assim mesmo
	local e = { m = m, at = os.clock() }
	waiting = e
	task.delay(1.2, function() if waiting == e and Combat.wellHolding() then arrive(m) end end)
end
ON.clear, ON.pick, ON.land, ON.eventEnd = push, push, push, push
-- a mesma escolha mandada de novo (quem liderava saiu) só troca quem escolhe
local function ask2(m: any)
	leader = m.leader or leader
	local sc = now_
	if sc and sc.s == m.s and sc.data.n == m.n and sc.data.lead then sc.data.lead() return end
	for _, e in queue do if e.m.s == m.s then e.m, e.at = m, os.clock() return end end
	push(m)
end
ON.doors, ON.event = ask2, ask2
ON.picked = function(m: any)
	local sc = now_
	if sc and sc.s == "pick" and sc.data.who then sc.data.who(m.who, m.id) end
	for _, e in queue do if e.m.s == "pick" then e.m.early = e.m.early or {} table.insert(e.m.early, m) end end
end
ON.hint = function(m: any)
	local sc = now_
	if sc and sc.s == "doors" and sc.data.hint then sc.data.hint(m.who, m.i or 0) end
	for _, e in queue do if e.m.s == "doors" then e.m.early = e.m.early or {} table.insert(e.m.early, m) end end
end
-- alguém do grupo subiu sozinho: a mãozinha dele some, e quem ficou fica sabendo
ON.up = function(m: any)
	local sc = now_
	if sc then for _, o in sc.gui:GetDescendants() do if o.Name == "Mao_" .. tostring(m.who) then o:Destroy() end end end
	UI.toast(nameOf(m.who) .. L(" subiu com o bolo!", " climbed out with the pot!"), T.good)
	Sfx.play("dodge", 0.02, 0.5, 0.8)
end
ON.go = function(m: any)
	local sc = now_
	local from: Vector2? = nil
	local up = m.rope == true
	table.clear(queue)
	if sc and sc.s == "doors" and sc.data.go then from = sc.data.go(m) end
	if dive then dive.kill() end
	local d: Doors.Dive
	if up then
		Sfx.play("dodge", 0.02, 1, 0.6) Sfx.play("open", 0.02, 0.8, 0.7)
		for i = 0, 7 do task.delay(i * 0.13, function() if dive == d then Sfx.play("note", 0, 0.5, StepArt.tone(60 + MAJOR[i % 7 + 1] + 12 * (i // 7))) end end) end
	else
		Sfx.play("break_", 0.02, 0.9, 0.5) Sfx.play("rumble", 0.02, 0.9, 1.2)
		task.delay(0.15, function() if dive == d then Sfx.play("dodge", 0.02, 1, 0.45) end end)
	end
	d = Doors.dive(m.n or floorN, up, from, calm(), less())
	dive = d
	-- a tampa cresce antes de a escolha sumir atrás dela
	task.delay(0.33, function() if now_ == sc then clearScenes() end end)
	-- garantia: o servidor não disse mais nada, a tela não fica tapada
	task.delay(W.Dive + 3, function() if dive == d then dive = nil d.open() end end)
end
ON.over = function(m: any)
	waiting = nil
	-- na corda, o painel espera o céu tomar a tela; na queda, a pessoa vê que caiu
	local d = dive
	local wait = if d and d.up then math.max(0, W.Dive - (os.clock() - d.born)) elseif m.how == "fell" then 0.5 else 0
	last = m
	task.delay(wait, function()
		if last ~= m then return end
		if d and dive == d then dive = nil d.open() end
		if (m.n or 0) < 1 and not Combat.wellHolding() then last = nil clearAll() return end -- acabou ainda na queda: não há andar para mostrar
		openOver(m)
	end)
end
local function hear(m: any)
	if type(m) ~= "table" then return end
	local fn = ON[m.s]
	if fn then fn(m) end
end
-- mãozinhas e escolhas que chegaram enquanto a tela anterior ainda estava de pé
local function early(sc: Show)
	local list = sc.data.early
	if not list then return end
	sc.data.early = nil
	for _, m in list do if sc.s == "doors" then sc.data.hint(m.who, m.i or 0) elseif sc.s == "pick" then sc.data.who(m.who, m.id) end end
end

function M.busy(): boolean return now_ ~= nil or #queue > 0 or over ~= nil or last ~= nil or dive ~= nil end
-- para os testes
function M.peek(): any return { now = now_, queue = queue, dive = dive, slam = slam, shout = shout, ask = ask, over = over, down = down, n = floorN, pot = pot, waiting = waiting } end

function M.start()
	Combat.wellBusy = M.busy
	Combat.onWell = function(well: any, els: any)
		down, floorN = true, well.n
		clearScenes(true)
		local e = waiting
		local st = Combat.peek().state
		band(els, e and e.m.prize, if st then #st.others else 0)
		if e then
			-- na primeira luta a cortina ainda está abrindo
			local first = dive == nil
			task.delay(if first then 0.22 else 0, function() if waiting == e then arrive(e.m) end end)
		elseif dive then local d = dive dive = nil d.open() end
	end
	Net.on("Well", hear)
	Net.on("CombatStarted", function(info: any)
		if info.watch or info.well then return end
		-- outra luta começou por cima: o Poço sai inteiro da frente
		shutAsk()
		last = nil
		if over then over:Destroy() over = nil if lp:GetAttribute("Dialog") == "Well" then lp:SetAttribute("Dialog", nil) end end
		clearAll()
	end)
	local lone = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local sc = now_
		if sc then
			early(sc)
			if sc.step then sc.step(dt, os.clock()) end
		end
		-- o grupo só se conhece quando o primeiro estado da luta chega: a faixa desce para baixo da lista
		local s = strip
		if s then
			local st = Combat.peek().state
			if not s.els.root or not s.els.root.Parent or Combat.wellHolding() then strip = nil
			elseif st and #st.others ~= s.others then band(s.els, s.prize, #st.others) end
		end
		-- o servidor tirou a pessoa do Poço e não mandou painel: nada fica na tela
		if (down or now_) and lp:GetAttribute("InWell") == nil and not over and not last and Combat.wellHolding() then
			lone += dt
			if lone > 3 then lone = 0 clearAll() Combat.wellLeave() end
		else lone = 0 end
	end)
end
return M
