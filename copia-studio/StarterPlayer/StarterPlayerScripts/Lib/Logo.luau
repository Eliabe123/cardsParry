--!strict
-- Logotipo do jogo feito por código: duas cartas cruzadas atrás do nome em letra de pixel, e a faísca do Parry no canto.
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local CardFace = require(script.Parent.CardFace)
local L = {}
local INK = Color3.fromRGB(12, 14, 17)
L.W, L.H = 420, 176

function L.new(parent: Instance, props: { [string]: any }?): any
	local f = UI.frame(parent, { Size = UDim2.fromOffset(L.W, L.H), BackgroundTransparency = 1 })
	if props then for k, v in props do (f :: any)[k] = v end end
	local pop = UI.new("UIScale", f, { Scale = 1 }) :: UIScale
	local a = CardFace.back(f, 96, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(82, 88), Rotation = -16 })
	local b = CardFace.back(f, 96, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(338, 88), Rotation = 16 })
	local function word(text: string, size: number, y: number, face: ColorSequence, stroke: number, z: number)
		local function layer(dy: number, color: Color3, zi: number): TextLabel
			local l = UI.label(f, text, { Size = UDim2.new(1, 0, 0, size + 8), Position = UDim2.fromOffset(0, y + dy), Font = Enum.Font.Fondamento, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = zi })
			local s = UI.new("UIStroke", l, { Color = INK, Thickness = stroke, LineJoinMode = Enum.LineJoinMode.Miter }) :: UIStroke
			s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			return l
		end
		layer(size * 0.07, Color3.fromRGB(83, 45, 30), z)
		UI.new("UIGradient", layer(0, Color3.new(1, 1, 1), z + 1), { Rotation = 90, Color = face })
	end
	-- cor em dois degraus, como o sombreado dos personagens
	local gold = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 204)), ColorSequenceKeypoint.new(0.49, Color3.fromRGB(224, 198, 146)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(194, 152, 93)), ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 97, 52)) })
	word("C A R D S", 30, 26, ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(192, 189, 177)), 4, 10)
	word("PARRY", 96, 46, gold, 8, 12)
	-- faísca de quatro pontas
	local star = UI.frame(f, { Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(366, 66), BackgroundTransparency = 1, ZIndex = 20 })
	local C1, W = Color3.fromRGB(110, 220, 255), Color3.new(1, 1, 1)
	for _, q in { { 20, 0, 4, 44, C1 }, { 0, 20, 44, 4, C1 }, { 16, 12, 12, 20, C1 }, { 12, 16, 20, 12, C1 }, { 18, 8, 8, 28, W }, { 8, 18, 28, 8, W } } do
		UI.frame(star, { Position = UDim2.fromOffset(q[1] :: number, q[2] :: number), Size = UDim2.fromOffset(q[3] :: number, q[4] :: number), BackgroundColor3 = q[5], ZIndex = if q[5] == W then 22 else 21 })
	end
	local glow = UI.new("UIScale", star, { Scale = 1 }) :: UIScale
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		glow.Scale = 0.8 + 0.3 * math.abs(math.sin(t * 2.1))
		star.Rotation = math.floor(t * 4) % 2 * 8
		a.Rotation = -16 + math.sin(t * 1.3) * 2.5
		b.Rotation = 16 - math.sin(t * 1.3) * 2.5
	end)
	f.Destroying:Once(function() conn:Disconnect() end)
	return {
		frame = f,
		-- entra batendo, como um Parry
		slam = function()
			pop.Scale = 2.2
			UI.tween(pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Quint)
		end,
	}
end
return L
