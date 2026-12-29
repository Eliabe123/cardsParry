--!strict
-- A carta como objeto: frente (moldura do elemento, janela com a criatura, estrelas, Sync) e verso.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.UI)
local Animator = require(script.Parent.SpriteAnimator)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local F = {}
F.RATIO = 1.4
F.myFrame = nil :: Color3? -- moldura do Álbum em uso por quem joga aqui (o DataController mantém em dia)
local STARS: { [string]: number } = { Common = 1, Rare = 2, Epic = 3, Mythic = 4 }
local GOLD = Color3.fromRGB(222, 183, 112)
local INK = Color3.fromRGB(13, 16, 18)

function F.stars(rarity: string): string return string.rep("★", STARS[rarity] or 1) end

-- vai e volta sem parar, por conta do motor: nada roda por quadro, e para sozinho quando a peça some
local function pulse(o: Instance, secs: number, goal: { [string]: any }, delay: number?)
	local tw = TweenService:Create(o, TweenInfo.new(secs, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), goal)
	tw:Play()
	o.Destroying:Once(function() tw:Cancel() end)
end
F.pulse = pulse
-- faísca de quatro pontas
local function spark(p: Instance, size: number, pos: UDim2, color: Color3, z: number): Frame
	local h = UI.frame(p, { Name = "Spark", Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BackgroundTransparency = 1, ZIndex = z })
	local t = math.max(2, size / 5)
	for _, q in { { t, size }, { size, t }, { size * 0.5, size * 0.5 } } do
		UI.frame(h, { Size = UDim2.fromOffset(q[1], q[2]), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color })
	end
	return h
end
F.spark = spark
-- Brilhante: faíscas que acendem e apagam em volta, uma de cada vez. calm = paradas
function F.sparkles(p: Instance, size: number, calm: boolean?)
	for i, at in { { 0.02, 0.16 }, { 0.98, 0.34 }, { 0.05, 0.78 }, { 0.94, 0.9 } } do
		local h = spark(p, size * (if i % 2 == 0 then 0.8 else 1), UDim2.fromScale(at[1], at[2]), if i % 2 == 0 then Color3.fromRGB(160, 240, 255) else Color3.fromRGB(255, 250, 214), 9)
		if not calm then
			local sc = UI.new("UIScale", h, { Scale = 0.15 })
			pulse(sc, 0.9 + i * 0.15, { Scale = 1 }, i * 0.35)
		end
	end
end
-- Sync 100: halo dourado que respira devagar em volta. calm = parado
function F.halo(p: Instance, calm: boolean?)
	for i, d in { { 4, 3, 0.25 }, { 10, 3, 0.62 } } do
		local h = UI.frame(p, { Name = "Halo", Size = UDim2.new(1, d[1] * 2, 1, d[1] * 2), Position = UDim2.fromOffset(-d[1], -d[1]), BackgroundTransparency = 1 })
		UI.corner(h, 10)
		local st = UI.stroke(h, GOLD, d[2])
		st.Transparency = d[3]
		if not calm then pulse(st, 1.6, { Transparency = math.min(0.95, d[3] + 0.45) }, i * 0.2) end
	end
