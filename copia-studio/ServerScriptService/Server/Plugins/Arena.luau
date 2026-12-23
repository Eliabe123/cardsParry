--!strict
-- Arenas no próprio mapa, sem tela de loading. Cada luta reserva um ponto; sem ponto livre, usa o mais próximo livre.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local A = {}
-- um ponto por jogador do servidor e folga: 8 fileiras de 8, longe uma da outra para não aparecer no fundo.
-- As 2 primeiras arenas nascem com o servidor; as outras, só quando alguém precisa.
local PER_ROW, ROWS, ROW_GAP, READY = 8, 8, 480, 2
local SLOTS = PER_ROW * ROWS
local used: { [number]: any } = {}
local root: Folder? = nil

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Slate
	for k, v in props do (p :: any)[k] = v end
	p.Parent = parent
	return p
end

local function build(i: number, center: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Arena_" .. i
	local floor = part(m, { Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 76, 76), CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(78, 70, 98), Material = Enum.Material.Slate })
	part(m, { Name = "Rune", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 50, 50), CFrame = CFrame.new(center + Vector3.new(0, 1.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 110, 220), Material = Enum.Material.Neon, Transparency = 0.86, CanCollide = false })	part(m, { Name = "Inner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 44, 44), CFrame = CFrame.new(center + Vector3.new(0, 1.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(52, 46, 70), Material = Enum.Material.Slate, CanCollide = false })
	for k = 1, 8 do
		if k == 2 then continue end -- sem pilar entre a câmera e a luta
		local ang = math.rad(k * 45)
		local pos = center + Vector3.new(math.cos(ang) * 36, 5, math.sin(ang) * 36)
		local pil = part(m, { Name = "Pillar", Size = Vector3.new(3, 10, 3), Position = pos, Color = Color3.fromRGB(110, 100, 130) })
		local fire = part(m, { Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = pos + Vector3.new(0, 6, 0), Color = Color3.fromRGB(255, 170, 80), Material = Enum.Material.Neon, CanCollide = false })
		local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 170, 90) l.Range = 22 l.Brightness = 1.4 l.Parent = fire
	end
	-- o inimigo fica no lado -Z; os jogadores no lado +Z
	local anchor = part(m, { Name = "EnemyAnchor", Size = Vector3.new(1, 1, 1), Position = center + Vector3.new(15, 4.5, 0), Transparency = 1, CanCollide = false })
	for k = 1, 4 do
		part(m, { Name = "Spot" .. k, Size = Vector3.new(1, 1, 1), Position = center + Vector3.new(-15 - ((k - 1) % 2) * 4, 3.8, -7 + (k - 1) * 4.6), Transparency = 1, CanCollide = false })
	end
	m.PrimaryPart = floor
	CollectionService:AddTag(m, "Arena")
	m.Parent = root
	return m
end

local function rowOf(i: number): number return math.floor((i - 1) / PER_ROW) end
local function centerOf(i: number): Vector3 return Vector3.new(-490 + ((i - 1) % PER_ROW) * 140, 0, -620 - rowOf(i) * ROW_GAP) end
local function ensure(i: number): Model
	local f = root :: Folder
	local m = f:FindFirstChild("Arena_" .. i)
	if m then return m :: Model end
	-- chão escuro que serve de "vazio" ao redor das arenas daquela fileira
	local r = rowOf(i)
	if not f:FindFirstChild("ArenaGround_" .. r) then
		part(f, { Name = "ArenaGround_" .. r, Size = Vector3.new(1400, 4, 400), Position = Vector3.new(0, -2.5, -620 - r * ROW_GAP), Color = Color3.fromRGB(20, 18, 30), Material = Enum.Material.Basalt })
	end
	return build(i, centerOf(i))
end

function A.start()
	local r = workspace:FindFirstChild("Arenas")
	if r then r:Destroy() end
	local f = Instance.new("Folder") f.Name = "Arenas" f.Parent = workspace
	root = f
	for i = 1, READY do ensure(i) end
end

function A.enter(b: any, spec: any)
	local slot
	for i = 1, SLOTS do if not used[i] then slot = i break end end
	if not slot then slot = 1 end -- só acontece com mais de 64 lutas ao mesmo tempo
	used[slot] = b.id
	local m = ensure(slot)
	b.arena = m
	b.arenaSlot = slot
	local spots = {}
	for k = 1, 4 do table.insert(spots, (m:FindFirstChild("Spot" .. k) :: Part).Position) end
	local anchor = (m:FindFirstChild("EnemyAnchor") :: Part).Position
	b.arenaInfo = { slot = slot, enemyPos = anchor, spots = spots, center = (m.PrimaryPart :: Part).Position }
	b.returns = {}
	for i, p in b.participants do
		local char = p.player.Character
		local rootPart = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if rootPart then
			b.returns[p.userId] = rootPart.CFrame
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart.CFrame = CFrame.lookAt(spots[i] + Vector3.new(0, 1, 0), anchor)
			rootPart.Anchored = true
		end
	end
end
function A.join(b: any, player: Player)
	local m = b.arena
	local char = player.Character
	local rootPart = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not m or not rootPart then return end
	local i = #b.participants
	local spot = (m:FindFirstChild("Spot" .. i) :: Part).Position
	b.returns[player.UserId] = rootPart.CFrame
	rootPart.CFrame = CFrame.lookAt(spot + Vector3.new(0, 1, 0), b.arenaInfo.enemyPos)
	rootPart.Anchored = true
end
function A.exit(b: any)
	if b.arenaSlot and used[b.arenaSlot] == b.id then used[b.arenaSlot] = nil end
	for _, p in b.participants do
		local char = p.player.Character
		local rootPart = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if rootPart then
			rootPart.Anchored = false
			local cf = b.returns and b.returns[p.userId]
			if cf then rootPart.CFrame = cf + Vector3.new(0, 2, 0) end
		end
	end
end
return A
