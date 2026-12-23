--!strict
if not game:GetService("RunService"):IsStudio() then
	return {}
end

local core = script.Parent.Parent.Core
local events =
	require(game:GetService("ReplicatedStorage").Shared.Events.EventBusContract).ServerEvents
local bus = require(core.EventBus)
local router = require(core.NetworkRouter)
local flags = require(core.FeatureFlags)

local function init()
	local emit = assert(bus[events.NetworkTestRequested].claim())
	router.bindTest(function()
		return flags.enabled("NetworkTest")
	end, emit)
end

return table.freeze({ init = init })
