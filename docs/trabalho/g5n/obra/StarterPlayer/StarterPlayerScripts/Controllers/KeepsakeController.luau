--!strict
-- Lembranças (Configs/Keepsakes): a escolha de uma entre três e a tira na beira direita do mapa, com as que a pessoa leva e a conta até a próxima.
-- Quem sorteia, guarda e apaga é o servidor (Plugins/KeepsakeService). O que elas fazem na luta é desenhado em CombatController.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Icons = require(Lib.Icons)
local Sfx = require(Lib.Sfx)
local Input = require(Lib.Input)
local K = require(RS.Shared.Configs.Keepsakes)
local R = require(RS.Shared.Logic.KeepsakeRules)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local T = UI.T
local lp = Players.LocalPlayer
local M = {}
local SERIF = Enum.Font.Merriweather
local MID = Enum.TextXAlignment.Center
local WHITE = Color3.new(1, 1, 1)
local CW, CH, GAP = 178, 214, 14 -- a carta da escolha
local PLATE, STEP = 32, 36 -- a tira da direita
local WAIT = 3 -- segundos: a resposta do servidor ainda não chegou, não abre a mesma escolha de novo
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- ===== A escolha =====
local win: ScreenGui? = nil
local sent = -math.huge
local function shut()
	local g = win
	if not g then return end
	win = nil
	lp:SetAttribute("Dialog", nil)
	g:Destroy()
end
-- faíscas da cor dela que saem da carta escolhida
local function spray(g: Instance, at: UDim2, color: Color3)
	if Data.settings().reducedFlash == true then return end
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2 + math.random() * 0.3
		local far = 90 + math.random() * 90
		local f = UI.frame(g, { Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = at, BackgroundColor3 = if i % 3 == 0 then WHITE else color, ZIndex = 8 })
		UI.tween(f, 0.5, { Position = at + UDim2.fromOffset(math.cos(a) * far, math.sin(a) * far), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 })
	end
