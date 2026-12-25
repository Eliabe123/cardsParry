--!nocheck
-- Quantas coisas se mexem em cada regiao, de noite e sem chuva, a ate 45 passos de quem para no meio dela (a tela mostra uns 50).
-- Cada planta, pa, fogo, chamine ou bicho conta uma vez; grama conta como UMA coisa; particulas da regiao tambem UMA.
local M = require("./servidor")
local s = M.server("mapa", { studio = true })
s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
local W = s.req("ReplicatedStorage/Shared/Configs/World")
M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
M.runFor(60)
local tags = s.tags
local function near(p, x, z, r) return (p.X - x) ^ 2 + (p.Z - z) ^ 2 < r * r end
local function pos(i) if i.ClassName == "Model" then local h = i:GetAttribute("Hub") if h then return h.Position end for _, c in i:GetChildren() do if c.ClassName == "Part" then return c.CFrame.Position end end end return i.CFrame.Position end
local SPOTS = { { "Vila", 0, 12 }, { "Lagoa", -30, 40 }, { "Lagoa, margem de la", -62, 74 }, { "Morro", 62, 30 }, { "Campina, entrada", 18, 72 }, { "Campina, meio", 30, 104 }, { "Campina, fim", 32, 126 },
	{ "Ruinas, trilha", -28, -95 }, { "Ruinas, fogueira", -30, -145 }, { "Ruinas, Chefe", -35, -205 }, { "Mata, entrada", 115, 17 }, { "Mata, meio", 190, 21 }, { "Mata, fogueira", 250, 66 }, { "Toca", 320, 108 },
	{ "Subida, trecho verde", -115, -214 }, { "Subida, meio", -170, -230 }, { "Subida, fim", -225, -243 }, { "Pico", -288, -262 } }
local low = 99
print(("%-22s %5s %5s %5s %5s %5s %5s %5s   total"):format("lugar", "folha", "marco", "fogo", "fumaca", "agua", "bicho", "ar"))
for _, q in SPOTS do
	local name, x, z = q[1], q[2], q[3]
	-- folhas: pecas do mesmo pe (a menos de 6 passos) contam como uma planta
	local plants = {}
	for _, p in tags.Sway or {} do if near(pos(p), x, z, 45) then plants[(p.CFrame.X // 7) .. "," .. (p.CFrame.Z // 7)] = true end end
	local n = { 0, 0, 0, 0, 0, 0, 0 }
	for _ in plants do n[1] += 1 end
	for _, t in { "Mover", "Windmill" } do for _, m in tags[t] or {} do if near(pos(m), x, z, 45) then n[2] += 1 end end end
	for _, t in { "Brazier", "Fogueira" } do for _, m in tags[t] or {} do if near(pos(m), x, z, 45) then n[3] += 1 end end end
	for _, m in tags.House or {} do if near(pos(m), x, z, 45) then n[4] += 1 end end
	if near(W.Pond.center, x, z, 45) then n[5] = 1 end
	for _, a in W.Zones do if near(a.center, x, z, a.radius) then n[6] = math.max(n[6], a.cap) end end
	local b = W.biome(x, z)
	n[7] = if b == "village" then 0 else 1
	-- a grama nao cresce a menos de 54 da vila nem na lagoa e no morro
	local grass = if b ~= "village" and b ~= "pond" and b ~= "hill" then 1 else 0
	local sum = grass for _, k in n do sum += k end
	low = math.min(low, sum - n[6]) -- sem contar bicho, que pode nao estar por perto
	print(("%-22s %5d %5d %5d %5d %5d %5d %5d   %d (%d sem bicho)"):format(name, n[1], n[2], n[3], n[4], n[5], n[6], n[7], sum, sum - n[6]))
end
print("o lugar mais parado tem", low, "coisas, sem contar bicho nem folha solta no ar")
if low < 5 then error("falhou") end
print("P3_conta: 18 lugares, 0 falhas")
