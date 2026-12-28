--!strict
-- O desenho do Pavio: chama com dois olhos, um toco de barbante e um pé de cera. Usado por ele mesmo (Controllers/PavioController),
-- pelos Pavios que esperam na borda do poço (Controllers/WellWorld) e pelo cartão do fim (Lib/EndCard).
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Fire = require(script.Parent.PixelFlame)
local J = require(RS.Shared.Configs.Journey)
local A = {}
A.EYES = { 0.34, 0.58 } -- onde cada olho fica, da esquerda para a direita
A.LOOK = 0.47 -- altura dos olhos. Para baixo é mais
-- parent = o quadro que ele ocupa inteiro. Devolve o corpo (gire à vontade: o pé fica) e os dois olhos
function A.draw(parent: Instance, stage: number, z: number?): (Frame, { Frame })
	local o = z or 0
	local lean = UI.frame(parent, { Name = "Lean", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = o + 1 })
	local wax = Color3.fromRGB(244, 232, 206)
	UI.frame(lean, { Size = UDim2.fromScale(0.5, 0.12), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), BackgroundColor3 = wax, ZIndex = o + 1 })
	UI.frame(lean, { Size = UDim2.fromScale(0.3, 0.07), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.44, 0.89), BackgroundColor3 = wax:Lerp(Color3.new(1, 1, 1), 0.5), ZIndex = o + 1 })
	UI.frame(lean, { Size = UDim2.fromScale(0.12, 0.2), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.86), BackgroundColor3 = Color3.fromRGB(58, 42, 52), ZIndex = o + 2 })
	local colors = { Fire.WARM[1], Fire.WARM[2], Fire.WARM[3] }
	if J.Flames[stage] then colors[1] = J.Flames[stage].colors[1] end
	Fire.ui(lean, UDim2.fromScale(1, 0.74), UDim2.fromScale(0, 0), colors, o + 3)
	local eyes = {}
	for i, x in A.EYES do eyes[i] = UI.frame(lean, { Size = UDim2.fromScale(0.1, 0.13), Position = UDim2.fromScale(x, A.LOOK), BackgroundColor3 = Color3.fromRGB(52, 26, 34), ZIndex = o + 9 }) end
	return lean, eyes
end
return A
