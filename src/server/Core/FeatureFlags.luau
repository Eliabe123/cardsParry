--!strict
-- Consultar no momento do pedido. As chaves de venda só controlam a oferta.
local Trove = require(game:GetService("ReplicatedStorage").Packages.Trove)
local flags = {}
local lifetime: Trove.Trove? = nil
local defaults: { [string]: boolean } = {
	NetworkTest = true,
	Coop = true,
	Capture = true,
	Fusion = true,
	Codes = true,
	Referral = true,
	DailyMemory = true,
	Shop = false,
	DoubleLoot = false,
	DoubleEarnings = false,
	VIP = false,
	BackpackPlus = false,
}
local current = table.clone(defaults)

function flags.enabled(key: string): boolean
	return current[key] == true
end

local function read(snapshot: ConfigSnapshot?)
	for key, default in defaults do
		if snapshot then
			local ok, value = pcall(function()
				return snapshot:GetValue(key)
			end)
			if ok and type(value) == "boolean" then
				current[key] = value
				continue
			elseif ok and value == nil then
				current[key] = default
				continue
			end
		end
		-- Em falha, fechar vendas e preservar a última escolha das outras mecânicas.
		if not default then
			current[key] = false
		end
	end
end

function flags.init()
	if lifetime then
		return
	end
	local scope = Trove.new()
	lifetime = scope
	local ok, snapshot = pcall(function()
		return game:GetService("ConfigService"):GetConfigAsync()
	end)
	if not ok or lifetime ~= scope then
		return
	end
	scope:Connect(snapshot.UpdateAvailable, function()
		if lifetime ~= scope then
			return
		end
		local refreshed = pcall(function()
			snapshot:Refresh()
		end)
		if lifetime == scope then
			read(if refreshed then snapshot else nil)
		end
	end)
	read(snapshot)
end

function flags.destroy()
	local scope = lifetime
	lifetime = nil
	if scope then
		scope:Destroy()
	end
	current = table.clone(defaults)
end

return flags
