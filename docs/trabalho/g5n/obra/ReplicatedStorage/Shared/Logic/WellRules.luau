--!strict
-- As contas do Poço (Configs/Well), sem nada do Roblox: quem espera em cada andar, as portas, o bolo, os prêmios, as primeiras vezes e a semana.
-- Servem ao servidor (Plugins/WellService), à simulação (ferramentas/simula/poco) e à bancada. Todo sorteio vem de fora: rnd(n) devolve um inteiro de 1 a n.
local Shared = script.Parent.Parent
local W = require(Shared.Configs.Well)
local Cards = require(Shared.Configs.Cards)
local Enemies = require(Shared.Configs.Enemies)
local Wanted = require(Shared.Configs.Wanted)
local B = require(Shared.Configs.BalanceConfig)
local Daily = require(script.Parent.DailyRules)
local R = {}
type Rnd = (number) -> number
-- o que a descida lembra para não se repetir: names, guards e rules já usados; last = a dupla da última escolha;
-- event = andar do último acontecimento oferecido, tale = qual foi; species = quem acabou de cair; extra = a dica do pescador
export type Memory = { names: { [number]: boolean }, guards: { [string]: boolean }, rules: { [string]: boolean }, last: string?, event: number?, tale: string?, species: string?, extra: boolean, newcomer: boolean? }
-- o grupo na hora da escolha: level = o da pessoa mais fraca; low = a menor vida (0 a 1); has = alguém já tem Lembrança; room = ainda cabe Lembrança para alguém;
-- front = espécie da carta da frente de quem lidera (o Guardião "Você?")
export type Context = { level: number, low: number, has: boolean, room: boolean, front: string? }
-- o que passa de um andar para o outro. hp e cards (por carta) são fração da vida: 0 = no chão
export type Carry = { hp: number, ap: number, over: number, flask: number, cards: { [string]: number }, front: string?, xp: number? }

