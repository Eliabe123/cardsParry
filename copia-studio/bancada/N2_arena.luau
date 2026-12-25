--!nocheck
-- Monta o cenário da luta de verdade (ArenaScene, BossArena) e guarda as peças para N2_arena.py desenhar; também mede peças e quantas se movem.
-- uso: lune run N2_arena <saida.json> <Fire|Water|Lightning|Wind|Earth|forjao|tocaia|ventania> <fase> <segundos,segundos,...> [low] [pose do inimigo/rosto/fase] [espécie do inimigo]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local A = require("./D_apoio")
local V3 = require("@lune/roblox").Vector3
local K, W = A.K, A.W
local out, what, stage, times, low, pose, foe = table.unpack(process.args)
local BOSS = { forjao = "Fire", tocaia = "Earth", ventania = "Wind" }
table.insert(A.Real, "Lib/ArenaScene")
local d = A.new({})
local ws = d.workspace
if not rawget(ws, "BulkMoveTo") then rawset(ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
local moved = 0
do local old = ws.BulkMoveTo rawset(ws, "BulkMoveTo", function(s, parts, cfs, m) moved += #parts return old(s, parts, cfs, m) end) end
local Scene = d.req(d.top.Lib.ArenaScene)
local G = d.req(d.top.Lib.SpriteGen)
local boss = BOSS[what] ~= nil
local t0 = os.clock()
Scene.build(V3.new(0, 0, 0), BOSS[what] or what, boss, "seed" .. what, if boss then what else nil, false, low == "low")
local built = os.clock() - t0
local function rgb(c) return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local function gridOf(spec, v, e, p) local pal = {} for k, c in G.palette(spec) do pal[k] = rgb(c) end return { grid = G.grid(spec, v, e, p), pal = pal, n = if G.size then G.size(spec) else #G.grid(spec, "stand", "open", 1) } end
local function shot()
	local r = { parts = {}, bands = {}, puffs = {}, flames = {}, sprites = {}, tint = nil }
	local L = d.services.Lighting:FindFirstChild("ArenaTint")
	if L then r.tint = rgb(L.TintColor) end
	local function walk(x)
		for _, c in x:GetChildren() do
			if c.ClassName == "Part" or c.ClassName == "WedgePart" then
				local tr = (c.Transparency or 0)
				if c.Name == "Clarao" or tr < 1 then
					local cf = c.CFrame
					local a, b, g, m0, m1, m2, m3, m4, m5, m6, m7, m8 = cf:GetComponents()
					table.insert(r.parts, { s = { c.Size.X, c.Size.Y, c.Size.Z }, c = { a, b, g, m0, m1, m2, m3, m4, m5, m6, m7, m8 }, k = rgb(c.Color), n = c.Material ~= nil and c.Material.Name == "Neon", t = tr, w = c.ClassName == "WedgePart" })
				end
				for _, gui in c:GetChildren() do
					if gui.ClassName == "SurfaceGui" then
						for _, f in gui:GetChildren() do
							local q = { x = f.Position.X.Scale + f.Position.X.Offset / 1300, y = f.Position.Y.Scale + f.Position.Y.Offset / 330, w = f.Size.X.Scale + f.Size.X.Offset / 1300, h = f.Size.Y.Scale + f.Size.Y.Offset / 330, k = rgb(f.BackgroundColor3), t = f.BackgroundTransparency or 0 }
							table.insert(if q.w >= 1 then r.bands else r.puffs, q)
						end
						r.back = { z = c.CFrame.Z, y = c.CFrame.Y, w = c.Size.X, h = c.Size.Y }
					elseif gui.ClassName == "BillboardGui" then
						local fl = { at = { c.CFrame.X, c.CFrame.Y + 2.7, c.CFrame.Z }, f = {} }
						for _, f in gui:GetChildren() do table.insert(fl.f, { x = f.Position.X.Scale, w = f.Size.X.Scale, h = f.Size.Y.Scale, k = rgb(f.BackgroundColor3), z = f.ZIndex }) end
						table.insert(r.flames, fl)
					end
				end
			end
			walk(c)
		end
	end
	walk(ws:FindFirstChild("ArenaScene"))
	return r
end
K.frames(20)
local shots = {}
local at, st = 0, tonumber(stage) or 1
local hist = {}
for _, s in times:split(",") do
	s = tonumber(s)
	if s > 1 and st > 1 then Scene.setStage(st) end
	W.run(function() return false end, s - at)
	at = s
	table.insert(shots, shot())
end
local size = if boss then (if what == "ventania" then 11.2 else 12.3) else 5.6
local v, e, p = (pose or "stand/open/1"):match("([^/]+)/([^/]+)/(%d)")
for _, r in shots do
	table.insert(r.sprites, { at = { -12, 1.4 + 3.1, 0 }, size = 6.2, q = gridOf({ kind = "trainer", appearance = { hair = 3, hairColor = 3, outfit = 4, skin = 1 } }, "stand", "open", 1) })
	table.insert(r.sprites, { at = { -6.5, 1.4 + 2.2, 0 }, size = 4.4, q = gridOf({ kind = "creature", species = "geodo" }, "stand", "open", 1) })
	table.insert(r.sprites, { at = { 12.5, 1.4 + size / 2, 0 }, size = size, flip = true, q = gridOf({ kind = "creature", species = foe or (if boss then what else "pedraio") }, v, e, tonumber(p)) })
end
fs.writeFile(out, serde.encode("json", shots))
local kinds = 0
for _, _ in shots[1].parts do kinds += 1 end
print(("%s fase %d: %d peças, %d triângulos no máximo, montado em %.0f ms, %.0f peças movidas em grupo por segundo"):format(what, st, kinds, kinds * 12, built * 1000, moved / math.max(0.05, at)))
