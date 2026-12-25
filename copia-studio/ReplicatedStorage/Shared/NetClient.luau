--!strict
-- Lado do cliente do NetworkRouter. Remote que ainda não existe nunca trava a tela: o pedido e a escuta esperam por conta própria.
local RS = game:GetService("ReplicatedStorage")
local remotes = RS:WaitForChild("Remotes")
local N = {}
local PATIENCE = 6 -- segundos que um pedido espera o Remote nascer; depois disso a tela já seguiu a vida
function N.fire(name: string, data: any)
	local r = remotes:FindFirstChild(name)
	if r then (r :: RemoteEvent):FireServer(data) return end
	task.spawn(function()
		local late = remotes:WaitForChild(name, PATIENCE)
		if late then (late :: RemoteEvent):FireServer(data) end
	end)
end
function N.on(name: string, fn: (any) -> ()): RBXScriptConnection
	local r = remotes:FindFirstChild(name)
	if r then return (r :: RemoteEvent).OnClientEvent:Connect(fn) end
	-- ainda não nasceu: escuta assim que nascer. Quem recebeu a ligação pode soltá-la antes disso.
	local real: RBXScriptConnection? = nil
	local proxy = { Connected = true }
	local wait: RBXScriptConnection
	wait = remotes.ChildAdded:Connect(function(c)
		if c.Name ~= name then return end
		wait:Disconnect()
		if proxy.Connected then real = (c :: RemoteEvent).OnClientEvent:Connect(fn) end
	end)
	function proxy.Disconnect(_: any)
		proxy.Connected = false
		wait:Disconnect()
		if real then real:Disconnect() end
	end
	return proxy :: any
end
return N
