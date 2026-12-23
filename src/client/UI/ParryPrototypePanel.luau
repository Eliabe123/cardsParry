--!strict
local storage = game:GetService("ReplicatedStorage")
local Trove = require(storage.Packages.Trove)
local texts = require(storage.Shared.Configs.TestTexts).ParryPrototype
local view = require(script.Parent.Components.ParryPrototype)

local function start()
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local gui = player:WaitForChild("PlayerGui")
	local labels = if string.sub(player.LocaleId, 1, 2) == "pt" then texts.pt else texts.en
	local screen = Instance.new("ScreenGui")
	screen.Name = "ParryPrototypePanel"
	screen.ResetOnSpawn = false
	local open = view.mount(screen, labels)
	local entry = view.button(
		"Open",
		labels.open,
		UDim2.new(1, -204, 0, 68),
		UDim2.fromOffset(192, 48),
		screen
	)
	local lifetime = Trove.new()
	lifetime:Connect(entry.Activated, open)
	lifetime:Connect(screen.Destroying, function()
		lifetime:Destroy()
	end)
	screen.Parent = gui
end

return table.freeze({ start = start })
