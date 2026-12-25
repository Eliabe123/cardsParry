--!strict
-- Componentes de interface em Instance pura. Toque primeiro: nenhum botão abaixo de 44 px de altura.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UI = {}
UI.T = {
	bg = Color3.fromRGB(18, 16, 28), panel = Color3.fromRGB(32, 29, 48), panel2 = Color3.fromRGB(46, 42, 68),
	accent = Color3.fromRGB(240, 190, 90), text = Color3.fromRGB(242, 236, 224), dim = Color3.fromRGB(170, 164, 190),
	good = Color3.fromRGB(110, 220, 140), bad = Color3.fromRGB(235, 90, 90), parry = Color3.fromRGB(110, 220, 255),
	dodge = Color3.fromRGB(255, 205, 100), trap = Color3.fromRGB(190, 120, 255), break_ = Color3.fromRGB(255, 150, 60),
	main = Color3.fromRGB(150, 84, 34), edge = Color3.fromRGB(112, 102, 158), line = Color3.fromRGB(62, 56, 90), ink = Color3.fromRGB(12, 9, 20),
	font = Enum.Font.GothamMedium, fontBold = Enum.Font.GothamBold, fontPixel = Enum.Font.Arcade,
}
local T = UI.T

function UI.new(class: string, parent: Instance?, props: { [string]: any }?): any
	local i = Instance.new(class)
	if props then for k, v in props do if k ~= "children" then (i :: any)[k] = v end end end
	if parent then i.Parent = parent end
	return i
