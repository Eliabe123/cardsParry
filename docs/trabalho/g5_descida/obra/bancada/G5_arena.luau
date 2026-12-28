--!nocheck
-- Obra G5: a arena do Poço (Lib/WellArena) montada de verdade: conta as peças, confere a troca de lugar e grava uma página por andar para fotografar.
-- uso: lune run G5_arena <pasta ou -> [low]
local process = require("@lune/process")
local A = require("./D_apoio")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
table.insert(A.Real, "Lib/ArenaScene")
local out, low = process.args[1], process.args[2] == "low"
if out == "-" then out = nil end
local W, K = A.W, A.K
local mundo = require("./G3_mundo3d")
local d = A.new({ w = 1334, h = 750, touch = false })
if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
local moved = 0
do local old = d.ws.BulkMoveTo rawset(d.ws, "BulkMoveTo", function(s, p, c, m) moved += #p return old(s, p, c, m) end) end
local Scene = d.req(d.top.Lib.ArenaScene)
local ok, bad = 0, 0
local function check(n, c, i) if c then ok += 1 else bad += 1 print("FALHOU  " .. n .. "  |  " .. tostring(i)) end end
local function run(s) W.run(function() return false end, s) end
local function parts() local n = 0 for _, p in d.ws:FindFirstChild("ArenaScene"):GetDescendants() do if p.ClassName == "Part" then n += 1 end end return n end
local at = V3.new(0, 1000, 0)
local function foto(name)
	if not out then return end
	d.cam.FieldOfView = 52
	d.cam.CFrame = CF.lookAt(at + V3.new(1.8, 5 + 22.5 * 0.15, 22.5), at + V3.new(2, 5, 0))
	d.pg:ClearAllChildren()
	A.save(d, ("%s/arena_%s.html"):format(out, name), mundo(A.Tela, d))
end
Scene.build(at, "Water", false, "poco", nil, false, low, 1)
local n1 = parts()
check("poucas peças", n1 < 900, n1)
check("é o Poço", Scene.well(at) and not Scene.well(at + V3.new(9, 0, 0)))
moved = 0 run(2) print("peças " .. n1 .. ", movidas por segundo " .. moved // 2)
foto("01")
check("andar 4 é o mesmo lugar", Scene.wellAt(4) == false) run(2) foto("04")
for _, n in { 6, 11, 16 } do
	check("andar " .. n .. " troca de lugar", Scene.wellAt(n) == true)
	run(0.7) if n == 6 then foto("troca") end run(3)
	check("andar " .. n .. ": nada do lugar velho ficou", math.abs(parts() - n1) < 60, parts())
	foto(("%02d"):format(n))
end
Scene.wellAt(20) run(3) foto("20")
Scene.wellAt(1) Scene.destroy() run(2)
check("nada sobrou", d.ws:FindFirstChild("ArenaScene") == nil and not Scene.well())
for _, e in A.errors(d) do bad += 1 print("ERRO  " .. e) end
print(("G5_arena: %d ok, %d falhas"):format(ok, bad))
process.exit(if bad > 0 then 1 else 0)
