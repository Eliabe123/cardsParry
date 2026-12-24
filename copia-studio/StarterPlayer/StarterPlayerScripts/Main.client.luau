--!strict
-- Carrega os Controllers do cliente, cada um isolado por pcall.
local folder = script.Parent:WaitForChild("Controllers")
local Flags = require(game.ReplicatedStorage.Shared.Configs.Flags)
local loaded: { [string]: any } = {}
_G.CPC = loaded
local list = folder:GetChildren()
table.sort(list, function(a, b) return a.Name < b.Name end)
for _, m in list do
	if m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if ok then
			loaded[m.Name] = mod
			if type(mod) == "table" and mod.start and (not mod.Flag or Flags.isOn(mod.Flag)) then
				task.spawn(function()
					local s, e = pcall(mod.start)
					if not s then warn("[Client] " .. m.Name .. ": " .. tostring(e)) end
				end)
			end
		else
			warn("[Client] falhou ao carregar " .. m.Name .. ": " .. tostring(mod))
		end
	end
end
