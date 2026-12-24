--!strict
-- Plugin de exemplo que só escuta. Não conhece o NetDiagnostics.
local RS = game:GetService("ReplicatedStorage")
local Bus = require(script.Parent.Parent.Core.EventBus)
local M = {}
function M.start()
	Bus.on("NetworkTest", function(player: Player, n: number)
		RS:SetAttribute("NetworkTestCount", (RS:GetAttribute("NetworkTestCount") or 0) + 1)
		RS:SetAttribute("NetworkTestLast", n)
	end)
end
return M
