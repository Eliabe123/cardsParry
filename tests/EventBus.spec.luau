--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task = require("@lune/task")
local apoio = require("./apoio")
local contract = require("../src/shared/Events/EventBusContract")

-- Executa os pacotes do wally.lock com o agendador do Lune.
local function loadModule(path: string, environment: { [string]: unknown })
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = environment,
		injectGlobals = true,
	})()
end

local function packagePath(name: string): string
	local lock = fs.readFile("wally.lock")
	local version = assert(lock:match("sleitnick/" .. name .. "@([%d.]+)"))
	return `Packages/_Index/sleitnick_{name}@{version}/{name}/init.luau`
end

return function()
	local packages = {
		Signal = loadModule(packagePath("signal"), { task = task }),
		Trove = loadModule(packagePath("trove"), {
			task = task,
			game = {
				GetService = function(_, name)
					assert(name == "RunService")
					return {}
				end,
			},
		}),
	}
	local storage = { Packages = packages, Shared = { Events = { EventBusContract = contract } } }
	local bus = loadModule("src/server/Core/EventBus.luau", {
		game = {
			GetService = function(_, name)
				assert(name == "ReplicatedStorage")
				return storage
			end,
		},
		require = function(module)
			return module
		end,
	})
	local event = bus[contract.ServerEvents.NetworkTestRequested]
	local first, second = packages.Trove.new(), packages.Trove.new()
	local a, b = 0, 0
	local player = {}
	local function listen()
		event.listen(first, function(sender)
			assert(sender == player)
			a += 1
		end)
	end
	listen()
	event.listen(second, function()
		b += 1
	end)
	local emit = assert(event.claim())
	apoio.igual(event.claim() == nil, true, "recusa segundo emissor")
	emit(player)
	apoio.igual({ a, b }, { 1, 1 }, "um aviso por ouvinte")
	first:Clean()
	emit(player)
	apoio.igual({ a, b }, { 1, 2 }, "saída preserva o outro ouvinte")
	listen()
	emit(player)
	apoio.igual({ a, b }, { 2, 3 }, "religar não duplica")
	first:Destroy()
	second:Destroy()
	emit(player)
	apoio.igual({ a, b }, { 2, 3 }, "sem ouvintes após limpeza")
end
