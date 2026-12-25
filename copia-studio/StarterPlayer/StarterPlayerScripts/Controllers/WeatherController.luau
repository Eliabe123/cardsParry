--!strict
-- A chuva segue a câmera (a neblina é da LightMood, que muda aos poucos). O vento avisa antes (partículas leves e rajada de som). "Menos efeitos" corta as gotas pela metade.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Sense = require(script.Parent.Parent.Lib.WorldSense)
local C = {}
-- partículas por segundo em cada clima
local RAIN = { Rain = 260, Storm = 600 } :: { [string]: number }
local WIND = { Wind = 14, Rain = 22, Storm = 22 } :: { [string]: number }
function C.start()
	local part = Instance.new("Part") part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.new(60, 1, 60) part.Name = "WeatherEmitter" part.Parent = workspace
	local rain = Instance.new("ParticleEmitter")
	rain.Rate = 0 rain.Lifetime = NumberRange.new(1.1) rain.Speed = NumberRange.new(70) rain.EmissionDirection = Enum.NormalId.Bottom rain.SpreadAngle = Vector2.new(4, 4)
	rain.Size = NumberSequence.new(0.15) rain.Transparency = NumberSequence.new(0.45) rain.Color = ColorSequence.new(Color3.fromRGB(170, 200, 255)) rain.LightEmission = 0.3 rain.Parent = part
	local wind = Instance.new("ParticleEmitter")
	wind.Rate = 0 wind.Lifetime = NumberRange.new(2.5) wind.Speed = NumberRange.new(18, 30) wind.EmissionDirection = Enum.NormalId.Right wind.SpreadAngle = Vector2.new(15, 15)
	wind.Size = NumberSequence.new(0.2) wind.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }) wind.Color = ColorSequence.new(Color3.fromRGB(235, 235, 220)) wind.Parent = part
	local function apply()
		local w = RS:GetAttribute("Weather") or "Clear"
		local k = if Sense.less() then 0.5 else 1
		rain.Rate = (RAIN[w] or 0) * k
		wind.Rate = (WIND[w] or 0) * k
	end
	RS:GetAttributeChangedSignal("Weather"):Connect(apply)
	Sense.onLess(apply)
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		part.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 28, 0))
	end)
end
return C