end
-- own = a escolha de outro lugar (o Poço): título, frase, o que fazer com a escolhida e para onde ela voa. Sem ele, é a do mapa
-- done = o que vem depois que a janela sai
type Own = { title: string, sub: string, take: (string) -> (), goal: Vector2?, done: (() -> ())? }
local function deal(offer: { string }, have: { string }, own: Own?)
	local g = UI.gui("Keepsakes", 45)
	win = g
	UI.scaleToFit(g, 820, 400)
	lp:SetAttribute("Dialog", true) -- a escolha é a dona da tela: sem Menu, sem aviso do mapa, sem balão
	local veil = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.25, { BackgroundTransparency = 0.3 })
	local W = #offer * CW + (#offer - 1) * GAP
	local hold = UI.frame(g, { Size = UDim2.fromOffset(W, CH + 96), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 4), BackgroundTransparency = 1, ZIndex = 2 })
	local title = UI.label(hold, if own then own.title else L("O vale lembrou de algo", "The vale remembered something"), { Size = UDim2.new(1, 0, 0, 28), Font = SERIF, TextSize = 24, TextColor3 = T.accent, TextXAlignment = MID, TextWrapped = false, TextStrokeTransparency = 0.4, ZIndex = 3 })
	local sub = UI.label(hold, if own then own.sub else L("Escolha uma. Ela luta com você até o próximo Chefe cair.", "Pick one. It fights with you until the next Boss falls."), { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 30), TextSize = 13, TextXAlignment = MID, TextWrapped = false, TextStrokeTransparency = 0.6, ZIndex = 3 })
	UI.enter(title, UDim2.fromOffset(0, -18), "open") UI.enter(sub, UDim2.fromOffset(0, -18))
	local cards: { { b: TextButton, glow: Frame, pop: UIScale } } = {}
	local taken = false
	local conns: { RBXScriptConnection } = {}
	local function take(i: number)
		local id, c = offer[i], cards[i]
		if taken or not c then return end
		taken = true
		if own then own.take(id) else sent = os.clock() Net.fire("KeepsakePick", id) end
		local item = K.Items[id]
		Sfx.play("perfect") Sfx.play("good", 0.02, 0.8)
		UI.gold(c.b, true)
		c.b.ZIndex = 9
		UI.tween(c.pop, 0.2, { Scale = 1.1 }, Enum.EasingStyle.Back)
		spray(hold, c.b.Position, item.color)
		for k, o in cards do
			if k == i then continue end
			UI.leave(o.b, 60, 0.22)
			o.b.Visible = false
		end
		-- a escolhida encolhe e vai para a tira da direita, onde ela mora
		task.delay(0.62, function()
			if win ~= g then return end
			UI.leave(title, -14) UI.leave(sub, -14) title.Visible = false sub.Visible = false
			UI.tween(veil, 0.3, { BackgroundTransparency = 1 })
			local v = UI.view(g)
			UI.tween(c.pop, 0.3, { Scale = 0.12 })
			local goal = own and own.goal or Vector2.new(v.X - 30, 76 + #have * STEP)
			UI.tween(c.b, 0.3, { Position = UDim2.fromOffset(W / 2 + goal.X - v.X / 2, (CH + 96) / 2 + goal.Y - v.Y / 2) })
			Sfx.play("dodge", 0.04, 0.6, 1.2)
			task.delay(0.31, function() if win == g then shut() if own and own.done then own.done() end end end)
		end)
	end
	for i, id in offer do
		local k = K.Items[id]
		local home = UDim2.fromOffset((i - 1) * (CW + GAP) + CW / 2, 58 + CH / 2)
		local b = UI.button(hold, "", function() take(i) end, { Size = UDim2.fromOffset(CW, CH), AnchorPoint = Vector2.new(0.5, 0.5), Position = home, BackgroundColor3 = k.color:Lerp(T.bg, 0.84), ZIndex = 3 })
		if i == math.ceil(#offer / 2) then b:SetAttribute("PadFirst", true) end
		local glow = UI.frame(b, { Size = UDim2.fromOffset(84, 84), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 58), BackgroundColor3 = k.color:Lerp(T.ink, 0.62), ZIndex = 4 })
		UI.px(glow, k.color:Lerp(T.ink, 0.25), 3)
		local pic = UI.frame(b, { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 58), BackgroundTransparency = 1, ZIndex = 5 })
		Icons.put(pic, k.icon, 60, UDim2.new(), 5)
		UI.label(b, Text.pick(k.name), { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 106), Font = T.fontBold, TextSize = 16, TextColor3 = k.color:Lerp(WHITE, 0.35), TextXAlignment = MID, TextWrapped = false, ZIndex = 5 })
		UI.label(b, Text.pick(k.desc), { Size = UDim2.new(1, -18, 0, 48), Position = UDim2.fromOffset(9, 128), TextSize = 13, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 })
		UI.label(b, Text.pick(k.mem), { Size = UDim2.new(1, -18, 0, 30), Position = UDim2.fromOffset(9, 177), Font = SERIF, TextSize = 11, TextColor3 = T.dim, TextXAlignment = MID, ZIndex = 5 })
		if Input.mode() == "keys" then UI.label(b, tostring(i), { Size = UDim2.fromOffset(20, 16), Position = UDim2.fromOffset(8, 7), Font = T.fontBold, TextSize = 13, TextColor3 = T.dim, TextWrapped = false, ZIndex = 5 }) end
		cards[i] = { b = b, glow = glow, pop = UI.new("UIScale", b, { Scale = 1 }) :: UIScale }
		table.insert(conns, Input.onPressed("Slot" .. i, function() if win == g then take(i) end end))
		-- chega de baixo, torta, uma de cada vez; pousou, o desenho dá um salto
		b.Visible = false
		task.delay(0.12 + i * 0.1, function()
			if not b.Parent then return end
			b.Visible = true
			b.Rotation = (i - (#offer + 1) / 2) * 7
			b.Position = home + UDim2.fromOffset(0, 320)
			UI.tween(b, 0.32, { Position = home, Rotation = 0 }, Enum.EasingStyle.Back)
			Sfx.play("open", 0.02, 0.7, 0.95 + i * 0.1)
			local up = UI.new("UIScale", pic, { Scale = 0.3 }) :: UIScale
			task.wait(0.24)
			if pic.Parent then UI.tween(up, 0.24, { Scale = 1 }, Enum.EasingStyle.Back) Sfx.play("reveal", 0.01, 0.5, 0.8 + i * 0.16) end
		end)
	end
	if #have > 0 then
		local row = UI.frame(hold, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, CH + 72), BackgroundTransparency = 1, ZIndex = 3 })
		UI.new("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
		UI.label(row, L("Você já leva", "You already carry"), { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextSize = 12, TextColor3 = T.dim, TextWrapped = false, ZIndex = 3 })
		for i, id in have do Icons.put(row, K.Items[id].icon, 20, UDim2.new(), 4).LayoutOrder = i end
	end
	table.insert(conns, RunService.RenderStepped:Connect(function()
		for i, c in cards do c.glow.Rotation = math.sin(os.clock() * 1.6 + i) * 3 end
	end))
	g.Destroying:Once(function() for _, c in conns do c:Disconnect() end end)
end

-- ===== A tira =====
local side: TextButton
local info: Frame? = nil
local drawn: { string } = {}
local key = ""
local first = true
local function plate(i: number, color: Color3): Frame
	local f = UI.frame(side, { Name = "Plate", Size = UDim2.fromOffset(PLATE, PLATE), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -PLATE / 2 - 2, 0, (i - 1) * STEP + PLATE / 2 + 2), BackgroundColor3 = color:Lerp(T.ink, 0.72), ZIndex = 2 })
	UI.px(f, color:Lerp(T.ink, 0.15), 2, 5)
	return f
