--!strict
-- Contas do combate, sem API do Roblox. Número só vem do BalanceConfig.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local Elements = require(script.Parent.Elements)
local M = {}

function M.levelScale(level: number): number return 1 + B.Combat.StatGrowthPerLevel * (level - 1) end

-- Ataque × Potência ÷ 100 × 100 ÷ (100 + Defesa), vezes elemento, QTE e Break. Arredonda só no fim, mínimo 1.
function M.damage(atk: number, power: number, def: number, mult: { element: number?, qte: boolean?, broken: boolean?, extra: number? }?): number
	local m = mult or {}
	local d = atk * power / 100 * (100 / (100 + def))
	d *= (m.element or 1)
	if m.qte then d *= B.Combat.QTEMultiplier end
	if m.broken then d *= B.Combat.BreakDamageMultiplier end
	d *= (m.extra or 1)
	return math.max(1, math.floor(d + 0.5))
end

-- Chance de captura mostrada na tela é a mesma do sorteio.
function M.captureChance(rarity: string, broken: boolean, firstCapture: boolean): number
	if firstCapture and B.Capture.FirstCaptureGuaranteed then return 1 end
	local base = (B.Capture.ChanceInBreak :: any)[rarity] or 0.5
	return if broken then base else base * B.Capture.OutsideBreakMultiplier
end

function M.reaction(statusElement: string?, techElement: string): boolean
	if not statusElement then return false end
	return (B.Elements.StrongAgainst :: any)[techElement] == statusElement
end

-- Rank de Estilo: pontos viram degraus D..SS, cada um mais longo que o anterior. Perde ao tomar dano.
function M.rankIndex(points: number): number
	local i = 1
	for k, at in B.Style.Steps do if points >= at then i = k end end
	return i
end
function M.rankOf(points: number): string return B.Style.Ranks[M.rankIndex(points)] end
-- quanto falta para o próximo degrau, de 0 a 1 (no último fica cheio)
function M.rankFrac(points: number): number
	local i = M.rankIndex(points)
	local from, to = B.Style.Steps[i], B.Style.Steps[i + 1]
	return if to then math.clamp((points - from) / (to - from), 0, 1) else 1
end
-- um golpe levado tira uma parte do que a pessoa juntou: no alto dói mais
function M.styleAfterHit(points: number): number return math.max(0, points * (1 - B.Style.HitLoss) - B.Style.HitPenalty) end

-- Vida por pessoa extra no grupo
function M.groupScale(players: number): number
	local extra = math.max(0, players - 1)
	return 1 + extra * B.Coop.HPPerExtraPlayer
end

function M.xpForLevel(level: number): number
	return math.floor(B.Progression.XPBase * (B.Progression.XPGrowth ^ (level - 1)))
end
function M.addXP(level: number, xp: number, gain: number): (number, number, number)
	local lv, x = level, xp + gain
	local ups = 0
	while lv < B.Progression.MaxLevel and x >= M.xpForLevel(lv) do x -= M.xpForLevel(lv) lv += 1 ups += 1 end
	if lv >= B.Progression.MaxLevel then x = 0 end
	return lv, x, ups
end
function M.deckCostLimit(level: number): number
	local span = B.Deck.MaxCost - B.Deck.StartingCost
	return B.Deck.StartingCost + math.floor(span * (level - 1) / (B.Progression.MaxLevel - 1) + 0.0001)
end
return table.freeze(M)
