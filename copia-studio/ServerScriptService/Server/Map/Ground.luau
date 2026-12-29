--!strict
-- Chão do mundo visto pelo servidor: altura num ponto, lugar livre para nascer e passo que desvia de obstáculo.
local W = require(game.ReplicatedStorage.Shared.Configs.World)
local G = {}
local FLAT = 1.3 -- criatura fica no chão baixo: nada de telhado, pedra ou morro
local rp, op = RaycastParams.new(), OverlapParams.new()
rp.RespectCanCollide = true rp.FilterType = Enum.RaycastFilterType.Include
op.RespectCanCollide = true op.FilterType = Enum.RaycastFilterType.Include
local seen: Instance? = nil
local function ready(): boolean
	local w = workspace:FindFirstChild("World")
	if w and w ~= seen then
		seen = w
		rp.FilterDescendantsInstances = { w, workspace:FindFirstChildOfClass("Terrain") or w }
		op.FilterDescendantsInstances = { w }
	end
	return w ~= nil
end
-- altura do chão em (x, z), olhando de 'from' para baixo
function G.y(x: number, z: number, from: number?): number
	if not ready() then return 0 end
	local hit = workspace:Raycast(Vector3.new(x, from or 30, z), Vector3.new(0, -60, 0), rp)
	return if hit then hit.Position.Y else 0
end
-- cabe uma criatura ali? devolve o ponto no chão, ou nil
function G.free(x: number, z: number): Vector3?
	if not ready() then return Vector3.new(x, 0, z) end
	local y = G.y(x, z)
	if y > FLAT then return nil end
	if #workspace:GetPartBoundsInBox(CFrame.new(x, y + 2, z), Vector3.new(2.6, 2.6, 2.6), op) > 0 then return nil end
	return Vector3.new(x, y, z)
end
-- lugar livre mais perto de pos (procura em anéis)
function G.near(pos: Vector3): Vector3
	for r = 0, 16, 2 do
		for i = 0, (if r == 0 then 0 else 7) do
			local a = i / 8 * math.pi * 2
			local p = G.free(pos.X + math.cos(a) * r, pos.Z + math.sin(a) * r)
			if p then return p end
		end
	end
	return Vector3.new(pos.X, G.y(pos.X, pos.Z), pos.Z)
end
function G.inPond(x: number, z: number, margin: number): boolean
	return Vector2.new(x - W.Pond.center.X, z - W.Pond.center.Z).Magnitude < W.Pond.radius + margin
end
function G.inVillage(x: number, z: number): boolean
	return Vector2.new(x - W.Village.center.X, z - W.Village.center.Z).Magnitude < W.Village.radius + 12
end
-- um passo na direção dir; se tem algo na frente, tenta contornar pelos lados. nil = sem saída
local TURN = { 0, 35, -35, 70, -70 }
function G.step(at: Vector3, dir: Vector3, dist: number, only: boolean?): (Vector3?, Vector3)
	for i = 1, (if only then 1 else #TURN) do
		local d = CFrame.Angles(0, math.rad(TURN[i]), 0):VectorToWorldSpace(dir)
		local p = at + d * dist
		if G.inVillage(p.X, p.Z) and not G.inVillage(at.X, at.Z) then continue end
		if ready() and workspace:Blockcast(CFrame.new(at + Vector3.new(0, 2, 0)), Vector3.new(2, 2, 2), d * (dist + 1.6), rp) then continue end
		local y = G.y(p.X, p.Z, at.Y + 3)
		if y > FLAT then continue end
		return Vector3.new(p.X, y, p.Z), d
	end
	return nil, dir
end
return G
