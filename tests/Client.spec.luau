--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local igual = require("./apoio").igual
local contract = require("../src/shared/Events/EventBusContract")
local names = contract.Remotes

local function signal()
	local callbacks = {}
	return {
		connect = function(callback)
			callbacks[callback] = callback
			return function()
				callbacks[callback] = nil
			end
		end,
		fire = function(...)
			for _, callback in callbacks do
				callback(...)
			end
		end,
	}
end

local function boot(studio, locale)
	local client = { sent = 0 }
	local storage = {
		DescendantAdded = signal(),
		FindFirstChild = function(self, name)
			return self[name]
		end,
		Shared = {
			Events = { EventBusContract = contract },
			Configs = { TestTexts = require("../src/shared/Configs/TestTexts") },
		},
		Packages = {
			Trove = {
				new = function()
					local cleanup = {}
					return {
						Add = function(_, child)
							table.insert(cleanup, child.Destroy)
						end,
						Connect = function(_, event, callback)
							table.insert(cleanup, event.connect(callback))
						end,
						Destroy = function()
							for _, disconnect in cleanup do
								disconnect()
							end
							table.clear(cleanup)
						end,
					}
				end,
			},
		},
	}
	local player = {
		LocaleId = locale,
		WaitForChild = function()
			return {}
		end,
	}
	local services = {
		ReplicatedStorage = storage,
		Players = { LocalPlayer = player },
		RunService = {
			IsStudio = function()
				return studio
			end,
		},
	}
	local root = { Destroying = signal() }
	local order = {}
	local function folder(name, id)
		local module = {
			Name = id,
			IsA = function(_, class)
				return class == "ModuleScript"
			end,
		}
		local group = {
			[id] = module,
			Parent = root,
			GetChildren = function()
				return { module }
			end,
		}
		module.Parent = group
		root[name] = group
	end
	folder("Controllers", "NetworkTest")
	folder("UI", "NetworkTestPanel")
	local env = {
		game = {
			GetService = function(_, name)
				return assert(services[name])
			end,
		},
		Instance = {
			new = function(class)
				local item = { Destroying = signal() }
				if class == "ScreenGui" then
					client.close = item.Destroying.fire
				end
				if class == "TextButton" then
					item.Activated = signal()
					client.button = item
				end
				return item
			end,
		},
		UDim2 = roblox.UDim2,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		Vector2 = roblox.Vector2,
	}
	local function run(file, item)
		local globals = table.clone(env)
		globals.script = item
		return luau.load(
			fs.readFile("src/client/" .. file .. ".luau"),
			{ injectGlobals = true, environment = globals }
		)()
	end
	env.require = function(item)
		if not item.Parent then
			return item
		end
		if not item.loaded then
			table.insert(order, item.Name)
			item.loaded =
				run((if item.Parent == root.UI then "UI/" else "Controllers/") .. item.Name, item)
		end
		return item.loaded
	end
	run("init.client", root)
	igual(order, { "NetworkTest", "NetworkTestPanel" }, "controller antes da tela")
	local response = signal()
	client.confirm = response.fire
	function client.connect(replyFirst: boolean?)
		local folderMock = { FindFirstChild = storage.FindFirstChild }
		storage.Remotes = folderMock
		local function remote()
			return {
				IsA = function(_, class)
					return class == "RemoteEvent"
				end,
				Parent = folderMock,
			}
		end
		local request = remote()
		function request:FireServer(...)
			igual(select("#", ...), 0, "pedido sem identidade nem dados")
			client.sent += 1
		end
		local reply = remote()
		reply.OnClientEvent = response
		local function publishRequest()
			folderMock[names.RequestNetworkTest] = request
			storage.DescendantAdded.fire(request)
		end
		local function publishReply()
			folderMock[names.NetworkTestConfirmed] = reply
			storage.DescendantAdded.fire(reply)
		end
		local first = if replyFirst then publishReply else publishRequest
		local last = if replyFirst then publishRequest else publishReply
		first()
		igual(client.button.Interactable, false, "um canal não habilita o botão")
		client.button.Activated.fire()
		igual(client.sent, 0, "um canal não basta para enviar")
		last()
		storage.DescendantAdded.fire(reply)
	end
	return client
end

return function()
	igual(boot(false, "pt-br").button, nil, "sem botão fora do Studio")
	local early = boot(true, "pt-br")
	early.close()
	early.connect()
	early.button.Activated.fire()
	igual(early.sent, 0, "fechar durante a conexão cancela a espera")
	local a = boot(true, "pt-br")
	a.button.Activated.fire()
	igual(a.sent, 0, "toque antes da conexão")
	a.connect()
	igual(a.button.Text, "Testar rede", "português")
	local b = boot(true, "en-us")
	b.connect(true)
	igual(b.button.Interactable, true, "resposta antes do pedido habilita ao completar a conexão")
	a.button.Activated.fire()
	igual(a.sent, 1, "um pedido mesmo com avisos repetidos")
	a.confirm()
	igual(a.button.Text, "Rede confirmada", "confirmação de A")
	igual(b.button.Text, "Test network", "B não recebeu a confirmação de A")
	b.button.Activated.fire()
	igual(b.sent, 1, "B enviou uma vez após receber os canais na ordem inversa")
	b.confirm()
	igual(b.button.Text, "Network confirmed", "confirmação de B")
	b.close()
	b.button.Activated.fire()
	igual(b.sent, 1, "painel fechado não envia outro pedido")
end
