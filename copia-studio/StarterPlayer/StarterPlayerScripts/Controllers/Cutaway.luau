--!strict
-- Corte de maquete: o que fica entre a câmera e o jogador some suavemente (a casa inteira, não um pedaço de parede).
-- Sem isto a câmera do Roblox pulava para dentro do moinho e o Treinador ocupava a tela toda.
-- As folhas das árvores são cuidadas pelo AmbientLife, que já as move a cada quadro.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local WorldCamera = require(script.Parent.WorldCamera)
local C = {}
local lp = Players.LocalPlayer
local CELL = 16
local FADE = 0.88 -- peça solta (coluna, pedra): fica um vulto
local BASE = 1.7 -- construção: some inteira, menos o alicerce, para não virar névoa de vinte paredes sobrepostas
local GROUPS = { House = true, Mill = true, Gate = true, MerchantStall = true, Smithy = true, Well = true, Lamp = true, Sign = true }
local SKIP = { Hill = true, BellArch = true, Boat = true, Dock = true, Garden = true, Campfire_village = true, Campfire_ruins = true, Campfire_deep = true }
local grid: { [string]: { [BasePart]: boolean } } = {}
local keysOf: { [BasePart]: { string } } = {}
local groupOf: { [BasePart]: Model } = {}
type Fading = { v: number, till: number, goal: number, guis: { SurfaceGui } }
local fading: { [BasePart]: Fading } = {}

local function key(x: number, z: number): string return math.floor(x / CELL) .. "," .. math.floor(z / CELL) end
local function add(world: Instance, i: Instance)
	if not i:IsA("BasePart") or keysOf[i] or i.Transparency > 0.3 or CollectionService:HasTag(i, "Sway") then return end
	local top: Instance = i
	while top.Parent and top.Parent ~= world do top = top.Parent end
	if SKIP[top.Name] then return end
	local cf, h = i.CFrame, i.Size / 2
	local r, u, l = cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z
	local ex = math.abs(r.X) + math.abs(u.X) + math.abs(l.X)
	local ey = math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y)
	local ez = math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z)
	local grouped = GROUPS[top.Name] and top:IsA("Model")
	if not grouped and (cf.Y + ey < 2.8 or ex > 60 or ez > 60) then return end -- chão e placas enormes
	if grouped then groupOf[i] = top :: Model end
	local list = {}
	for x = math.floor((cf.X - ex) / CELL), math.floor((cf.X + ex) / CELL) do
		for z = math.floor((cf.Z - ez) / CELL), math.floor((cf.Z + ez) / CELL) do
			local k = x .. "," .. z
			grid[k] = grid[k] or {}
			grid[k][i] = true
			table.insert(list, k)
		end
	end
	keysOf[i] = list
end
local function drop(i: Instance)
	local list = keysOf[i :: BasePart]
	if not list then return end
	for _, k in list do if grid[k] then grid[k][i :: BasePart] = nil end end
	keysOf[i :: BasePart] = nil
	groupOf[i :: BasePart] = nil
	fading[i :: BasePart] = nil
end
-- o segmento a→b passa por dentro da peça?
local function crosses(p: BasePart, a: Vector3, b: Vector3): boolean
	local cf, h = p.CFrame, p.Size / 2 + Vector3.new(0.3, 0.3, 0.3)
	local o, e = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
	local d = e - o
	local t0, t1 = 0, 1
	for _, ax in { "X", "Y", "Z" } do
		local oo, dd, hh = (o :: any)[ax], (d :: any)[ax], (h :: any)[ax]
		if math.abs(dd) < 1e-6 then
			if math.abs(oo) > hh then return false end
		else
			local n, f = (-hh - oo) / dd, (hh - oo) / dd
			if n > f then n, f = f, n end
			t0, t1 = math.max(t0, n), math.min(t1, f)
			if t0 > t1 then return false end
		end
	end
	return true
end
local function mark(p: BasePart, now: number, goal: number)
	local f = fading[p]
	if f then f.till = now + 0.35 return end
	local guis = {}
	for _, g in p:GetChildren() do if g:IsA("SurfaceGui") then table.insert(guis, g) end end
	fading[p] = { v = p.LocalTransparencyModifier, till = now + 0.35, goal = goal, guis = guis }
end

local want = 27
local function look(now: number)
	local cam = workspace.CurrentCamera
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local film = WorldCamera.filming() -- conversa ou cena de consequência
	if not root or (cam.CameraType ~= Enum.CameraType.Custom and not film) or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Arena") or lp:GetAttribute("InBattle") ~= nil then return end
	local side = cam.CFrame.RightVector * (if film then 3.2 else 1.8)
	local focus, back, reach = cam.Focus.Position, -cam.CFrame.LookVector, want
	local base = root.Position
	if film then base = WorldCamera.subject focus = base back = (cam.CFrame.Position - base).Unit reach = (cam.CFrame.Position - base).Magnitude end
	local eye = focus + back * reach
	local pts = { base, base + Vector3.new(0, 2.8, 0), base - Vector3.new(0, 1.8, 0), base + side, base - side }
	local seen: { [BasePart]: boolean } = {}
	local done: { [Model]: boolean } = {}
	local any = false
	for s = 0, reach + 8, CELL / 2 do
		local q = focus + back * s
		for dx = -1, 1 do for dz = -1, 1 do
			local cell = grid[key(q.X + dx * CELL * 0.5, q.Z + dz * CELL * 0.5)]
			if cell then
				for p in cell do
					if seen[p] then continue end
					seen[p] = true
					local g = groupOf[p]
					if g and done[g] then continue end
					for _, a in pts do
						if crosses(p, a, eye) then
							any = true
							if g then
								done[g] = true
								local floor = math.huge
								local all = g:GetDescendants()
								for _, d in all do if d:IsA("BasePart") then floor = math.min(floor, d.Position.Y - d.Size.Y / 2) end end
								for _, d in all do if d:IsA("BasePart") and d.Position.Y + math.min(d.Size.Y, d.Size.Magnitude) / 2 > floor + BASE then mark(d, now, 1) end end
							else mark(p, now, FADE) end
							break
						end
					end
				end
			end
		end end
	end
	-- nada na frente: a distância de agora é a que o jogador escolheu
	if not any and not film then want = math.clamp((cam.CFrame.Position - focus).Magnitude, 8, 60) end
end

function C.start()
	task.spawn(function()
		local world = workspace:WaitForChild("World", 60)
		if not world then return end
		world.DescendantAdded:Connect(function(i) task.defer(add, world, i) end)
		world.DescendantRemoving:Connect(drop)
		for n, i in world:GetDescendants() do add(world, i) if n % 1500 == 0 then task.wait() end end
	end)
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		acc += dt
		if acc > 0.08 then acc = 0 look(now) end
		for p, f in fading do
			local goal = if now < f.till then f.goal else 0
			local v = if goal > f.v then math.min(goal, f.v + dt * 6) else math.max(goal, f.v - dt * 4)
			if v ~= f.v then
				f.v = v
				p.LocalTransparencyModifier = v
				for _, g in f.guis do g.Enabled = v < 0.4 end
			end
			if v <= 0 and goal == 0 then fading[p] = nil end
		end
	end)
end
return C
