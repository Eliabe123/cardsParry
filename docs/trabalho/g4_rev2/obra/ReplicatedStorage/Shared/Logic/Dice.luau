--!strict
-- A conta do d20 das conversas. O botão, a votação e a rolagem usam esta mesma conta, então nunca discordam.
local Configs = script.Parent.Parent.Configs
local Story = require(Configs.Story)
local Talents = require(Configs.Talents)
local D = {}
D.MaxTalents = 4 -- Talentos do mesmo atributo que contam no dado
D.Steady = 10 -- com o dado desligado pela chave, conversar vale como se saísse este número
export type Bonus = { total: number, past: number, talents: number, attr: string? }

-- slot = a aventura (SlotData); o passado e os Talentos do atributo do contrato somam
function D.bonus(slot: any, cid: string): Bonus
	local ct = (Story.Contracts :: any)[cid]
	local tr = slot.trainer
	local past = (Story.Past :: any)[tr.past]
	local fromPast = if past then past.bonus[cid] or 0 else 0
	local n = 0
	local attr = ct and ct.attr
	if attr then
		for _, id in tr.talents do
			local t = Talents.Talents[id]
			if t and t.attr == attr then n += 1 end
		end
	end
	n = math.min(D.MaxTalents, n)
	return { total = fromPast + n, past = fromPast, talents = n, attr = attr }
end
-- o mesmo, para uma pergunta que não é de contrato: o Passado soma 2 se é do mesmo atributo
function D.byAttr(slot: any, attr: string): Bonus
	local past = (Story.Past :: any)[slot.trainer.past]
	local fromPast = if past and past.attr == attr then 2 else 0
	local n = 0
	for _, id in slot.trainer.talents do local t = Talents.Talents[id] if t and t.attr == attr then n += 1 end end
	n = math.min(D.MaxTalents, n)
	return { total = fromPast + n, past = fromPast, talents = n, attr = attr }
end
-- quanto o dado precisa mostrar; 1 sempre erra, então o alvo nunca desce de 2
function D.need(target: number, bonus: number): number return math.clamp(target - bonus, 2, 20) end
function D.passes(roll: number, need: number): boolean return roll == 20 or (roll ~= 1 and roll >= need) end
-- sem o dado (chave D20 desligada)
function D.steady(target: number, bonus: number): boolean return bonus + D.Steady >= target end

-- Empate na votação: o mesmo dado escolhe entre as opções empatadas. Cada uma fica com um pedaço igual do dado.
function D.ranges(n: number): { { number } }
	local size = 20 // n
	local out = {}
	for i = 1, n do out[i] = { (i - 1) * size + 1, i * size } end
	return out
end
-- nil = caiu na sobra (três opções deixam 19 e 20 de fora): rola de novo
function D.split(roll: number, n: number): number?
	local i = math.ceil(roll / (20 // n))
	return if i >= 1 and i <= n then i else nil
end
return D
