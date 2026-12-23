--!strict
if not game:GetService("RunService"):IsStudio() then
	return {}
end

local core = script.Parent.Parent.Core
local events =
	require(game:GetService("ReplicatedStorage").Shared.Events.EventBusContract).ServerEvents
local bus = require(core.EventBus)
local router = require(core.NetworkRouter)
local Trove = require(game:GetService("ReplicatedStorage").Packages.Trove)
local lifetime = Trove.new()

-- Escutar antes de o roteador publicar o pedido no start.
local function init()
	bus[events.NetworkTestRequested].listen(lifetime, router.confirmTest)
end

local function destroy()
	lifetime:Destroy()
end

return table.freeze({ init = init, destroy = destroy })