end
-- a que se foi: a perdida escurece e cai; a que o Chefe levou sobe em luz
local function gone(id: string, i: number, lost: boolean)
	local item = K.Items[id]
	local p = plate(i, item.color)
	Icons.put(p, item.icon, 22, UDim2.new(0.5, -11, 0.5, -11), 6)
	p.ZIndex = 4
	task.delay(if lost then 0.3 else 0.2 + i * 0.12, function()
		if not p.Parent then return end
		Sfx.play(if lost then "close" else "reveal", 0.02, 0.6, if lost then 0.8 else 0.8 + i * 0.12)
		if lost then UI.tint(p, T.line, 0.2) p.BackgroundColor3 = T.ink end
		UI.leave(p, if lost then 46 else -70, 0.5)
		p:Destroy()
	end)
end
local function slot(): any local s = Data.slot() return if s and s.keep then s else nil end
local function drawSide(st: R.State)
	local now = table.concat(st.have, ",") .. "|" .. st.wins .. "|" .. #st.offer
	if now == key then return end
	key = now
	for _, f in side:GetChildren() do if f.Name == "Plate" then f:Destroy() end end
	-- as que sumiram desde a última vez que a tira apareceu
	local left = {}
	for i, id in drawn do if not table.find(st.have, id) then table.insert(left, { id, i }) end end
	for _, e in left do if not first then gone(e[1], e[2], #left == 1 and #st.have > 0 or #drawn == 1 and st.wins > 0) end end
	for i, id in st.have do
		local item = K.Items[id]
		local p = plate(i, item.color)
		Icons.put(p, item.icon, 22, UDim2.new(0.5, -11, 0.5, -11), 6)
		if not first and not table.find(drawn, id) then
			local pop = UI.new("UIScale", p, { Scale = 1.9 }) :: UIScale
			UI.tint(p, T.accent) UI.tint(p, item.color:Lerp(T.ink, 0.15), 1.6)
			UI.tween(pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local n = #st.have
	if not R.full(st) then
		-- a próxima: um quadro que enche a cada vitória
		local p = plate(n + 1, T.edge)
		local need = R.need(st)
		local frac = math.clamp(st.wins / need, 0, 1)
		local fill = UI.frame(p, { Size = UDim2.new(1, -4, 0, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -2), BackgroundColor3 = T.accent, BackgroundTransparency = 0.45, ZIndex = 3 })
		UI.tween(fill, if first then 0 else 0.5, { Size = UDim2.new(1, -4, frac, if frac > 0 then -4 * frac else 0) })
		UI.label(p, "?", { Size = UDim2.fromScale(1, 1), Font = T.fontPixel, TextSize = 16, TextColor3 = T.text, TextXAlignment = MID, ZIndex = 6 })
		n += 1
	end
	side.Size = UDim2.fromOffset(44, n * STEP + 4)
	drawn = table.clone(st.have)
	first = false
end
-- tocar na tira abre o que cada uma faz
local function closeInfo()
	local f = info
	if not f then return end
	info = nil
	UI.leave(f, UDim2.fromOffset(30, 0), nil, "close")
	f:Destroy()
end
local function openInfo(g: ScreenGui)
	if info then closeInfo() return end
	local s = slot()
	if not s then return end
	local st: R.State = s.keep
	local rows = math.max(1, #st.have)
	local f = UI.panel(g, { Size = UDim2.fromOffset(312, 58 + rows * 44), Position = UDim2.new(1, -368, 0, 60), Active = true, ZIndex = 6 })
	info = f
	UI.label(f, L("Suas lembranças", "Your keepsakes"), { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 7), Font = T.fontBold, TextSize = 15, TextColor3 = T.accent, TextWrapped = false, ZIndex = 7 })
	for i, id in st.have do
		local k = K.Items[id]
		Icons.put(f, k.icon, 26, UDim2.fromOffset(12, 34 + (i - 1) * 44), 7)
		UI.label(f, Text.pick(k.name), { Size = UDim2.new(1, -60, 0, 16), Position = UDim2.fromOffset(48, 30 + (i - 1) * 44), Font = T.fontBold, TextSize = 13, TextColor3 = k.color:Lerp(WHITE, 0.3), TextWrapped = false, ZIndex = 7 })
		UI.label(f, Text.pick(k.desc), { Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(48, 46 + (i - 1) * 44), TextSize = 11, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 7 })
	end
	if #st.have == 0 then UI.label(f, L("Nenhuma ainda. Cada uma é um poder para a luta.", "None yet. Each one is a power for your fights."), { Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 32), TextSize = 13, ZIndex = 7 }) end
	local miss = R.need(st) - st.wins
	UI.label(f, if R.full(st) then L("Mãos cheias. Leve tudo ao Chefe!", "Hands full. Take them to the Boss!") elseif miss == 1 then L("Falta 1 vitória para a próxima.", "1 more win for the next one.") else L(("Faltam %d vitórias para a próxima."):format(miss), ("%d more wins for the next one."):format(miss)),
		{ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 1, -24), TextSize = 12, TextColor3 = T.dim, TextWrapped = false, ZIndex = 7 })
	UI.enter(f, UDim2.fromOffset(40, 0), "open")
	task.delay(9, function() if info == f then closeInfo() end end)
end

function M.start()
	local g = UI.gui("KeepsakeSide", 6)
	UI.scaleToFit(g, 820, 400)
	side = UI.new("TextButton", g, { Name = "Keepsakes", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -52, 0, 60), Visible = false, Selectable = false })
	side.Activated:Connect(function() Sfx.play("click", 0.05) openInfo(g) end)
	local at, away = UDim2.new(1, -52, 0, 60), UDim2.fromOffset(70, 0)
	local free = 0 -- desde quando a tela está livre
	-- quem esquece uma chave ligada no meio (luta que começa por cima) fecha a janela; ela volta depois
	lp:GetAttributeChangedSignal("InBattle"):Connect(function() if lp:GetAttribute("InBattle") and win then shut() end end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local s = slot()
			local on = s ~= nil and Flags.isOn("Keepsakes") and s.tutorialDone == true
			local clear = on and not Interact.blocked() and lp:GetAttribute("Cinema") == nil
			free = if clear then free + 0.2 else 0
			-- a tira só existe depois da primeira vitória: antes disso ela não diria nada
			local st: R.State? = if s then s.keep else nil
			local seen = st ~= nil and (st.picks > 0 or st.wins > 0 or #st.have > 0 or #st.offer > 0)
			UI.show(side, clear and seen, at, away, lp:GetAttribute("InBattle") ~= nil)
			if not clear and info then closeInfo() end
			if win and not win.Parent then win = nil end -- a janela sumiu por fora: a escolha não pode ficar presa
			if clear and seen and st then drawSide(st) end
			if clear and st and #st.offer > 0 and not win and free >= 0.7 and os.clock() - sent > WAIT and lp:GetAttribute("Telling") == nil and (tonumber(lp:GetAttribute("HapEnd")) or 0) < os.clock() then deal(table.clone(st.offer), table.clone(st.have)) end
		end
	end)
	Net.on("KeepsakeGot", function() sent = -math.huge end)
end
-- para os testes e para quem precisa saber se a escolha está na tela
function M.open(): boolean return win ~= nil end
-- a mesma escolha para as Lembranças da descida (Controllers/WellController)
M.deal, M.shut = deal, shut
-- há uma escolha do mapa na mesa e a pessoa quer voltar já para a luta (ResultPanel, depois de cair para um Chefe): escolhe agora e depois segue. false = não há
function M.before(done: () -> ()): boolean
	local s = slot()
	local st: R.State? = if s then s.keep else nil
	if not st or #st.offer == 0 or win or not Flags.isOn("Keepsakes") then return false end
	deal(table.clone(st.offer), table.clone(st.have), {
		title = L("O vale lembrou de algo", "The vale remembered something"), sub = L("Escolha uma. Ela já entra nesta tentativa.", "Pick one. It joins this very try."),
		take = function(id: string) sent = os.clock() Net.fire("KeepsakePick", id) end, done = done,
	})
	return true
end
return M
