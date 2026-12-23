--!strict
-- Lado do cliente do NetworkRouter.
local RS = game:GetService("ReplicatedStorage")
local remotes = RS:WaitForChild("Remotes")
local N = {}
function N.fire(name: string, data: any) (remotes:WaitForChild(name) :: RemoteEvent):FireServer(data) end
function N.on(name: string, fn: (any) -> ()): RBXScriptConnection
	return (remotes:WaitForChild(name) :: RemoteEvent).OnClientEvent:Connect(fn)
end
return N
