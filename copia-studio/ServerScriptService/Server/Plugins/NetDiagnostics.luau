--!strict
-- Plugin de exemplo: dono do evento NetworkTest. Só existe no Studio.
local RS = game:GetService("ReplicatedStorage")
local Router = require(script.Parent.Parent.Core.NetworkRouter)
local Bus = require(script.Parent.Parent.Core.EventBus)
local M = { Flag = nil }
function M.start()
	local emit = Bus.claim("NetworkTest")
	Router.register("NetworkTest", {
		limit = { MaxRequests = 2, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.n) == "number" end,
		handler = function(player, d)
			if emit then emit(player, d.n) end
			Router.send("NetworkTestAck", player, { n = d.n })
		end,
	})
	Router.declare("NetworkTestAck")
end
return M
