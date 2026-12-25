--!strict
-- Prêmio raro de vitória. A tela, o sorteio e o teste de 1 milhão usam estas mesmas contas (docs/jogo/7-economia.md, "Regras do Roblox para sorte paga").
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local D = {}
D.Kinds = { "card", "relic" }
function D.tier(isBoss: boolean, elite: string?): string return if isBoss then "boss" elseif elite then "elite" else "mob" end
-- rank = posição do Rank de Estilo (1 = D ... 6 = SS); double = 2 com o passe ou o Banquete, senão 1 (os dois não somam)
-- devolve a chance sem o dobro e a chance de verdade
function D.chance(tier: string, kind: string, rank: number?, double: number?): (number, number)
	local t = (B.Drops :: any)[tier]
	local p = if type(t) == "table" then t[kind] else nil
	if not p then return 0, 0 end
	local k = B.Drops.RankMult[math.clamp(rank or 1, 1, #B.Drops.RankMult)]
	local base = math.min(p * math.min(k, B.Drops.MaxMult), B.Drops.MaxChance)
	local total = math.min(p * math.min(k * (double or 1), B.Drops.MaxMult), B.Drops.MaxChance)
	return base, math.max(base, total)
end
-- r = sorteio de 0 a 1. Caiu? E veio da parte paga (só quando o dobro é do passe)?
function D.roll(base: number, total: number, r: number, paid: boolean): (boolean, boolean)
	local fell = r < total
	return fell, fell and paid and r >= base
end
return D
