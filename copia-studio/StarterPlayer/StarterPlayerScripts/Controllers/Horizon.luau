--!strict
-- Fundo do vale, só no cliente: montanhas em degraus com neve e nuvens de blocos que andam devagar.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local H = {}
local rgb = Color3.fromRGB
local CENTER = Vector3.new(30, 0, -30)
local clouds: { { parts: { BasePart }, off: { Vector3 }, pos: Vector3, speed: number } } = {}

local function block(parent: Instance, pos: Vector3, size: Vector3, yaw: number, color: Color3, alpha: number?): Part
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Plaster
	p.Size = size p.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) p.Color = color p.Transparency = alpha or 0
	p.Parent = parent
	return p
end

function H.start()
	local folder = Instance.new("Folder")
	folder.Name = "Horizon"
	local rng = Random.new(77)
	-- duas filas: a de trás mais alta e mais azul
	for ring = 1, 2 do
		local n = if ring == 1 then 20 else 16
		for i = 1, n do
			local a = (i + (ring - 1) * 0.5) / n * math.pi * 2 + rng:NextNumber(-0.06, 0.06)
			local r = if ring == 1 then rng:NextNumber(520, 580) else rng:NextNumber(720, 800)
			local c = CENTER + Vector3.new(math.cos(a) * r * 1.12, 0, math.sin(a) * r)
			local h = if ring == 1 then rng:NextNumber(55, 105) else rng:NextNumber(130, 210)
			local w = h * rng:NextNumber(1.3, 1.8)
			local base = if ring == 1 then rgb(104, 124, 138) else rgb(122, 134, 172)
			local y, yaw = 0, -a + rng:NextNumber(-0.3, 0.3)
			local steps = 5
			for k = 1, steps do
				local seg = h * (0.3 - k * 0.035)
				local top = k >= (if ring == 1 then 5 else 4)
				block(folder, c + Vector3.new(rng:NextNumber(-0.05, 0.05) * w, y + seg / 2, 0), Vector3.new(w, seg, w * 0.8), yaw + k * 0.09, if top then rgb(232, 238, 250) else base:Lerp(rgb(170, 176, 204), k * 0.09))
				y += seg - 1
				w *= 0.7
			end
		end
	end
	-- nuvens
	for i = 1, 13 do
		local c = { parts = {}, off = {}, pos = Vector3.new(rng:NextNumber(-560, 620), rng:NextNumber(150, 215), rng:NextNumber(-520, 460)), speed = rng:NextNumber(2, 4.5) }
		local s = rng:NextNumber(0.8, 1.7)
		for k, q in { { 0, 0, 0, 54, 11, 28 }, { 10, 8, 2, 28, 9, 20 }, { -22, 2, 5, 24, 8, 18 }, { 27, -1, -5, 22, 7, 16 } } do
			local off = Vector3.new(q[1], q[2], q[3]) * s
			c.parts[k] = block(folder, c.pos + off, Vector3.new(q[4], q[5], q[6]) * s, 0, if k == 2 then rgb(255, 255, 255) else rgb(238, 243, 252), 0.08)
			c.off[k] = off
		end
		clouds[i] = c
	end
	local lp = game:GetService("Players").LocalPlayer
	-- os lugares de luta ficam fora do vale: lá estas montanhas atravessariam a arena
	local function show() folder.Parent = if lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") then nil else workspace end
	show()
	lp:GetAttributeChangedSignal("InBattle"):Connect(show)
	lp:GetAttributeChangedSignal("Arena"):Connect(show)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.05 or not folder.Parent then return end
		local wind = if RS:GetAttribute("Weather") == "Storm" then 5 elseif RS:GetAttribute("Weather") == "Wind" then 3 else 1
		local ps, cfs = {}, {}
		for _, c in clouds do
			local x = c.pos.X + c.speed * wind * acc
			if x > 640 then x = -580 end
			c.pos = Vector3.new(x, c.pos.Y, c.pos.Z)
			for k, p in c.parts do table.insert(ps, p) table.insert(cfs, CFrame.new(c.pos + c.off[k])) end
		end
		workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		acc = 0
	end)
end
return H
