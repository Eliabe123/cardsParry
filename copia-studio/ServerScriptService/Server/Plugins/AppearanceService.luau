--!strict
-- Visual do Treinador (#05 CUSTOM). O servidor valida e publica o atributo "App" que o HD-2D lê.
local Players = game:GetService("Players")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local S = {}
local Looks = require(game:GetService("ReplicatedStorage").Shared.Configs.Looks)
-- ordem do texto publicado (o HD-2D lê nesta ordem); "body" ficou só para saves antigos
local ORDER = { "body", "hair", "outfit", "skin", "hairColor" }
local function publish(pl: Player)
	local slot = Data.slot(pl)
	if not slot then return end
	local a = slot.trainer.appearance
	local t = {}
	for _, k in ORDER do table.insert(t, tostring(a[k] or 1)) end
	pl:SetAttribute("App", table.concat(t, ","))
end
function S.init() Router.declare("SetAppearance") end
function S.start()
	Router.register("SetAppearance", { limit = { MaxRequests = 8, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" end,
		handler = function(pl, d)
			local slot = Data.slot(pl)
			if not slot or pl:GetAttribute("InBattle") then return end
			for _, k in Looks.Order do
				local v = Looks.clean(k, d[k])
				if v then slot.trainer.appearance[k] = v end
			end
			publish(pl) Data.touch(pl) Data.push(pl)
		end })
	local function watch(pl: Player)
		task.spawn(function()
			if Data.waitFor(pl, 20) then
				publish(pl)
				while pl.Parent do task.wait(4) publish(pl) end
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do watch(p) end
end
return S
