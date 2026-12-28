-- Ferramenta: confere lugares no mapa montado antes de por algo neles. Diz altura, se da para chegar, o que atrapalha e o que ja mora perto.
-- uso: lune run onde nome,x,z[,raio] nome2,x,z ...
local process = require("@lune/process")
local A = require("./G2_apoio")
local o = A.new(0)
local s = o.s
local function cfg(n) return s.req("ReplicatedStorage/Shared/Configs/" .. n) end
local World, W, F, Road, J = cfg("World"), cfg("Wanted"), cfg("Finds"), cfg("Road"), cfg("Journey")
local function d2(ax, az, b) return math.sqrt((ax - b.X) ^ 2 + (az - b.Z) ^ 2) end
local known = {}
local function add(n, p) if p then table.insert(known, { n, p }) end end
for _, id in W.Order do add("cartaz " .. id, W.Posters[id].pos) end
add("cartaz gemea 2", W.Twin)
for _, f in F.List do add("achado " .. f.id, f.pos) if f.guard then add("guarda " .. f.id, f.pos + f.guard.at) end end
for i, x in Road.Spots do add("estrada " .. i, x) end
for n, m in World.Marks do add("marco " .. n .. " (r " .. m.r .. ")", m.pos) end
for n, f in World.Fires do add("fogueira " .. n, f.pos) end
for n, f in World.Bosses do add("chefe " .. n, f.pos) end
for n, x in J.Folk do add("morador " .. n, x.pos) end
for _, q in o.parts do if q.p:GetAttribute("ClueIndex") then add("pista " .. tostring(q.p:GetAttribute("ContractId")) .. " " .. tostring(q.p:GetAttribute("ClueIndex")), q.p.Position) end end
for _, a in process.args do
	local t = a:split(",")
	local x, z, r = tonumber(t[2]), tonumber(t[3]), tonumber(t[4]) or 2.5
	local h = o.stand(x, z, 1)
	local block = {}
	for _, q in o.parts do
		if h and q.y1 > h + 0.8 and q.y0 < h + 5 and q.x1 - q.x0 < 300 then
			local dx, dz = math.max(q.x0 - x, 0, x - q.x1), math.max(q.z0 - z, 0, z - q.z1)
			local d = math.sqrt(dx * dx + dz * dz)
			if d < r then table.insert(block, ("%s(%.1f)"):format(q.name, d)) end
		end
	end
	local near = {}
	for _, k in known do local d = d2(x, z, k[2]) if d < 30 then table.insert(near, { d, k[1] }) end end
	table.sort(near, function(m, n) return m[1] < n[1] end)
	local ns = {} for i = 1, math.min(5, #near) do ns[i] = ("%s %.0f"):format(near[i][2], near[i][1]) end
	print(("%s (%g, %g): chao %s | chega %s | trilha %.1f | %s | atrapalha: %s | perto: %s"):format(t[1], x, z, h and ("%.1f"):format(h) or "NAO",
		o.reach(x, z, 4) and "sim" or "NAO", World.pathGap(x, z), World.biome(x, z), #block > 0 and table.concat(block, ", ", 1, math.min(4, #block)) or "nada", table.concat(ns, "; ")))
end
