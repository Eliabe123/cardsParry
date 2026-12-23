--!strict
-- Cria o mapa por código ao iniciar o servidor. Nada depende de peça montada à mão.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.Configs.World)
local M = {}
local rng = Random.new(2026)
local root: Folder

local COL = {
	grass = Color3.fromRGB(112, 165, 96), grass2 = Color3.fromRGB(78, 128, 84), sand = Color3.fromRGB(208, 184, 134), wood = Color3.fromRGB(128, 90, 60),
	plaster = Color3.fromRGB(228, 210, 178), roof = Color3.fromRGB(178, 88, 72), stone = Color3.fromRGB(122, 118, 134), dark = Color3.fromRGB(58, 52, 74),
	water = Color3.fromRGB(78, 150, 210), leaf = { Color3.fromRGB(86, 150, 78), Color3.fromRGB(104, 170, 84), Color3.fromRGB(64, 124, 90), Color3.fromRGB(150, 160, 70) },
}
local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do (p :: any)[k] = v end
	p.Parent = parent
	return p
end
local function cyl(parent: Instance, pos: Vector3, h: number, r: number, color: Color3, mat: Enum.Material?): Part
	return part(parent, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or Enum.Material.SmoothPlastic })
end

local function house(parent: Instance, pos: Vector3, rotY: number, w: number, d: number)
	local m = Instance.new("Model") m.Name = "House"
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0)
	part(m, { Size = Vector3.new(w, 8, d), CFrame = base * CFrame.new(0, 4, 0), Color = COL.plaster, Material = Enum.Material.Concrete })
	part(m, { Size = Vector3.new(w + 1, 1, d + 1), CFrame = base * CFrame.new(0, 0.6, 0), Color = COL.stone, Material = Enum.Material.Cobblestone })
	local rl = part(m, { Size = Vector3.new(w + 2, 1, d / 2 + 2), CFrame = base * CFrame.new(0, 10, -d / 4 - 0.2) * CFrame.Angles(math.rad(35), 0, 0), Color = COL.roof, Material = Enum.Material.Slate })
	part(m, { Size = Vector3.new(w + 2, 1, d / 2 + 2), CFrame = base * CFrame.new(0, 10, d / 4 + 0.2) * CFrame.Angles(math.rad(-35), 0, 0), Color = COL.roof, Material = Enum.Material.Slate })
	part(m, { Size = Vector3.new(3, 5, 0.4), CFrame = base * CFrame.new(0, 2.7, d / 2 + 0.1), Color = COL.wood, Material = Enum.Material.Wood })
	local win = part(m, { Size = Vector3.new(2.2, 2.2, 0.3), CFrame = base * CFrame.new(w / 3, 5, d / 2 + 0.1), Color = Color3.fromRGB(255, 214, 130), Material = Enum.Material.Neon })
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 200, 120) l.Range = 14 l.Brightness = 0.8 l.Parent = win
	CollectionService:AddTag(m, "House")
	m.Parent = parent
end

local function tree(parent: Instance, pos: Vector3, s: number)
	local h = 6 * s
	cyl(parent, pos + Vector3.new(0, h / 2, 0), h, 0.7 * s, COL.wood, Enum.Material.Wood).CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local c = COL.leaf[rng:NextInteger(1, #COL.leaf)]
	part(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(7, 6, 7) * s, Position = pos + Vector3.new(0, h + 1.5 * s, 0), Color = c, Material = Enum.Material.Grass })
	part(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(5, 4.5, 5) * s, Position = pos + Vector3.new(1.5 * s, h + 3.8 * s, 0.5 * s), Color = c:Lerp(Color3.new(1, 1, 1), 0.12), Material = Enum.Material.Grass })
end

local function campfire(parent: Instance, id: string, pos: Vector3)
	local m = Instance.new("Model") m.Name = "Campfire_" .. id
	for i = 1, 7 do
		local a = math.rad(i * 51)
		part(m, { Size = Vector3.new(1.6, 1.2, 1.6), Position = pos + Vector3.new(math.cos(a) * 3.6, 0.7, math.sin(a) * 3.6), Color = COL.stone, Material = Enum.Material.Cobblestone, Shape = Enum.PartType.Ball })
	end
	part(m, { Size = Vector3.new(0.9, 0.9, 5), CFrame = CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, math.rad(30), math.rad(8)), Color = COL.wood, Material = Enum.Material.Wood })
	part(m, { Size = Vector3.new(0.9, 0.9, 5), CFrame = CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, math.rad(-35), math.rad(-8)), Color = COL.wood, Material = Enum.Material.Wood })
	local core = part(m, { Name = "Flame", Size = Vector3.new(1.6, 1.6, 1.6), Position = pos + Vector3.new(0, 1.6, 0), Shape = Enum.PartType.Ball, Color = Color3.fromRGB(255, 160, 60), Material = Enum.Material.Neon, CanCollide = false })
	local fire = Instance.new("Fire") fire.Size = 7 fire.Heat = 8 fire.Color = Color3.fromRGB(255, 150, 50) fire.SecondaryColor = Color3.fromRGB(255, 80, 30) fire.Parent = core
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 170, 90) l.Range = 38 l.Brightness = 2.2 l.Shadows = true l.Parent = core
	local trigger = part(m, { Name = "Trigger", Size = Vector3.new(14, 6, 14), Position = pos + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false })
	local pp = Instance.new("ProximityPrompt") pp.ActionText = "Descansar" pp.ObjectText = W.Fires[id].name.pt pp.HoldDuration = 0 pp.MaxActivationDistance = 12 pp.RequiresLineOfSight = false pp.Parent = core
	core:SetAttribute("FireId", id)
	CollectionService:AddTag(core, "Fogueira")
	m.Parent = parent
