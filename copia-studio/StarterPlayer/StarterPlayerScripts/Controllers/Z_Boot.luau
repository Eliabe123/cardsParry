--!strict
-- Liga os botões de teste de cada Controller. Roda por último (nome começa com Z). Só no Studio.
local C = script.Parent
local M = {}
function M.start()
	if not game:GetService("RunService"):IsStudio() then return end
	task.wait(0.3)
	local ok, Panel = pcall(require, C.TestPanel)
	if not ok then return end
	local function add(name: string, mod: string, fn: string)
		local okm, m = pcall(require, C:FindFirstChild(mod))
		if okm and m and m[fn] then Panel.add(name, function() m[fn]() end) end
	end
	add("Protótipo do Parry", "ParryLab", "open")
	add("Galeria de sprites", "SpriteGallery", "open")
	local Net = require(game.ReplicatedStorage.Shared.NetClient)
	Panel.add("Luta: mob comum", function() Net.fire("DevCommand", { cmd = "battle", species = "gotinha", level = 1, first = true }) end)
	Panel.add("Luta: mob Elite Blindada", function() Net.fire("DevCommand", { cmd = "battle", species = "pedraio", level = 3, elite = "Armored" }) end)
	Panel.add("Luta: Boss 1", function() Net.fire("DevCommand", { cmd = "battle", boss = "boss1" }) end)
	Panel.add("Luta: Boss 2", function() Net.fire("DevCommand", { cmd = "battle", boss = "boss2" }) end)
	Panel.add("Luta: Boss 3", function() Net.fire("DevCommand", { cmd = "battle", boss = "boss3" }) end)
	Panel.add("Deck de 5 + 500 ouro", function() Net.fire("DevCommand", { cmd = "fillDeck" }) Net.fire("DevCommand", { cmd = "gold" }) end)
	Panel.add("Nível 10", function() Net.fire("DevCommand", { cmd = "level", level = 10 }) end)
	Panel.add("Nível 1 (reiniciar perfil)", function() Net.fire("DevCommand", { cmd = "reset" }) end)
end
return M
