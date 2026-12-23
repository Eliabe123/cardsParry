--!strict
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local S = {}
-- Sorteio de nascença. rng é injetado para os testes serem determinísticos.
function S.roll(rng: Random): number
	local total = 0
	for _, w in B.SyncRate.RollWeights do total += w.Weight end
	local pick = rng:NextInteger(1, total)
	for _, w in B.SyncRate.RollWeights do
		pick -= w.Weight
		if pick <= 0 then return rng:NextInteger(w.Min, w.Max) end
	end
	return B.SyncRate.Min
end
function S.tier(sync: number): string
	if sync >= 100 then return "ApexGold" end
	if sync >= B.SyncRate.Apex then return "Apex" end
	if sync >= B.SyncRate.BranchB then return "BranchB" end
	if sync >= B.SyncRate.BranchA then return "BranchA" end
	return "Root"
end
-- Bônus de uso e de fusão. 100 só de nascença: com bônus o máximo é 99.
function S.effective(birth: number, affinity: number, fusion: number): number
	if birth >= 100 then return 100 end
	local a = math.min(affinity, B.SyncRate.MaxAffinityBonus)
	local f = math.min(fusion * B.SyncRate.FusionBonusPerCopy, B.SyncRate.MaxFusionBonus)
	return math.min(birth + a + f, B.SyncRate.MaxWithBonus)
end
return table.freeze(S)
