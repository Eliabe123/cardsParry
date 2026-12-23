--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local apoio = require("./apoio")
local contract = require("../src/shared/Events/EventBusContract")

local function boot(studio, examples)
	local log, sent, listeners = {}, {}, {}
	local enabled = true
	local receive
	local signal = {}
	function signal:Connect(callback)
		table.insert(listeners, callback)
		return {}
	end
	function signal:Fire(player)
		for _, callback in listeners do
			callback(player)
		end
	end
	local services = {
		RunService = {
			IsStudio = function()
				return studio
			end,
		},
		ReplicatedStorage = {
			Shared = { Events = { EventBusContract = contract } },
			Packages = {
				Signal = {
					new = function()
						return signal
					end,
				},
				Trove = {
					new = function()
						return { Add = function() end }
					end,
				},
			},
		},
	}
	local root = {
		FindFirstChild = function(self, name)
			return self[name]
		end,
	}
	local function folder(name)
		local children = {}
		local group = {
			Parent = root,
			GetChildren = function()
				return children
			end,
		}
		root[name] = group
		return function(id, value)
			local item = {
				Name = id,
				Parent = group,
				IsA = function(_, class)
					return class == "ModuleScript"
				end,
			}
			group[id] = item
			item.value = value
			table.insert(children, item)
		end
	end
	local function loadModule(item)
		if not item.Name then
			return item
		end
		if type(item.value) == "string" then
			item.value = luau.load(fs.readFile("src/server/" .. item.value), {
				injectGlobals = true,
				environment = {
					script = item,
					game = {
						GetService = function(_, name)
							return assert(services[name])
						end,
					},
					require = loadModule,
				},
			})()
		end
		return item.value
	end
	local core = folder("Core")
	core("EventBus", "Core/EventBus.luau")
	core("FeatureFlags", {
		init = function()
			table.insert(log, "core.init")
		end,
		enabled = function(key)
			return key == "NetworkTest" and enabled
		end,
	})
	core("NetworkRouter", {
		bindTest = function(check, callback)
			assert(not receive)
			receive = function(player)
				if check() then
					callback(player)
				end
			end
		end,
		confirmTest = function(player)
			table.insert(sent, player)
		end,
		start = function()
			table.insert(log, "core.start")
		end,
	})
	if examples then
		local plugin = folder("Plugins")
		plugin("Ouvinte", "Plugins/Ouvinte/init.luau")
		plugin("Emissor", "Plugins/Emissor/init.luau")
		plugin("Probe", {
			init = function()
				table.insert(log, "plugin.init")
			end,
			start = function()
				table.insert(log, "plugin.start")
			end,
		})
	end
	root.Name = "Server"
	root.value = "init.server.luau"
	loadModule(root)
	if examples then
		apoio.igual(
			log,
			{ "core.init", "plugin.init", "core.start", "plugin.start" },
			"ordem das fases"
		)
	else
		apoio.igual(log, { "core.init", "core.start" }, "sem pasta Plugins")
	end
	if not studio or not examples then
		apoio.igual(receive == nil and #listeners == 0, true, "sem exemplos ativos")
		return
	end
	local a, b = {}, {}
	assert(receive)(a)
	apoio.igual(#sent == 1 and sent[1] == a, true, "uma resposta para A")
	enabled = false
	receive(b)
	receive(b)
	apoio.igual(#sent, 1, "insistir com chave desligada")
	enabled = true
	receive(b)
	apoio.igual(#sent == 2 and sent[2] == b, true, "uma resposta só para B após religar")
end

return function()
	boot(true, false)
	boot(false, true)
	boot(true, true)
end
