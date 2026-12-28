--!strict
-- Contas das Obras do Lume (Configs/Works), iguais no servidor e na tela: nível de cada prédio, preço, o que já dá para pagar
-- (next: a seta e o mapa usam) e o que cada estágio muda nos preços de outros lugares. Chave Works desligada = tudo como antes.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local Flags = require(script.Parent.Parent.Configs.Flags)
local W = require(script.Parent.Parent.Configs.Works)
local R = {}
local N = W.Num
local MAX = #W.Stages
local EL = { Fire = { "Fogo", "Fire" }, Water = { "Água", "Water" }, Lightning = { "Raio", "Lightning" }, Wind = { "Vento", "Wind" }, Earth = { "Terra", "Earth" } } :: { [string]: { string } }

function R.on(): boolean return Flags.isOn("Works") end
-- 0 a 3; qualquer coisa estranha no save vale 0
function R.level(slot: any, id: string): number
	local t = slot and slot.works
	local n = if type(t) == "table" then t[id] else nil
	if type(n) ~= "number" or n ~= n or not W.Buildings[id] then return 0 end
	return math.clamp(math.floor(n), 0, MAX)
end
-- o benefício do estágio vale? (chave ligada e prédio nesse degrau)
function R.has(slot: any, id: string, stage: number): boolean return R.on() and R.level(slot, id) >= stage end
function R.total(slot: any): number
	local n = 0
	for _, id in W.Order do n += R.level(slot, id) end
	return n
end
R.Max = #W.Order * MAX
-- preço do próximo estágio (nil = prédio completo)
function R.cost(slot: any, id: string): { gold: number, mats: number }? return W.Stages[R.level(slot, id) + 1] end
local function sum(bag: any, elements: { string }): number
	local n = 0
	for _, el in elements do
		local v = bag and bag[el]
		if type(v) == "number" and v == v and v > 0 then n += math.floor(v) end
	end
	return n
end
-- material guardado e na bolsa que este prédio aceita (só o guardado paga)
function R.stock(slot: any, id: string): (number, number)
	local b = W.Buildings[id]
	if not b then return 0, 0 end
	return sum(slot.materials, b.elements), sum(slot.pouch, b.elements)
end
-- "3 de Fogo", "3 de Vento ou Terra"
function R.kinds(id: string, lang: string): string
	local k = if lang == "en" then 2 else 1
	local out = {}
	for _, el in W.Buildings[id].elements do table.insert(out, EL[el][k]) end
	return table.concat(out, if lang == "en" then " or " else " ou ")
end
function R.can(slot: any, id: string): (boolean, string?)
	if not R.on() then return false, "off" end
	if not slot or not W.Buildings[id] then return false, "bad" end
	local c = R.cost(slot, id)
	if not c then return false, "max" end
	local have = R.stock(slot, id)
	if have < c.mats then return false, "mats" end
	if type(slot.gold) ~= "number" or not (slot.gold >= c.gold) then return false, "gold" end
	return true, nil
end
-- gasta o material (primeiro do que há mais). Só o servidor chama, depois de R.can
function R.spend(slot: any, id: string, n: number)
	local els = table.clone(W.Buildings[id].elements)
	table.sort(els, function(a, b) return (slot.materials[a] or 0) > (slot.materials[b] or 0) end)
	for _, el in els do
		local have = math.floor(slot.materials[el] or 0)
		local take = math.clamp(n, 0, have)
		if take > 0 then slot.materials[el] = if have > take then have - take else nil end
		n -= take
	end
end
-- o que já dá para pagar, do mais barato ao mais caro (empate: a ordem da lista)
function R.ready(slot: any): { string }
	local out = {}
	if not slot or not R.on() then return out end
	for level = 0, MAX - 1 do
		for _, id in W.Order do if R.level(slot, id) == level and R.can(slot, id) then table.insert(out, id) end end
	end
	return out
end
-- a obra que já dá para levantar: o lugar dela e a linha do mapa. nil = nenhuma
function R.next(slot: any): (Vector3?, { pt: string, en: string }?)
	local id = R.ready(slot)[1]
	if not id then return nil, nil end
	local b = W.Buildings[id]
	return b.pos, { pt = "Dá para construir: " .. b.name.pt, en = "Ready to build: " .. b.name.en }
end

-- ===== o que muda em outros lugares =====
function R.oilCost(slot: any): number return if R.has(slot, "forja", 1) then N.oilCost else B.Materials.OilCost end
function R.oilFights(slot: any, base: number): number return if R.has(slot, "forja", 2) then N.oilFights else base end
-- preço na banca (item = o mesmo nome do pedido Buy)
function R.price(slot: any, item: string, base: number): number
	if item == "upgrade" and R.has(slot, "forja", 3) then return math.floor(base * N.upgrade + 0.5) end
	if item == "seal" and R.has(slot, "iris", 2) then return N.seal end
	if item == "relic" and R.has(slot, "iris", 3) then return math.floor(base * N.relic + 0.5) end
	return base
end
function R.talentSwap(slot: any): number return if R.has(slot, "iris", 3) then N.talent else B.Economy.TalentSwapPrice end
function R.mealPrice(slot: any, base: number): number return if R.has(slot, "cozinha", 1) then math.max(5, base - N.meal) else base end
function R.mealMult(slot: any): number return if R.has(slot, "cozinha", 3) then N.mealMult else 1 end
function R.bread(slot: any): boolean return R.has(slot, "cozinha", 2) end
function R.flask(slot: any): number return B.Combat.FlaskCharges + (if R.has(slot, "cais", 2) then N.flask else 0) end
-- cesta do cais e toque do sino: uma vez por dia (dia do mundo); não buscar não custa nada
function R.today(now: number): number return math.floor(now / 86400) end
function R.daily(slot: any, key: string, now: number): boolean
	local stage = if key == "cais" then 1 else 2
	if not R.has(slot, key, stage) then return false end
	local t = slot.worksDay
	return not (type(t) == "table" and t[key] == R.today(now))
end
return R
