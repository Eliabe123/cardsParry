--!nocheck
-- Confere se o conjunto roda: cliente real x servidor real, uma luta inteira sem erro
local K = require("./cliente")
local W, L = K.W, K.L
local G = L.new((require("@lune/process").env.SIM or ".."))
local spotOf = K.arena(G)
math.randomseed(11)
local p1 = G.player({ level = 5 })
W.reset()
K.frames(60)
local d = K.device(G, p1, { p1 })
local b = G.C.begin({ p1 }, { kind = "mob", species = "brasinha", level = 3 })
d.spotOf = spotOf(b)
-- joga: ataca sempre; defende na hora certa
local handled
local ended = false
d.Net.on("CombatEnded", function(r) ended = true d.result = r end)
d.Net.on("CombatEnemyPatternSeed", function(s)
	for _, h in s.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press("Parry") end) end
end)
local function think() if ended then return end local p = d.Combat.peek() if p.mode == "player" and p.state and not p.state.you.mainDone then d.press("Attack") end W.delay(1, think) end
W.delay(2, think)
local r = W.run(function() return ended end, 400)
W.run(function() return false end, 12)
print("fim", r, d.result and d.result.result, "turnos", b.turn, "erros", #K.errors)
for i, e in K.errors do if i <= 8 then print(e.t, e.err, e.tb) end end
local seen = {}
for _, e in d.log do if e.kind == "hear" then seen[e[1]] = (seen[e[1]] or 0) + 1 end end
for k, v in seen do print("  ouviu", k, v) end
print("avisos do servidor", W.warnings, W.lastWarning)
