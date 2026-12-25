--!strict
-- Carrega Core/ e depois Plugins/. Plugin que falha não derruba os outros.
-- Cada módulo pode ter init() (declara os Remotes) e start() (liga). Os dois rodam SEMPRE: a chave de cada mecânica é olhada
-- a cada pedido (NetworkRouter, campo flag), porque ela pode mudar com o jogo no ar e a tela do jogador espera os Remotes existirem.
local folder = script.Parent
local Registry = require(folder.Core.Registry)
local loaded = Registry

local function loadGroup(group: Folder, order: { string }?)
	local list = group:GetChildren()
	table.sort(list, function(a, b)
		local ia = order and table.find(order, a.Name) or 999
		local ib = order and table.find(order, b.Name) or 999
		if ia ~= ib then return ia < ib end
		return a.Name < b.Name
	end)
	local started = {}
	for _, m in list do
		if m:IsA("ModuleScript") then
			local ok, mod = pcall(require, m)
			if ok then
				loaded[m.Name] = mod
				table.insert(started, { m.Name, mod })
			else
				warn("[Loader] falhou ao carregar " .. m.Name .. ": " .. tostring(mod))
			end
		end
	end
	for _, e in started do
		local mod = e[2]
		if type(mod) == "table" and mod.init then
			local ok, err = pcall(mod.init)
			if not ok then warn("[Loader] init " .. e[1] .. ": " .. tostring(err)) end
		end
	end
	for _, e in started do
		local mod = e[2]
		if type(mod) == "table" and mod.start then
			local ok, err = pcall(mod.start)
			if not ok then warn("[Loader] start " .. e[1] .. ": " .. tostring(err)) end
		end
	end
end

loadGroup(folder.Core, { "EventBus", "NetworkRouter", "ModifierRegistry", "FlagSync", "DataService" })
loadGroup(folder.Plugins, nil)
game.ReplicatedStorage:SetAttribute("ServerReady", true)
print("[cardsParry] servidor pronto")
