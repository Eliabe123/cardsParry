--!strict
-- As contas da Jornada (Configs/Journey), sem nada do Roblox além da chave Steps: servem ao servidor, à tela e à bancada.
-- slot.lume = quantas chamas a pessoa já acendeu no Lume, de 0 a 3. Vencer o Chefe dá a chama; acender é com a pessoa.
local J = require(script.Parent.Parent.Configs.Journey)
local Steps = require(script.Parent.Parent.Configs.Steps)
local Flags = require(script.Parent.Parent.Configs.Flags)
local R = {}
export type Now = { chapter: number, step: number, total: number, id: string, kind: string, contract: string?, part: string?, boss: string? } -- part = id do passo próprio (Configs/Steps)

-- chamas acesas. Save antigo ou estragado conta como zero, e nunca passa das chamas que os Chefes já deram
function R.lit(slot: any): number
	local n = if type(slot) == "table" and type(slot.lume) == "number" and slot.lume == slot.lume then math.floor(slot.lume) else 0
	return math.clamp(n, 0, R.won(slot))
end
-- chamas que os Chefes já entregaram: na ordem, sem pular
function R.won(slot: any): number
	local wins = type(slot) == "table" and type(slot.stats) == "table" and slot.stats.bossWins or {}
	local n = 0
	for i, f in J.Flames do if (tonumber(wins[f.boss]) or 0) >= 1 then n = i else break end end
	return n
end
-- a chama que está na mão agora (a próxima a acender), ou nil
function R.carrying(slot: any): number?
	local n = R.lit(slot)
	return if n < R.won(slot) then n + 1 else nil
end
function R.done(slot: any): boolean return R.lit(slot) >= #J.Flames end

-- partes já feitas de um passo próprio, de 0 ao total dele. Save estragado conta como zero
function R.parts(slot: any, id: string): number
	local d = Steps.ById[id]
	local n = type(slot) == "table" and type(slot.steps) == "table" and slot.steps[id]
	return if d and type(n) == "number" and n == n then math.clamp(math.floor(n), 0, d.total) else 0
end
local function finished(slot: any, step: any, chapter: number): boolean
	if step.kind == "contract" then
		local c = type(slot.contracts) == "table" and slot.contracts[step.contract]
		return type(c) == "table" and c.state == "done"
	elseif step.kind == "step" then
		local d = Steps.ById[step.step]
		return d == nil or not Flags.isOn("Steps") or R.parts(slot, step.step) >= d.total -- chave desligada: conta como feito
	elseif step.kind == "boss" then return (tonumber(slot.stats.bossWins[step.boss]) or 0) >= 1
	elseif step.kind == "lume" then return R.lit(slot) >= chapter end
	return true -- passo de um tipo que esta versão não conhece: não prende ninguém
end
-- onde a pessoa está: o capítulo é o da primeira chama apagada; o passo, o primeiro que falta. nil = a história acabou
-- venceu o Chefe antes de um contrato: o contrato não segura mais, porque a chama já está na mão
function R.now(slot: any): Now?
	local at = R.lit(slot) + 1
	local ch = J.Chapters[at]
	if not ch then return nil end
	local carrying = R.carrying(slot) ~= nil
	for i, s in ch.steps do
		if carrying and s.kind ~= "lume" then continue end
		if not finished(slot, s, at) then return { chapter = at, step = i, total = #ch.steps, id = s.id, kind = s.kind, contract = s.contract, part = s.step, boss = s.boss } end
	end
	return { chapter = at, step = #ch.steps, total = #ch.steps, id = "chama" .. at, kind = "lume" }
end
-- placa de um vale que está esquecendo: cada palavra comprida perde uma vogal do meio, sempre a mesma. Continua dando para ler
local VOWEL: { [string]: boolean } = {}
for _, v in { "a", "e", "i", "o", "u", "á", "é", "í", "ó", "ú", "â", "ê", "ô", "ã", "õ", "A", "E", "I", "O", "U", "Á", "É", "Í", "Ó", "Ú", "Â", "Ê", "Ô", "Ã", "Õ" } do VOWEL[v] = true end
function R.forget(text: string): string
	local words = {}
	for _, w in text:split(" ") do
		local chars, holes, sum = {}, {}, 0
		for _, code in utf8.codes(w) do table.insert(chars, utf8.char(code)) sum += code end
		if #chars >= 4 then for i = 2, #chars - 1 do if VOWEL[chars[i]] then table.insert(holes, i) end end end
		if #holes > 0 then chars[holes[sum % #holes + 1]] = "_" end
		table.insert(words, table.concat(chars))
	end
	return table.concat(words, " ")
end
-- a casa n já tem cor para esta pessoa?
function R.home(slot: any, flame: number): boolean return R.lit(slot) >= flame end
return R
