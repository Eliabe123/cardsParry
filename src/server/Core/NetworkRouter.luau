--!strict
local storage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local Trove = require(storage.Packages.Trove)
local names = require(storage.Shared.Events.EventBusContract).Remotes
local guard = require(storage.Shared.Logic.RequestGuard)
local limit = require(storage.Shared.Configs.BalanceConfig).NetworkTest

local router = {}
local lifetime: Trove.Trove? = nil
local confirmation: RemoteEvent? = nil
local handler: { enabled: () -> boolean, request: (Player) -> () }? = nil
-- Janela exclusiva da rota RequestNetworkTest.
local windows: { [Player]: guard.Window } = {}

function router.bindTest(enabled: () -> boolean, request: (Player) -> ())
	assert(not handler, "RequestNetworkTest já registrado")
	handler = { enabled = enabled, request = request }
end

local function receive(player: Player, ...: unknown)
	local route = handler
	if not route or player.Parent ~= players or select("#", ...) ~= 0 or not route.enabled() then
		return
	end
	local allowed, window = guard.check(windows[player], os.clock(), limit)
	windows[player] = window
	if allowed then
		route.request(player)
	end
end

function router.confirmTest(player: Player)
	local remote = confirmation
	if remote and player.Parent == players then
		remote:FireClient(player)
	end
end

function router.start()
	if lifetime or not runService:IsStudio() then
		return
	end
	local trove = Trove.new()
	lifetime = trove
	local folder = storage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		trove:Add(folder)
		folder.Name = "Remotes"
		folder.Parent = storage
	end

	local response = Instance.new("RemoteEvent")
	trove:Add(response)
	response.Name = names.NetworkTestConfirmed
	response.Parent = folder
	confirmation = response

	-- Só o pedido aceita entrada. Publicar depois de instalar os ouvintes.
	local request = Instance.new("RemoteEvent")
	trove:Add(request)
	request.Name = names.RequestNetworkTest
	trove:Connect(players.PlayerRemoving, function(player: Player)
		windows[player] = nil
	end)
	trove:Connect(request.OnServerEvent, receive)
	request.Parent = folder
end

function router.destroy()
	local trove = lifetime
	lifetime = nil
	handler = nil
	confirmation = nil
	table.clear(windows)
	if trove then
		trove:Destroy()
	end
end

return table.freeze(router)
