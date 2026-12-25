--!strict
-- Visual do Treinador (#05 CUSTOM). O servidor valida e publica o atributo "App" que o HD-2D lê.
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Looks = require(RS.Shared.Configs.Looks)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local S = {}
-- ordem do texto publicado (o HD-2D lê nesta ordem); "body" ficou só para saves antigos
local ORDER = { "body", "hair", "outfit", "skin", "hairColor" }
local function publish(pl: Player, slot: any)
	local a = slot.trainer.appearance
	local t = {}
	for _, k in ORDER do table.insert(t, tostring(a[k] or 1)) end
	local app = table.concat(t, ",")
	if pl:GetAttribute("App") ~= app then pl:SetAttribute("App", app) end
end
-- roupa que se ganha (Manto de Folhas): vale para quem tem, além das de todos
local function clean(pl: Player, k: string, v: any): number?
	if k == "outfit" and type(v) == "number" then
		for id, it in Cosmetics.Items do if it.kind == "outfit" and it.outfit == v then return if Data.owns(pl, id) then v else nil end end
	end
	return Looks.clean(k, v)
end
function S.init() Router.declare("SetAppearance") end
function S.start()
	Router.register("SetAppearance", { limit = { MaxRequests = 8, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" end,
		handler = function(pl, d)
			local slot = Data.slot(pl)
			if not slot or pl:GetAttribute("InBattle") then return end
			for _, k in Looks.Order do
				local v = clean(pl, k, d[k])
				if v then (slot.trainer.appearance :: any)[k] = v end
			end
			publish(pl, slot) Data.touch(pl)
		end })
	Data.onChange(publish) -- ao entrar, trocar de aventura ou mudar o visual por qualquer porta
end
return S
