--!strict
-- A chuva segue a câmera (a neblina é da LightMood, que muda aos poucos). O vento avisa antes (partículas leves e rajada de som). "Menos efeitos" corta as gotas pela metade.
-- Na tempestade a chuva cai de lado e há raio: um clarão e, de 1 a 3 segundos depois, o trovão. Quanto maior a espera, mais longe e mais fraco,
-- como o Tito conta. Nada disso acontece em luta, conversa, menu ou filme: o trovão se parece com o rugido do Chefe. "Menos clarão": só o som.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Sense = require(script.Parent.Parent.Lib.WorldSense)
local Sfx = require(script.Parent.Parent.Lib.Sfx)
local Data = require(script.Parent.DataController)
local C = {}
-- partículas por segundo em cada clima
local RAIN = { Rain = 260, Storm = 600 } :: { [string]: number }
local WIND = { Wind = 14, Rain = 22, Storm = 22 } :: { [string]: number }
local lp = Players.LocalPlayer
local rng = Random.new()
local function storm(): boolean return RS:GetAttribute("Weather") == "Storm" end
local function busy(): boolean
	for _, a in { "InBattle", "Arena", "Dialog", "MenuOpen", "Cinema", "Telling" } do if lp:GetAttribute(a) then return true end end
	return workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
end
-- um raio: o céu clareia em 0,08 s e volta em meio segundo. "Bolt" conta os raios, para quem está no mapa levar o susto (StoryController)
local sky: ColorCorrectionEffect
local function bolt()
	local st = Data.settings()
	if not (st and st.reducedFlash) then
		local up = TweenService:Create(sky, TweenInfo.new(0.08), { Brightness = 0.18, Contrast = 0.12 })
		up.Completed:Once(function() TweenService:Create(sky, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 0, Contrast = 0 }):Play() end)
		up:Play()
	end
	local gap = rng:NextNumber(1, 3)
	task.wait(gap)
	if busy() then return end
	local far = (gap - 1) / 2 -- 0 perto, 1 longe
	Sfx.play("thunder", 0.06, 1.1 - 0.5 * far, 0.86 - 0.16 * far)
	lp:SetAttribute("Bolt", ((lp:GetAttribute("Bolt") :: number?) or 0) + 1)
end
local function thunder()
	while true do
		if not storm() then RS:GetAttributeChangedSignal("Weather"):Wait() continue end
		task.wait(2) -- o primeiro raio vem logo: é ele que diz que a chuva virou tempestade
		while storm() do
			if busy() then task.wait(1) continue end
			bolt()
			task.wait(rng:NextNumber(7, 12))
		end
	end
end
function C.start()
	sky = Instance.new("ColorCorrectionEffect") sky.Name = "Clarao" sky.Parent = Lighting
	task.spawn(thunder)
	local part = Instance.new("Part") part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.new(60, 1, 60) part.Name = "WeatherEmitter" part.Parent = workspace
	local rain = Instance.new("ParticleEmitter")
	rain.Rate = 0 rain.Lifetime = NumberRange.new(1.1) rain.Speed = NumberRange.new(70) rain.EmissionDirection = Enum.NormalId.Bottom rain.SpreadAngle = Vector2.new(4, 4)
	-- risco comprido na direção da queda (nesta orientação quem estica é o Squash negativo): um ponto de 0,15 não se via em foto nenhuma
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel rain.Squash = NumberSequence.new(-2)
	rain.Size = NumberSequence.new(0.9) rain.Transparency = NumberSequence.new(0.2) rain.Color = ColorSequence.new(Color3.fromRGB(170, 200, 255)) rain.LightEmission = 0.5 rain.Parent = part
	local wind = Instance.new("ParticleEmitter")
	wind.Rate = 0 wind.Lifetime = NumberRange.new(2.5) wind.Speed = NumberRange.new(18, 30) wind.EmissionDirection = Enum.NormalId.Right wind.SpreadAngle = Vector2.new(15, 15)
	wind.Size = NumberSequence.new(0.2) wind.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }) wind.Color = ColorSequence.new(Color3.fromRGB(235, 235, 220)) wind.Parent = part
	local function apply()
		local w = RS:GetAttribute("Weather") or "Clear"
		local k = if Sense.less() then 0.5 else 1
		rain.Rate = (RAIN[w] or 0) * k
		rain.Acceleration = if w == "Storm" then Vector3.new(46, 0, 12) else Vector3.zero -- a tempestade empurra a chuva de lado
		wind.Rate = (WIND[w] or 0) * k
	end
	RS:GetAttributeChangedSignal("Weather"):Connect(apply)
	Sense.onLess(apply)
	RunService.RenderStepped:Connect(function()
		-- à frente da câmera: metade da chuva caía nas costas de quem olha
		local cf = workspace.CurrentCamera.CFrame
		local look = cf.LookVector
		part.CFrame = CFrame.new(cf.Position + Vector3.new(look.X * 24, 28, look.Z * 24))
	end)
end
return C
