--!strict
local storage = game:GetService("ReplicatedStorage")
local Trove = require(storage.Packages.Trove)
local texts = require(storage.Shared.Configs.TestTexts)
local network = require(script.Parent.Parent.Controllers.NetworkTest)

local function start()
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local gui = player:WaitForChild("PlayerGui")
	local labels = if string.sub(player.LocaleId, 1, 2) == "pt" then texts.pt else texts.en
	local screen = Instance.new("ScreenGui")
	screen.Name = "NetworkTestPanel"
	screen.ResetOnSpawn = false
	local button = Instance.new("TextButton")
	button.Name = "NetworkTest"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -12, 0, 12)
	button.Size = UDim2.fromOffset(192, 48)
	button.BackgroundColor3 = Color3.fromRGB(26, 45, 61)
	button.TextColor3 = Color3.fromRGB(255, 247, 218)
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 17
	button.AutoLocalize = false
	button.Text = labels.waiting
	button.Interactable = false
	button.Parent = screen
	local lifetime = Trove.new()
	lifetime:Connect(screen.Destroying, function()
		lifetime:Destroy()
	end)
	screen.Parent = gui
	network.bind(lifetime, function(send)
		button.Text = labels.ready
		lifetime:Connect(button.Activated, function()
			button.Text = labels.ready
			send()
		end)
		button.Interactable = true
	end, function()
		button.Text = labels.confirmed
	end)
end

return table.freeze({ start = start })
