--!nocheck
-- Revisao R2: monta o mapa de verdade e procura peca solta no ar (nenhuma outra encosta nela) e peca toda enterrada (gasta e ninguem ve).
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local s = M.server("mapa", { studio = true })
s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
M.runFor(60)
local world = s.workspace:FindFirstChild("World")
local all = {}
local function walk(x) for _, c in x:GetChildren() do if c.ClassName == "Part" or c.ClassName == "WedgePart" or c.ClassName == "MeshPart" then table.insert(all, c) end walk(c) end end
walk(world)
local box, grid, C = {}, {}, 8
for i, p in all do
	local cf, h = p.CFrame, p.Size / 2
	local r, u, l = cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z
	local e = { math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z) }
	box[i] = { cf.X - e[1], cf.Y - e[2], cf.Z - e[3], cf.X + e[1], cf.Y + e[2], cf.Z + e[3] }
	local b = box[i]
	if b[4] - b[1] < 400 then for x = b[1] // C, b[4] // C do for z = b[3] // C, b[6] // C do local k = x * 10007 + z grid[k] = grid[k] or {} table.insert(grid[k], i) end end end
end
local function top(p) while p.Parent and p.Parent ~= world do p = p.Parent end return p.Name end
local floating, buried = {}, {}
local function note(t, i) local p, k = all[i], top(all[i]) .. "/" .. all[i].Name t[k] = t[k] or { 0, {} } t[k][1] += 1 if #t[k][2] < 3 then table.insert(t[k][2], ("%.0f,%.1f,%.0f"):format(p.CFrame.X, p.CFrame.Y, p.CFrame.Z)) end end
for i, b in box do
	if (all[i].Transparency or 0) > 0.95 then continue end
	local touch, under = false, false
	local seen = {}
	for x = b[1] // C, b[4] // C do for z = b[3] // C, b[6] // C do for _, j in grid[x * 10007 + z] or {} do
		if j ~= i and not seen[j] then
			seen[j] = true
			local o, g = box[j], 0.35
			if b[1] < o[4] + g and b[4] > o[1] - g and b[2] < o[5] + g and b[5] > o[2] - g and b[3] < o[6] + g and b[6] > o[3] - g then touch = true end
			if o[1] <= b[1] and o[4] >= b[4] and o[3] <= b[3] and o[6] >= b[6] and o[2] <= b[2] and o[5] >= b[5] and (all[j].Transparency or 0) < 0.1 and not (all[j].Shape and tostring(all[j].Shape):find("Ball") or all[j].Shape and tostring(all[j].Shape):find("Cylinder")) and all[j].ClassName == "Part" then
				local cf, h, q, into = all[i].CFrame, all[i].Size / 2, all[j], true
				for _, a in { -1, 1 } do for _, c in { -1, 1 } do for _, d in { -1, 1 } do
					local l = q.CFrame:PointToObjectSpace(cf:PointToWorldSpace(V3.new(a * h.X, c * h.Y, d * h.Z)))
					if math.abs(l.X) > q.Size.X / 2 + 0.001 or math.abs(l.Y) > q.Size.Y / 2 + 0.001 or math.abs(l.Z) > q.Size.Z / 2 + 0.001 then into = false end
				end end end
				if into then under = true end
			end
		end
	end end end
	if not touch and b[2] > 0.3 then note(floating, i) end
	if under then note(buried, i) end
end
local lights, casting, shade = 0, 0, 0
local function count(x) for _, c in x:GetChildren() do if c.ClassName == "PointLight" or c.ClassName == "SpotLight" then lights += 1 if c.Shadows then casting += 1 end end if c.CastShadow == false then shade += 1 end count(c) end end
count(world)
print("pecas", #all, "luzes", lights, "luzes com sombra", casting, "pecas sem sombra", shade)
for n, t in { ["no ar"] = floating, ["dentro de outra"] = buried } do for k, v in t do print(n, k, v[1], table.concat(v[2], " | ")) end end
local n = 0 for _ in floating do n += 1 end
print(("R2_mapa: %d pecas conferidas, %d falhas"):format(#all, n))
if n > 0 then require("@lune/process").exit(1) end