end
local function corner(p: Instance, r: number?) UI.new("UICorner", p, { CornerRadius = UDim.new(0, r or 8) }) end
local function stroke(p: Instance, color: Color3, th: number?) return UI.new("UIStroke", p, { Color = color, Thickness = th or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
UI.corner, UI.stroke = corner, stroke

-- ===== Tamanho do texto (opção do jogador: 1, 1,15 ou 1,3) =====
-- Onde sobra tela, tudo cresce junto (UI.scaleToFit). Onde não sobra, como no celular, cresce só a letra, até onde ela cabe no lugar dela.
UI.textScale = 1
local sizes: { [GuiObject]: { base: number, set: number } } = setmetatable({} :: any, { __mode = "k" })
local fits: { [ScreenGui]: () -> () } = {}
local function screenOf(o: Instance): ScreenGui?
	local at: Instance? = o
	while at and not at:IsA("ScreenGui") do at = at.Parent end
	return at :: ScreenGui?
end
-- quanto a letra ainda tem de crescer nesta tela, depois do que a tela já cresceu
function UI.textK(o: Instance): number
	local g = screenOf(o)
	return g and (g:GetAttribute("TextK") :: number?) or 1
end
-- tamanho de projeto de uma peça, sem depender de o motor já ter medido
local function design(o: Instance?): Vector2
	if not o or not o:IsA("GuiObject") then
		local g = o and screenOf(o)
		local sc = g and g:FindFirstChildOfClass("UIScale")
		return workspace.CurrentCamera.ViewportSize / (if sc then sc.Scale else 1)
	end
	local grid = o.Parent and o.Parent:FindFirstChildOfClass("UIGridLayout")
	local s, up = if grid then grid.CellSize else o.Size, Vector2.zero
	if s.X.Scale ~= 0 or s.Y.Scale ~= 0 then up = design(o.Parent) end
	return Vector2.new(s.X.Scale * up.X + s.X.Offset, s.Y.Scale * up.Y + s.Y.Offset)
end
local function refit(o: any)
	local e = sizes[o]
	if not e or not o.Parent then return end
	local k = UI.textK(o)
	local best = e.base
	if k > 1.001 and not o.TextScaled and o.Text ~= "" then
		local box = design(o)
		local auto = o.AutomaticSize == Enum.AutomaticSize.X or o.AutomaticSize == Enum.AutomaticSize.XY
		local free = o.AutomaticSize == Enum.AutomaticSize.Y or o.AutomaticSize == Enum.AutomaticSize.XY
		for size = math.floor(e.base * k + 0.5), math.ceil(e.base), -1 do
			local need = TextService:GetTextSize(o.Text, size, o.Font, Vector2.new(if o.TextWrapped and not auto then box.X else 10000, 10000))
			if (auto or need.X <= box.X) and (free or need.Y <= box.Y + 2) then best = math.max(e.base, size) break end
		end
	end
	e.set = best
	if o.TextSize ~= best then o.TextSize = best end
end
local function grow(o: any)
	if sizes[o] then refit(o) return end
	if o:GetAttribute("TextOwn") then return end
	sizes[o] = { base = o.TextSize, set = o.TextSize }
	o:GetPropertyChangedSignal("Text"):Connect(function() refit(o) end)
	-- a própria tela trocou o tamanho: é a medida nova dela
	o:GetPropertyChangedSignal("TextSize"):Connect(function() local e = sizes[o] if e and o.TextSize ~= e.set then e.base = o.TextSize refit(o) end end)
	refit(o)
end
-- letra maior só liga alguma coisa quando a opção está ligada: com ela em 1 não custa nada
local function born(o: any, own: boolean?)
	if own then o:SetAttribute("TextOwn", true) return end
	if UI.textScale > 1 then grow(o) end
end
function UI.setTextScale(k: number)
	if math.abs(k - UI.textScale) < 0.001 then return end
	UI.textScale = k
	for g, fit in table.clone(fits) do
		fit()
		for _, d in g:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and (k > 1 or sizes[d]) then grow(d) end
		end
	end
end

-- ===== Moldura em pixel =====
local function bit(p: Instance, name: string, size: UDim2, pos: UDim2, color: Color3, tr: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name f.BorderSizePixel = 0 f.Size = size f.Position = pos f.BackgroundColor3 = color f.BackgroundTransparency = tr f.ZIndex = z f.Parent = p
	return f
end
-- quatro lados e quatro cantos em degrau, por dentro do quadro. O canto arredondado do Roblox fica escondido atrás deles.
function UI.px(p: Instance, color: Color3, u: number?, z: number?)
	local a, k = u or 2, z or 0
	local c = p:FindFirstChildOfClass("UICorner") or UI.new("UICorner", p)
	c.CornerRadius = UDim.new(0, a * 4)
	for _, d in {
		{ UDim2.new(1, -4 * a, 0, a), UDim2.fromOffset(2 * a, 0) }, { UDim2.new(1, -4 * a, 0, a), UDim2.new(0, 2 * a, 1, -a) },
		{ UDim2.new(0, a, 1, -4 * a), UDim2.fromOffset(0, 2 * a) }, { UDim2.new(0, a, 1, -4 * a), UDim2.new(1, -a, 0, 2 * a) },
		{ UDim2.fromOffset(a, a), UDim2.fromOffset(a, a) }, { UDim2.fromOffset(a, a), UDim2.new(1, -2 * a, 0, a) },
		{ UDim2.fromOffset(a, a), UDim2.new(0, a, 1, -2 * a) }, { UDim2.fromOffset(a, a), UDim2.new(1, -2 * a, 1, -2 * a) },
	} do bit(p, "Px", d[1], d[2], color, 0, k) end
end
-- troca a cor da moldura (com t, aos poucos)
function UI.tint(p: Instance, color: Color3, t: number?)
	for _, f in p:GetChildren() do
		if f.Name == "Px" then if t then UI.tween(f, t, { BackgroundColor3 = color }) else (f :: Frame).BackgroundColor3 = color end end
	end
end
-- luz em cima e sombra embaixo: dá corpo ao botão
local function bevel(p: Instance, lip: number)
	bit(p, "Hi", UDim2.new(1, -8, 0, 2), UDim2.fromOffset(4, 2), Color3.new(1, 1, 1), 0.84, 0)
	bit(p, "Lo", UDim2.new(1, -8, 0, lip), UDim2.new(0, 4, 1, -2 - lip), Color3.new(0, 0, 0), 0.68, 0)
end

function UI.gui(name: string, order: number?): ScreenGui
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild(name)
	if old then old:Destroy() end
	return UI.new("ScreenGui", pg, { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order or 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
end

function UI.frame(parent: Instance, props: { [string]: any }?): Frame
	local f = UI.new("Frame", parent, { BackgroundColor3 = T.panel, BorderSizePixel = 0 })
	if props then for k, v in props do (f :: any)[k] = v end end
	return f
end
function UI.panel(parent: Instance, props: { [string]: any }?): Frame
	local f = UI.frame(parent, props)
	UI.px(f, T.edge)
	bit(f, "Hi", UDim2.new(1, -8, 0, 2), UDim2.fromOffset(4, 2), Color3.new(1, 1, 1), 0.92, 0)
	stroke(f, T.ink, 2).Transparency = 0.35
	return f
end
function UI.label(parent: Instance, text: string, props: { [string]: any }?): TextLabel
	local l = UI.new("TextLabel", parent, { BackgroundTransparency = 1, Text = text, TextColor3 = T.text, Font = T.font, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
	if props then for k, v in props do if k ~= "Own" then (l :: any)[k] = v end end end
	born(l, props ~= nil and props.Own == true) -- Own: quem criou já mediu a letra e cuida dela
	return l
end
function UI.button(parent: Instance, text: string, onClick: (() -> ())?, props: { [string]: any }?): TextButton
	local b = UI.new("TextButton", parent, { Text = text, TextColor3 = T.text, Font = T.fontBold, TextSize = 16, BackgroundColor3 = T.panel2, AutoButtonColor = true, Size = UDim2.new(0, 120, 0, 44), BorderSizePixel = 0 })
	if props then for k, v in props do if k ~= "Own" then (b :: any)[k] = v end end end
	born(b, props ~= nil and props.Own == true)
	-- a moldura é um tom acima do botão; dourada só no que está escolhido, em destaque ou embaixo do dedo
	local over = false
	local function edge(): Color3 return if b:GetAttribute("Edge") then b:GetAttribute("Edge") elseif over or b:GetAttribute("Gold") then T.accent else (b.BackgroundColor3 :: Color3):Lerp(Color3.new(1, 1, 1), 0.3) end
	UI.px(b, edge())
	bevel(b, 4)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() UI.tint(b, edge()) end)
	b:GetAttributeChangedSignal("Gold"):Connect(function() UI.tint(b, edge()) end)
	b:GetAttributeChangedSignal("Edge"):Connect(function() UI.tint(b, edge()) end)
	local function press(down: boolean)
		local hi, lo = b:FindFirstChild("Hi") :: Frame?, b:FindFirstChild("Lo") :: Frame?
		if hi and lo then hi.BackgroundColor3 = if down then Color3.new() else Color3.new(1, 1, 1) hi.BackgroundTransparency = if down then 0.55 else 0.84 lo.Visible = not down end
	end
	b.MouseButton1Down:Connect(function() if b.Active then press(true) end end)
	b.MouseButton1Up:Connect(function() press(false) end)
	b.MouseEnter:Connect(function() over = b.Active UI.tint(b, edge()) end)
	b.MouseLeave:Connect(function() over = false press(false) UI.tint(b, edge()) end)
	b.MouseEnter:Connect(function() if b.Active then UI.sound("hover") end end)
	b.Activated:Connect(function() UI.sound("click") end)
	if onClick then b.Activated:Connect(onClick) end
	return b
end
-- destaque dourado: escolhido ou recomendado
function UI.gold(b: Instance, on: boolean) b:SetAttribute("Gold", if on then true else nil) end
-- o botão principal: um só por tela, mais claro que todos os outros e com a moldura de ouro
function UI.main(b: TextButton)
	b.BackgroundColor3 = T.main
	UI.gold(b, true)
end
-- desligado: um véu escuro por cima de tudo (texto, ícone e moldura)
function UI.off(b: TextButton, off: boolean)
	b.Active = not off
	b.AutoButtonColor = not off
	local v = b:FindFirstChild("Veil") :: Frame?
	if off and not v then
		v = bit(b, "Veil", UDim2.fromScale(1, 1), UDim2.new(), T.ink, 0.38, 20)
		corner(v :: Frame, 8)
	end
	if v then v.Visible = off end
end
-- ícone + palavra no botão. side: "top" (ícone em cima), "left" (na ponta) ou "mid" (os dois juntos no meio). A palavra acompanha b.Text. pad: folga na ponta direita do "left".
function UI.cap(b: TextButton, icon: string, side: string, size: number, pad: number?): TextLabel
	local Icons = require(script.Parent.Icons)
	b.TextTransparency = 1
	local own = b:GetAttribute("TextOwn") == true
	local ts = if sizes[b] then sizes[b].base else b.TextSize
	local l: TextLabel
	if side == "top" then
		Icons.put(b, icon, size, UDim2.new(0.5, -size / 2, 0, 5), 2)
		l = UI.label(b, b.Text, { Size = UDim2.new(1, -4, 0, ts + 4), Position = UDim2.new(0, 2, 1, -ts - 12), TextXAlignment = Enum.TextXAlignment.Center, Font = b.Font, TextSize = ts, TextWrapped = false, ZIndex = 3, Own = own })
	elseif side == "mid" then
		local h = Icons.put(b, icon, size, UDim2.new(), 2)
		l = UI.label(b, b.Text, { Font = b.Font, TextSize = ts, TextWrapped = false, ZIndex = 3, Own = true })
		local function fit()
			-- a dupla ícone e palavra cresce até a largura do botão
			local room, w = design(b).X - size - 22, 0
			for try = math.floor(ts * (if own then 1 else UI.textK(b)) + 0.5), math.floor(ts), -1 do
				l.TextSize = try
				w = TextService:GetTextSize(b.Text, try, b.Font, Vector2.new(1000, 100)).X
				if w <= room then break end
			end
			h.Position = UDim2.new(0.5, -(w + size + 6) / 2, 0.5, -size / 2 - 2)
			l.Size = UDim2.new(0, w + 4, 1, -4) l.Position = UDim2.new(0.5, -(w + size + 6) / 2 + size + 6, 0, 0)
		end
		fit()
		b:GetPropertyChangedSignal("Text"):Connect(fit)
	else
		Icons.put(b, icon, size, UDim2.new(0, 7, 0.5, -size / 2 - 1), 2)
		l = UI.label(b, b.Text, { Size = UDim2.new(1, -size - 16 - (pad or 0), 1, -4), Position = UDim2.fromOffset(size + 12, 0), Font = b.Font, TextSize = ts, ZIndex = 3, Own = own })
	end
	b:GetPropertyChangedSignal("Text"):Connect(function() l.Text = b.Text end)
	b:GetPropertyChangedSignal("TextColor3"):Connect(function() l.TextColor3 = b.TextColor3 end)
	return l
end
-- Barra com :set(fração) e :text(string)
function UI.bar(parent: Instance, color: Color3, props: { [string]: any }?)
	local bg = UI.frame(parent, { BackgroundColor3 = Color3.fromRGB(12, 11, 18), Size = UDim2.new(1, 0, 0, 14) })
	if props then for k, v in props do (bg :: any)[k] = v end end
	-- moldura fina nas barras baixas; o que se perde fica um instante em claro atrás do que sobrou
	local u = if bg.Size.Y.Offset > 0 and bg.Size.Y.Offset < 12 then 1 else 2
	UI.px(bg, T.line, u, 4)
	local inn = UI.frame(bg, { BackgroundTransparency = 1, Size = UDim2.new(1, -2 * u, 1, -2 * u), Position = UDim2.fromOffset(u, u) })
	local lag = UI.frame(inn, { BackgroundColor3 = Color3.fromRGB(255, 240, 214), Size = UDim2.fromScale(0, 1), ZIndex = 1 })
	local fill = UI.frame(inn, { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	UI.frame(fill, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.68, Size = UDim2.fromScale(1, 0.34) })
	UI.frame(fill, { BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.78, Size = UDim2.fromScale(1, 0.26), Position = UDim2.fromScale(0, 0.74) })
	if u == 2 then for i = 1, 3 do UI.frame(inn, { BackgroundColor3 = T.ink, BackgroundTransparency = 0.62, Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(i / 4, -1, 0, 0), ZIndex = 3 }) end end
	-- número com contorno cheio: letra clara em cima de verde, laranja ou azul claro não se lia
	local lab = UI.label(bg, "", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = if bg.Size.Y.Offset >= 14 then 12 else 11, Font = T.fontBold, ZIndex = 5 })
	local rim: UIStroke? = nil
	local obj = {}
	local now, turn = 0, 0 -- na primeira vez nada se perdeu: não há rastro
	function obj.set(frac: number, animate: boolean?)
		frac = math.clamp(frac, 0, 1)
		turn += 1
		local mine = turn
		if animate == false then fill.Size = UDim2.fromScale(frac, 1) lag.Size = UDim2.fromScale(0, 1)
		else
			TweenService:Create(fill, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play()
			if frac < now - 0.001 then
				if lag.Size.X.Scale < now then lag.Size = UDim2.fromScale(now, 1) end
				task.delay(0.35, function() if mine == turn and lag.Parent then TweenService:Create(lag, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play() end end)
			end
		end
		now = frac
	end
	-- dark = letra escura em cima de barra clara: essa não leva contorno, que borrava
	function obj.text(s: string, dark: boolean?)
		if s ~= "" and not rim then rim = UI.new("UIStroke", lab, { Color = T.ink, Thickness = 1.5, LineJoinMode = Enum.LineJoinMode.Round }) end
		lab.Text = s
		lab.TextColor3 = if dark then T.bg else T.text
		if rim then rim.Enabled = not dark end
	end
	obj.frame = bg
	obj.fill = fill
	return obj
end
-- sons de interface; Sfx é carregado sob demanda para a UI não depender dele no boot
function UI.sound(name: string)
	local ok, S = pcall(function() return require(script.Parent.Sfx) end)
	if ok then S.play(name, 0.05) end
end

-- ===== Troca de tela: uma peça só para todas =====
-- Quem chega vem de fora do lugar (enter), quem sai vai embora por onde veio (leave), e o que mora na tela entra e sai de cena (show).
-- Régua: movimento de 0,15 a 0,35 s e som, na ida e na volta. O toque nunca espera: a tela nova já aceita toque enquanto chega,
-- e a que sai é uma cópia sem função.
UI.IN, UI.OUT = 0.22, 0.18
-- tamanho da tela em pixels de projeto
function UI.view(gui: Instance): Vector2
	local sc = gui:FindFirstChildOfClass("UIScale")
	return workspace.CurrentCamera.ViewportSize / (if sc then sc.Scale else 1)
end
local homes: { [GuiObject]: UDim2 } = setmetatable({} :: any, { __mode = "k" }) -- para onde vai quem ainda está chegando
-- away = de onde ela vem, contado do lugar final; at = lugar final (se não disser, onde ela está)
function UI.enter(f: GuiObject, away: UDim2, sound: string?, secs: number?, at: UDim2?)
	local goal = at or homes[f] or f.Position
	homes[f] = goal
	f.Position = goal + away
	f.Visible = true
	if sound then UI.sound(sound) end
	UI.tween(f, secs or UI.IN, { Position = goal }).Completed:Once(function() homes[f] = nil end)
end
function UI.leave(f: GuiObject, away: number | UDim2, secs: number?, sound: string?)
	local cg = Instance.new("CanvasGroup")
	cg.Name = "Leaving" cg.BackgroundTransparency = 1 cg.Size = UDim2.fromScale(1, 1) cg.Interactable = false cg.ZIndex = f.ZIndex cg.GroupTransparency = 0
	local g = f:Clone() :: GuiObject
	g.Visible = true
	g.Parent = cg
	cg.Parent = f.Parent
	if sound then UI.sound(sound) end
	local by = if type(away) == "number" then UDim2.fromOffset(0, away) else away
	-- página com véu (Hold = o miolo dela): só o miolo viaja. O véu apaga parado, senão corta a tela numa linha reta
	local hold = g:FindFirstChild("Hold") :: GuiObject?
	if hold then UI.tween(hold, secs or UI.OUT, { Position = hold.Position + by }) end
	UI.tween(cg, secs or UI.OUT, if hold then { GroupTransparency = 1 } else { GroupTransparency = 1, Position = by }).Completed:Once(function() cg:Destroy() end)
end
-- now = sem movimento: a cortina da luta já cobre a tela
local shown: { [GuiObject]: { on: boolean } } = setmetatable({} :: any, { __mode = "k" })
function UI.show(f: GuiObject, on: boolean, at: UDim2, away: UDim2, now: boolean?)
	local was = shown[f]
	if was and was.on == on then return end
	local mine = { on = on }
	shown[f] = mine
	if on then
		if not f.Visible then f.Position = at + away end
		f.Visible = true
		UI.tween(f, if now then 0 else UI.IN, { Position = at })
	elseif now or not f.Visible then f.Visible = false
	else UI.tween(f, UI.OUT, { Position = at + away }).Completed:Once(function() if shown[f] == mine then f.Visible = false end end) end
end
function UI.tween(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
-- Aviso rápido no topo. Vários avisos se empilham (até 3); o mesmo texto não repete.
local toastGui: ScreenGui? = nil
local TOAST_W = 300
local toasts: { { f: Frame, h: number, text: string } } = {}
-- em tela estreita os botões do Roblox e o painel do mapa invadem o centro: o que mora no alto anda para a direita o quanto precisar
function UI.shift(gui: Instance, w: number): number
	local wide = UI.view(gui).X
	return math.clamp(math.max(UI.topbar(gui) + 6, 208) - (wide - w) / 2, 0, math.max(0, (wide - w) / 2 - 6)) -- 208: o painel do mapa acaba antes
end
local function toastShift(): number return if toastGui then UI.shift(toastGui, TOAST_W) else 0 end
local function placeToasts()
	local y = 10
	for _, t in toasts do
		UI.tween(t.f, 0.2, { Position = UDim2.new(0.5, -TOAST_W / 2 + toastShift(), 0, y) }, Enum.EasingStyle.Back)
		y += t.h + 6
	end
end
local function closeToast(t: any)
	local i = table.find(toasts, t)
	if not i then return end
	table.remove(toasts, i)
	placeToasts()
	UI.tween(t.f, 0.2, { Position = UDim2.new(0.5, -TOAST_W / 2 + toastShift(), 0, -t.h - 20) }).Completed:Once(function() t.f:Destroy() end)
end
function UI.toast(text: string, color: Color3?, secs: number?)
	if not toastGui or not toastGui.Parent then toastGui = UI.gui("Toasts", 100) UI.scaleToFit(toastGui, 820, 400) table.clear(toasts) end
	local g = toastGui :: ScreenGui
	for _, t in toasts do if t.text == text then return end end
	while #toasts >= 3 do closeToast(toasts[1]) end
	-- a altura é a do texto, já com a letra que a pessoa escolheu
	local size = math.floor(15 * UI.textK(g) + 0.5)
	local tall = TextService:GetTextSize(text, size, T.fontBold, Vector2.new(TOAST_W - 16, 1000)).Y
	local lines = math.max(1, math.floor(tall / size + 0.5))
	local h = tall + 20
	local f = UI.panel(g, { Size = UDim2.fromOffset(TOAST_W, h), Position = UDim2.new(0.5, -TOAST_W / 2 + toastShift(), 0, -h - 20), BackgroundColor3 = T.panel })
	UI.tint(f, color or T.accent)
	UI.label(f, text, { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 15 })
	local t = { f = f, h = h, text = text }
	table.insert(toasts, t)
	placeToasts()
	task.delay(math.max(secs or 2.2, 1.2 + lines * 1.1), closeToast, t)
end
-- luta, cena do Chefe ou Menu abrindo: o aviso que ainda estava na tela sai da frente
function UI.clearToasts() for _, t in table.clone(toasts) do closeToast(t) end end
-- Canto de cima à esquerda é dos botões do Roblox. Devolve a largura e a altura que eles ocupam, em pixels de projeto.
function UI.topbar(gui: Instance): (number, number)
	local sc = gui:FindFirstChildOfClass("UIScale")
	local k = if sc then sc.Scale else 1
	local ok, r = pcall(function() return (game:GetService("GuiService") :: any).TopbarInset end)
	if not ok or typeof(r) ~= "Rect" then return 0, 0 end
	return r.Min.X / k, r.Max.Y / k
end
-- Tela cheia em escala segura: tudo cabe numa janela de 390 px de altura
function UI.scaleToFit(gui: ScreenGui, designW: number, designH: number)
	local sc = UI.new("UIScale", gui) :: UIScale
	local function upd()
		local v = workspace.CurrentCamera.ViewportSize
		-- altura de projeto limitada a 340: em celular deitado (338 a 375 de altura) a escala fica ~1,0 e o botão de 44 vira 44 px de verdade
		local room = math.min(v.X / math.min(designW, 620), v.Y / math.min(designH, 340))
		sc.Scale = math.clamp(room, 0.45, 1.6 * UI.textScale)
		-- o que a tela não conseguiu crescer fica para a letra
		local left = UI.textScale * math.clamp(room, 0.45, 1.6) / sc.Scale
		gui:SetAttribute("TextK", if left > 1.001 then left else nil)
	end
	upd()
	fits[gui] = upd
	local conn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		upd()
		if UI.textScale > 1 then for o in table.clone(sizes) do if o:IsDescendantOf(gui) then refit(o) end end end
	end)
	gui.Destroying:Once(function() conn:Disconnect() fits[gui] = nil end) -- sem isto cada luta deixava uma ligação para trás
end
return UI
