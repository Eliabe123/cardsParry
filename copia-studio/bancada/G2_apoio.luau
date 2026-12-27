--!nocheck
-- Obra G2: monta o mapa de verdade e responde: o que ocupa este ponto, que altura tem o chão e dá para chegar andando.
-- "gasta" sorteios antes de montar: cada valor dá outro lugar para árvore e pedra solta, como o sorteio do Roblox também daria.
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local A = {}
function A.new(burn)
	local s = M.server("mapa" .. (burn or 0), { studio = true })
	s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
	local K = s.req("ServerScriptService/Server/Map/Kit")
	for _ = 1, burn or 0 do K.rng:NextNumber() end
	M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
	M.runFor(60)
	local o = { s = s, world = s.workspace:FindFirstChild("World") }
	local parts, wide, grid, C = {}, {}, {}, 8
	local function top(p) while p.Parent and p.Parent ~= o.world do p = p.Parent end return p.Name end
	local function add(p)
		local cf, h = p.CFrame, p.Size / 2
		local a, b, c = cf.RightVector, cf.UpVector, cf.LookVector
		local ex = math.abs(a.X) * h.X + math.abs(b.X) * h.Y + math.abs(c.X) * h.Z
		local ey = math.abs(a.Y) * h.X + math.abs(b.Y) * h.Y + math.abs(c.Y) * h.Z
		local ez = math.abs(a.Z) * h.X + math.abs(b.Z) * h.Y + math.abs(c.Z) * h.Z
		local q = { p = p, name = top(p) .. "/" .. p.Name, solid = p.CanCollide, x0 = cf.X - ex, x1 = cf.X + ex, y0 = cf.Y - ey, y1 = cf.Y + ey, z0 = cf.Z - ez, z1 = cf.Z + ez }
		table.insert(parts, q)
		if ex > 100 or ez > 100 then table.insert(wide, q) return end
		for x = (q.x0 - 1.2) // C, (q.x1 + 1.2) // C do for z = (q.z0 - 1.2) // C, (q.z1 + 1.2) // C do local k = x * 10007 + z local t = grid[k] if not t then t = {} grid[k] = t end table.insert(t, q) end end
	end
	local function walk(x) for _, c in x:GetChildren() do if c.ClassName == "Part" or c.ClassName == "WedgePart" or c.ClassName == "MeshPart" then add(c) end walk(c) end end
	walk(o.world)
	o.parts = parts
	-- onde a reta vertical em (x, z) entra e sai da peça, com a peça engordada de "fat" para os lados
	local function cut(q, x, z, fat)
		if x < q.x0 - fat or x > q.x1 + fat or z < q.z0 - fat or z > q.z1 + fat then return nil end
		local cf, h = q.p.CFrame, q.p.Size / 2
		local d = V3.new(x, 0, z) - cf.Position
		local lo, hi = -1e9, 1e9
		for _, t in { { cf.RightVector, h.X }, { cf.UpVector, h.Y }, { cf.LookVector, h.Z } } do
			local n, r = t[1], t[2]
			r += fat * math.sqrt(math.max(0, 1 - n.Y * n.Y))
			local e, f = d:Dot(n), n.Y
			if math.abs(f) < 1e-4 then if math.abs(e) > r then return nil end
			else
				local a, b = (-r - e) / f, (r - e) / f
				if a > b then a, b = b, a end
				lo, hi = math.max(lo, a), math.min(hi, b)
			end
		end
		if lo > hi then return nil end
		return lo, hi
	end
	function o.at(x, z, fat, solid)
		local out = {}
		local function try(q) if solid and not q.solid then return end local a, b = cut(q, x, z, fat or 0) if a then table.insert(out, { y0 = a, y1 = b, q = q }) end end
		for _, q in wide do try(q) end
		for _, q in grid[x // C * 10007 + z // C] or {} do try(q) end
		return out
	end
	-- altura em que se pisa, vindo de "from" (sobe até 2,4 de uma vez), com 4,6 livres para a cabeça. nil = não cabe
	function o.stand(x, z, from)
		local ground = -1e9
		for _, i in o.at(x, z, 0, true) do if i.y1 <= from + 2.4 then ground = math.max(ground, i.y1) end end
		if ground < -50 then return nil end
		for _, i in o.at(x, z, 1, true) do if i.y1 > ground + 1.4 and i.y0 < ground + 4.6 then return nil end end
		return ground
	end
	-- anda pelo mapa inteiro a partir da praça, de 2 em 2 passos
	local S = 2
	function o.flood()
		if o.seen then return o.seen end
		local W = s.req("ReplicatedStorage/Shared/Configs/World")
		local seen, list = {}, { { 0, 8, 0.6 } }
		seen[0 * 10007 + 4] = 0.6
		local i = 0
		while i < #list do
			i += 1
			local x, z, y = list[i][1], list[i][2], list[i][3]
			for _, d in { { S, 0 }, { -S, 0 }, { 0, S }, { 0, -S } } do
				local nx, nz = x + d[1], z + d[2]
				local k = nx // S * 10007 + nz // S
				if seen[k] == nil and nx > W.Region.min.X and nx < W.Region.max.X and nz > W.Region.min.Z and nz < W.Region.max.Z then
					local h = if W.shore(nx, nz) < 20.5 then nil else o.stand(nx, nz, y)
					if h then seen[k] = h table.insert(list, { nx, nz, h }) end
				end
			end
		end
		o.seen, o.cells = seen, #list
		return seen
	end
	-- chega andando a menos de "r" passos do ponto?
	function o.reach(x, z, r)
		local seen = o.flood()
		for ix = (x - r) // S, (x + r) // S do for iz = (z - r) // S, (z + r) // S do
			local dx, dz = ix * S - x, iz * S - z
			if dx * dx + dz * dz <= r * r and seen[ix * 10007 + iz] then return seen[ix * 10007 + iz] end
		end end
		return nil
	end
	return o
end
A.M = M
return A
