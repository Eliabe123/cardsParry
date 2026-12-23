--!strict
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local E = {}
E.List = { "Fire", "Water", "Lightning", "Wind", "Earth" }
function E.multiplier(attacker: string, defender: string): number
	local strong = B.Elements.StrongAgainst
	if (strong :: any)[attacker] == defender then return B.Elements.AdvantageMultiplier end
	if (strong :: any)[defender] == attacker then return B.Elements.DisadvantageMultiplier end
	return 1
end
return table.freeze(E)
