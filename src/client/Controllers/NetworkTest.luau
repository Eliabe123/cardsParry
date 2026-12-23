--!strict
local storage = game:GetService("ReplicatedStorage")
local Trove = require(storage.Packages.Trove)
local names = require(storage.Shared.Events.EventBusContract).Remotes

local NetworkTest = {}

function NetworkTest.bind(lifetime: Trove.Trove, ready: (() -> ()) -> (), confirmed: () -> ())
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local pending = Trove.new()
	lifetime:Add(pending)
	local connected = false

	-- Os dois sentidos podem chegar em qualquer ordem.
	local function tryConnect()
		if connected then
			return
		end
		local folder = storage:FindFirstChild("Remotes")
		if not folder then
			return
		end
		local request = folder:FindFirstChild(names.RequestNetworkTest)
		local response = folder:FindFirstChild(names.NetworkTestConfirmed)
		if
			not request
			or not request:IsA("RemoteEvent")
			or not response
			or not response:IsA("RemoteEvent")
		then
			return
		end
		connected = true
		pending:Destroy()
		lifetime:Connect(response.OnClientEvent, confirmed)
		ready(function()
			if request.Parent == folder and response.Parent == folder then
				request:FireServer()
			end
		end)
	end
	pending:Connect(storage.DescendantAdded, tryConnect)
	tryConnect()
end

return table.freeze(NetworkTest)
