--!strict
-- Barramento de eventos tipado por catálogo. Evento avisa, modificador calcula.
local Events = require(game.ReplicatedStorage.Shared.Configs.Events)
local Bus = {}
local handlers: { [string]: { (...any) -> () } } = {}
local claimed: { [string]: boolean } = {}

local function check(name: string)
	if (Events :: any)[name] == nil then error("EventBus: evento fora do catálogo: " .. tostring(name), 3) end
end

function Bus.on(name: string, fn: (...any) -> ()): () -> ()
	check(name)
	handlers[name] = handlers[name] or {}
	table.insert(handlers[name], fn)
	return function()
		local list = handlers[name]
		local i = table.find(list, fn)
		if i then table.remove(list, i) end
	end
end

-- Só o primeiro que reserva o evento recebe a função de emitir.
function Bus.claim(name: string): ((...any) -> ())?
	check(name)
	if claimed[name] then return nil end
	claimed[name] = true
	return function(...: any)
		local list = handlers[name]
		if not list then return end
		for _, fn in table.clone(list) do
			task.spawn(fn, ...)
		end
	end
end

return Bus
