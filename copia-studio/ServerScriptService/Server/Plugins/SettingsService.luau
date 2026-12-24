--!strict
-- Opções do jogador: som, tremor, flash, tempo assistido e idioma. Valem para a conta toda.
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Rules = require(RS.Shared.Logic.SettingsRules)
local S = {}
function S.set(pl: Player, key: any, value: any): boolean
	local acc = Data.account(pl)
	if not acc then return false end
	local ok, v = Rules.clean(key, value)
	if not ok then return false end
	(acc.settings :: any)[key] = v
	Data.touch(pl)
	return true
end
function S.init() Router.declare("SetSetting") end
function S.start()
	Router.register("SetSetting", {
		limit = { MaxRequests = 8, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.key) == "string" and #d.key < 20 end,
		handler = function(pl, d) S.set(pl, d.key, d.value) end,
	})
end
return S
