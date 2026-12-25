--!strict
-- Plugin de exemplo: dono do evento NetworkTest. Só existe no Studio.
local Router = require(script.Parent.Parent.Core.NetworkRouter)
local Bus = require(script.Parent.Parent.Core.EventBus)
local M = {}
function M.start()
	if not game:GetService("RunService"):IsStudio() then return end -- ferramenta de teste: no jogo publicado este Remote não existe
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
