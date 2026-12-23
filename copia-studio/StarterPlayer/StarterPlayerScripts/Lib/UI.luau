--!strict
-- Componentes de interface em Instance pura. Toque primeiro: nenhum botão abaixo de 44 px de altura.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UI = {}
UI.T = {
	bg = Color3.fromRGB(18, 16, 28), panel = Color3.fromRGB(32, 29, 48), panel2 = Color3.fromRGB(46, 42, 68),
	accent = Color3.fromRGB(240, 190, 90), text = Color3.fromRGB(242, 236, 224), dim = Color3.fromRGB(170, 164, 190),
	good = Color3.fromRGB(110, 220, 140), bad = Color3.fromRGB(235, 90, 90), parry = Color3.fromRGB(110, 220, 255),
	dodge = Color3.fromRGB(255, 205, 100), trap = Color3.fromRGB(190, 120, 255), break_ = Color3.fromRGB(255, 150, 60),
	font = Enum.Font.GothamMedium, fontBold = Enum.Font.GothamBold,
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
	corner(f, 10) stroke(f, T.panel2, 1.5)
	return f
end
function UI.label(parent: Instance, text: string, props: { [string]: any }?): TextLabel
	local l = UI.new("TextLabel", parent, { BackgroundTransparency = 1, Text = text, TextColor3 = T.text, Font = T.font, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
	if props then for k, v in props do (l :: any)[k] = v end end
	return l
end
function UI.button(parent: Instance, text: string, onClick: (() -> ())?, props: { [string]: any }?): TextButton
	local b = UI.new("TextButton", parent, { Text = text, TextColor3 = T.text, Font = T.fontBold, TextSize = 16, BackgroundColor3 = T.panel2, AutoButtonColor = true, Size = UDim2.new(0, 120, 0, 44), BorderSizePixel = 0 })
	if props then for k, v in props do (b :: any)[k] = v end end
	corner(b, 8) stroke(b, T.accent, 1.5)
	-- sons de interface (Régua: transição com som); Sfx é carregado sob demanda para a UI não depender dele no boot
	local function sfx(name: string)
		local ok, S = pcall(function() return require(script.Parent.Sfx) end)
		if ok then S.play(name, 0.05) end
	end
	b.MouseEnter:Connect(function() sfx("hover") end)
	b.Activated:Connect(function() sfx("click") end)
	if onClick then b.Activated:Connect(onClick) end
	return b
end
-- Barra com :set(fração) e :text(string)
function UI.bar(parent: Instance, color: Color3, props: { [string]: any }?)
	local bg = UI.frame(parent, { BackgroundColor3 = Color3.fromRGB(12, 11, 18), Size = UDim2.new(1, 0, 0, 14) })
	if props then for k, v in props do (bg :: any)[k] = v end end
	corner(bg, 7) stroke(bg, T.panel2, 1)
	local fill = UI.frame(bg, { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1) })
	corner(fill, 7)
	local lab = UI.label(bg, "", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 11, Font = T.fontBold, ZIndex = 3 })
	local obj = {}
	function obj.set(frac: number, animate: boolean?)
		frac = math.clamp(frac, 0, 1)
		if animate == false then fill.Size = UDim2.fromScale(frac, 1) else TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play() end
	end
	function obj.text(s: string) lab.Text = s end
	obj.frame = bg
	obj.fill = fill
	return obj
end
function UI.tween(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
-- Aviso rápido no topo. Vários avisos se empilham (até 3); o mesmo texto não repete.
local toastGui: ScreenGui? = nil
local toasts: { { f: Frame, h: number, text: string } } = {}
-- em tela estreita os botões do Roblox invadem o centro: o aviso anda para a direita o quanto precisar
local function toastShift(): number
	local g = toastGui
	if not g then return 0 end
	local sc = g:FindFirstChildOfClass("UIScale")
	local wide = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1)
	return math.clamp((UI.topbar(g)) + 6 - (wide / 2 - 160), 0, math.max(0, wide / 2 - 166))
end
local function placeToasts()
	local y = 10
	for _, t in toasts do
		UI.tween(t.f, 0.2, { Position = UDim2.new(0.5, -160 + toastShift(), 0, y) }, Enum.EasingStyle.Back)
		y += t.h + 6
	end
end
local function closeToast(t: any)
	local i = table.find(toasts, t)
	if not i then return end
	table.remove(toasts, i)
	placeToasts()
	UI.tween(t.f, 0.2, { Position = UDim2.new(0.5, -160 + toastShift(), 0, -t.h - 20) }).Completed:Once(function() t.f:Destroy() end)
end
function UI.toast(text: string, color: Color3?, secs: number?)
	if not toastGui or not toastGui.Parent then toastGui = UI.gui("Toasts", 100) UI.scaleToFit(toastGui, 820, 400) table.clear(toasts) end
	local g = toastGui :: ScreenGui
	for _, t in toasts do if t.text == text then return end end
	while #toasts >= 3 do closeToast(toasts[1]) end
	-- altura pelo número de linhas (cabem uns 38 caracteres por linha)
	local lines = 0
	for _, l in string.split(text, "\n") do lines += math.max(1, math.ceil((utf8.len(l) or #l) / 38)) end
	local h = 18 + lines * 18
	local f = UI.panel(g, { Size = UDim2.fromOffset(320, h), Position = UDim2.new(0.5, -160 + toastShift(), 0, -h - 20), BackgroundColor3 = T.panel })
	stroke(f, color or T.accent, 2)
	UI.label(f, text, { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 15 })
	local t = { f = f, h = h, text = text }
	table.insert(toasts, t)
	placeToasts()
	task.delay(math.max(secs or 2.2, 1.2 + lines * 1.1), closeToast, t)
end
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
		sc.Scale = math.clamp(math.min(v.X / math.min(designW, 620), v.Y / math.min(designH, 340)), 0.45, 1.6)
	end
	upd()
	local conn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(upd)
	gui.Destroying:Once(function() conn:Disconnect() end) -- sem isto cada luta deixava uma ligação para trás
end
return UI
