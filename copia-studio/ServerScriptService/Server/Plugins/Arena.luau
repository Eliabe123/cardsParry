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
-- sozinho, o Treinador fica na frente do inimigo
local SPOTS = { Vector3.new(-12, 3.8, 0) }
-- em grupo: os 2 primeiros lado a lado; o 3º e o 4º atrás, no vão entre os da frente. Ninguém tapa ninguém (a carta de cada um vai à frente dele)
local GROUP = { Vector3.new(-8.5, 3.8, 0), Vector3.new(-19.2, 3.8, 0), Vector3.new(-7.7, 3.8, -7.5), Vector3.new(-21.2, 3.8, -7.5) }
local LIFT = Vector3.new(0, 0.6, 0) -- com isto o pé do desenho encosta no piso (o corpo 3D fica escondido)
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
	local floor = part(m, { Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 76, 76), CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1, CastShadow = false })
	-- o resto do cenário é desenhado no cliente (Lib/ArenaScene)
	-- o inimigo fica à direita (+X); os jogadores à esquerda
	local anchor = part(m, { Name = "EnemyAnchor", Size = Vector3.new(1, 1, 1), Position = center + Vector3.new(12.5, 4.5, 0), Transparency = 1, CanCollide = false })
	part(m, { Name = "Spot1", Size = Vector3.new(1, 1, 1), Position = center + SPOTS[1], Transparency = 1, CanCollide = false })
	for k = 1, 4 do part(m, { Name = "Group" .. k, Size = Vector3.new(1, 1, 1), Position = center + GROUP[k], Transparency = 1, CanCollide = false }) end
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
	return build(i, centerOf(i))
end

function A.start()
	local r = workspace:FindFirstChild("Arenas")
	if r then r:Destroy() end
	local f = Instance.new("Folder") f.Name = "Arenas" f.Parent = workspace
	root = f
	for i = 1, READY do ensure(i) end
end

local function claim(id: any): number
	local slot
	for i = 1, SLOTS do if not used[i] then slot = i break end end
	if not slot then slot = 1 end -- só acontece com mais de 64 lutas ao mesmo tempo
	used[slot] = id
	return slot
end
-- ===== o Poço: uma arena só para a descida inteira =====
-- hold() reserva; cada andar entra com spec.hold e ninguém sai do lugar no fim dele; release() devolve todos de uma vez
local function seat(pl: Player, at: Vector3, look: Vector3)
	local char = pl.Character
	local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return end
	r.AssemblyLinearVelocity = Vector3.zero
	r.CFrame = CFrame.lookAt(at + LIFT, look)
	r.Anchored = true
end
function A.hold(id: string): any
	local slot = claim(id)
	return { id = id, slot = slot, model = ensure(slot) }
end
-- lugar da pessoa i de um grupo de n (corpo novo no meio da descida: quem usou Resetar volta para cá, não para a praça)
function A.seat(h: any, pl: Player, i: number, n: number)
	local m = h.model
	seat(pl, (m:FindFirstChild(if n > 1 then "Group" .. math.clamp(i, 1, 4) else "Spot1") :: Part).Position, (m:FindFirstChild("EnemyAnchor") :: Part).Position)
end
function A.put(pl: Player, at: CFrame)
	local char = pl.Character
	local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return end
	r.AssemblyLinearVelocity = Vector3.zero
	r.Anchored = false
	r.CFrame = at
end
function A.release(h: any) if used[h.slot] == h.id then used[h.slot] = nil end end

function A.enter(b: any, spec: any)
	local slot = if spec.hold then spec.hold.slot else claim(b.id)
	local m = ensure(slot)
	b.arena = m
	b.arenaSlot = slot
	local spots = {}
	if #b.participants > 1 then
		for k = 1, 4 do table.insert(spots, (m:FindFirstChild("Group" .. k) :: Part).Position) end
	else table.insert(spots, (m:FindFirstChild("Spot1") :: Part).Position) end
	local anchor = (m:FindFirstChild("EnemyAnchor") :: Part).Position
	b.arenaInfo = { slot = slot, enemyPos = anchor, spots = spots, center = (m.PrimaryPart :: Part).Position }
	if spec.hold then for i, p in b.participants do seat(p.player, spots[i], anchor) end return end -- sem b.returns: ninguém volta para a praça, e a luta não ganha marca no mapa
	b.returns = {}
	for i, p in b.participants do
		local char = p.player.Character
		local rootPart = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if rootPart then
			b.returns[p.userId] = rootPart.CFrame
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart.CFrame = CFrame.lookAt(spots[i] + LIFT, anchor)
			rootPart.Anchored = true
		end
	end
end
-- Entrou mais alguém: todos vão para os lugares de grupo (sozinha, a primeira pessoa estava no meio do caminho)
function A.join(b: any, player: Player)
	local m = b.arena
	if not m then return end
	for i, p in b.participants do
		local char = p.player.Character
		local rootPart = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if p.gone or not rootPart then continue end
		if p.player == player then
			b.returns[p.userId] = rootPart.CFrame
			rootPart.AssemblyLinearVelocity = Vector3.zero
		end
		rootPart.CFrame = CFrame.lookAt((m:FindFirstChild("Group" .. i) :: Part).Position + LIFT, b.arenaInfo.enemyPos)
		rootPart.Anchored = true
	end
end
function A.exit(b: any)
	if b.spec and b.spec.hold then return end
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
