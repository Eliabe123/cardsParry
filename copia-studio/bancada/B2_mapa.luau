--!nocheck
-- Obra B2: monta o mapa de verdade (MapBuilder + Map/*) e confere os lugares combinados: porta de casa, roda da fogueira, encontros e pocas.
-- Nada pode nascer dentro de casa, pedra, arvore ou agua, e a distancia ate o chao tem de ser a de quem esta em pe.
-- uso: lune run B2_mapa [mapa]   (com "mapa", desenha o vale em letras)
local M = require("./servidor")
local process = require("@lune/process")
local V3 = require("@lune/roblox").Vector3
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 end print((ok and "ok      " or "FALHOU  ") .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end
local s = M.server("mapa", { studio = true })
s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
local W = s.req("ReplicatedStorage/Shared/Configs/World")
M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
M.runFor(60)
local world = s.workspace:FindFirstChild("World")
check("o mapa termina de montar", world and world:GetAttribute("Built") == true)
local solid, count = {}, 0
local function walk(x) for _, c in x:GetChildren() do if c.ClassName == "Part" then count += 1 if c.CanCollide then table.insert(solid, c) end end walk(c) end end
walk(world)
print("   pecas:", count, "solidas:", #solid)
-- pecas que passam por cima do ponto (x, z), com folga r: devolve o topo e o fundo de cada uma
local function over(x, z, r)
	local out = {}
	for _, p in solid do
		local reach = p.Size.Magnitude / 2 + r
		if math.abs(p.CFrame.X - x) < reach and math.abs(p.CFrame.Z - z) < reach then
			local up = p.CFrame.UpVector
			if math.abs(up.Y) > 0.7 then
				local l = p.CFrame:PointToObjectSpace(V3.new(x, p.CFrame.Y, z))
				if math.abs(l.X) < p.Size.X / 2 + r and math.abs(l.Z) < p.Size.Z / 2 + r then table.insert(out, { top = p.CFrame.Y + p.Size.Y / 2, low = p.CFrame.Y - p.Size.Y / 2, p = p }) end
			end
		end
	end
	return out
end
-- max: ate que altura conta como chao (no morro do Tito, o alto dele)
local function ground(x, z, max) local y = -math.huge for _, o in over(x, z, 0) do if o.top < (max or 1.4) then y = math.max(y, o.top) end end return y end
-- cabe alguem em pe ali?
local function free(x, z, r, max)
	local g = ground(x, z, max)
	if g < -5 then return false, "sem chao" end
	for _, o in over(x, z, r) do if o.top > g + 1.3 and o.low < g + 5 then return false, (o.p.Parent and o.p.Parent.Name or "?") .. "/" .. o.p.Name end end
	return true, g
end
s.free = free
local function dry(x, z) return math.sqrt((x - W.Pond.center.X) ^ 2 + (z - W.Pond.center.Z) ^ 2) > W.Pond.radius - 2 end
for id, n in W.Npcs do
	for _, f in { "home", "seat" } do local ok, why = free(n[f].X, n[f].Z, 1.2) check(("%s: %s livre"):format(id, f), ok and dry(n[f].X, n[f].Z), why) end
end
for i, q in W.Puddles do local ok, why = free(q.x, q.z, 1) check("poca " .. i .. " em lugar aberto", ok and dry(q.x, q.z) and math.abs(ground(q.x, q.z) - 0.55) < 0.12, why) end
-- roda da fogueira: os oito primeiros lugares (os mesmos de CampCircle) sem nada solido no caminho
for id, f in W.Fires do
	local busy = {}
	for a, q in { { -6.4, -4.8 }, { 6.4, -4.8 }, { -4.6, 4.8 }, { 4.6, 4.8 }, { -10.4, -6 }, { 10.4, -6 }, { -11.6, 4.8 }, { 11.6, 4.8 } } do local ok, why = free(f.pos.X + q[1], f.pos.Z + q[2], 0.8) if not ok then table.insert(busy, a .. " " .. why) end end
	check("fogueira " .. id .. ": oito lugares livres", #busy == 0, table.concat(busy, ", "))
end
for i, q in s.req("ReplicatedStorage/Shared/Configs/Road").Spots do local ok, why = free(q.X, q.Z, 1.4) check("encontro na estrada " .. i .. " em lugar livre", ok and dry(q.X, q.Z), why) end
-- quem joga sozinho chega a tudo: Chefes, pistas, cacadas e moradores tem onde parar a pe a menos de 8 passos, fora da agua
local function reach(x, z)
	local max = if math.sqrt((x - W.Hill.center.X) ^ 2 + (z - W.Hill.center.Z) ^ 2) < W.Hill.radius then W.Hill.height + 1.4 else nil
	for r = 0, 8, 2 do for i = 0, (if r == 0 then 0 else 11) do
		local a = i / 12 * math.pi * 2
		local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
		if free(px, pz, 1, max) and dry(px, pz) then return true, r end
	end end
	return false, "sem lugar"
end
for id, b in W.Bosses do local ok, why = reach(b.pos.X, b.pos.Z) check("Chefe " .. id .. " ao alcance", ok, why) end
for id, f in W.Fires do local ok, why = reach(f.pos.X, f.pos.Z) check("fogueira " .. id .. " ao alcance", ok, why) end
for id, n in W.Npcs do local ok, why = reach(n.pos.X, n.pos.Z) check("morador " .. id .. " ao alcance", ok, why) end
for cid, ct in s.req("ReplicatedStorage/Shared/Configs/Story").Contracts do
	for i, c in ct.clues do local ok, why = reach(c.pos.X, c.pos.Z) check(("pista %s %d ao alcance"):format(cid, i), ok, why) end
end
if process.args[1] == "mapa" then
	for z = -60, 90, 3 do local r = {} for x = -80, 90, 2 do table.insert(r, if free(x, z, 0.5) then (if W.pathGap(x, z) < 0 then "." else " ") else "#") end print(table.concat(r)) end
end
if #M.log > 0 then fails += 1 print("erros em tarefas: " .. #M.log) end
print(("B2_mapa: %d conferidos, %d falhas"):format(checks, fails))
