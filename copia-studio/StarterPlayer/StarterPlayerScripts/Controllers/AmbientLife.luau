--!strict
-- Régua: "em qualquer print, 5 coisas se mexem". Aqui: fumaça nas chaminés, folhas ao vento, poeira de luz e brilho na lagoa
-- (os bichos e NPCs já andam; a fogueira já tem fogo). Tudo só no cliente e barato.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local M = {}

local function anchoredPart(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.Parent = workspace
	return p
end

local function smokeFor(house: Model)
	if house:GetAttribute("AmbientSmoke") then return end
	house:SetAttribute("AmbientSmoke", true) -- só no cliente (atributo local)
	local cf, size = house:GetBoundingBox()
	local top = anchoredPart("ChimneySmoke", Vector3.new(1, 1, 1))
	top.Position = cf.Position + Vector3.new(size.X * 0.25, size.Y * 0.5 + 1.2, 0)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(215, 215, 220))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.6, 0.88), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.8) })
	e.Lifetime = NumberRange.new(4, 6)
	e.Rate = 3
	e.Speed = NumberRange.new(2, 3)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Acceleration = Vector3.new(1.5, 0.5, 0.6) -- o vento empurra a fumaça
	e.LightInfluence = 0.6
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Parent = top
end

-- Pássaro: dois traços escuros que batem as asas, cruzando o céu devagar (só de dia, só na vila)
local function spawnBird(cam: Camera)
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then return end
	flat = flat.Unit
	local right = flat:Cross(Vector3.yAxis)
	local from = cam.CFrame.Position + flat * 70 - right * 60 + Vector3.new(0, math.random(22, 34), 0)
	local to = cam.CFrame.Position + flat * 90 + right * 60 + Vector3.new(0, math.random(24, 40), 0)
	local p = anchoredPart("Bird", Vector3.one)
	p.Position = from
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(34, 16)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = p
	local wings = {}
	for i = 1, 2 do
		local w = Instance.new("Frame")
		w.BorderSizePixel = 0
		w.BackgroundColor3 = Color3.fromRGB(40, 36, 52)
		w.Size = UDim2.fromOffset(15, 3)
		w.AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 0.5)
		w.Position = UDim2.fromScale(0.5, 0.5)
		w.Parent = bb
		wings[i] = w
	end
	local dur = math.random(16, 22)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = (os.clock() - t0) / dur
		if a >= 1 or not p.Parent then conn:Disconnect() p:Destroy() return end
		p.Position = from:Lerp(to, a) + Vector3.new(0, math.sin(a * 9) * 1.2, 0)
		-- bate as asas: ~4 batidas por segundo
		local flap = math.sin((os.clock() - t0) * 24) * 22
		wings[1].Rotation = flap
		wings[2].Rotation = -flap
	end)
end

function M.start()
	local lp = Players.LocalPlayer
	-- Copas das árvores balançam com o vento (só no cliente; só as próximas da câmera; mais forte na tempestade)
	do
		local swaying: { { part: BasePart, base: Vector3, phase: number } } = {}
		local lastScan = 0
		local WIND = { Clear = 1, Wind = 2.2, Rain = 1.6, Storm = 3.2 }
		RunService.Heartbeat:Connect(function()
			local cam = workspace.CurrentCamera
			local world = workspace:FindFirstChild("World")
			local forest = world and world:FindFirstChild("Forest")
			if not cam or not forest then return end
			local now = os.clock()
			if now - lastScan > 2 then
				lastScan = now
				for _, e in swaying do if e.part.Parent then e.part.Position = e.base end end
				table.clear(swaying)
				local cp = cam.CFrame.Position
				for _, p in forest:GetChildren() do
					if p:IsA("BasePart") and p.Shape == Enum.PartType.Ball and (p.Position - cp).Magnitude < 130 then
						table.insert(swaying, { part = p, base = p.Position, phase = (p.Position.X * 0.13 + p.Position.Z * 0.07) })
					end
				end
			end
			local k = WIND[RS:GetAttribute("Weather") or "Clear"] or 1
			for _, e in swaying do
				if e.part.Parent then
					local w = now * 0.9 + e.phase
					e.part.Position = e.base + Vector3.new(math.sin(w) * 0.28 * k, 0, math.cos(w * 0.8) * 0.16 * k)
				end
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(math.random(9, 20))
			local cam = workspace.CurrentCamera
			if cam and not RS:GetAttribute("Night") and not lp:GetAttribute("InBattle") and workspace:FindFirstChild("World") and cam.CameraType ~= Enum.CameraType.Scriptable then
				spawnBird(cam)
			end
		end
	end)
	-- folhas e poeira de luz seguem a câmera
	local air = anchoredPart("AmbientAir", Vector3.new(90, 1, 90))
	local leaves = Instance.new("ParticleEmitter")
	leaves.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	leaves.Color = ColorSequence.new(Color3.fromRGB(190, 215, 120), Color3.fromRGB(235, 200, 110))
	leaves.Size = NumberSequence.new(0.35)
	leaves.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
	leaves.Lifetime = NumberRange.new(7, 11)
	leaves.Rate = 5
	leaves.Speed = NumberRange.new(0.5, 1.5)
	leaves.Acceleration = Vector3.new(3, -0.6, 1.2)
	leaves.RotSpeed = NumberRange.new(-90, 90)
	leaves.Rotation = NumberRange.new(0, 360)
	leaves.LightEmission = 0.4
	leaves.Parent = air

	for _, h in CollectionService:GetTagged("House") do if h:IsA("Model") then smokeFor(h) end end
	CollectionService:GetInstanceAddedSignal("House"):Connect(function(h) if h:IsA("Model") then task.defer(smokeFor, h) end end)

	local pond: BasePart? = nil
	local t0 = os.clock()
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then air.Position = cam.CFrame.Position + Vector3.new(0, 14, 0) end
		-- de noite a poeira de luz some
		leaves.Rate = if RS:GetAttribute("Night") then 1 else 5
		if not pond or not pond.Parent then
			local w = workspace:FindFirstChild("World")
			pond = w and w:FindFirstChild("Pond") :: BasePart?
		end
		if pond then pond.Transparency = 0.25 + 0.07 * math.sin((os.clock() - t0) * 1.4) end
	end)
end
return M
