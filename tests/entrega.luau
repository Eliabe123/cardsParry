--!strict
-- Depois de montar com Rojo, executar lune run tests/entrega na raiz.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("entrega/cardsParry.rbxl"))
local server = place:GetService("ServerScriptService").Server
local client = place:GetService("StarterPlayer").StarterPlayerScripts.Client
local storage = place:GetService("ReplicatedStorage")
local shared = storage.Shared

local function check(object, path: string, class: string?)
	assert(object.ClassName == (class or "ModuleScript"), path)
	if class then
		assert(not object.Disabled, path .. " desativado")
	end
	local source = fs.readFile(path):gsub("\r\n", "\n")
	assert(object.Source:gsub("\r\n", "\n") == source, path .. " difere da entrega")
end

check(server, "src/server/init.server.luau", "Script")
check(client, "src/client/init.client.luau", "LocalScript")
check(client.Controllers.NetworkTest, "src/client/Controllers/NetworkTest.luau")
check(client.UI.NetworkTestPanel, "src/client/UI/NetworkTestPanel.luau")
check(client.Controllers.ParryPrototype, "src/client/Controllers/ParryPrototype.luau")
check(client.UI.ParryPrototypePanel, "src/client/UI/ParryPrototypePanel.luau")
check(client.UI.Components.ParryPrototype, "src/client/UI/Components/ParryPrototype.luau")
for _, name in { "EventBus", "NetworkRouter", "FeatureFlags" } do
	check(server.Core[name], `src/server/Core/{name}.luau`)
end
for _, name in { "Emissor", "Ouvinte" } do
	check(server.Plugins[name], `src/server/Plugins/{name}/init.luau`)
end
check(shared.Events.EventBusContract, "src/shared/Events/EventBusContract.luau")
check(shared.Logic.RequestGuard, "src/shared/Logic/RequestGuard.luau")
check(shared.Logic.DefenseJudge, "src/shared/Logic/DefenseJudge.luau")
check(shared.Logic.ParryPrototype, "src/shared/Logic/ParryPrototype.luau")
check(shared.Configs.BalanceConfig, "src/shared/Configs/BalanceConfig.luau")
check(shared.Configs.TestTexts, "src/shared/Configs/TestTexts.luau")
for _, name in { "Signal", "Trove" } do
	local entry = storage.Packages[name]
	check(entry, `Packages/{name}.lua`)
	-- O arquivo de entrada do Wally só aponta para a implementação em _Index.
	local packageId, moduleName = entry.Source:match('_Index%["([^"]+)"%]%["([^"]+)"%]')
	assert(packageId and moduleName, `Referência do Wally desconhecida em Packages/{name}.lua`)
	check(
		storage.Packages._Index[packageId][moduleName],
		`Packages/_Index/{packageId}/{moduleName}/init.luau`
	)
end