end

local function build()
	local old = workspace:FindFirstChild("World")
	if old then old:Destroy() end
	root = Instance.new("Folder") root.Name = "World" root.Parent = workspace
	-- chão
	part(root, { Name = "GroundMain", Size = Vector3.new(780, 0.4, 640), Position = Vector3.new(30, 0.2, -30), Color = COL.grass, Material = Enum.Material.Grass })
	part(root, { Name = "GroundForest", Size = Vector3.new(260, 0.5, 300), Position = Vector3.new(235, 0.25, 40), Color = COL.grass2, Material = Enum.Material.Grass })
	-- praça da vila e caminhos
	cyl(root, Vector3.new(0, 0.45, 0), 0.4, 36, COL.sand, Enum.Material.Sand)
	part(root, { Name = "PathN", Size = Vector3.new(8, 0.45, 260), Position = Vector3.new(-30, 0.42, -150), Color = COL.sand, Material = Enum.Material.Sand })
	part(root, { Name = "PathE", Size = Vector3.new(380, 0.45, 8), Position = Vector3.new(190, 0.42, 24), Color = COL.sand, Material = Enum.Material.Sand })
	part(root, { Name = "PathN2", Size = Vector3.new(8, 0.45, 40), Position = Vector3.new(-14, 0.41, -22), Color = COL.sand, Material = Enum.Material.Sand, Orientation = Vector3.new(0, 40, 0) })
	-- casas
	for i, h in { { Vector3.new(-30, 0, -12), 20, 14, 12 }, { Vector3.new(-26, 0, 16), 200, 12, 12 }, { Vector3.new(30, 0, 16), 160, 14, 12 }, { Vector3.new(-2, 0, -34), 0, 16, 12 }, { Vector3.new(36, 0, -22), 330, 12, 10 }, { Vector3.new(-12, 0, 48), 180, 12, 12 } } do
		house(root, h[1], h[2], h[3], h[4])
	end
	-- poço
	cyl(root, Vector3.new(8, 1.5, 4), 3, 2.6, COL.stone, Enum.Material.Cobblestone)
	cyl(root, Vector3.new(8, 3.1, 4), 0.3, 2.0, COL.water, Enum.Material.Glass)
	campfire(root, "village", W.Fires.village.pos)
	campfire(root, "ruins", W.Fires.ruins.pos)
	campfire(root, "deep", W.Fires.deep.pos)
	-- lagoa
	local pond = cyl(root, Vector3.new(-48, 0.5, 52), 0.3, 22, COL.water, Enum.Material.Glass)
	pond.Transparency = 0.25 pond.Name = "Pond"
	cyl(root, Vector3.new(-48, 0.4, 52), 0.5, 25, COL.sand, Enum.Material.Sand)
	part(root, { Name = "Dock", Size = Vector3.new(4, 0.6, 14), Position = Vector3.new(-42, 1, 38), Color = COL.wood, Material = Enum.Material.WoodPlanks })
	-- morro do Tito
	cyl(root, Vector3.new(60, 2.5, 50), 5, 16, COL.grass, Enum.Material.Grass)
	-- placas e mercadoria
	local stall = Instance.new("Model") stall.Name = "MerchantStall" stall.Parent = root
	part(stall, { Size = Vector3.new(9, 4, 4), Position = Vector3.new(24, 2.2, -14), Color = COL.wood, Material = Enum.Material.Wood })
	part(stall, { Size = Vector3.new(10.5, 0.6, 6), Position = Vector3.new(24, 7.4, -14), Color = COL.roof, Material = Enum.Material.Fabric })
	for _, x in { -4.5, 4.5 } do part(stall, { Size = Vector3.new(0.6, 5, 0.6), Position = Vector3.new(24 + x, 5, -16.2), Color = COL.wood, Material = Enum.Material.Wood }) end
	CollectionService:AddTag(stall, "MerchantStall")
	-- ruínas do Boss 1
	local ruin = Instance.new("Folder") ruin.Name = "Ruins" ruin.Parent = root
	cyl(ruin, Vector3.new(-35, 0.45, -215), 0.5, 30, Color3.fromRGB(96, 92, 112), Enum.Material.Slate)
	for i = 1, 9 do
		local a = math.rad(i * 40)
		local h = rng:NextInteger(5, 14)
		part(ruin, { Name = "Column", Size = Vector3.new(3.4, h, 3.4), Position = Vector3.new(-35 + math.cos(a) * 24, h / 2, -215 + math.sin(a) * 24), Color = COL.stone, Material = Enum.Material.Slate, Orientation = Vector3.new(rng:NextInteger(-4, 4), rng:NextInteger(0, 90), rng:NextInteger(-4, 4)) })
	end
	part(ruin, { Name = "ArchL", Size = Vector3.new(3, 14, 3), Position = Vector3.new(-30, 7, -150 - 20), Color = COL.stone, Material = Enum.Material.Slate })
	part(ruin, { Name = "ArchR", Size = Vector3.new(3, 14, 3), Position = Vector3.new(-30 + 12, 7, -150 - 20), Color = COL.stone, Material = Enum.Material.Slate })
	part(ruin, { Name = "ArchTop", Size = Vector3.new(18, 3, 3.4), Position = Vector3.new(-24, 15, -170), Color = COL.stone, Material = Enum.Material.Slate })
	-- cenário do Boss 2 (toca) e Boss 3 (pico)
	local cave = Instance.new("Folder") cave.Name = "Burrow" cave.Parent = root
	cyl(cave, Vector3.new(335, 0.45, 115), 0.5, 26, Color3.fromRGB(86, 70, 60), Enum.Material.Mud)
	for i = 1, 7 do local a = math.rad(i * 51) part(cave, { Shape = Enum.PartType.Ball, Size = Vector3.new(14, 11, 14), Position = Vector3.new(335 + math.cos(a) * 30, 3, 115 + math.sin(a) * 30), Color = Color3.fromRGB(110, 92, 78), Material = Enum.Material.Rock }) end
	local peak = Instance.new("Folder") peak.Name = "Stormpeak" peak.Parent = root
	cyl(peak, Vector3.new(-290, 1.2, -270), 2.4, 32, Color3.fromRGB(88, 94, 120), Enum.Material.Slate)
	for i = 1, 6 do local a = math.rad(i * 60 + 20) part(peak, { Size = Vector3.new(6, rng:NextInteger(12, 26), 6), Position = Vector3.new(-290 + math.cos(a) * 34, 8, -270 + math.sin(a) * 34), Color = Color3.fromRGB(70, 76, 102), Material = Enum.Material.Slate, Orientation = Vector3.new(rng:NextInteger(-10, 10), rng:NextInteger(0, 90), rng:NextInteger(-10, 10)) }) end
	for id, b in W.Bosses do
		local m = part(root, { Name = "BossSpot_" .. id, Size = Vector3.new(2, 1, 2), Position = b.pos + Vector3.new(0, 1, 0), Transparency = 1, CanCollide = false })
		m:SetAttribute("BossId", id)
		CollectionService:AddTag(m, "BossSpot")
	end
	for id, n in W.Npcs do
		local m = part(root, { Name = "NpcSpot_" .. id, Size = Vector3.new(2, 1, 2), Position = n.pos + Vector3.new(0, 1, 0), Transparency = 1, CanCollide = false })
		m:SetAttribute("NpcId", id)
		CollectionService:AddTag(m, "NpcSpot")
	end
	-- floresta, em lotes para não travar o servidor
	local forest = Instance.new("Folder") forest.Name = "Forest" forest.Parent = root
	local n = 0
	local function ok(p: Vector3): boolean
		-- longe da vila, das trilhas e dos pontos importantes
		if (Vector3.new(p.X, 0, p.Z)).Magnitude < 70 then return false end
		if math.abs(p.X + 30) < 10 and p.Z < 0 then return false end
		if math.abs(p.Z - 24) < 10 and p.X > 0 then return false end
		for _, b in W.Bosses do if (Vector3.new(p.X, 0, p.Z) - Vector3.new(b.pos.X, 0, b.pos.Z)).Magnitude < 40 then return false end end
		for _, f in W.Fires do if (Vector3.new(p.X, 0, p.Z) - Vector3.new(f.pos.X, 0, f.pos.Z)).Magnitude < 20 then return false end end
		if (Vector3.new(p.X + 48, 0, p.Z - 52)).Magnitude < 32 then return false end
		return true
	end
	local tries = 0
	while n < 190 and tries < 2000 do
		tries += 1
		local x = rng:NextNumber(-330, 390)
		local z = rng:NextNumber(-310, 250)
		local dens = if x > 110 then 1 else 0.25
		if rng:NextNumber() < dens then
			local p = Vector3.new(x, 0, z)
			if ok(p) then
				tree(forest, p, rng:NextNumber(0.8, 1.5))
				n += 1
				if n % 14 == 0 then task.wait() end
			end
		end
	end
	for i = 1, 70 do
		local p = Vector3.new(rng:NextNumber(-330, 390), 0, rng:NextNumber(-310, 250))
		if ok(p) then part(root, { Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(2, 5), rng:NextNumber(1.5, 3.5), rng:NextNumber(2, 5)), Position = p + Vector3.new(0, 0.5, 0), Color = COL.stone:Lerp(COL.grass2, rng:NextNumber(0, 0.4)), Material = Enum.Material.Rock }) end
	end
	root:SetAttribute("Built", true)
end
function M.start() task.spawn(build) end
return M