end
-- moldura ganha no Álbum: um segundo quadro por fora, com um cravo em cada canto
function F.edge(p: Instance, color: Color3, u: number?)
	local a = u or 3
	local h = UI.frame(p, { Name = "Edge", Size = UDim2.new(1, a * 2, 1, a * 2), Position = UDim2.fromOffset(-a, -a), BackgroundTransparency = 1, ZIndex = 8 })
	UI.px(h, color, a, 8)
	for i = 0, 3 do
		UI.frame(h, { Size = UDim2.fromOffset(a * 3, a * 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i % 2, if i % 2 == 0 then a * 2 else -a * 2, i // 2, if i < 2 then a * 2 else -a * 2), Rotation = 45, BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 9 })
	end
	return h
end
-- assinatura dourada: o nome do Eco à mão, só em quem nasceu ou chegou a Sync 100
function F.sign(p: Instance, name: string, size: number, pos: UDim2, w: UDim2, z: number): TextLabel
	return UI.label(p, name, { Name = "Sign", Font = Enum.Font.Fondamento, TextSize = size, TextColor3 = Color3.fromRGB(255, 226, 120), TextStrokeTransparency = 0.35, TextStrokeColor3 = INK, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, Rotation = -5, Size = w, Position = pos, ZIndex = z, Own = true })
end

-- info: species, shiny?, sync? (com sync mostra a barra), frame? (cor da moldura do Álbum), calm? (nada pisca). w = largura em pixels de projeto
function F.front(parent: Instance, info: any, w: number, props: { [string]: any }?): (Frame, any, any)
	local sp = Cards.Species[info.species]
	local col: Color3 = sp.color
	local h = math.floor(w * F.RATIO)
	local card = UI.frame(parent, { Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1) })
	if props then for k, v in props do (card :: any)[k] = v end end
	local perfect = (info.sync or 0) >= 100
	UI.px(card, if perfect then GOLD elseif info.shiny then Color3.fromRGB(214, 246, 255) else col:Lerp(Color3.new(1, 1, 1), 0.35), 3)
	UI.stroke(card, INK, 2)
	if perfect then F.halo(card, info.calm) end
	if info.frame then F.edge(card, info.frame) end
	UI.new("UIGradient", card, { Rotation = 90, Color = ColorSequence.new(col:Lerp(INK, 0.35), col:Lerp(INK, 0.82)) })
	local k = w / 150
	UI.label(card, Text.pick(sp.name), { Size = UDim2.new(1, -16, 0, 22 * k), Position = UDim2.fromOffset(8, 5 * k), Font = T.fontBold, TextSize = 16 * k, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
	-- janela: céu claro do elemento e uma faixa de chão, para a criatura ter onde pisar
	local win = UI.frame(card, { Size = UDim2.new(1, -16, 0, 104 * k), Position = UDim2.fromOffset(8, 29 * k), BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.55), ClipsDescendants = true })
	UI.px(win, INK, 2, 6)
	UI.frame(win, { Size = UDim2.new(1, 0, 0.26, 0), Position = UDim2.fromScale(0, 0.74), BackgroundColor3 = col:Lerp(INK, 0.35) })
	UI.frame(win, { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.fromScale(0, 0.74), BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.2) })
	local side = 84 * k
	local hold = UI.frame(win, { Size = UDim2.fromOffset(side, side), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.93, 0), BackgroundTransparency = 1, ZIndex = 2 })
	local an = Animator.new(hold, { kind = "creature", species = info.species, shiny = info.shiny }):track()
	local Figures = require(script.Parent.Figures3D)
	local view=Instance.new("ViewportFrame")
	view.BackgroundTransparency=1
	view.Size=UDim2.fromScale(1.22,1.16)
	view.Position=UDim2.fromScale(-.11,-.09)
	view.ZIndex=2
	view.Ambient=Color3.fromRGB(162,168,185)
	view.LightColor=Color3.fromRGB(255,221,179)
	view.LightDirection=Vector3.new(.65,-.8,-.55)
	local camera=Instance.new("Camera")
	camera.FieldOfView=31
	camera.CFrame=CFrame.lookAt(Vector3.new(0,4,14),Vector3.new(0,3,0))
	camera.Parent=view view.CurrentCamera=camera view.Parent=hold
	local portrait=Figures.create(an.spec,1,view)
	portrait.step(CFrame.identity,.016,"idle",0,1,false,true,1)
	if an.stage then an.stage.Visible=false end
	if perfect then F.sign(card, Text.pick(sp.name), 22 * k, UDim2.fromOffset(10, 108 * k), UDim2.new(1, -24, 0, 24 * k), 7) end
	if info.shiny then F.sparkles(card, 18 * k, info.calm) end
	UI.label(card, F.stars(sp.rarity), { Size = UDim2.new(1, -16, 0, 16 * k), Position = UDim2.fromOffset(8, 135 * k), TextSize = 14 * k, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	UI.label(card, Text.get(sp.element) .. "  ·  " .. Text.get(sp.class), { Size = UDim2.new(1, -12, 0, 15 * k), Position = UDim2.fromOffset(6, 152 * k), TextSize = 12 * k, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 3 })
	local bar
	if info.sync then
		bar = UI.bar(card, if perfect then GOLD else T.parry, { Position = UDim2.new(0, 10, 1, -28 * k), Size = UDim2.new(1, -20, 0, 16 * k), ZIndex = 3 })
		bar.set(info.sync / 100, false)
		bar.text("Sync " .. info.sync .. "%")
	end
	return card, an, bar
end

function F.back(parent: Instance, w: number, props: { [string]: any }?): Frame
	local card = UI.frame(parent, { Size = UDim2.fromOffset(w, math.floor(w * F.RATIO)), BackgroundColor3 = Color3.fromRGB(23, 31, 33), ClipsDescendants = true })
	if props then for k, v in props do (card :: any)[k] = v end end
	UI.px(card, T.accent, 3)
	UI.stroke(card, INK, 2)
	for i, d in { { 0.62, Color3.fromRGB(66, 82, 81) }, { 0.44, T.accent }, { 0.36, Color3.fromRGB(23, 31, 33) }, { 0.16, T.accent } } do
		local s = w * (d[1] :: number)
		UI.frame(card, { Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = d[2], ZIndex = i + 1 })
	end
	return card
end
return F
