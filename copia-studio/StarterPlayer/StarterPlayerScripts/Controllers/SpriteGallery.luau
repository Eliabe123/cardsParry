--!strict
-- Galeria de teste: mostra as 20 cartas (idle) e as poses do Treinador. Só no painel do Studio.
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Animator = require(Lib.SpriteAnimator)
local Cards = require(RS.Shared.Configs.Cards)
local G = {}
local gui: ScreenGui? = nil
function G.open()
	if gui then gui:Destroy() gui = nil return end
	local g = UI.gui("SpriteGallery", 30)
	gui = g
	local root = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.T.bg })
	local grid = UI.frame(root, { Size = UDim2.new(1, -20, 1, -50), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1 })
	UI.new("UIGridLayout", grid, { CellSize = UDim2.fromOffset(62, 74), CellPadding = UDim2.fromOffset(6, 4) })
	UI.button(root, "Fechar", function() g:Destroy() gui = nil end, { Size = UDim2.fromOffset(80, 30), Position = UDim2.fromOffset(10, 8) })
	local poses = { "idle", "attack", "parry", "hurt" }
	local n = 0
	for _, id in Cards.Order do
		local cell = UI.frame(grid, { BackgroundTransparency = 1 })
		local holder = UI.frame(cell, { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(3, 0), BackgroundTransparency = 1 })
		local an = Animator.new(holder, { kind = "creature", species = id, shiny = (n % 7 == 6) }):track()
		task.spawn(function() while holder.Parent do an:play(poses[(n % 4) + 1]) task.wait(1.4 + (n % 3) * 0.2) end end)
		n += 1
		UI.label(cell, Cards.Species[id].name.pt, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 58), TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, TextScaled = false })
	end
	for i = 1, 5 do
		local cell = UI.frame(grid, { BackgroundTransparency = 1 })
		local holder = UI.frame(cell, { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(3, 0), BackgroundTransparency = 1 })
		local an = Animator.new(holder, { kind = "trainer", appearance = { body = 1, hair = i % 2 + 1, outfit = i, skin = i, hairColor = i } }):track()
		task.spawn(function() local k = 1 while holder.Parent do an:play(({ "idle", "walk", "attack", "parry", "hurt" })[k]) k = k % 5 + 1 task.wait(1.1) end end)
		UI.label(cell, "Treinador " .. i, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 58), TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center })
	end
end
function G.start() end
return G