function R.memory(): Memory return { names = {}, guards = {}, rules = {}, last = nil, event = nil, tale = nil, species = nil, extra = false } end
function R.chance(p: number, rnd: Rnd): boolean return rnd(10000) <= p * 10000 end
local function weighted(ids: { string }, weight: (string) -> number, rnd: Rnd): string
	local total = 0
	for _, id in ids do total += weight(id) end
	local at = rnd(10000) / 10000 * total
	for _, id in ids do at -= weight(id) if at <= 1e-9 then return id end end
	return ids[#ids]
end
-- um que ainda não saiu; acabou a lista, recomeça
local function fresh(pool: { string }, used: { [string]: boolean }, rnd: Rnd): string
	local left = {}
	for _, id in pool do if not used[id] then table.insert(left, id) end end
	if #left == 0 then for _, id in pool do used[id] = nil end left = table.clone(pool) end
	local id = left[rnd(#left)]
	used[id] = true
	return id
end

-- ===== quem espera =====
function R.isGuard(n: number): boolean return n > 0 and n % W.Guard.every == 0 end
function R.isBoss(n: number): boolean return R.isGuard(n) and n >= W.Guard.bossFrom end
function R.grow(c: { base: number, step: number, deep: number, most: number }, n: number): number return math.min(c.most, c.base + c.step * (n - 1) + c.deep * math.max(0, n - W.Foe.deepFrom)) end
function R.level(n: number, weakest: number, more: number?): number return math.clamp(weakest + (n - 1) // W.Foe.every + (more or 0), 1, W.Foe.top) end
function R.stage(n: number): number
	local at = 1
	for i, s in W.Stages do if n >= s.from then at = i end end
	return at
end
-- uma criatura do andar n. prize = o que ela guarda; not_ = espécies que não podem sair (a da outra porta e a que acabou de cair)
function R.fight(n: number, prize: string?, ctx: Context, not_: { [string]: boolean }, rnd: Rnd, elite: boolean?): W.Door
	local pool = {}
	for i = 1, math.min(#W.Wild, W.WildFrom + n) do if not not_[W.Wild[i]] then table.insert(pool, W.Wild[i]) end end
	local species = pool[rnd(#pool)]
	local level = R.level(n, ctx.level)
	local kind: string? = nil
	local hard = prize ~= nil and (W.Elite.prize :: any)[prize]
	if elite or n >= W.Elite.from and R.chance(hard or W.Elite.chance, rnd) then
		local list = Enemies.elitesFor(math.max(level, 3)) -- os poderes que gente daquele nível já conhece
		kind = list[rnd(#list)]
	elseif hard and hard > 0 and n > 1 then level = R.level(n, ctx.level, W.Elite.level) end
	return { kind = "fight", species = species, element = Cards.Species[species].element, level = level, elite = kind, prize = prize }
end
function R.guard(n: number, ctx: Context, mem: Memory, rnd: Rnd): W.Door
	local level = R.level(n, ctx.level)
	if R.isBoss(n) then
		local id = Enemies.BossOrder[((n - W.Guard.bossFrom) // W.Guard.every) % #Enemies.BossOrder + 1]
		local def = Enemies.Bosses[id]
		return { kind = "guard", species = def.species, element = def.element, level = level, boss = id }
	end
	-- os primeiros são os mais simples de entender: a lista abre um a cada Guardião
	local pool = {}
	for i, id in W.Guard.order do if i <= W.Guard.first + n // W.Guard.every - 1 then table.insert(pool, id) end end
	local id = fresh(pool, mem.guards, rnd)
	local species = if id == "voce" and ctx.front and Cards.Species[ctx.front] then ctx.front else Wanted.Posters[id].species
	return { kind = "guard", species = species, element = Cards.Species[species].element, level = level, twist = id }
end
-- o que a luta (Plugins/CombatService) recebe para esta porta
function R.spec(door: W.Door, n: number, size: number): any
	local guard = door.kind == "guard"
	local hp, hit = R.grow(W.Foe.hp, n), R.grow(W.Foe.hit, n)
	if guard then hp *= W.Guard.hp hit *= W.Guard.hit end
	if door.boss then hp, hit = W.Guard.bossHp, R.grow(W.Foe.hit, n) * (W.Guard.bossHit[door.boss] or 1) end
	hit *= (W.Foe.soft[n] or 1) * (1 + W.Foe.crowd * (size - 1))
	return { kind = if door.boss then "boss" else "mob", bossId = door.boss, species = door.species, level = door.level, elite = door.elite, twist = door.twist,
		hpMul = hp, hitMul = hit, well = { n = n, stage = R.stage(n), guard = guard } }
end

-- ===== as portas =====
local function tales(n: number, ctx: Context): { string }
	local out = {}
	for _, id in W.EventOrder do
		if id == "trade" and not ctx.has then continue end -- não tem o que trocar
		if id == "fisher" and n + 1 >= W.Doors.moreFrom - 1 then continue end -- a dica dele é uma terceira porta: daqui em diante já há três
		if id == "chest" and not ctx.room then continue end
		table.insert(out, id)
	end
	return out
end
-- quanto cada prêmio pesa no sorteio agora
function R.weight(id: string, ctx: Context): number
	local p = W.Prizes[id]
	if id == "keep" then return if ctx.room then p.weight else 0 end
	if id == "sip" then return p.weight * (if ctx.low < 0.5 then p.low elseif ctx.low > 0.9 then p.full else 1) end
	return p.weight
end
-- a primeira porta: já vale Lembrança. A graça começa no primeiro minuto
function R.first(ctx: Context, rnd: Rnd): W.Door return R.fight(1, if ctx.room then "keep" else "spark", ctx, {}, rnd) end
-- as portas que levam ao andar n
function R.doors(n: number, ctx: Context, mem: Memory, rnd: Rnd): { W.Door }
	if R.isGuard(n) then return { R.guard(n, ctx, mem, rnd) } end -- a dica do pescador espera a próxima escolha
	local want = if n >= W.Doors.moreFrom or mem.extra then W.Doors.more else W.Doors.count
	mem.extra = false
	local tale: string? = nil
	-- na 1ª descida da vida de alguém, o primeiro andar que pode ter um acontecimento tem um
	if n >= W.Doors.eventFrom and mem.event ~= n - 1 and (mem.newcomer and n == W.Doors.eventFrom or R.chance(W.Doors.event, rnd)) then
		local list = tales(n, ctx)
		local i = if #list > 1 then table.find(list, mem.tale or "") else nil
		if i then table.remove(list, i) end
		if #list > 0 then tale = list[rnd(#list)] mem.event, mem.tale = n, tale end
	end
	local prizes, key = {}, ""
	for _ = 1, 60 do
		local left = {}
		for _, id in W.PrizeOrder do if R.weight(id, ctx) > 0 then table.insert(left, id) end end
		prizes = {}
		for _ = 1, want - (if tale then 1 else 0) do
			local id = weighted(left, function(x) return R.weight(x, ctx) end, rnd)
			table.remove(left, table.find(left, id) :: number)
			table.insert(prizes, id)
		end
		local names = table.clone(prizes)
		if tale then table.insert(names, tale) end
		table.sort(names)
		key = table.concat(names, "+")
		if key ~= mem.last then break end
	end
	mem.last = key
	local out: { W.Door }, used = {}, {}
	if mem.species then used[mem.species] = true end
	for _, id in prizes do
		local d = R.fight(n, id, ctx, used, rnd)
		used[d.species :: string] = true
		table.insert(out, d)
	end
	if tale then table.insert(out, rnd(#out + 1), { kind = "event", event = tale }) end
	return out
end
-- a Elite que sai do baú: paga em dobro
function R.snorer(n: number, ctx: Context, mem: Memory, rnd: Rnd): W.Door return R.fight(n, "pocket", ctx, if mem.species then { [mem.species] = true } else {}, rnd, true) end

-- ===== o bolo =====
function R.pot(): W.Pot return { gold = 0, seals = 0, mats = {} } end
-- o que o andar n põe no bolo de uma pessoa. hunter = ela tem a Lembrança "Caçador de Aura"
function R.pay(n: number, door: W.Door, hunter: boolean?): W.Pot
	local p = R.pot()
	p.gold = math.floor(W.Gold.base + W.Gold.step * n) + (if n <= W.Gold.first then W.Gold.extra else 0)
	if door.elite then p.gold *= W.Gold.elite * (if hunter then 2 else 1) end
	if door.kind == "guard" then p.gold *= W.Gold.guard p.seals += W.Guard.seals end
	if door.prize == "pocket" then p.gold *= W.Prizes.pocket.mult end
	if door.prize == "seal" then p.seals += 1 end
	if n % W.Mat == 0 and door.element then p.mats[door.element] = 1 end
	return p
end
function R.add(to: W.Pot, more: W.Pot)
	to.gold += more.gold
	to.seals += more.seals
	for el, n in more.mats do to.mats[el] = (to.mats[el] or 0) + n end
end
-- a parte que sobe e a que fica com o poço. O que não se divide sobe com a pessoa
function R.split(pot: W.Pot, frac: number): (W.Pot, W.Pot)
	local up, down = R.pot(), R.pot()
	up.gold = math.ceil(pot.gold * frac) down.gold = pot.gold - up.gold
	up.seals = math.ceil(pot.seals * frac) down.seals = pot.seals - up.seals
	for el, n in pot.mats do
		local k = math.ceil(n * frac)
		up.mats[el] = k
		if n > k then down.mats[el] = n - k end
	end
	return up, down
end

-- ===== o que passa de um andar para o outro =====
function R.carry(): Carry return { hp = 1, ap = B.Combat.StartingAP, over = 0, flask = W.Flask, cards = {}, front = nil } end
-- quem caiu levanta com esta vida (e nunca com menos do que já tinha). true = levantou agora
function R.lift(c: Carry, to: number): boolean
	if c.hp > 0 then return false end
	c.hp = to
	return true
end
-- as cartas também bebem: a que estava no chão volta
function R.heal(c: Carry, frac: number)
	c.hp = math.min(1, c.hp + frac)
	for id, f in c.cards do c.cards[id] = math.min(1, f + frac) end
end
function R.spark(c: Carry, ap: number, over: number)
	c.ap = math.min(B.Combat.MaxAP, c.ap + ap)
	c.over = math.min(B.Combat.OverdriveMax, c.over + B.Combat.OverdriveMax * over)
end
-- o Gole é bebido na entrada: quem escolheu a porta por estar mal chega vivo à luta
function R.sip(c: Carry) R.heal(c, W.Prizes.sip.heal) end
-- o andar foi vencido: quem caiu levanta, e o prêmio da porta vale na hora (a Lembrança cada um escolhe). true = a pessoa estava no chão
function R.reward(c: Carry, door: W.Door): boolean
	local up = R.lift(c, W.Lift)
	if door.prize == "spark" then R.spark(c, W.Prizes.spark.ap, W.Prizes.spark.over) end
	return up
end
-- o patamar
function R.land(c: Carry)
	R.heal(c, W.Guard.heal)
	c.flask += W.Guard.flask
end

-- ===== nome, regra, primeiras vezes e semana =====
function R.name(n: number, mem: Memory, rnd: Rnd): W.T
	if W.Fixed[n] then return W.Fixed[n] end
	local left = {}
	for i in W.Names do if not mem.names[i] then table.insert(left, i) end end
	if #left == 0 then table.clear(mem.names) for i in W.Names do table.insert(left, i) end end
	local i = left[rnd(#left)]
	mem.names[i] = true
	return W.Names[i]
end
-- a regra dos próximos cinco andares, sem repetir até passar por todas
function R.rule(mem: Memory, rnd: Rnd): Daily.Rule
	local ids = {}
	for _, r in Daily.Rules do
		if r.noFlask and next(mem.rules) == nil then continue end -- o 1º patamar acabou de dar um Frasco: a regra que o proíbe só entra na roda no seguinte
		table.insert(ids, r.id)
	end
	return Daily.byId(fresh(ids, mem.rules, rnd)) :: Daily.Rule
end
-- os fundos que a pessoa já alcançou e ainda não foram pagos
function R.firsts(got: { [string]: boolean }, best: number): { { at: number, seals: number?, id: string? } }
	local out = {}
	for _, f in W.Firsts do if best >= f.at and got[tostring(f.at)] ~= true then table.insert(out, f) end end
	return out
end
-- a semana vira na segunda-feira (UTC)
function R.week(now: number): number return (now // 86400 + 3) // 7 end

-- ===== placar da semana: um número por conta e tamanho de grupo, semana * 1000 + andar (como Core/DayBoard, mas do maior para o menor) =====
R.MAX_FLOOR = 999
function R.range(week: number): (number, number) return week * 1000 + 1, week * 1000 + R.MAX_FLOOR end
function R.floorOf(value: number): number return value % 1000 end
-- valor a gravar, ou nil quando a marca que está lá é melhor (ou de uma semana mais nova)
function R.better(old: any, week: number, n: number): number?
	local v = week * 1000 + math.clamp(math.floor(n), 1, R.MAX_FLOOR)
	return if type(old) == "number" and old >= v then nil else v
end
export type Row = { userId: number, n: number }
function R.merge(lists: { { Row } }, max: number): { Row }
	local best: { [number]: number } = {}
	for _, l in lists do for _, r in l do best[r.userId] = math.max(best[r.userId] or 0, r.n) end end
	local out: { Row } = {}
	for id, n in best do table.insert(out, { userId = id, n = n }) end
	table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.userId < b.userId end)
	while #out > max do table.remove(out) end
	return out
end
return R
