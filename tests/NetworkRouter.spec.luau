--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local apoio = require("./apoio")
local contract = require("../src/shared/Events/EventBusContract")
local balance = require("../src/shared/Configs/BalanceConfig")
local guard = require("../src/shared/Logic/RequestGuard")

return function()
	local studio, enabled, now = false, false, 10
	local players = { PlayerRemoving = {} }
	local a, b = { Parent = players }, { Parent = players }
	local sent, calls = {}, {}
	local connections = {}
	local trove = {}
	function trove:Add(item)
		return item
	end
	function trove:Connect(signal, callback)
		assert(not connections[signal])
		connections[signal] = callback
	end
	function trove:Destroy()
		table.clear(connections)
	end
	local storage = {
		Packages = { Trove = {
			new = function()
				return trove
			end,
		} },
		Shared = {
			Events = { EventBusContract = contract },
			Configs = { BalanceConfig = balance },
			Logic = { RequestGuard = guard },
		},
		FindFirstChild = function()
			return nil
		end,
	}
	local services = {
		Players = players,
		ReplicatedStorage = storage,
		RunService = {
			IsStudio = function()
				return studio
			end,
		},
	}
	local created = {}
	local function create(class)
		local item = {
			ClassName = class,
			OnServerEvent = {},
			FireClient = function(_, player)
				table.insert(sent, player)
			end,
		}
		table.insert(created, item)
		return item
	end
	local router = luau.load(fs.readFile("src/server/Core/NetworkRouter.luau"), {
		environment = {
			game = {
				GetService = function(_, name)
					return assert(services[name])
				end,
			},
			Instance = { new = create },
			os = {
				clock = function()
					return now
				end,
			},
			require = function(module)
				return module
			end,
		},
		injectGlobals = true,
	})()
	router.start()
	apoio.igual(#created, 0, "sem rotas fora do Studio")
	studio = true
	router.start()
	router.start()
	local routes = {}
	for _, item in created do
		if item.ClassName == "RemoteEvent" then
			assert(item.Parent.Name == "Remotes" and item.Parent.Parent == storage)
			assert(not routes[item.Name])
			routes[item.Name] = item
		end
	end
	local request = routes[contract.Remotes.RequestNetworkTest]
	local response = routes[contract.Remotes.NetworkTestConfirmed]
	local receive = assert(connections[request.OnServerEvent])
	apoio.igual(connections[response.OnServerEvent], nil, "resposta sem entrada")
	apoio.igual(routes[contract.Remotes.RequestSelectSlot], nil, "rota não registrada")
	receive(a)
	router.bindTest(function()
		return enabled
	end, function(player)
		table.insert(calls, player)
	end)
	receive(a)
	enabled = true
	receive({ Parent = nil })
	receive(a, "teste")
	receive(a, -1)
	receive(a, math.huge)
	receive(a, 0 / 0)
	receive(a, { player = b })
	receive(a, nil, b)
	apoio.igual(#calls, 0, "antes de ligar, fora do jogo ou dados extras")
	receive(a)
	receive(a)
	receive(a)
	receive(b)
	apoio.igual(#calls, 3, "limite separado por remetente")
	apoio.igual(calls[1] == a and calls[2] == a and calls[3] == b, true, "identidade do servidor")
	router.confirmTest(b)
	apoio.igual(#sent == 1 and sent[1] == b, true, "resposta individual")
	connections[players.PlayerRemoving](a)
	a.Parent = nil
	router.confirmTest(a)
	apoio.igual(#sent, 1, "saiu antes de receber")
	a.Parent = players
	receive(a)
	apoio.igual(#calls, 4, "saída limpa janela")
	receive(b)
	receive(b)
	now += balance.NetworkTest.WindowSeconds
	receive(b)
	apoio.igual(#calls, 6, "janela pelo relógio do servidor")
	router.destroy()
	apoio.igual(next(connections), nil, "limpeza das conexões")
end
