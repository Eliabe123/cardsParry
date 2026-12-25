--!strict
-- Tela de carregamento: a fogueira em pixel acesa no escuro, enquanto o mapa e o Treinador ficam prontos.
-- Roda antes de tudo (ReplicatedFirst), por isso não usa nenhum módulo do jogo. Sai quando o IntroController avisa (atributo Ready).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local first = game:GetService("ReplicatedFirst")
local lp = Players.LocalPlayer
local pt = lp.LocaleId:sub(1, 2):lower() == "pt"
local rgb = Color3.fromRGB
local BG = rgb(14, 10, 24)
local MAX_SECS = 25 -- nunca prende ninguém aqui

local gui = Instance.new("ScreenGui")
gui.Name = "Loader" gui.IgnoreGuiInset = true gui.ResetOnSpawn = false gui.DisplayOrder = 1000
local function frame(parent: Instance, size: UDim2, pos: UDim2, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0 f.Size = size f.Position = pos f.BackgroundColor3 = color f.ZIndex = z f.Parent = parent
	return f
end
local bg = frame(gui, UDim2.fromScale(1, 1), UDim2.new(), BG, 1)
local box = frame(bg, UDim2.fromOffset(400, 240), UDim2.fromScale(0.5, 0.5), BG, 2)
box.AnchorPoint = Vector2.new(0.5, 0.5) box.BackgroundTransparency = 1
local fit = Instance.new("UIScale") fit.Parent = box
local function resize()
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(820, 400)
	fit.Scale = math.clamp(math.min(v.X / 820, v.Y / 400), 0.6, 2.4)
end
resize()
-- luz do fogo no chão, em degraus
for i, w in { 250, 180, 110 } do
	local g = frame(box, UDim2.fromOffset(w, 26 - i * 4), UDim2.new(0.5, -w / 2, 0, 122 + i * 2), rgb(26, 16, 30):Lerp(rgb(96, 46, 34), i / 3), 2)
	g.Name = "Luz"
end
-- lenha
frame(box, UDim2.fromOffset(84, 10), UDim2.new(0.5, -42, 0, 128), rgb(104, 62, 44), 3)
frame(box, UDim2.fromOffset(60, 10), UDim2.new(0.5, -30, 0, 120), rgb(76, 44, 38), 3)
local SHAPE = { 0.28, 0.58, 0.86, 1, 0.8, 0.52, 0.24 }
local cols: { { f: Frame, i: number, k: number } } = {}
for i = 1, 7 do
	for k, c in { rgb(214, 66, 34), rgb(255, 146, 48), rgb(255, 230, 150) } do
		local f = frame(box, UDim2.fromOffset(10, 0), UDim2.new(0.5, -35 + (i - 1) * 10, 0, 122), c, 3 + k)
		f.AnchorPoint = Vector2.new(0, 1)
		table.insert(cols, { f = f, i = i, k = k })
	end
end
local sparks: { { f: Frame, x: number, y: number, v: number } } = {}
for i = 1, 9 do sparks[i] = { f = frame(box, UDim2.fromOffset(4, 4), UDim2.new(), if i % 2 == 0 then rgb(255, 190, 90) else rgb(255, 120, 60), 7), x = math.random(-40, 40), y = math.random(), v = 0.25 + math.random() * 0.35 } end

local function label(text: string, y: number, size: number, font: Enum.Font, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Size = UDim2.fromOffset(400, size + 10) l.Position = UDim2.fromOffset(0, y) l.Font = font l.TextSize = size l.TextColor3 = color l.Text = text l.TextWrapped = true l.ZIndex = 8 l.Parent = box
	return l
end
local wait1 = label("", 158, 17, Enum.Font.Arcade, rgb(255, 226, 170))
-- quem está começando só lê o que já vai usar. Finta e golpe roxo entram quando o servidor diz o nível (atributo Level) e ele já é 4,
-- que é quando as criaturas começam a fazer isso (docs/jogo/2-combate.md)
local START = if pt then { "Quem tem um ! guarda um pedaço da história.", "Enfraqueça a criatura antes de usar o Selo.", "Siga a seta. Tem alguém esperando você.", "Sentar na fogueira enche o Frasco. É de graça." }
	else { "Whoever has a ! keeps a piece of the story.", "Weaken a creature before using a Seal.", "Follow the arrow. Someone is waiting for you.", "Sitting by the campfire refills your Flask. It's free." }
local MORE = if pt then { "Parry na hora certa dá AP. AP vira técnica.", "Finta não tem clarão. Espere o clarão.", "Golpe roxo não aceita Parry. Esquive." }
	else { "A well-timed Parry gives AP. AP becomes techniques.", "Feints have no flash. Wait for the flash.", "Purple hits can't be parried. Dodge." }
local shownTip = 0
local function nextTip(): string
	local lv = lp:GetAttribute("Level")
	local n = #START + (if type(lv) == "number" and lv >= 4 then #MORE else 0)
	local i = math.random(1, if shownTip == 0 then n else n - 1)
	if shownTip > 0 and i >= shownTip then i += 1 end -- nunca a mesma duas vezes seguidas
	shownTip = i
	return START[i] or MORE[i - #START]
end
local tip = label(nextTip(), 190, 15, Enum.Font.GothamMedium, rgb(168, 156, 196))
gui.Parent = lp:WaitForChild("PlayerGui")
first:RemoveDefaultLoadingScreen()

local t0, last, tipAt = os.clock(), 0, 4
local word = if pt then "Acordando os Ecos" else "Waking the Echoes"
local conn = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock() - t0
	for _, s in sparks do
		s.y += s.v * dt
		if s.y > 1 then s.y = 0 s.x = math.random(-36, 36) end
		s.f.Position = UDim2.new(0.5, math.floor((s.x + math.sin(s.y * 9 + s.x) * 5) / 4) * 4, 0, math.floor((96 - s.y * 96) / 4) * 4)
		s.f.BackgroundTransparency = s.y
	end
	if now - last < 0.09 then return end
	last = now
	for _, c in cols do
		local h = math.max(0, SHAPE[c.i] * (0.8 + 0.14 * math.sin(now * 8 + c.i * 1.9) + 0.1 * math.sin(now * 13.7 + c.i * 3)) * (1.18 - c.k * 0.3) - (if c.k == 3 and (c.i < 3 or c.i > 5) then 1 else 0))
		c.f.Size = UDim2.fromOffset(10, math.floor(h * 10) * 10)
	end
	wait1.Text = word .. string.rep(".", math.floor(now * 2) % 4)
	if now > tipAt then tipAt = now + 4 tip.Text = nextTip() end
	resize()
end)
repeat task.wait(0.05) until lp:GetAttribute("Ready") or os.clock() - t0 > MAX_SECS
-- o fundo tem a mesma cor da cortina da abertura: só o fogo apaga
local info = TweenInfo.new(0.3)
for _, d in box:GetDescendants() do
	if d:IsA("TextLabel") then TweenService:Create(d, info, { TextTransparency = 1 }):Play()
	elseif d:IsA("Frame") then TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play() end
end
task.wait(0.32)
TweenService:Create(bg, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
task.wait(0.22)
conn:Disconnect()
gui:Destroy()
