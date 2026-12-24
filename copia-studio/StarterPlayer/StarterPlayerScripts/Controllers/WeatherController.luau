--!strict
-- Chuva e neblina seguem a câmera. O vento avisa antes (partículas leves e rajada de som).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local C = {}
function C.start()
	local part = Instance.new("Part") part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.new(60, 1, 60) part.Name = "WeatherEmitter" part.Parent = workspace
	local rain = Instance.new("ParticleEmitter")
	rain.Rate = 0 rain.Lifetime = NumberRange.new(1.1) rain.Speed = NumberRange.new(70) rain.EmissionDirection = Enum.NormalId.Bottom rain.SpreadAngle = Vector2.new(4, 4)
	rain.Size = NumberSequence.new(0.15) rain.Transparency = NumberSequence.new(0.45) rain.Color = ColorSequence.new(Color3.fromRGB(170, 200, 255)) rain.LightEmission = 0.3 rain.Parent = part
	local wind = Instance.new("ParticleEmitter")
	wind.Rate = 0 wind.Lifetime = NumberRange.new(2.5) wind.Speed = NumberRange.new(18, 30) wind.EmissionDirection = Enum.NormalId.Right wind.SpreadAngle = Vector2.new(15, 15)
	wind.Size = NumberSequence.new(0.2) wind.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }) wind.Color = ColorSequence.new(Color3.fromRGB(235, 235, 220)) wind.Parent = part
	local atm = Lighting:FindFirstChild("HD2D_Atmosphere") :: Atmosphere?
	local baseDensity = atm and atm.Density or 0.3
	local function apply()
		local w = RS:GetAttribute("Weather")
		rain.Rate = if w == "Rain" then 260 elseif w == "Storm" then 600 else 0
		wind.Rate = if w == "Wind" then 14 elseif w == "Rain" or w == "Storm" then 22 else 0
		if atm then atm.Density = if w == "Storm" then baseDensity + 0.25 elseif w == "Rain" then baseDensity + 0.12 else baseDensity end
	end
	RS:GetAttributeChangedSignal("Weather"):Connect(apply)
	apply()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		part.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 28, 0))
	end)
end
return C
