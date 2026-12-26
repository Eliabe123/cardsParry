--!nocheck
-- Obra G1: o Lume e as três casas no mapa de verdade: existem, nada em cima deles, e as etiquetas que a tela procura.
-- uso: lune run G1_mapa
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local s = M.server("mapa", { studio = true })
s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
M.runFor(60)
local world = s.workspace:FindFirstChild("World")
check("o mapa nasceu", world ~= nil)
local all = {}
local function walk(x, inLume) for _, c in x:GetChildren() do table.insert(all, { o = c, lume = inLume or c.Name == "Lume" }) walk(c, inLume or c.Name == "Lume") end end
if world then walk(world, false) end
if world then
	local lume, houses, arms, glass = world:FindFirstChild("Lume"), {}, {}, 0
	check("o Lume existe", lume ~= nil)
	for _, e in all do
		local o = e.o
		local n = o:GetAttribute("Flame")
		if o.Name == "House" and n then houses[n] = o end
		if o.Name:sub(1, 3) == "Arm" and n then arms[n] = o end
		if o.Name == "LumeGlass" then glass += 1 end
	end
	for n = 1, 3 do check("casa cinza " .. n, houses[n] ~= nil) check("braco " .. n, arms[n] ~= nil) end
	check("quatro vidros", glass == 4, glass)
	local prompts = 0
	for _, e in all do if e.lume and e.o.ClassName == "ProximityPrompt" then prompts += 1 end end
	check("o botao de acender nao mora no mapa (quem cria e a tela de quem traz a chama)", prompts == 0, prompts)
	-- nenhuma outra peça que barra a passagem encosta nos degraus
	local J = s.req("ReplicatedStorage/Shared/Configs/Journey")
	for _, e in all do
		local o = e.o
		if lume and (o.ClassName == "Part" or o.ClassName == "WedgePart") and o.CanCollide and not e.lume and o.Position.Y > 0.9 and o.Position.Y < 12 and o.Size.X < 30 then
			local d = V3.new(o.Position.X - J.Pos.X, 0, o.Position.Z - J.Pos.Z).Magnitude - math.max(o.Size.X, o.Size.Z) / 2
			if d < 6.5 then check("caminho livre em volta do Lume", false, o.Name .. " em " .. tostring(o.Position)) end
		end
	end
end
if #M.log > 0 then fails += 1 for i = 1, math.min(3, #M.log) do print("erro em tarefa: " .. tostring(M.log[i])) end end
print(("G1_mapa: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
