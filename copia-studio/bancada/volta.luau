--!nocheck
-- A volta final fora do Studio: do perfil zerado ao último Chefe, com o servidor inteiro e a tela de verdade no relógio falso.
-- É o mesmo cenário "volta" que roda no Studio (Tests/Scenarios), então prova as mesmas portas. uso: lune run volta [robôs] [semente]
local process, serde = require("@lune/process"), require("@lune/serde")
local A = require("./D_apoio")
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local CF = require("@lune/roblox").CFrame
local robos, seed = process.args[1] or "iniciante,medio,experiente", tonumber(process.args[2]) or 1
math.randomseed(seed)
local s = M.server("V" .. seed, { studio = true }) s.start() M.runFor(2)
local R = s.Registry()
A.K.studio = true -- o robô que defende (DevBot) só existe no Studio
local d = A.new({ intro = false, players = { { level = 1, deck = { "brasinha" }, tutorialDone = true } } })
local hear = d.me.hear
d.me.hear = function() end
d.me.UserId, d.me.DisplayName = 8800 + seed, "Nina"
-- os dois relógios andam em fatias de 0,1 s; dentro da fatia, a hora que o aparelho vê anda junto com os quadros dele (senão o Parry erra por até 0,1 s)
local slice = A.W.clock
rawset(d.ws, "GetServerTimeNow", function() return 1766600000 + M.clock - 0.1 + math.min(0.1, A.W.clock - slice) end)
table.clear(d.G.handlers)
local pl = s.join(8800 + seed, { name = "Nina", pos = V3.new(0, 3, 12) })
setmetatable(d.G.handlers, { __index = function(_, n) return function(_, data) s.fire(pl, n, data) end end })
pl.hear = function(n, data) hear(n, data) end
local seen, last = {}, nil
local function tick()
	M.runFor(0.1)
	slice = A.W.clock
	A.W.run(function() return false end, 0.1)
	local at = rawget(pl, "__a")
	for k, v in at do if d.me.attrs[k] ~= v then d.me:SetAttribute(k, v) end seen[k] = true end
	for k in seen do if at[k] == nil and d.me.attrs[k] ~= nil then d.me:SetAttribute(k, nil) seen[k] = nil end end
	local sr, cr = pl.Character:FindFirstChild("HumanoidRootPart"), d.root(d.me)
	if last and (sr.Position - last).Magnitude > 0.01 then cr.CFrame = CF.new(sr.Position) else sr.Position = cr.CFrame.Position end
	last = sr.Position
end
for _ = 1, 30 do tick() end
local RSx = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
RSx:SetAttribute("FxVoltaRobos", robos)
RSx:SetAttribute("FxVoltaMin", 240)
local S = s.req("ServerScriptService/Server/Tests/Scenarios")
print("cenario:", S.volta(R, pl))
local t0, shown, real = M.clock, "", os.clock()
while M.clock - t0 < 12 * 3600 do
	tick()
	local raw = RSx:GetAttribute("FxVolta") -- na bancada o JSON fica como tabela
	local v = if raw then serde.encode("json", raw) else ""
	if raw and raw.acabou then break end
	if process.env.VER and #v > 0 and v ~= shown then shown = v print(("%6.1f min  %s"):format((M.clock - t0) / 60, v:sub(-260))) end
	if os.clock() - real > (tonumber(process.env.TETO) or 3000) then print("parou pelo teto de tempo de máquina") break end
end
print(("jogo: %.0f min; máquina: %.0f s"):format((M.clock - t0) / 60, os.clock() - real))
print(serde.encode("json", RSx:GetAttribute("FxVolta") or {}))
print("erros em tarefas do servidor: " .. #M.log) for i = 1, math.min(5, #M.log) do print("   ERRO " .. tostring(M.log[i]):sub(1, 400)) end
local e = A.errors(d) print("erros na tela: " .. #e) for i = 1, math.min(5, #e) do print("   ERRO " .. tostring(e[i]):sub(1, 400)) end
