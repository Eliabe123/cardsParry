--!strict
-- Todo Remote passa por aqui: tipo, faixa e limite de chamadas por jogador e rota.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Guard = require(RS.Shared.Logic.RequestGuard)
local B = require(RS.Shared.Configs.BalanceConfig)
local Flags = require(RS.Shared.Configs.Flags)
local remotes = RS:WaitForChild("Remotes")

export type Route = {
	rate: Guard.Window? | any, -- ignorado: use limit
	limit: { MaxRequests: number, WindowSeconds: number }?,
	flag: string?, -- chave de Configs/Flags: desligada, o pedido recebe "em manutenção"
	validate: (player: Player, data: any) -> boolean,
	handler: (player: Player, data: any) -> (),
}

local Router = {}
local windows: { [Player]: { [string]: Guard.Window } } = {}
local rejected = 0

local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then return r end
	local n = Instance.new("RemoteEvent")
	n.Name = name
	n.Parent = remotes
	return n
end

-- Resposta de quem está com a chave desligada (também para quem confere a chave por conta própria)
function Router.maintenance(player: Player) remote("WorldNotice"):FireClient(player, { text = { pt = "Em manutenção. Volta já!", en = "Under maintenance. Back soon!" } }) end

function Router.register(name: string, route: Route)
	local r = remote(name)
	local limit = route.limit or B.Net
	r.OnServerEvent:Connect(function(player: Player, data: any)
		local per = windows[player]
		if not per then per = {} windows[player] = per end
		local ok, w = Guard.check(per[name], workspace:GetServerTimeNow(), limit)
		if w then per[name] = w end
		if not ok then rejected += 1 return end
		if route.flag and not Flags.isOn(route.flag) then
			Router.maintenance(player)
			return
		end
		local valid, res = pcall(route.validate, player, data)
		if not valid or res ~= true then rejected += 1 return end
		local success, err = pcall(route.handler, player, data)
		if not success then warn("[NetworkRouter] " .. name .. ": " .. tostring(err)) end
	end)
end

-- Servidor -> cliente
function Router.declare(name: string): RemoteEvent return remote(name) end
function Router.send(name: string, player: Player, data: any) remote(name):FireClient(player, data) end
function Router.sendAll(name: string, data: any) remote(name):FireAllClients(data) end
function Router.rejectedCount(): number return rejected end

Players.PlayerRemoving:Connect(function(p) windows[p] = nil end)
return Router
