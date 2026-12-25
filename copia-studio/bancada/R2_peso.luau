--!nocheck
-- Revisao R2: quantos raios por segundo as sombras gastam com o mapa cheio de criaturas paradas.
local X = require("./telas")
local V3 = require("@lune/roblox").Vector3
X.K.onNew(function(o) rawset(o, "IsDescendantOf", function() return true end) end)
math.randomseed(3)
local d = X.new({ noIntro = true, real = { "Lib/SpriteAnimator" }, players = { { level = 3, past = "cacador" } } })
local P = d.req(d.top.Lib.Pixel) P.edge = P.edge or function() return {} end P.flip = P.flip or function(g) return g end
local n = 0
rawset(d.ws, "Raycast", function(_, from) n += 1 return { Position = V3.new(from.X, 0.5, from.Z) } end)
local function run(s) X.W.run(function() return false end, s) end
run(3)
math.randomseed(5)
d.RS:SetAttribute("Clock", 23) for _, c in d.mods.WorldSpawns.creatures() do c.sleeper = true end run(4)
d.cam.CFrame = d.req(d.top.Controllers.WorldCamera).home(d.root(d.all[1]))
local near = 0
for _, c in d.ws:FindFirstChild("CreatureViews"):GetChildren() do if (c.Position - d.cam.CFrame.Position).Magnitude < 140 then near += 1 end end
n = 0 run(5)
print(("R2_peso: %d criaturas a menos de 140 passos, %d raios por segundo a 30 quadros"):format(near, n // 5))
if #X.K.errors > 0 then print("ERRO", X.K.errors[1].err) end
