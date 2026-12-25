--!nocheck
local M = require("./servidor")
math.randomseed(7)
local s = M.server("A", { verbose = true })
s.start()
M.runFor(3)
local p = s.join(101)
M.runFor(5)
for _, x in s.prints do print("print:", x) end
for _, x in s.warns do print("warn:", x) end
local D = s.Registry().DataService
print("backend", D.backendName(), "perfil", D.get(p) ~= nil, "ouro", D.slot(p) and D.slot(p).gold)
local n = 0 for _ in s.Registry().WorldSpawns.creatures() do n += 1 end
print("criaturas", n)
for _, m in rawget(p, "__p").inbox do print("recebeu", m.t, m.name) end
print("gravacoes", M.store.writes)
