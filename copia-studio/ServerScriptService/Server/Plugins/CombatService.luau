--!strict
-- Issues #06, #07, #08, #45: combate por turnos, o servidor decide tudo (dano, AP, Postura, captura, recompensas).
-- 1 a 4 participantes desde a primeira linha. O cliente pede e mostra; o Parry é julgado no cliente para responder
-- na hora, mas o servidor refaz o julgamento com o relatório validado.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local CM = require(Shared.Logic.CombatMath)
local Pat = require(Shared.Logic.Pattern)
local J = require(Shared.Logic.DefenseJudge)
local El = require(Shared.Logic.Elements)
local Cards = require(Shared.Configs.Cards)
local Enemies = require(Shared.Configs.Enemies)
local Gear = require(Shared.Configs.Gear)
local DV = require(Shared.Logic.DeckValidator)
local Ops = require(Shared.Logic.CardOps)
local Focus = require(Shared.Logic.Focus)
local Drops = require(Shared.Logic.Drops)
local Pouch = require(Shared.Logic.Pouch)
local Keep = require(Shared.Configs.Keepsakes)
local Well = require(Shared.Configs.Well)
local DefeatTip = require(Shared.Logic.DefeatTip)
local Unlocks = require(Shared.Logic.Unlocks)
local Flags = require(Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Bus = require(Core.EventBus)
local Data = require(Core.DataService)
local Mods = require(Core.ModifierRegistry)
local Registry = require(Core.Registry)
local Twists = require(Core.Twists)
local Intents = require(Shared.Configs.Intents)
local IR = require(Shared.Logic.IntentRules)

local C = { Flag = "Combat" }
local battles: { [string]: any } = {}
local byPlayer: { [Player]: any } = {}
local rng = Random.new()
-- precisão do Parry somada por jogador na sessão inteira: numa luta só nunca dá as 60 amostras
local audit: { [Player]: { n: number, sum: number, sq: number } } = {}
local riskOf: { [Player]: string } = {} -- quem derrotou a pessoa: enquanto ela não desiste da revanche, a bolsa espera
local watching: { [Player]: any } = {} -- quem está assistindo, e a luta
local emitStarted = Bus.claim("CombatStarted")
local emitEnded = Bus.claim("CombatEnded")
local emitBoss = Bus.claim("BossDefeated")
local emitParry = Bus.claim("PerfectParryLanded")
local emitCaptured = Bus.claim("CardCaptured")
local emitLevel = Bus.claim("LevelUp")
local emitDrop = Bus.claim("RareDrop")

local OIL_ORDER = { "Fire", "Water", "Lightning", "Wind", "Earth" }

local function now(): number return os.clock() end
local function has(p: any, id: string): boolean return p.sources[id] == true end

-- os momentos grandes (flag Supreme): Supremo que enche com tudo, golpe final, "na mosca", Por um Fio e a aula nova
local function big(): boolean return Flags.isOn("Supreme") end
local function charge(p: any, n: number) p.overdrive = math.min(B.Combat.OverdriveMax, p.overdrive + n) end
-- o que enche a barra. A aula não enche sozinha: lá ela enche na hora certa, pelo roteiro (giveSurge)
local function surge(b: any, p: any, n: number) if big() and not b.wave then charge(p, math.floor(n * (if b.enemy.isBoss then B.Supreme.VsBoss else 1) + 0.5)) end end
-- Parry e QTE certo já enchiam antes: com a chave desligada, os números de sempre
local function refill(b: any, p: any, new: number, old: number, k: number?)
	if big() then surge(b, p, new * (k or 1)) else charge(p, old * (k or 1)) end
end
local function addAP(p: any, n: number) p.ap = math.clamp(p.ap + n, 0, B.Combat.MaxAP) end

-- ===== Envio ao cliente =====
local function fx(b: any, ev: any)
	for _, p in b.participants do if p.player.Parent then Router.send("CombatJuiceFeedback", p.player, ev) end end
	for w in b.watchers do Router.send("CombatJuiceFeedback", w, ev) end
end
local function vanguard(p: any): any? return p.deck[p.vi] end
-- marca no mapa, pedido para entrar e quem assiste (Plugins/BattleSocial). A luta funciona igual sem ele
local function social(what: string, b: any)
	local s = Registry.BattleSocial
	if s and s[what] then
		local ok, err = pcall(s[what], b)
		if not ok then warn("[Combat] BattleSocial." .. what .. ": " .. tostring(err)) end
	end
end
-- luta que não vale prêmio nem risco: a primeira aula, a aula de novo e a Memória do Dia
-- (nem o andar do Poço: lá embaixo o que se ganha vai para o bolo, e quem paga é o WellService)
local function noRisk(spec: any): boolean return spec.tutorial == true or spec.lesson == true or spec.daily == true or spec.well ~= nil or spec.loan ~= nil or spec.trial == true end
local function safe(spec: any): boolean return noRisk(spec) or spec.duel ~= nil end -- duelo da Liga: perder não custa bolsa nem Sequência
-- Provas do Bento (spec.loan): o save é o emprestado, e nada do que a luta escreve nele fica
local function slotOf(p: any): any return p.loan or Data.slot(p.player) end

-- uma Lembrança (Configs/Keepsakes) agiu: a tela faz o desenho dela saltar e diz o nome em cima de quem a carrega
local function keepFx(b: any, p: any, id: string, n: number?) fx(b, { type = "keep", userId = p.userId, id = id, n = n }) end
-- Eco: a mesma técnica da mesma carta, um turno depois do outro
local function echoes(p: any, t: any): boolean
	local v = vanguard(p)
	return has(p, "k_echo") and v ~= nil and p.echo ~= nil and p.echo == v.uuid .. t.name.en
end
-- preço de verdade da técnica: o mesmo número aparece no botão e é cobrado
local function techCost(p: any, t: any): number
	local v = vanguard(p)
	local cost = if has(p, "economia") and t.ap >= 3 then t.ap - 1 else t.ap
	if v and v.nodes.golpe and not v.golpeUsed then cost -= 1 end -- Mão Pesada: a 1ª técnica desta carta na luta
	if echoes(p, t) then cost -= 1 end
	return math.max(1, cost)
end
local function techList(p: any): { any }
	local v = vanguard(p)
	if not v or v.fallen then return {} end
	local sp = Cards.Species[v.species]
	local out = {}
	for i, t in sp.techs do
		out[i] = { idx = i, name = t.name, ap = techCost(p, t), kind = t.kind, power = t.power, qte = t.qte, element = sp.element, echo = echoes(p, t) }
	end
	return out
end

-- fase do Boss pela vida que resta (1, 2 ou 3); inimigo comum fica sempre na 1
local function stageOf(e: any): number
	local n = 1
	if e.isBoss and e.def then for i, ph in e.def.phases do if e.hp / e.maxHp <= ph.below then n = i end end end
	return n
end

-- Primeira aula: o Selo só abre com o 2º inimigo quebrado ou fraco. No 1º turno ele prendia na hora e a pessoa ia para o mapa sem
-- ter visto Esquiva, Parry, técnica nem Quebra. A tela e o professor leem este mesmo sim ou não (sealOk)
local function sealReady(b: any): boolean
	local e = b.enemy
	if e.isBoss or b.spec.well or b.spec.trial or b.tw and Twists.run("seal", b) ~= true then return false end -- Procurado nunca; na fila da árvore, só a última
	-- primeira aula: no 2º inimigo o Selo espera o Supremo, senão a pessoa prendia antes de ver o golpe grande (a aula refeita é treino livre)
	if b.spec.tutorial and b.wave == 2 and big() and not b.supremeUsed and b.turn < B.Lesson.SealAtTurn then return false end
	return not b.spec.tutorial or (b.wave ~= 1 and (e.broken or e.hp < e.maxHp * B.Lesson.SealBelow))
end
local function stylePts(p: any, n: number) p.style = math.clamp(p.style + n * (p.styleGain or 1), 0, B.Style.Steps[#B.Style.Steps] + 60) end
-- a etiqueta do que o inimigo vai fazer (nil = esta luta não avisa)
local function intentView(b: any): any?
	local id = b.intent
	if not id then return nil end
	local need = IR.need(id, b.enemy.maxPosture)
	return { id = id, hits = b.planned and #b.planned, need = need, have = if need then math.min(need, b.turnPosture or 0) else nil, cut = b.interrupted == true }
end
local function snapshot(b: any, p: any): any
	local e = b.enemy
	local others = {}
	for _, o in b.participants do
		if o ~= p and not o.gone then
			local v = vanguard(o)
			table.insert(others, { name = o.player.DisplayName, userId = o.userId, hp = o.hp, maxHp = o.maxHp, downed = o.downed, away = o.away, acted = o.mainDone, canRevive = o.downed and o.revivesLeft > 0, card = if v and not v.fallen then v.species else nil, shiny = v and v.shiny, gold = v and v.gold })
		end
	end
	local deck = {}
	for i, c in p.deck do table.insert(deck, { uuid = c.uuid, species = c.species, hp = c.hp, maxHp = c.maxHp, fallen = c.fallen, front = i == p.vi, trap = p.trapIdx == i, shiny = c.shiny, gold = c.gold }) end
	local slot = slotOf(p)
	local first = slot and not slot.firstCaptureDone
	local chance = 0
	if not e.isBoss then
		chance = CM.captureChance(Cards.Species[e.species].rarity, e.broken, first == true)
		chance = math.min(1, chance + (if has(p, "trevo") then 0.10 else 0))
	end
	local front = vanguard(p)
	return {
		id = b.id, turn = b.turn, phase = b.phase, timeLeft = math.max(0, (b.deadlineAt or 0) - now()),
		enemy = { name = e.name, species = e.species, element = e.element, hp = e.hp, maxHp = e.maxHp, posture = e.posture, maxPosture = e.maxPosture, broken = e.broken, shield = e.shield, shieldMax = e.shieldMax, elite = e.elite, isBoss = e.isBoss, level = e.level, status = e.status and e.status.element, statusTurns = e.status and e.status.turns, weakKnown = p.weakKnown or e.mask == true, weak = if p.weakKnown or e.mask then e.weak else nil, scale = e.scale, stage = stageOf(e), bossId = e.bossId, intent = intentView(b) },
		you = { hp = p.hp, maxHp = p.maxHp, ap = p.ap, overdrive = p.overdrive, overdriveMax = B.Combat.OverdriveMax, flask = p.flask, flaskUsed = p.flaskUsed, shield = p.shield, boon = p.boon, grit = p.grit, aimShots = p.aimShots, aimMax = B.Combat.FreeAimMaxShots, mainDone = p.mainDone, downed = p.downed, seals = if b.spec.lesson then 1 else slot and slot.seals or 0, techs = techList(p), deck = deck, trap = p.trapIdx ~= nil, weapon = p.weapon, qte = p.qte ~= nil, revives = p.revivesLeft, domain = p.canDomain and b.wave == nil, weaponName = Gear.Weapons[p.weapon].name, instinct = front ~= nil and front.instinct == true, apex = front ~= nil and front.apex ~= nil, keeps = p.keeps, hush = p.hushed == true },
		wave = b.wave, teach = b.spec.tutorial == true, sealOk = sealReady(b), streak = b.streak, away = p.away, trapUseful = e.hasSpecial == true, daily = b.spec.daily == true, rule = b.rule and b.rule.id, me = p.userId, twist = Twists.info(b),
		others = others, style = { rank = CM.rankOf(p.style), pts = p.style, frac = CM.rankFrac(p.style), idx = CM.rankIndex(p.style) },
		captureChance = chance, group = #b.participants, domain = if b.domain then { element = b.domain.element, turns = b.domain.turns } else nil,
	}
end
-- por quem a luta é vista de fora: a primeira pessoa que ainda está nela
local function eyes(b: any): any
	for _, p in b.participants do if not p.gone then return p end end
	return b.participants[1]
end
local function push(b: any)
	for _, p in b.participants do if p.player.Parent then Router.send("CombatStateUpdated", p.player, snapshot(b, p)) end end
	if next(b.watchers) then
		local view = snapshot(b, eyes(b))
		for w in b.watchers do Router.send("CombatStateUpdated", w, view) end
	end
	social("changed", b)
end

-- ===== Participantes =====
-- O Poço: o que passa de um andar para o outro. hp e cards = fração da vida (carta em 0 = caída); front = a carta da frente
local function carryIn(p: any, c: any, rule: any?)
	p.hp = math.clamp(math.floor(p.maxHp * c.hp + 0.5), 1, p.maxHp)
	p.ap, p.overdrive, p.flaskBag = math.clamp(c.ap, 0, B.Combat.MaxAP), math.clamp(c.over, 0, B.Combat.OverdriveMax), c.flask
	p.flask = if rule and rule.noFlask then 0 else c.flask
	for i, k in p.deck do
		k.hp = math.clamp(math.floor(k.maxHp * (c.cards[k.uuid] or 1) + 0.5), 0, k.maxHp)
		k.fallen = k.hp <= 0
		if k.uuid == c.front then p.vi = i end
	end
	if p.deck[p.vi] and p.deck[p.vi].fallen then for i, k in p.deck do if not k.fallen then p.vi = i break end end end
end
local function carryOut(b: any, p: any): any
	local cards, front = {}, vanguard(p)
	for _, k in p.deck do cards[k.uuid] = if k.fallen then 0 else k.hp / k.maxHp end
	return { hp = if p.downed then 0 else p.hp / p.maxHp, ap = math.min(B.Combat.MaxAP, p.ap + (p.qte and p.qte.cost or 0)), over = p.overdrive,
		flask = if b.rule and b.rule.noFlask then p.flaskBag or 0 else p.flask, cards = cards, front = front and front.uuid }
end
local function buildParticipant(player: Player, rule: any?, spec: any?): any?
	local slot = if spec and spec.loan then spec.loan else Data.slot(player)
	if not slot then return nil end
	local tr = slot.trainer
	local sc = CM.levelScale(tr.level)
	local sources: { [string]: boolean } = {}
	for _, t in tr.talents do sources[t] = true end
	for _, r in tr.relics do sources[r] = true end
	do local ml = slot.campfire.meal if ml and type(ml.untilTime) == "number" and ml.untilTime > os.time() then sources["meal_" .. ml.id] = true if sources["banquete"] then sources["feast_" .. ml.id] = true end end end
	sources["weapon_" .. tr.weapon] = true
	-- Lembranças: valem no mapa e contra Chefe. Na Memória do Dia não: o placar é igual para todos
	-- no Poço valem só as da descida (spec.keeps)
	local keeps: { string } = if spec and spec.keeps then table.clone(spec.keeps[player.UserId] or {}) elseif Flags.isOn("Keepsakes") and not (spec and noRisk(spec)) then table.clone(slot.keep.have) else {}
	for _, id in keeps do sources["k_" .. id] = true end
	local bond = if sources["laco_forte"] then B.Deck.StrongBond else 1
	local dv = DV.validate(slot.deck, slot.cards, tr.level, bond)
	local deck = {}
	for _, uuid in slot.deck do
		local c = slot.cards[uuid]
		if c then
			local sp = Cards.Species[c.species]
			local fa, fh = Focus.bonus(c.focus)
			local hp = math.floor(sp.hp * B.Combat.CardHPScale * sc * (1 + dv.hpBonus + fh))
			table.insert(deck, { uuid = uuid, species = c.species, hp = hp, maxHp = hp, atk = sp.atk * B.Combat.CardATKScale * sc * (1 + dv.atkBonus + fa), def = sp.def * B.Combat.CardDEFScale, fallen = false,
				shiny = c.shiny == true, gold = Ops.sync(c) >= B.SyncRate.Max, nodes = Focus.nodes(c.focus), apex = if type(c.focus) == "table" then c.focus.apex else nil })
			if sp.passive then sources[sp.passive] = true end
			if c.relic and Gear.Relics[c.relic] then sources[c.relic] = true end -- passiva de relíquia que a pessoa aprendeu e prendeu nesta carta
		end
	end
	local vi = 1
	for i, c in deck do if c.uuid == slot.vanguard then vi = i end end
	local p: any = {
		player = player, userId = player.UserId, level = tr.level, sources = sources, weapon = tr.weapon, weaponMult = Gear.weaponMult(Gear.weaponLevel(tr, tr.weapon)), deck = deck, vi = vi,
		atkBase = B.Combat.TrainerBaseATK * sc, def = B.Combat.TrainerDEF, ap = B.Combat.StartingAP, overdrive = 0, supremes = 0,
		flask = if rule and rule.noFlask then 0 else slot.campfire.flask, flaskStart = slot.campfire.flask, flaskUsed = false, aimShots = 0, mainDone = false, actedTurns = 0, missed = 0, away = false, downed = false,
		revivesLeft = B.Coop.RevivesPerPlayer, style = 0, trapIdx = nil, swapUsed = false, reactionUsed = false, parryUsed = false, perfectDodges = 0,
		qte = nil, weakKnown = slot.album.weakness ~= nil, stats = { parries = 0, perfect = 0, hitsTaken = 0, counters = 0 }, markBonus = 0, shield = 0, muralha = 0,
		canDomain = spec ~= nil and spec.loan ~= nil or Unlocks.has(slot, "domain"), loan = spec and spec.loan,
		assisted = false, synergy = dv, techUsedAdvantage = false, boon = 0, streak = 0, damageDealt = 0, keeps = keeps,
	}
	-- o Supremo que sobrou da última luta vem junto (a aula, a Memória do Dia e o Poço não usam)
	local counts = big() and not (spec and noRisk(spec))
	if counts then p.overdrive = math.clamp(slot.stats.surge or 0, 0, B.Combat.OverdriveMax) end
	p.veteran = counts and slot.stats.wins >= B.Thread.From
	local acc = Data.account(player)
	p.assisted = acc ~= nil and acc.settings.assisted
	local maxHp = B.Combat.TrainerBaseHP * sc * (1 + dv.hpBonus)
	maxHp = Mods.apply("maxHP", sources, p, maxHp)
	p.maxHp = math.floor(maxHp)
	p.hp = p.maxHp
	local c = spec and spec.carry and spec.carry[player.UserId]
	if c then carryIn(p, c, rule) end
	p.timing = if p.assisted then B.Defense.Presets.Assisted else B.Defense.Presets.Standard
	p.early = if p.assisted then 0 else math.floor(B.Defense.First.Ms * math.max(0, 1 - slot.stats.wins / B.Defense.First.Wins) + 0.5)
	return p
end

local function trainerAtk(p: any): number
	local w = Gear.Weapons[p.weapon]
	return p.atkBase * w.basicMult * p.weaponMult
end
local function cardAtk(p: any): number local v = vanguard(p) return if v and not v.fallen then v.atk else 0 end
local function totalAtk(p: any): number return trainerAtk(p) + cardAtk(p) end

local function weakKnownFor(b: any, p: any)
	local slot = slotOf(p)
	p.weakKnown = p.loan ~= nil or slot ~= nil and slot.album.weakness[b.enemy.species] == true
end

-- ===== Inimigo =====
local function buildEnemy(spec: any, group: number, rule: any?, veteran: boolean?, common: boolean?): any
	local sc = CM.levelScale(spec.level)
	local gs = CM.groupScale(group)
	local e: any
	if spec.kind == "boss" then
		local def = Enemies.Bosses[spec.bossId]
		-- Memória do Dia: é só a lembrança do Chefe. Os golpes são os dele, a força é igual nos três dias
		local tier = (B.Enemies :: any)[if spec.daily or spec.trial then "Memory" else def.tier]
		e = { name = def.name, species = def.species, element = def.element, level = spec.level, isBoss = true, bossId = def.id, tier = tier, def = def, scale = def.scale,
			maxHp = math.floor(tier.HP * sc * gs), maxPosture = math.floor(tier.Posture * (1 + (group - 1) * B.Coop.PosturePerExtraPlayer)), hit = tier.HitDamage * sc }
	else
		local sp = Cards.Species[spec.species]
		local tier = B.Enemies.CommonMob
		e = { name = sp.name, species = spec.species, element = sp.element, level = spec.level, isBoss = false, tier = tier, scale = sp.size * 0.9,
			maxHp = 0, maxPosture = math.floor(tier.Posture * (1 + (group - 1) * B.Coop.PosturePerExtraPlayer)), hit = (if veteran and tier.LateHit then tier.LateHit else tier.HitDamage) * sc * (1 + (tier.GrowHit or 0) * (spec.level - 1)) }
	end
	e.baseHp = e.tier.HP * sc * (1 + (e.tier.GrowHP or 0) * (e.level - 1)) * (if spec.tutorial or spec.lesson then B.Combat.TutorialHP else 1)
	e.baseHp *= spec.hpMul or 1
	if common and big() then e.baseHp *= if e.isBoss then B.Supreme.BossHP else B.Supreme.MobHP end -- luta do mapa e do mural (não a aula, o Poço nem a Memória)
	e.hit *= spec.hitMul or 1
	e.maxHp = math.floor(e.baseHp * gs)
	e.hp = e.maxHp
	e.posture = e.maxPosture
	e.broken = false
	e.breakSkips = 0
	e.shield = 0
	e.shieldMax = 0
	e.status = nil
	e.defStat = 20
	e.elite = spec.elite
	e.furious = 0
	-- armadilha só responde a golpe especial: a tela só oferece quando o inimigo tem um
	if e.def then for _, combo in e.def.combos do for _, h in combo do if h.kind == "Special" then e.hasSpecial = true end end end end
	-- fraqueza: o elemento que vence o dele
	for el, target in B.Elements.StrongAgainst :: any do if target == e.element then e.weak = el end end
	if e.elite then e.maxHp = math.floor(e.maxHp * B.Elite.HP) e.hp = e.maxHp e.hit *= B.Elite.Hit end
	-- o que esta Elite muda está todo em Configs/Enemies: a luta só lê os campos
	e.mod = (e.elite and Enemies.Elites[e.elite] or {}) :: any
	e.shieldFrac = e.mod.shield or (rule and rule.shield) or 0
	if e.shieldFrac > 0 then e.shieldMax = math.floor(e.maxHp * e.shieldFrac) e.shield = e.shieldMax end
	if spec.foeHp then e.hp = math.max(1, math.floor(e.maxHp * math.clamp(spec.foeHp, 0.05, 1))) end -- já chega cansada (a briga dos Acontecimentos)
	return e
end

-- ===== Dano no inimigo =====
-- cortou o que ele ia fazer: ele perde a vez, e quem está de pé ganha AP e Supremo
local function interrupt(b: any)
	b.interrupted = true
	b.interrupts = (b.interrupts or 0) + 1
	local r = Intents.Reward
	for _, o in b.participants do
		if not o.gone and not o.downed then addAP(o, r.ap) surge(b, o, r.surge) stylePts(o, r.style) end
	end
	fx(b, { type = "interrupted", intent = b.intent })
end
-- aula nova, 2º inimigo: não passa do piso antes do Supremo, o golpe dele o deixa por um fio, e sobram uns turnos para ver o Selo
local function lessonFloor(b: any, supreme: boolean): number
	local L, max = B.Lesson, b.enemy.maxHp
	if supreme then return math.floor(max * L.SupremeFloor) end
	if not b.supremeUsed then return if b.turn < L.SealAtTurn then math.floor(max * L.BeforeSupreme) else 0 end
	return if b.turn <= (b.supremeTurn or 0) + L.Grace then 1 else 0
end
local function hitEnemy(b: any, p: any, ctx: any): number
	local e = b.enemy
	if e.hp <= 0 then return 0 end
	local element = ctx.element
	local rule = b.rule
	local mult = { element = 1, qte = ctx.qte, broken = e.broken, extra = (ctx.extra or 1) * (1 + (b.heat or 0)) * (if rule and rule.playerHit then rule.playerHit else 1) }
	if not element and rule and rule.plain then mult.extra *= rule.plain end
	local advantage = false
	if element then
		mult.element = El.multiplier(element, e.element)
		advantage = mult.element > 1
		if has(p, "brasa") and element == "Fire" then mult.extra *= 1.10 end
	end
	if p.markBonus > 0 and ctx.kind ~= "aim" then mult.extra *= (1 + p.markBonus) end
	if (e.status or ctx.hadStatus) and has(p, "faisca") then mult.extra *= B.Combat.SparkDamage end
	-- Marcado (a Mira sem óleo): todo golpe que não é tiro bate mais forte enquanto dura
	if e.status and e.status.element == "Mark" and ctx.kind ~= "aim" then mult.extra *= B.Combat.MarkDamage end
	if p.boon > 0 and ctx.kind ~= "aim" then mult.extra *= B.Combat.BoonDamage end -- Bênção do Suporte
	if b.domain and b.domain.element == "Fire" then mult.extra *= B.Domain.Fire end
	if has(p, "k_glass") then mult.extra *= Keep.Num.glass end
	local rush = has(p, "k_rush") and not p.rushed and ctx.power > 0 and (e.shield <= 0 or ctx.kind == "aim") -- no escudo da Blindada ela não se gasta à toa
	if rush then p.rushed = true mult.extra *= Keep.Num.rush keepFx(b, p, "rush") end
	-- passiva do Duelista: cresce com Parries seguidos, zera ao levar um golpe
	if p.streak > 0 and has(p, "ParryStreak") then mult.extra *= 1 + math.min(p.streak, B.Passives.ParryStreakMax) * B.Passives.ParryStreakStep end
	if (p.grit or 0) > 0 then mult.extra *= 1 + B.Combat.GritATK * p.grit end -- Garra: quem já perdeu para este Chefe bate mais forte nele
	if b.tw then mult.extra *= Twists.mult("dealt", b) end
	-- GUARDA: a vida quase não sai, a Postura sai mais fácil. A Mira fura
	local guard = if b.intent == "guard" then Intents.List.guard else nil
	if guard and ctx.kind ~= "aim" then mult.extra *= guard.hp :: number end
	local dmg = if ctx.power > 0 then CM.damage(ctx.atk, ctx.power, e.defStat, mult) else 0
	local blocked = false
	if e.shield > 0 and ctx.power > 0 then
		if ctx.kind == "aim" then
			local absorbed = math.min(e.shield, dmg)
			e.shield -= absorbed
			dmg = 0
			fx(b, { type = "shield", amount = absorbed, broken = e.shield <= 0 })
		else
			dmg = 0
			blocked = true
		end
	end
	local reflected = 0
	if e.mod.reflect and element == e.element and dmg > 0 then reflected = math.floor(dmg * e.mod.reflect) end
	-- aula: o primeiro inimigo só cai depois que a pessoa se defendeu uma vez (ou depois de algumas rodadas)
	local floor = if b.wave == 1 and not b.learned and b.turn < B.Lesson.WaitTurns then 1 else 0
	local grand = b.wave == 2 and big()
	if grand then floor = lessonFloor(b, ctx.supreme == true) end
	e.hp = math.max(math.min(floor, e.hp), e.hp - dmg)
	p.damageDealt += dmg
	-- Postura
	local posture = ctx.posture or 0
	if blocked then posture = 0 elseif rush then posture *= Keep.Num.rush end
	if advantage then posture *= B.Elements.AdvantageMultiplier end
	if guard then posture *= guard.posture :: number end
	local stood = e.posture
	if posture > 0 then
		posture = Mods.apply("postureDealt", p.sources, ctx, posture)
		if e.broken then posture = 0 end
		e.posture = math.max(0, e.posture - math.floor(posture + 0.5))
	end
	if grand and ctx.supreme then e.posture = 0 end -- na aula o golpe grande sempre quebra: é a deixa do Selo
	local removed = stood - e.posture
	if advantage and element and not e.mask then
		local slot = slotOf(p)
		if slot and not slot.album.weakness[e.species] then slot.album.weakness[e.species] = true Data.touch(p.player) end
		for _, o in b.participants do weakKnownFor(b, o) end
	end
	-- kill/frac/supreme: a tela faz o golpe final, o número do tamanho do estrago e a soma do Supremo. more = vem outro depois deste
	fx(b, { type = "damage", target = "enemy", amount = dmg, element = element, advantage = advantage, blocked = blocked, qte = ctx.qte, broken = e.broken, kind = ctx.kind, from = p.userId,
		kill = e.hp <= 0, frac = dmg / math.max(1, e.maxHp), supreme = ctx.supreme, crit = ctx.crit, more = b.second ~= nil or b.tw ~= nil })
	Twists.run("hit", b, p, ctx, dmg)
	local broke = false
	if e.posture <= 0 and not e.broken and e.hp > 0 then
		broke = true
		surge(b, p, B.Supreme.Break)
		e.broken = true
		if p and p.stats then p.stats.breaks = (p.stats.breaks or 0) + 1 end
		e.breakSkips = B.Combat.BreakTurns
		if has(p, "k_pebble") then e.breakSkips += 1 keepFx(b, p, "pebble") end
		if e.shield > 0 then e.shield = 0 fx(b, { type = "shield", amount = 0, broken = true }) end -- o Break também estoura o escudo da Blindada
		fx(b, { type = "break" })
		stylePts(p, 25)
	end
	-- o aviso que se corta: Postura bastante no mesmo turno, um Break, ou (CURAR) um golpe FORTE
	local it = b.intent and Intents.List[b.intent]
	if it and it.need and b.phase == "player" and not b.interrupted and e.hp > 0 then
		b.turnPosture = (b.turnPosture or 0) + removed
		if broke or b.turnPosture >= (IR.need(b.intent, e.maxPosture) :: number) or (it.strong and dmg > 0 and (advantage or ctx.supreme)) then interrupt(b) end
	end
	if reflected > 0 then
		-- o reflexo machuca, mas nunca derruba: para em 1 de vida
		p.hp = math.max(math.min(1, p.hp), p.hp - reflected)
		fx(b, { type = "damage", target = p.userId, amount = reflected, reflect = true })
	end
	return dmg
end

local function aliveParticipants(b: any): { any }
	local out = {}
	for _, p in b.participants do if not p.downed and not p.gone then table.insert(out, p) end end
	return out
end
-- quem ainda está no jogo, de pé ou caído
local function present(b: any): number local n = 0 for _, p in b.participants do if not p.gone then n += 1 end end return n end
local function activeParticipants(b: any): { any }
	local out = {}
	for _, p in b.participants do if not p.downed and not p.away and not p.gone then table.insert(out, p) end end
	return out
end

-- Quantas pessoas o inimigo conta: só quem está de pé. Quem caiu ou saiu leva a parte dele da vida e da Postura; levantado, ela volta.
local function headcount(b: any): number
	local n = 0
	for _, p in b.participants do if not p.gone and not p.downed then n += 1 end end
	return math.max(1, n)
end
local function scaleFoe(e: any, n: number)
	local hpFrac, poFrac, shFrac = e.hp / e.maxHp, e.posture / e.maxPosture, if e.shieldMax > 0 then e.shield / e.shieldMax else 0
	e.maxHp = math.floor(e.baseHp * CM.groupScale(n) * (if e.elite then B.Elite.HP else 1))
	if e.hp > 0 then e.hp = math.max(1, math.floor(e.maxHp * hpFrac + 0.5)) end
	e.maxPosture = math.floor(e.tier.Posture * (1 + (n - 1) * B.Coop.PosturePerExtraPlayer))
	e.posture = math.floor(e.maxPosture * poFrac + 0.5)
	if e.shieldFrac > 0 then e.shieldMax = math.floor(e.maxHp * e.shieldFrac) e.shield = math.floor(e.shieldMax * shFrac + 0.5) end
end
local function rescaleEnemy(b: any)
	local n = headcount(b)
	if b.enemy.hp <= 0 or n == b.scaledFor then return end
	b.scaledFor = n
	for _, e in Twists.run("foes", b) or { b.enemy } do scaleFoe(e, n) end
end

local finish: (b: any, result: string, extra: any?) -> ()
local beginPlayerPhase: (b: any) -> ()
local beginEnemyPhase: (b: any) -> ()

local function foeInfo(e: any): any
	return { name = e.name, species = e.species, isBoss = e.isBoss, element = e.element, elite = e.elite, scale = e.scale, level = e.level, bossId = e.bossId }
end
-- Aula ou regra de Procurado: o inimigo caiu e outro entra. Entre um e outro ninguém age
local function nextFoe(b: any): boolean
	if b.tw then
		b.second = Twists.run("down", b)
		if b.second and #aliveParticipants(b) == 0 then finish(b, "Defeat") return true end
	end
	if not b.second then return false end
	-- caiu no meio da vez das pessoas: quem já jogou (ou estava na barra da técnica) agiu, e quem ainda ia escolher não perde a rodada
	local open = b.phase == "player" and b.countedTurn ~= b.turn
	b.phase = "wave"
	b.phaseToken += 1
	local token = b.phaseToken
	local function still(): boolean return not b.done and b.phaseToken == token end
	for _, p in b.participants do
		local q = p.qte
		if q then addAP(p, q.cost or 0) end -- a técnica não saiu: o AP volta
		if open and p.downed then p.fallenTurns = (p.fallenTurns or 0) + (if p.gone then 0 else 1)
		elseif open and (q or (p.mainDone and p.manual)) then p.actedTurns += 1 p.missed = 0
		elseif open and not p.mainDone then p.lateTurns = (p.lateTurns or 0) + 1 end
		p.qte = nil
		p.mainDone = true
	end
	fx(b, { type = "foeDown" })
	push(b)
	local pace = b.tw and b.tw.num -- a regra pode ter o seu tempo entre uma e outra
	task.delay(pace and pace.fall or (if b.wave and big() then B.Lesson.FinishSeconds else B.Lesson.FallSeconds), function() -- o golpe final cabe no meio
		if not still() then return end
		b.enemy, b.second = b.second, nil
		b.intent, b.planned, b.interrupted, b.turnPosture = nil, nil, false, 0
		if b.wave then b.wave, b.taught, b.wave2At = 2, 0, b.turn + 1 end
		rescaleEnemy(b) -- alguém pode ter caído junto
		for _, p in b.participants do
			weakKnownFor(b, p)
			local slot = slotOf(p)
			if slot then slot.album.seen[b.enemy.species] = true end
		end
		fx(b, { type = "nextFoe", enemy = foeInfo(b.enemy) })
		push(b)
		task.delay(pace and pace.enter or B.Lesson.EnterSeconds, function() if still() then beginPlayerPhase(b) end end)
	end)
	return true
end
local function checkEnemyDead(b: any): boolean
	if b.enemy.hp > 0 or b.done then return false end
	if not nextFoe(b) then finish(b, "Victory") end
	return true
end

-- ===== Fases =====
local function endPlayerPhase(b: any)
	if b.done then return end
	b.phaseToken += 1
	b.countedTurn = b.turn
	local e = b.enemy
	for _, p in b.participants do
		p.qte = nil
		if p.downed and not p.gone then p.fallenTurns = (p.fallenTurns or 0) + 1 end
		if has(p, "k_hush") and not p.said and not p.downed and not p.hushed then p.hushed = true keepFx(b, p, "hush") end
		-- só conta como "agiu" o que o jogador pediu; o golpe automático do tempo esgotado não conta
		if p.mainDone and p.manual then p.actedTurns += 1 p.missed = 0 end
	end
	if checkEnemyDead(b) then return end
	if b.captured then finish(b, "Captured") return end
	if Twists.run("over", b) == true then finish(b, "Escaped") return end
	-- Postura reage sozinha um pouco se não está quebrada
	if not e.broken then e.posture = math.min(e.maxPosture, e.posture + math.floor(e.maxPosture * B.Combat.PostureRegenFraction)) end
	if e.status then e.status.turns -= 1 if e.status.turns <= 0 then e.status = nil end end
	if e.broken then
		if e.breakSkips > 0 then
			e.breakSkips -= 1
			b.kept = not b.interrupted -- o Break só adiou o golpe: o aviso continua de pé
			fx(b, { type = "enemyStunned" })
			b.quietUntil = now() + 0.4 -- o 2º toque do mesmo toque duplo não gasta o turno extra
			beginPlayerPhase(b)
			return
		else
			e.broken = false
			e.posture = e.maxPosture
			fx(b, { type = "breakEnd" })
		end
	end
	if b.interrupted then b.quietUntil = now() + 0.4 beginPlayerPhase(b) return end -- cortado: ele perde a vez
	if Twists.run("skip", b) == true then b.quietUntil = now() + 0.4 beginPlayerPhase(b) return end
	beginEnemyPhase(b)
end

local function allMainDone(b: any): boolean
	local active = activeParticipants(b)
	-- todos ausentes: espera o relógio, que joga por eles (sem isto a luta nunca andava)
	for _, p in (if #active > 0 then active else aliveParticipants(b)) do if not p.mainDone then return false end end
	return true
end

local doBasic: (b: any, p: any, auto: boolean?) -> ()
-- cenas curtas entre a ação e a defesa (Domínio abrindo, Chefe mudando de fase): o golpe dele espera a cena acabar
local function hold(b: any, secs: number) b.sealUntil = math.max(b.sealUntil or 0, now()) + secs end
-- o Chefe passou de uma marca da vida. A cena só passa com a rodada fechada, para não cobrir a tela de quem ainda escolhe.
-- Devolve quanto ela dura (0 = não mudou de fase); se tem faixa de Overdrive ou Domínio na tela, ela sai primeiro
local function stageScene(b: any): number
	local st = stageOf(b.enemy)
	if st <= (b.stageSeen or 1) then return 0 end
	b.stageSeen = st
	local after = math.max(0.35, (b.stripUntil or 0) - now())
	fx(b, { type = "stage", n = st, after = after })
	return after + B.Combat.StageScene
end
local afterMain: (b: any, p: any) -> ()
afterMain = function(b: any, p: any)
	if b.done or b.phase ~= "player" then return end
	p.mainDone = true
	if checkEnemyDead(b) then return end
	if not allMainDone(b) then push(b) return end
	local scene = stageScene(b)
	if scene > 0 then b.sealUntil = math.max(b.sealUntil or 0, now() + scene) end
	local left = (b.sealUntil or 0) - now()
	if left > 0.02 then
		push(b)
		local token = b.phaseToken
		task.delay(left, function() if not b.done and b.phaseToken == token then afterMain(b, p) end end)
		return
	end
	for _, o in aliveParticipants(b) do if o.away and not o.mainDone then doBasic(b, o, true) return end end
	endPlayerPhase(b)
end

local function turnTimeout(b: any): number
	return (if present(b) > 1 then B.Coop.ChooseSeconds else B.Combat.IdleTurnSeconds) + (if b.turn == 1 and b.newcomer then B.Coop.IntroSeconds else 0)
end

local resolveTech: (b: any, p: any, techIdx: number, qteOk: boolean, cost: number, overdrive: boolean?, crit: boolean?) -> ()
local planTurn: (b: any) -> () -- o que o inimigo avisa neste turno (junto do pickCombo)
-- aula nova: a barra enche na cara da pessoa, e é a hora do golpe grande
local function giveSurge(b: any)
	b.surgeGiven = true
	for _, o in b.participants do if not o.gone then o.overdrive = B.Combat.OverdriveMax end end
	fx(b, { type = "surgeReady" })
end

-- Tempo esgotado: quem não escolheu ataca sozinho, inclusive quem está marcado como ausente.
local function phaseTimeout(b: any, token: number)
	local function mine(): boolean return not b.done and b.phaseToken == token and b.phase == "player" end
	if not mine() then return end
	local list = aliveParticipants(b)
	-- ausentes primeiro: quando o último ativo termina, o turno fecha
	table.sort(list, function(x, y) if x.away ~= y.away then return x.away == true end return x.userId < y.userId end)
	for _, p in list do
		if not p.mainDone then
			if p.qte then
				-- já tinha escolhido a técnica: ela sai, sem o bônus do QTE
				local q = p.qte
				p.qte = nil
				resolveTech(b, p, q.tech, false, q.cost)
			else
				p.missed += 1
				if not p.away and p.missed >= B.Coop.MissedTurnsToAway and #b.participants > 1 then p.away = true fx(b, { type = "away", userId = p.userId }) end
				doBasic(b, p, true)
			end
			if not mine() then return end
		end
	end
	endPlayerPhase(b)
end

-- barra com ponteiro: o servidor sorteia o alvo e confere o toque depois
local function sendQTE(b: any, p: any, lastBreath: boolean?): any
	local q = { nonce = HttpService:GenerateGUID(false), startedAt = now(), target = rng:NextInteger(700, B.Combat.QTEDurationMs - 300), token = b.phaseToken }
	Router.send("CombatQTESeed", p.player, { battleId = b.id, nonce = q.nonce, targetMs = q.target, windowMs = B.Combat.QTEWindowMs, durationMs = B.Combat.QTEDurationMs, lastBreath = lastBreath,
		critMs = if big() and not lastBreath then B.Supreme.CritMs else nil })
	return q
end
-- 0 = errou, 1 = no verde, 2 = na mosca (o miolo do verde)
local function hitQTE(q: any, atMs: any): number
	local elapsed = (now() - q.startedAt) * 1000
	if type(atMs) ~= "number" or atMs ~= atMs or atMs < 0 or atMs > elapsed + B.Defense.FutureToleranceMs then return 0 end
	local off = math.abs(atMs - q.target)
	if elapsed > B.Combat.QTEDurationMs + B.Defense.NetworkGraceMs or off > B.Combat.QTEWindowMs then return 0 end
	return if big() and off <= B.Supreme.CritMs then 2 else 1
end
-- Último Fôlego: quem caiu não fica só olhando. 1 toque por rodada; se acertar, o amigo com menos AP ganha 1
local function askBreath(b: any, token: number)
	if b.done or b.phaseToken ~= token or b.phase ~= "player" or #aliveParticipants(b) == 0 then return end
	for _, p in b.participants do if p.downed and not p.gone then p.breath = sendQTE(b, p, true) end end
end
local function giveBreath(b: any, p: any, q: any, atMs: any)
	if b.phase ~= "player" or q.token ~= b.phaseToken or hitQTE(q, atMs) == 0 then return end
	local low: any = nil
	for _, o in aliveParticipants(b) do if not low or o.ap < low.ap then low = o end end
	if not low then return end
	addAP(low, B.Coop.LastBreathAP)
	fx(b, { type = "lastBreath", userId = low.userId, from = p.userId })
	push(b)
end

beginPlayerPhase = function(b: any)
	if b.done then return end
	b.turn += 1
	b.phase = "player"
	b.heat = if b.enemy.isBoss then math.clamp((b.turn - B.Combat.HeatFrom) * B.Combat.HeatStep, 0, B.Combat.HeatMax) else 0
	b.phaseToken += 1
	local token = b.phaseToken
	Twists.run("turn", b)
	-- Domínio: vale nas próximas rodadas cheias; a rodada em que ele foi aberto não conta
	local dom = b.domain
	if dom then
		if dom.fresh then dom.fresh = false else dom.turns -= 1 end
		if dom.turns <= 0 then b.domain = nil dom = nil fx(b, { type = "domainEnd" }) end
	end
	for _, p in b.participants do
		p.mainDone = false
		p.manual = false
		p.flaskUsed = false
		p.aimShots = 0
		p.markBonus = 0
		p.qte = nil
		p.breath = nil
		p.echo, p.said = p.said, nil
		if not p.downed and not p.gone then
			if b.turn > 1 then addAP(p, B.Combat.TurnStartAP) end
			if b.turn == 1 and b.firstStrike then addAP(p, B.Combat.FirstStrikeAP) end
			if b.turn == 1 and has(p, "abertura") then addAP(p, 2) end
			if b.turn == 1 and p.shield > 0 and has(p, "k_broth") then keepFx(b, p, "broth") end
			p.swapUsed = false -- Rodízio vale uma vez por turno
			p.muralha = math.max(0, p.muralha - 1)
			p.boon = math.max(0, p.boon - 1)
			if dom and dom.element == "Water" and p.hp < p.maxHp then
				local amt = math.max(1, math.floor(p.maxHp * B.Domain.Water))
				p.hp = math.min(p.maxHp, p.hp + amt)
				fx(b, { type = "heal", target = p.userId, amount = amt, passive = true })
			end
			-- passiva do Suporte: um pouco de vida no começo de cada rodada
			if b.turn > 1 and p.hp < p.maxHp and has(p, "Warmth") then
				local amt = math.max(1, math.floor(p.maxHp * B.Passives.WarmthHeal))
				p.hp = math.min(p.maxHp, p.hp + amt)
				fx(b, { type = "heal", target = p.userId, amount = amt, passive = true })
			end
		end
	end
	if b.enemy.isBoss and b.turn == B.Combat.HeatFrom + 1 then fx(b, { type = "heat" }) end
	planTurn(b)
	-- aula nova: quem só aperta Atacar também vê o Supremo, no 4º turno do 2º inimigo
	if b.wave == 2 and big() and not b.surgeGiven and b.turn - (b.wave2At or b.turn) >= B.Lesson.SurgeTurn - 1 then giveSurge(b) end
	local limit = turnTimeout(b) + stageScene(b) -- o contra-ataque também pode virar a fase: a cena não gasta o tempo de escolher
	b.deadlineAt = now() + limit
	push(b)
	task.delay(limit + 0.2, phaseTimeout, b, token)
	task.delay(0.6, askBreath, b, token)
end

-- ===== Ações do jogador =====
doBasic = function(b: any, p: any, auto: boolean?)
	local sp = vanguard(p) and Cards.Species[(vanguard(p) :: any).species]
	local atk = totalAtk(p)
	hitEnemy(b, p, { kind = "basic", atk = atk, power = 100, element = sp and sp.element or nil, posture = 4, qte = false })
	surge(b, p, B.Supreme.Basic)
	addAP(p, if b.rule and b.rule.basicAP then b.rule.basicAP else B.Combat.BasicAttackAP)
	fx(b, { type = "attack", userId = p.userId, kind = "basic" })
	Twists.run("acted", b, p, if auto then "auto" else "basic")
	if sp then local slot = slotOf(p) if slot then local c = slot.cards[(vanguard(p) :: any).uuid] if c and c.affinity < B.SyncRate.MaxAffinityBonus and rng:NextNumber() < 0.15 then c.affinity += 1 end end end
	afterMain(b, p)
end

-- óleo ainda cheio: com mais de um na bolsa, sai o que é forte contra este inimigo
local function oilFor(b: any, p: any): string?
	if p.oilUsed then return p.oilUsed end
	local slot = slotOf(p)
	local best: string? = nil
	for _, el in OIL_ORDER do
		if slot and (slot.campfire.oils[el] or 0) > 0 and (not best or El.multiplier(el, b.enemy.element) > El.multiplier(best, b.enemy.element)) then best = el end
	end
	return best
end
local function doAim(b: any, p: any)
	if p.aimShots >= B.Combat.FreeAimMaxShots then return end
	if p.ap < B.Combat.FreeAimCost then return end
	local w = Gear.Weapons[p.weapon]
	addAP(p, -B.Combat.FreeAimCost)
	local n = p.aimShots
	local power = w.aimPower * (B.Combat.FreeAimRepeatMultiplier ^ n)
	if n == 0 then power = Mods.apply("aimFirstShot", p.sources, p, power) end
	local oil = oilFor(b, p)
	p.oilUsed = oil -- cada óleo vale 3 lutas: a conta desce no fim da luta em que ele foi usado
	-- o tiro leva o elemento do óleo; no ponto fraco, tira bem mais Postura
	local posture = w.aimPosture
	if oil and El.multiplier(oil, b.enemy.element) > 1 then posture = math.max(posture, B.Combat.WeaknessPosture) end
	posture = Mods.apply("aimPosture", p.sources, { weak = true }, posture)
	p.aimShots += 1
	hitEnemy(b, p, { kind = "aim", atk = p.atkBase * p.weaponMult, power = power, element = oil, posture = posture * p.weaponMult * (B.Combat.FreeAimRepeatMultiplier ^ n) })
	-- aplica o estado do óleo ou "Marcado"
	local turns = 2 + w.statusBonus
	turns = Mods.apply("statusTurns", p.sources, p, turns)
	local old = b.enemy.status
	if oil or not old or old.element == "Mark" then b.enemy.status = { element = oil or "Mark", turns = turns, by = p.userId } end
	if has(p, "marcar_alvo") then for _, o in b.participants do o.markBonus = math.max(o.markBonus, 0.20) end end
	fx(b, { type = "aim", userId = p.userId, status = b.enemy.status.element })
	Twists.run("acted", b, p, "aim")
	if checkEnemyDead(b) then return end
	push(b)
end

local function doFlask(b: any, p: any)
	if p.flaskUsed or p.flask <= 0 or p.hp >= p.maxHp then return end
	p.flask -= 1
	p.flaskUsed = true
	p.stats.drank = true
	local heal = p.maxHp * B.Combat.FlaskHealFraction
	heal = Mods.apply("flaskHeal", p.sources, p, heal)
	p.hp = math.min(p.maxHp, p.hp + math.floor(heal))
	local slot = slotOf(p)
	if slot then if not b.spec.well then slot.campfire.flask = p.flask end slot.flags.usedFlask = true Data.touch(p.player) end -- a dica da vida baixa só aparece para quem nunca bebeu
	fx(b, { type = "heal", target = p.userId, amount = math.floor(heal) })
	Twists.run("acted", b, p, "flask")
	push(b)
end

local function arm(b: any, p: any, idx: number)
	local c = p.deck[idx]
	if not c or c.fallen or p.trapIdx == idx or not b.enemy.hasSpecial then return end
	local sp = Cards.Species[c.species]
	if not sp.trap then return end
	local cost = B.Combat.TrapCost
	if sp.class == "Trapper" then cost -= 1 end
	if p.ap < cost then return end
	addAP(p, -cost)
	p.trapIdx = idx
	fx(b, { type = "trapArmed", userId = p.userId })
	push(b)
end

-- Domínio: a carta da frente lembra de casa e a arena vira aquele lugar por algumas rodadas.
-- Vale para o grupo todo, um novo apaga o antigo, e a abertura já acerta o inimigo com o elemento dela
local function openDomain(b: any, p: any)
	local v = vanguard(p)
	if not p.canDomain or b.wave or not v or v.fallen or p.ap < B.Domain.AP then return end
	local el = Cards.Species[v.species].element
	if b.domain and b.domain.element == el and b.domain.turns > 1 then return end -- ainda está de pé: não deixa gastar à toa
	addAP(p, -B.Domain.AP)
	b.domain = { element = el, turns = B.Domain.Turns, fresh = true }
	fx(b, { type = "domain", userId = p.userId, element = el, species = v.species, shiny = v.shiny, gold = v.gold })
	b.stripUntil = now() + B.Domain.Scene
	hold(b, B.Domain.Scene)
	hitEnemy(b, p, { kind = "domain", atk = totalAtk(p), power = B.Domain.Power, element = el, posture = B.Domain.Posture, qte = false })
	Twists.run("acted", b, p, "tech")
	afterMain(b, p)
end
-- as janelas de defesa desta pessoa agora: as primeiras vitórias da vida e o Domínio do Vento dão um pouco mais de tempo
local function windowsOf(b: any, p: any): any
	local more = p.early + (if b.domain and b.domain.element == "Wind" then B.Domain.Wind else 0)
	return { ParryWindowMs = p.timing.ParryWindowMs + more, DodgeWindowMs = p.timing.DodgeWindowMs + more, LateGraceMs = B.Defense.LateGraceMs, TriesPerHit = p.timing.TriesPerHit }
end

-- uma carta da mão entra em campo. Fôlego Longo (Focus) cura na primeira vez que ela entra
local function enterField(b: any, p: any, idx: number)
	p.vi = idx
	local c = p.deck[idx]
	fx(b, { type = "swap", userId = p.userId, species = c.species, shiny = c.shiny, gold = c.gold })
	if c.nodes.folego and not c.folegoUsed and p.hp < p.maxHp then
		c.folegoUsed = true
		local amt = math.floor(p.maxHp * B.Focus.EnterHeal)
		p.hp = math.min(p.maxHp, p.hp + amt)
		fx(b, { type = "heal", target = p.userId, amount = amt })
	end
end
local function swap(b: any, p: any, idx: number)
	local c = p.deck[idx]
	if not c or c.fallen or idx == p.vi then return end
	enterField(b, p, idx)
	Twists.run("acted", b, p, "swap")
	if has(p, "k_relay") then
		keepFx(b, p, "relay")
		fx(b, { type = "attack", userId = p.userId, kind = "basic" })
		hitEnemy(b, p, { kind = "basic", atk = totalAtk(p), power = Keep.Num.relay, element = Cards.Species[c.species].element, posture = 4, qte = false })
		if checkEnemyDead(b) then return end
	end
	if has(p, "rodizio") and not p.swapUsed then p.swapUsed = true push(b) return end
	p.swapUsed = true
	afterMain(b, p)
end

-- Reação em Dupla: um aplica o estado, o outro detona. Corrente paga os dois; sozinho, paga em toda reação
local function payChain(b: any, p: any)
	local starter = b.byUser[b.enemy.status.by or 0]
	if starter and starter ~= p then
		if has(p, "corrente") or has(starter, "corrente") then addAP(p, 1) addAP(starter, 1) end
	elseif has(p, "corrente") then
		addAP(p, 1)
	end
end

resolveTech = function(b: any, p: any, techIdx: number, qteOk: boolean, cost: number, overdrive: boolean?, crit: boolean?)
	if b.done or b.phase ~= "player" or p.gone or p.mainDone then return end
	local v = vanguard(p)
	if not v then return end
	local sp = Cards.Species[v.species]
	local t = sp.techs[techIdx]
	if not t then return end
	local od = if overdrive then (if big() then B.Supreme.Power else B.Combat.OverdrivePower) else 1
	local hit: any = { kind = "tech", atk = totalAtk(p), power = t.power * od, element = sp.element, posture = 4, qte = qteOk, extra = 1, supreme = overdrive }
	if t.kind == "heal" then
		for _, o in aliveParticipants(b) do
			local amt = math.floor(o.maxHp * B.Combat.MendHeal * (if overdrive then 2 else 1))
			o.hp = math.min(o.maxHp, o.hp + amt)
			fx(b, { type = "heal", target = o.userId, amount = amt })
		end
		hit.power = B.Combat.SupportStrike * od
		hit.qte = false
	elseif t.kind == "buff" then
		for _, o in b.participants do o.boon = 3 end -- vale já no contra-ataque e nos 2 próximos turnos
		fx(b, { type = "buff", userId = p.userId })
		hit.power = B.Combat.SupportStrike * od
		hit.qte = false
	elseif t.kind == "shield" then
		p.shield = math.floor(p.maxHp * B.Combat.WallShield)
		fx(b, { type = "shieldSelf", userId = p.userId, amount = p.shield })
		hit.posture = 6
	else
		hit.posture = 6 + hit.power / 20
		local status = b.enemy.status
		hit.hadStatus = status ~= nil
		local strong = CM.reaction(status and status.element, sp.element)
		-- a Explosão do Mago também detona o Marcado, com metade da força de uma reação
		local half = not strong and t.kind == "react" and status ~= nil and status.element == "Mark"
		if strong or half then
			p.stats.reactions = (p.stats.reactions or 0) + 1
			if has(p, "k_gale") then keepFx(b, p, "gale") end
			local bonus = Mods.apply("reactionMult", p.sources, p, B.Combat.ReactionMultiplier) * (if b.rule and b.rule.reaction then b.rule.reaction else 1) - 1
			local k = if strong then 1 else 0.5
			hit.extra = 1 + bonus * k
				hit.reaction = true
			hit.posture += B.Combat.ReactionPosture * k
			fx(b, { type = "reaction", userId = p.userId })
			payChain(b, p)
			b.enemy.status = nil
			stylePts(p, 20 * k)
		end
	end
	if not overdrive then
		-- Focus: Mão Pesada (a 1ª técnica) e Instinto (depois de aparar o combo inteiro)
		if p.golpeNow then hit.posture += B.Focus.FirstTechPosture end
		if v.instinct then v.instinct = false hit.extra *= B.Focus.InstinctDamage end
	end
	p.golpeNow = false
	if crit and hit.qte then hit.crit = true hit.extra *= B.Supreme.Crit / B.Combat.QTEMultiplier end
	-- REVIDE: errou o verde, ele bate a mais; acertou, a técnica fura
	if b.intent == "riposte" and t.qte and not overdrive then
		if qteOk then hit.extra *= Intents.List.riposte.bonus :: number fx(b, { type = "pierced", userId = p.userId }) else b.riposted = true end
	end
	hitEnemy(b, p, hit)
	if overdrive and v.nodes.apice_furia and b.enemy.hp > 0 then
		hit.power *= B.Focus.FurySecondHit
		hit.posture *= B.Focus.FurySecondHit
		hit.second = true
		hitEnemy(b, p, hit)
	elseif overdrive and v.nodes.apice_muralha then
		for _, o in aliveParticipants(b) do
			o.shield = math.max(o.shield, math.floor(o.maxHp * B.Focus.WallShield))
			fx(b, { type = "shieldSelf", userId = o.userId, amount = o.shield })
		end
	end
	if qteOk and not (big() and overdrive) then refill(b, p, B.Supreme.QTE, B.Combat.OverdrivePerQTE) end
	fx(b, { type = "attack", userId = p.userId, kind = "tech", name = t.name, qte = qteOk, crit = crit, supreme = overdrive })
	if b.wave == 2 and big() and not b.surgeGiven and b.enemy.hp > 0 then giveSurge(b) end
	Twists.run("acted", b, p, if overdrive then "overdrive" else "tech")
	afterMain(b, p)
end

local function startTech(b: any, p: any, techIdx: number)
	local v = vanguard(p)
	if not v or v.fallen then return end
	local sp = Cards.Species[v.species]
	local t = sp.techs[techIdx]
	if not t then return end
	local cost = techCost(p, t)
	if p.ap < cost then return end
	addAP(p, -cost)
	if echoes(p, t) then keepFx(b, p, "echo") end
	p.said = v.uuid .. t.name.en
	p.golpeNow = v.nodes.golpe and not v.golpeUsed
	if p.golpeNow then v.golpeUsed = true end
	if not t.qte then resolveTech(b, p, techIdx, false, cost) return end
	local q = sendQTE(b, p)
	q.tech, q.cost = techIdx, cost
	p.qte = q
	task.delay((B.Combat.QTEDurationMs + B.Defense.NetworkGraceMs) / 1000 + 0.1, function()
		if p.qte == q and not b.done and q.token == b.phaseToken then
			p.qte = nil
			resolveTech(b, p, techIdx, false, cost)
		end
	end)
	push(b)
end

local function doOverdrive(b: any, p: any)
	if p.overdrive < B.Combat.OverdriveMax then return end
	local v = vanguard(p)
	if not v or v.fallen then return end
	local sp = Cards.Species[v.species]
	local best, bi = 0, 1
	for i, t in sp.techs do if t.power > best then best = t.power bi = i end end
	p.overdrive = 0
	p.stats.overdrives = (p.stats.overdrives or 0) + 1
	p.said = "overdrive" -- não é silêncio
	p.supremes += 1
	b.supremeUsed, b.supremeTurn = true, b.turn
	if big() and not noRisk(b.spec) then -- gasto é gasto, mesmo que a luta caia no meio
		local slot = Data.slot(p.player)
		if slot then slot.stats.surge = 0 Data.touch(p.player) end
	end
	-- com o Ápice, o Overdrive tem nome e efeito próprios (Logic/Focus). title = o nome do Supremo desta criatura (Configs/Cards)
	local names = v.apex and Focus.ApexNames[sp.class]
	fx(b, { type = "overdrive", userId = p.userId, species = v.species, shiny = v.shiny, gold = v.gold, name = names and names[v.apex], title = sp.supreme, element = sp.element })
	local scene = if big() then B.Supreme.Scene else 1.1
	b.stripUntil = now() + scene
	if big() then hold(b, scene) end -- o golpe dele espera a cena
	if has(p, "inspirar") then
		local solo = present(b) == 1
		for _, o in b.participants do
			if solo and o == p or (not solo and o ~= p) then o.overdrive = math.min(B.Combat.OverdriveMax, o.overdrive + 25) end
		end
	end
	resolveTech(b, p, bi, true, 0, true)
end

local function doSeal(b: any, p: any)
	local e = b.enemy
	if (b.tw or b.spec.well) and not sealReady(b) then fx(b, { type = "sealNo", userId = p.userId, why = if b.spec.well then "well" elseif b.tw.step then "step" else "wanted" }) return end -- Procurado não vira carta: o motivo volta para a tela
	if not sealReady(b) then return end
	local slot = Data.slot(p.player)
	if b.spec.lesson and slot then
		-- aula de novo: Selo de treino, que não gasta nem dá carta; prende se o inimigo estiver quebrado ou fraco
		local good = e.broken or e.hp < e.maxHp * 0.6
		fx(b, { type = "seal", userId = p.userId, chance = if good then 1 else 0, ok = good })
		if good then b.captured = b.captured or {} afterMain(b, p) return end
		b.sealUntil = now() + 1.9
		p.mainDone = true
		push(b)
		local was = b.phaseToken
		task.delay(1.9, function() if not b.done and b.phaseToken == was then afterMain(b, p) end end)
		return
	end
	if not slot or slot.seals <= 0 then return end
	if not Data.hasRoom(p.player) then fx(b, { type = "inventoryFull", userId = p.userId }) return end -- confere antes de gastar o Selo
	local first = not slot.firstCaptureDone
	local chance = CM.captureChance(Cards.Species[e.species].rarity, e.broken, first)
	if has(p, "trevo") then chance = math.min(1, chance + 0.10) end
	slot.seals -= 1
	local roll = rng:NextNumber()
	local ok = roll < chance
	fx(b, { type = "seal", userId = p.userId, chance = chance, ok = ok })
	if ok then
		slot.firstCaptureDone = true
		local card = Data.newCard(e.species, { origin = "capture" })
		if Data.addCard(p.player, card, "capture") then
			-- em grupo, cada um pode lançar o próprio Selo na mesma rodada: a luta só fecha quando todos agirem
			b.captured = b.captured or {}
			b.captured[p.userId] = card
			fx(b, { type = "captured", userId = p.userId, species = e.species })
			if emitCaptured then emitCaptured(p.player, card, e.species) end
		end
	end
	Data.touch(p.player)
	if ok then afterMain(b, p) return end
	-- falhou: a carta ainda treme na tela de todos; o inimigo só age depois que ela quebra
	b.sealUntil = now() + 1.9
	p.mainDone = true
	push(b)
	local token = b.phaseToken
	task.delay(1.9, function() if not b.done and b.phaseToken == token then afterMain(b, p) end end)
end

local function doRevive(b: any, p: any, targetId: number)
	local t = b.byUser[targetId]
	if not t or t.gone or not t.downed or t == p or t.revivesLeft <= 0 then return end
	t.revivesLeft -= 1
	t.downed = false
	local frac = if has(p, "mao_amiga") then 0.6 else B.Coop.ReviveHPFraction
	t.hp = math.max(1, math.floor(t.maxHp * frac))
	t.mainDone = true
	rescaleEnemy(b)
	fx(b, { type = "revive", target = t.userId, by = p.userId })
	afterMain(b, p)
end

local function handleAction(player: Player, d: any)
	local b = byPlayer[player]
	if not b or b.done or b.phase ~= "player" or b.id ~= d.battleId then return end
	local p = b.byUser[player.UserId]
	if not p or p.downed or p.gone or p.mainDone or p.qte then return end
	if now() < (b.quietUntil or 0) then return end
	local a = d.action
	p.manual = true
	p.missed = 0
	if p.away then p.away = false push(b) end -- quem volta a jogar deixa de ser ausente na hora
	if a == "Basic" then doBasic(b, p)
	elseif a == "Aim" then doAim(b, p)
	elseif a == "Flask" then doFlask(b, p)
	elseif a == "Tech" and type(d.idx) == "number" then startTech(b, p, d.idx)
	elseif a == "Overdrive" then doOverdrive(b, p)
	elseif a == "Swap" and type(d.idx) == "number" then swap(b, p, d.idx)
	elseif a == "Trap" and type(d.idx) == "number" then arm(b, p, d.idx)
	elseif a == "Domain" then openDomain(b, p)
	elseif a == "Seal" then doSeal(b, p)
	elseif a == "Revive" and type(d.target) == "number" then doRevive(b, p, d.target)
	elseif a == "Wait" then afterMain(b, p) end
end

local function handleQTE(player: Player, d: any)
	local b = byPlayer[player]
	if not b or b.done then return end
	local p = b.byUser[player.UserId]
	if not p then return end
	local br = p.breath
	if br and br.nonce == d.nonce then p.breath = nil giveBreath(b, p, br, d.atMs) return end
	local q = p.qte
	if not q or q.nonce ~= d.nonce then return end
	p.qte = nil
	if b.phase ~= "player" or q.token ~= b.phaseToken then return end -- o turno já acabou: não vale mais
	local g = hitQTE(q, d.atMs)
	resolveTech(b, p, q.tech, g > 0, q.cost, nil, g == 2)
end

-- ===== Turno do inimigo =====
local function pickCombo(b: any): { Pat.HitDef }
	local e = b.enemy
	local combo: { Pat.HitDef }
	b.firstLook = false
	-- GOLPE PESADO: um só, atrasado e três vezes mais forte. CURAR: cura e dá um só
	if b.intent == "heavy" then return { { gap = 700, kind = "Delayed", delay = 500, power = Intents.List.heavy.power } } end
	if b.intent == "heal" then return { { gap = 700, kind = "Normal" } } end
	if b.wave then
		-- aula: um golpe por vez; o segundo inimigo passa a dar dois no 3º ataque
		b.taught = (b.taught or 0) + 1
		combo = { { gap = 700, kind = "Normal" } }
		if b.wave == 2 and b.taught > 2 then table.insert(combo, { gap = 850, kind = "Normal" }) end
		return combo
	end
	if e.isBoss then
		-- o primeiro ataque de cada fase mostra o golpe novo antes de cobrar (Configs/Enemies: first)
		local st = stageOf(e)
		local phase = e.def.phases[st]
		if phase.first and b.shownStage ~= st then combo, b.firstLook = phase.first, true
		else combo = e.def.combos[phase.combos[b.rng:NextInteger(1, #phase.combos)] ] end
		b.shownStage = st
	else
		combo = Pat.generateMob(b.rng, e.tier, { class = Cards.Species[e.species].class, extraHits = e.mod.extraHits, tricky = e.mod.tricky, calm = e.level <= B.Combat.CalmUntil })
	end
	local more = if b.rule and b.rule.extraHits then b.rule.extraHits else 0
	if more > 0 then
		combo = table.clone(combo)
		for _ = 1, more do table.insert(combo, { gap = 700, kind = "Normal" }) end
	end
	if b.tw then combo = Twists.combo(b, combo) end
	return combo
end

-- o que ele avisa neste turno (Logic/IntentRules). b.reads: criatura comum ou Elite, de quem já passou da 1ª luta
planTurn = function(b: any)
	local kept, cut = b.kept, b.interrupted
	b.kept, b.interrupted, b.turnPosture = false, false, 0
	if not b.reads or not Flags.isOn("Intents") then b.intent, b.planned = nil, nil return end
	if kept and b.intent then return end
	b.plan = b.plan or IR.start(b.rng)
	b.intent = IR.pick(b.plan, b.turn, b.rng, cut, b.enemy.hp / b.enemy.maxHp, if b.newHand then "heavy" else nil)
	b.planned = nil
	b.planned = pickCombo(b) -- sorteado agora: ATACAR diz quantas vezes ele vai bater
	if IR.need(b.intent, b.enemy.maxPosture) then b.cuttable = (b.cuttable or 0) + 1 end -- para a prova medir quanto se corta
end

local function downParticipant(b: any, p: any)
	p.downed = true
	p.hp = 0
	p.mainDone = true
	fx(b, { type = "down", target = p.userId })
	rescaleEnemy(b)
end

-- a força de um golpe do inimigo nesta vez. furious = quantas vezes a Fúria já somou
local function foeBlow(b: any, furious: number): number
	local e = b.enemy
	local d = e.hit * (1 + (b.heat or 0)) * (if b.rule and b.rule.enemyHit then b.rule.enemyHit else 1)
	if b.domain and b.domain.element == "Earth" then d *= B.Domain.Earth end
	if b.firstLook then d *= B.Combat.FirstLook end
	if b.tw then d *= Twists.mult("taken", b) end
	if e.mod.fury then d *= (1 + e.mod.fury * furious) end
	return d
end
-- o que chega na pessoa depois da Defesa e dos talentos dela (o Escudo vem depois). A Defesa da Vanguarda protege o Treinador: é o papel do Tanque
local function reaches(p: any, d: number): number
	local front = vanguard(p)
	d = d * (100 / (100 + p.def + (if front and not front.fallen then front.def else 0)))
	if p.muralha > 0 then d *= 0.6 end
	d = Mods.apply("damageTaken", p.sources, p, d)
	return math.max(1, math.floor(d + 0.5))
end
local function failedDodge(p: any): number return Mods.apply("failedDodgeMult", p.sources, p, B.Combat.FailedDodgeDamageMultiplier) end
-- o que ainda segura a pessoa com 1 de vida até o fim do combo, uma vez por luta: Coração Firme (da Vanguarda) e Teimosia (Lembrança)
local function heartHolds(b: any, front: any?): boolean return front ~= nil and not front.fallen and front.nodes.coracao == true and (not front.heldAt or front.heldAt == b.turn) end
local function stubHolds(b: any, p: any): boolean return has(p, "k_stub") and (not p.stubAt or p.stubAt == b.turn) end
-- caiu antes do fim do combo? Com as respostas de até agora, os golpes que já bateram bastam para derrubar
local function fellAlready(b: any, p: any, presses: any, elapsed: number): boolean
	if (b.wave and big()) or heartHolds(b, vanguard(p)) or stubHolds(b, p) then return false end -- na aula ninguém cai
	local hits: { J.Hit } = {}
	for _, h in b.seed.hits do if h.ImpactMs <= elapsed + B.Defense.FutureToleranceMs then table.insert(hits, { ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }) end end
	local blow, left = foeBlow(b, math.min(5, (b.enemy.furious or 0) + 1)), p.hp + p.shield
	for i, r in J.judgeCombo(hits, presses, windowsOf(b, p), true) do
		if r == "Hit" then left -= reaches(p, blow * (b.seed.hits[i].Power or 1) * (if J.tried(presses, hits[i].ImpactMs, "Dodge") then failedDodge(p) else 1)) end
	end
	return left <= 0
end

local function resolveEnemyPhase(b: any)
	if b.done or b.phase ~= "enemy" then return end
	b.phase = "resolve"
	b.phaseToken += 1
	local e = b.enemy
	local seed = b.seed
	local counters = {}
	local bolts = {} -- Domínio do Raio: cada golpe defendido chama um raio
	local snaps = {} -- Estalo de Dedo: cada Parry solta uma faísca
	local drank: { [number]: boolean } = {} -- Sedenta: um golpe cura uma vez, acerte 1 ou 4 pessoas
	if e.mod.fury then e.furious = math.min(5, e.furious + 1) end
	local hitDmg = foeBlow(b, e.furious)
	for _, p in b.participants do
		if not p.downed and not p.gone and p.sinceToken ~= b.seedToken then
			local rep = b.reports[p.userId]
			local presses = if rep then rep.presses else {}
			local hits: { J.Hit } = {}
			for _, h in seed.hits do table.insert(hits, { ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }) end
			local w = windowsOf(b, p)
			local results = J.judgeCombo(hits, presses, w, true)
			local resultsOut = {}
			local trapUsed = false
			local saved, parried, dodged = 0, 0, 0
			for i, r in results do
				local h = seed.hits[i]
				local dmg = 0
				local outcome: string = r
				if r == "Hit" then
					-- errou a Esquiva: leva 60% (35% com Calma). Sem resposta: 100%
					local triedDodge, triedParry = J.tried(presses, h.ImpactMs, "Dodge"), J.tried(presses, h.ImpactMs, "Parry")
					if triedParry then p.stats.parryTries = (p.stats.parryTries or 0) + 1 end -- só para a métrica: quantos Parries foram tentados
					-- para a dica da derrota: o que esta pessoa anda errando
					if triedParry and h.Telegraph == "SpecialTrap" then p.stats.purple = (p.stats.purple or 0) + 1 end
					if triedDodge then p.stats.dodgeTries = (p.stats.dodgeTries or 0) + 1 end
					if h.Kind == "Delayed" then p.stats.held = (p.stats.held or 0) + 1 end
					if h.FakeAtMs then
						for _, pr in presses do
							if pr.AtMs >= h.FakeAtMs and pr.AtMs <= h.FakeAtMs + (h.FakeLenMs or 0) + 60 then p.stats.fakes = (p.stats.fakes or 0) + 1 break end
						end
					end
					local mult = 1
					if triedDodge then mult = failedDodge(p) end
					dmg = hitDmg * mult * (h.Power or 1)
				elseif r == "TrapSuccess" then
					if p.trapIdx then
						local tc = p.deck[p.trapIdx]
						local tsp = Cards.Species[tc.species]
						trapUsed = true
						stylePts(p, B.Style.PerfectPoints)
						hitEnemy(b, p, { kind = "trap", atk = totalAtk(p), power = 150, element = tsp.element, posture = 14 })
					else outcome = "Hit" dmg = hitDmg * (h.Power or 1) end
				elseif r == "Parry" then
					p.stats.parries += 1
					p.stats.parryTries = (p.stats.parryTries or 0) + 1
					p.streak += 1
					local gain = B.Combat.ParryAPGain + (if b.rule and b.rule.parryAP then b.rule.parryAP else 0)
					if b.intent == "heavy" then gain += (Intents.List.heavy.parryAP :: number) - 1 end
					if has(p, "apito") and not p.parryUsed then p.parryUsed = true gain += 2 end
					local k = if p.hushed then Keep.Num.hush else 1 -- Silêncio: este Parry vale por dois
					if p.hushed then p.hushed = false keepFx(b, p, "hush", k) end
					parried += 1
					addAP(p, gain * k)
					refill(b, p, B.Supreme.Parry, B.Combat.OverdrivePerParry, k)
					stylePts(p, B.Style.ParryPoints * k)
					b.parryDelta[#b.parryDelta + 1] = presses
					Twists.run("parry", b, p)
					hitEnemy(b, p, { kind = "parry", atk = 0, power = 0, posture = B.Combat.ParryPosture * k })
					if emitParry and not p.loan then emitParry(p.player, b.id, false) end
					local slot = slotOf(p) if slot then slot.stats.parries += 1 end
				elseif r == "PerfectDodge" then
					dodged += 1
					p.stats.perfect += 1
					p.stats.dodges, p.stats.dodgeTries = (p.stats.dodges or 0) + 1, (p.stats.dodgeTries or 0) + 1
					p.perfectDodges += 1
					if p.perfectDodges % B.Combat.PerfectDodgesPerAP == 0 then addAP(p, 1) end
					local post = Mods.apply("perfectDodgePosture", p.sources, p, B.Combat.PerfectDodgePosture)
					surge(b, p, B.Supreme.Perfect)
					stylePts(p, B.Style.PerfectPoints)
					hitEnemy(b, p, { kind = "dodge", atk = 0, power = 0, posture = post })
				elseif r == "Dodge" then
					-- sem dano, sem ganho (a não ser com o Fôlego de Gato e um pouco de Supremo)
					surge(b, p, B.Supreme.Dodge)
					dodged += 1
					p.stats.dodges, p.stats.dodgeTries = (p.stats.dodges or 0) + 1, (p.stats.dodgeTries or 0) + 1
				end
				if dmg > 0 then
					local front = vanguard(p)
					dmg = reaches(p, dmg)
					if p.shield > 0 then
						local a = math.min(p.shield, dmg)
						p.shield -= a
						dmg -= a
						fx(b, { type = "absorbed", target = p.userId, amount = a, hitIndex = i })
					end
					if dmg <= 0 then table.insert(resultsOut, outcome) continue end -- o escudo segurou tudo: não conta como golpe levado
					p.hp = math.max(0, p.hp - dmg)
					-- Coração Firme (Focus): uma vez por luta, segura a pessoa até o fim deste combo
					if p.hp <= 0 and heartHolds(b, front) then
						if not front.heldAt then fx(b, { type = "heart", target = p.userId }) end
						front.heldAt = b.turn
						p.hp = 1
					end
					-- Teimosia: a mesma coisa, para a pessoa, e também só até o fim do combo em que ela agiu
					if p.hp <= 0 and stubHolds(b, p) then
						if not p.stubAt then keepFx(b, p, "stub") end
						p.stubAt = b.turn
						p.hp = 1
					end
					if p.hp <= 0 and b.wave and big() then p.hp = 1 end -- a primeira luta nunca é perdida
					p.stats.hitsTaken += 1
					surge(b, p, B.Supreme.Hit)
					if b.intent == "thief" and p.ap > 0 then
						local n = math.min(p.ap, Intents.List.thief.ap :: number)
						addAP(p, -n)
						fx(b, { type = "stolen", target = p.userId, amount = n })
					end
					p.streak = 0
					p.style = CM.styleAfterHit(p.style)
					-- a Vanguarda também sente o golpe
					local v = vanguard(p)
					if v and not v.fallen then
						v.hp = math.max(0, v.hp - math.floor(dmg * B.Combat.VanguardShareOfHit))
						if v.hp <= 0 then
							v.fallen = true
							fx(b, { type = "cardFell", target = p.userId, species = v.species })
							if has(p, "muralha") then p.muralha = 3 end
							local nxt = nil
							for i, c in p.deck do if not c.fallen then nxt = i break end end
							if nxt then
								if has(p, "mao_amiga") and present(b) == 1 then addAP(p, 2) end
								if p.hp > 0 then enterField(b, p, nxt) else p.vi = nxt end
							end
						end
					end
					if e.mod.thirst and not drank[i] then drank[i] = true e.hp = math.min(e.maxHp, e.hp + math.floor(e.maxHp * e.mod.thirst)) end
					fx(b, { type = "damage", target = p.userId, amount = dmg, hitIndex = i })
					if p.hp <= 0 then downParticipant(b, p) break end
					-- Por um Fio: a 1ª vez na luta com a vida abaixo de um terço, o Supremo vem dar a virada
					if p.veteran and not p.thread and p.hp < p.maxHp * B.Thread.Below then
						p.thread = true
						surge(b, p, B.Thread.Surge)
						fx(b, { type = "thread", userId = p.userId })
					end
				end
				if outcome ~= "Hit" and outcome ~= "TooEarly" then b.learned = true saved += 1 end
				table.insert(resultsOut, outcome)
			end
			if trapUsed then p.trapIdx = nil end
			if dodged > 0 and has(p, "k_cat") and not p.downed then addAP(p, dodged) keepFx(b, p, "cat", dodged) end
			if parried > 0 and has(p, "k_spark") and not p.downed then table.insert(snaps, { p = p, n = parried }) end
			if saved > 0 and not p.downed and b.domain and b.domain.element == "Lightning" then table.insert(bolts, { p = p, n = saved }) end
			if not p.downed and J.earnsCounter(results) then
				table.insert(counters, { p = p, n = #results })
				p.stats.counters += 1
				local front = vanguard(p)
				if front and not front.fallen and front.nodes.instinto and not front.instinct then
					front.instinct = true
					fx(b, { type = "instinct", userId = p.userId })
				end
			end
			Router.send("CombatDefenseResult", p.player, { battleId = b.id, nonce = b.nonce, results = resultsOut })
		end
	end
	for _, c in bolts do
		fx(b, { type = "bolt", userId = c.p.userId, n = c.n })
		hitEnemy(b, c.p, { kind = "bolt", atk = totalAtk(c.p), power = B.Domain.Lightning * c.n, element = "Lightning", posture = 2 * c.n })
	end
	for _, c in snaps do
		keepFx(b, c.p, "spark", c.n)
		hitEnemy(b, c.p, { kind = "spark", atk = totalAtk(c.p), power = Keep.Num.spark * c.n, posture = 0 })
	end
	-- Contra-Ataque Sincronizado (em grupo: bônus por pessoa extra que também fez)
	local extra = #counters - 1
	for _, c in counters do
		local p, n = c.p, c.n
		local power = B.Combat.CounterPowerPerParry * n
		power = Mods.apply("counterMult", p.sources, { hits = n }, power)
		if extra > 0 then
			local bonus = B.Coop.GroupCounterBonusPerExtra * extra
			if has(p, "sincronia") then bonus += 0.25 end
			power *= (1 + bonus)
		elseif has(p, "sincronia") and n >= 3 then power *= 1.25 end
		local v = vanguard(p)
		local sp = v and Cards.Species[v.species]
		stylePts(p, B.Style.CounterPoints)
		fx(b, { type = "counter", userId = p.userId, hits = n, group = extra > 0 })
		hitEnemy(b, p, { kind = "counter", atk = totalAtk(p), power = power, element = sp and sp.element or nil, posture = 12 * n })
	end
	-- fim de rodada
	if checkEnemyDead(b) then return end
	if #aliveParticipants(b) == 0 then finish(b, "Defeat") return end
	beginPlayerPhase(b)
end

beginEnemyPhase = function(b: any)
	if b.done then return end
	b.phase = "enemy"
	b.phaseToken += 1
	local token = b.phaseToken
	-- CURAR: ninguém cortou, ele se cura antes de bater
	if b.intent == "heal" then
		local e = b.enemy
		local n = math.min(e.maxHp - e.hp, math.floor(e.maxHp * (Intents.List.heal.heal :: number)))
		if n > 0 then e.hp += n fx(b, { type = "foeHeal", amount = n }) end
	end
	local combo: { Pat.HitDef } = b.planned or pickCombo(b)
	b.planned = nil
	if b.riposted then -- REVIDE: a técnica saiu sem o verde
		b.riposted = false
		combo = table.clone(combo)
		table.insert(combo, { gap = 600, kind = "Normal" })
		fx(b, { type = "riposte" })
	end
	local seed = Pat.build(combo)
	b.seed = seed
	b.nonce = HttpService:GenerateGUID(false)
	b.reports = {}
	b.reportsUsed = {}
	b.seedToken = token
	b.enemyStart = now()
	b.deadlineAt = now() + (seed.durationMs + B.Defense.NetworkGraceMs) / 1000
	-- quem assiste e quem caiu veem o golpe, sem responder (nonce vazio)
	local eyesOnly = { battleId = b.id, nonce = "", turn = b.turn, hits = seed.hits, durationMs = seed.durationMs, windows = { ParryWindowMs = 0, DodgeWindowMs = 0, TriesPerHit = 1, LateGraceMs = B.Defense.LateGraceMs }, canTrap = false }
	for w in b.watchers do Router.send("CombatEnemyPatternSeed", w, eyesOnly) end
	-- hurt e graze: quanto um golpe sem resposta, ou com a Esquiva errada, tira desta pessoa. A tela mostra na hora do impacto; quem decide é a conta do fim do combo
	-- hold: algo ainda segura a pessoa com 1 de vida, então a tela não a derruba no meio
	local blow = foeBlow(b, math.min(5, (b.enemy.furious or 0) + 1))
	for _, p in b.participants do
		if p.downed and not p.gone then Router.send("CombatEnemyPatternSeed", p.player, eyesOnly) end
		if not p.downed and not p.gone then
			-- golpe pesado: cada golpe tem o seu dano
			local hurts, grazes: { number }? = nil, nil
			for i, h in seed.hits do
				if h.Power then
					hurts, grazes = hurts or {}, grazes or {}
					(hurts :: any)[i], (grazes :: any)[i] = reaches(p, blow * h.Power), reaches(p, blow * h.Power * failedDodge(p))
				end
			end
			Router.send("CombatEnemyPatternSeed", p.player, { battleId = b.id, nonce = b.nonce, turn = b.turn, hits = seed.hits, durationMs = seed.durationMs, windows = windowsOf(b, p), canTrap = p.trapIdx ~= nil,
				hurt = reaches(p, blow), graze = reaches(p, blow * failedDodge(p)), hurts = hurts, grazes = grazes, hold = (b.wave ~= nil and big()) or heartHolds(b, vanguard(p)) or stubHolds(b, p) })
		end
	end
	push(b)
	task.delay((seed.durationMs + B.Defense.NetworkGraceMs) / 1000 + 0.15, function()
		if b.done or b.phaseToken ~= token or b.phase ~= "enemy" then return end
		resolveEnemyPhase(b)
	end)
end

local function handleDefense(player: Player, d: any)
	local b = byPlayer[player]
	if not b or b.done or b.phase ~= "enemy" or d.battleId ~= b.id then return end
	local p = b.byUser[player.UserId]
	if not p or p.downed then return end
	local elapsed = (now() - b.enemyStart) * 1000
	if b.reports[p.userId] and b.reports[p.userId].fell and d.nonce == b.nonce then return end -- já tinha avisado que caiu: esta é a resposta de garantia
	-- fell = "caí neste golpe": a resposta vem antes do fim do combo, e só vale se a conta daqui também derrubar
	local early = d.fell == true and elapsed < b.seed.hits[#b.seed.hits].ImpactMs - B.Defense.FutureToleranceMs
	local ok, why = Pat.validateReport(b.seed, b.nonce, b.turn, d, elapsed, b.reportsUsed[p.userId] == true, p.trapIdx ~= nil, early)
	if ok and early and not fellAlready(b, p, d.presses, elapsed) then return end -- ainda está de pé: espera a resposta inteira, na hora de sempre
	if not ok then
		p.rejected = (p.rejected or 0) + 1
		warn(("[Combat] relatório recusado de %s: %s"):format(player.Name, why))
		return
	end
	b.reportsUsed[p.userId] = true
	b.reports[p.userId] = { presses = d.presses, fell = early }
	-- auditoria: precisão desumana só marca, nunca pune
	for _, pr in d.presses do
		if pr.Action == "Parry" then
			local best = math.huge
			for _, h in b.seed.hits do best = math.min(best, math.abs(h.ImpactMs - pr.AtMs)) end
			local au = audit[player] or { n = 0, sum = 0, sq = 0 }
			audit[player] = au
			au.n += 1 au.sum += best au.sq += best * best
		end
	end
	for _, q in aliveParticipants(b) do if not b.reportsUsed[q.userId] then return end end
	resolveEnemyPhase(b)
end

-- ===== Fim da luta =====
-- quem derrotou a pessoa: voltar para o mesmo inimigo é revanche, e a bolsa dela espera
local function foeKey(spec: any): string return spec.bossId or (tostring(spec.species) .. ":" .. tostring(spec.level)) end

-- Prêmio raro: as mesmas contas que a tela mostra (Logic/Drops). No máximo um por luta
local function rareDrop(p: any, slot: any, e: any, tier: string, rankIdx: number): any?
	if not Flags.isOn("Drops") then return nil end
	local mult, paid = 1, false
	local TS = Registry.TrainerService
	if TS and TS.dropBoost then mult, paid = TS.dropBoost(p.player) end
	for _, kind in Drops.Kinds do
		local base, total = Drops.chance(tier, kind, rankIdx, mult)
		local fell, bought = Drops.roll(base, total, rng:NextNumber(), paid)
		if not fell then continue end
		local id: string? = nil
		local got: any = { kind = kind }
		if kind == "card" then
			if Data.hasRoom(p.player) then
				local card = Data.newCard(e.prize or e.species, { origin = "drop" })
				card.paidOrigin = bought
				Data.addCard(p.player, card, "drop")
				id = e.prize or e.species
				got.sync, got.shiny, got.uuid = card.sync, card.shiny, card.uuid
			end
		else
			local pool = {}
			for _, r in Gear.RelicOrder do if not slot.flags["relic_" .. r] then table.insert(pool, r) end end
			if #pool > 0 then
				id = pool[rng:NextInteger(1, #pool)]
				Data.giveGear(p.player, "relic", id :: string, if bought then "paga" else "luta")
			end
		end
		-- coleção cheia ou relíquias todas: vira ouro, nunca some
		if not id then got.gold = B.Drops.RepeatGold Data.gold(p.player, got.gold, "repetido") end
		got.id = id
		if emitDrop then emitDrop(p.player, kind, id, bought) end
		return got
	end
	return nil
end

-- XP do Treinador, de onde vier. As cartas do deck crescem com o nível dele
local function learn(pl: Player, slot: any, xp: number): (number, number)
	local lv, nx, ups = CM.addXP(slot.trainer.level, slot.trainer.xp, xp)
	slot.trainer.level, slot.trainer.xp = lv, nx
	Data.touch(pl)
	if ups > 0 and emitLevel then emitLevel(pl, lv, ups) end
	return lv, ups
end
local function grant(b: any, p: any, result: string): any
	local info: any = { xp = 0, gold = 0, seals = 0, rank = CM.rankOf(p.style) }
	local slot = Data.slot(p.player)
	if not slot then return info end
	local e, spec = b.enemy, b.spec
	local rankIdx = CM.rankIndex(p.style)
	-- a rodada em que a luta acabou no meio conta para quem já agiu e não pesa contra quem ainda ia escolher
	local acted, turns = p.actedTurns, b.turn - (p.fallenTurns or 0) - (p.lateTurns or 0) -- rodada em que estava caído, ou antes de entrar, não pesa contra
	if b.countedTurn ~= b.turn then
		if p.mainDone and p.manual then acted += 1 elseif not p.mainDone then turns -= 1 end
	end
	local fracActed = if turns <= 0 then (if p.away then 0 else 1) else acted / turns
	info.eligible = fracActed >= B.Coop.MinActedFraction or #b.participants == 1
	if not info.eligible then return info end
	if spec.lesson then info.lesson = true return info end -- aula de novo: treino puro, sem prêmio
	if spec.loan then return info end -- Prova do Bento: o prêmio são as estrelas (spec.grade)
	if spec.trial then info.trial = true return info end -- Prova de Patente: nada de saque, o que se ganha é o nome
	-- Memória do Dia: o prêmio dela é fixo e sai do DailyService. Aqui ela paga como criatura comum, sem carta nem vitória de Boss
	local boss = e.isBoss and not spec.daily and not spec.well
	-- quem só veio ajudar num Boss que ainda não podia enfrentar leva XP, ouro e 1 Selo, sem a carta
	local own = boss and p.couldFace
	local gather = not e.isBoss and p.player:GetAttribute("Field_gather") == true -- carta Catadora no deck
	local xp = if boss then e.def.rewards.xp else math.floor(B.Economy.XPPerMob * CM.levelScale(e.level) * (if e.elite then B.Elite.XP else 1))
	local gold = if boss then e.def.rewards.gold else B.Economy.GoldPerMob
	if e.elite then gold *= B.Elite.GoldMultiplier info.seals += B.Elite.BonusSeals end
	local hunted = e.elite and has(p, "k_hunter")
	if hunted then xp = math.floor(xp * Keep.Num.hunter) gold *= Keep.Num.hunter info.seals *= Keep.Num.hunter info.hunted = true end
	if gather then gold *= B.Field.Gather end
	if result == "Captured" then xp = math.floor(xp * 0.6) end
	local bond = (B.Coop.BondBonus :: any)[math.min(#b.participants, 4)] or 0
	local run = b.streak or 0 -- Sequência: criatura mais brava paga mais
	local gm = if Registry.ShopService then Registry.ShopService.gainsMult(p.player) else 1
	info.xp = math.floor(math.floor(xp * (1 + (rankIdx - 1) * B.Style.XPBonusPerRank) * (1 + bond) * (1 + B.Streak.XP * run)) * gm)
	info.gold = math.floor(math.floor(gold * (1 + bond) * (1 + B.Streak.Gold * run)) * gm)
	-- Por um Fio: venceu depois de ficar quase caído
	if p.thread and (result == "Victory" or result == "Captured") then info.xp = math.floor(info.xp * B.Thread.XP) info.comeback = true end
	-- o Poço: um pouco de XP na hora, que não se perde. Ouro, Selo e material vão para o bolo da descida
	if spec.well then
		slot.album.seen[e.species] = true
		local xp2 = math.floor(info.xp * Well.XP)
		local lv, ups = learn(p.player, slot, xp2)
		return { xp = xp2, level = lv, levelUps = ups, eligible = true }
	end
	if not e.isBoss and not spec.tutorial and slot.trainer.level >= B.Streak.FromLevel then
		slot.stats.streak = math.min(B.Streak.Max, (slot.stats.streak or 0) + 1)
		info.streak = slot.stats.streak
	end
	if boss then info.seals += if own then e.def.rewards.seal else 1 end
	Data.gold(p.player, info.gold, "luta")
	slot.seals += info.seals
	slot.stats.wins += 1
	if own then
		slot.stats.bossWins[e.bossId] = (slot.stats.bossWins[e.bossId] or 0) + 1
		slot.stats.bossLosses[e.bossId] = nil
		local had = false
		for _, c in slot.cards do if c.species == e.def.drop then had = true end end
		if e.def.drop and not had then
			local card = Data.newCard(e.def.drop, { origin = "boss" })
			if Data.addCard(p.player, card, "boss", true) then info.drop, info.dropSync, info.dropShiny = card.species, card.sync, card.shiny end
		end
	end
	slot.album.seen[e.species] = true
	-- a revanche foi vencida: a bolsa está a salvo. A Memória do Dia não é revanche: nem salva, nem custa
	if not safe(spec) then
		if slot.pouchRisk then slot.pouchRisk = false info.pouchSafe = true end
		riskOf[p.player] = nil
	end
	if not spec.tutorial then
		local tier = Drops.tier(boss, e.elite)
		local n = (B.Materials :: any)[tier] * (if hunted then Keep.Num.hunter else 1) + (if gather then 1 else 0)
		Data.addMaterial(p.player, e.element, n)
		info.materials = { element = e.element, n = n }
		if result ~= "Captured" and not spec.daily and not spec.duel then info.rare = rareDrop(p, slot, e, tier, rankIdx) end
	end
	-- relíquia equipada: depois de tantas vitórias a pessoa aprende a passiva e pode prender em uma carta
	for _, id in slot.trainer.relics do
		local n = (slot.trainer.relicUse[id] or 0) + 1
		slot.trainer.relicUse[id] = n
		if n == B.Relics.LearnWins then info.learned = id end
	end
	-- Sync por uso: a carta da Vanguarda ganha afinidade
	local v = vanguard(p)
	if v then local c = slot.cards[v.uuid] if c and c.affinity < B.SyncRate.MaxAffinityBonus then c.affinity += 1 end end
	info.level, info.levelUps = learn(p.player, slot, info.xp)
	return info
end

-- o que a luta teve de cada pessoa, para os Recados do Mural (Logic/NoteRules): vai como 5º argumento de CombatEnded. nil = não conta (aula e Prova)
local function summary(b: any, p: any, result: string): any?
	local e, spec = b.enemy, b.spec
	if spec.tutorial or spec.lesson or spec.trial or p.gone or result == "Abandoned" then return nil end
	local front = vanguard(p)
	local sp = front and Cards.Species[front.species]
	local fallen, common = 0, #p.deck > 0
	for _, c in p.deck do
		if c.fallen then fallen += 1 end
		if Cards.Species[c.species].rarity ~= "Common" then common = false end
	end
	local st = p.stats -- noite e tempestade quem anota é quem recebe (RenownService)
	local won = result == "Victory" or result == "Captured"
	return { win = won, captured = if result == "Captured" then e.species else nil, element = sp and sp.element, class = sp and sp.class, foe = e.element, elite = e.elite ~= nil,
		flask = st.drank == true, reactions = st.reactions or 0, breaks = st.breaks or 0,
		parries = st.parries, perfects = st.perfect, hits = st.hitsTaken, overdrives = st.overdrives or 0, fallen = fallen, turns = b.turn, common = common,
		boss = e.isBoss and not spec.daily and not spec.well, daily = spec.daily == true, duel = spec.duel ~= nil, style = CM.rankIndex(p.style), floor = if spec.well and won then spec.well.n else nil }
end

-- Precisão desumana: só fica anotada no save, para análise. Ninguém é punido por isto
local function noteAudit(pl: Player)
	local au = audit[pl]
	if not au or au.n < B.ParryAudit.MinSamples then return end
	local mean = au.sum / au.n
	local sd = math.sqrt(math.max(0, au.sq / au.n - mean * mean))
	if sd >= B.ParryAudit.SuspiciousStdDevMs then return end
	local acc = Data.account(pl)
	if acc then acc.analytics.parryAudit = { sd = math.floor(sd * 100 + 0.5) / 100, n = au.n, at = os.time() } Data.touch(pl) end
	pl:SetAttribute("ParryAuditFlag", true)
end

finish = function(b: any, result: string, extra: any?)
	if b.done then return end
	b.done = true
	b.phase = "done"
	b.phaseToken += 1
	local won = result == "Victory" or result == "Captured" -- "Abandoned" não é vitória
	local e, spec = b.enemy, b.spec
	-- a criatura foi embora (Procurado): nem vitória nem derrota, ninguém ganha nem gasta nada, e quem caiu levanta
	local escaped = result == "Escaped"
	if escaped then
		for _, p in b.participants do
			if p.downed and not p.gone then p.downed = false p.hp = math.max(1, p.hp) fx(b, { type = "revive", target = p.userId, by = p.userId }) end
		end
	end
	-- perdeu para um Chefe do mapa: o Frasco volta ao que era, e a revanche pode ser na hora
	local again = result == "Defeat" and spec.retry == true
	local rewards = {}
	local mine: { [number]: string } = {} -- resultado de cada um: quem capturou vê captura, os outros vêem vitória
	b.eligible = {}
	b.carry = {} -- o Poço: por UserId, o retrato que vira spec.carry do próximo andar, com o XP deste
	for _, p in b.participants do
		if p.gone then continue end
		local info: any = {}
		local cap = b.captured and b.captured[p.userId]
		mine[p.userId] = if not won then result elseif cap then "Captured" else "Victory"
		if won then
			info = grant(b, p, mine[p.userId])
			b.eligible[p.userId] = info.eligible == true
			if cap then info.captured, info.sync, info.shiny, info.uuid = cap.species, cap.sync, cap.shiny, cap.uuid end
			if info.eligible and spec.prizeFor then info.prize = spec.prizeFor[p.userId] end -- Memória do Dia: quem ainda não recebeu hoje
		end
		if spec.well then
			b.carry[p.userId] = carryOut(b, p)
			b.carry[p.userId].xp = info.xp or 0
			info = if won then { xp = info.xp, level = info.level, levelUps = info.levelUps } else {}
		end
		-- Liga e Provas: o prêmio próprio sai aqui, antes do aviso do fim, e viaja junto (Lib/ExtraResult desenha)
		if spec.grade then
			local ok, extra = pcall(spec.grade, result, b, p, info)
			if ok then info.extra = extra else warn("[Combat] premio do duelo: " .. tostring(extra)) end
		end
		rewards[p.userId] = info
		local slot = slotOf(p)
		if slot then
			local KS = Registry.KeepsakeService
			if KS and result ~= "Abandoned" and not escaped and not spec.well and not spec.loan and (won or not spec.duel) and (not won or info.eligible) then info.keep = KS.after(p.player, slot, won, e, spec, p.couldFace) end
			if result == "Defeat" and e.isBoss and not spec.daily and not spec.well and not spec.trial then
				slot.stats.bossLosses[e.bossId] = math.min(B.Combat.GritMax, (slot.stats.bossLosses[e.bossId] or 0) + 1)
				info.grit = slot.stats.bossLosses[e.bossId]
			end
			if not won and not escaped and not e.isBoss and not safe(spec) then info.streakLost = slot.stats.streak or 0 slot.stats.streak = 0 end
			-- a bolsa fica com quem venceu: a revanche traz de volta, desistir custa metade (Logic/Pouch)
			if result == "Defeat" and not safe(spec) and Pouch.count(slot.pouch) > 0 then
				slot.pouchRisk = true
				riskOf[p.player] = foeKey(spec)
				info.pouchRisk = Pouch.count(slot.pouch)
				info.pouch = table.clone(slot.pouch) -- a tela mostra os elementos, e o save novo pode chegar depois dela
			end
			-- óleo da fogueira: vale 3 lutas em que foi usado
			if p.oilUsed and not spec.lesson and not spec.trial and not escaped and slot.campfire.oils[p.oilUsed] then
				local left = slot.campfire.oils[p.oilUsed] - 1
				slot.campfire.oils[p.oilUsed] = if left > 0 then left else nil
				info.oilLeft = math.max(0, left)
			end
			slot.campfire.flask = if again or escaped or spec.trial or spec.lesson or spec.well or (spec.duel and result == "Defeat") or (b.rule and b.rule.noFlask) then p.flaskStart else p.flask
			slot.activeBattle = nil
			-- a barra do Supremo vai para a próxima luta, na vitória e na derrota
			if big() and not noRisk(spec) and not escaped then slot.stats.surge = math.floor(p.overdrive) end
			Data.touch(p.player)
		end
		noteAudit(p.player)
	end
	local over = { battleId = b.id, win = won, daily = spec.daily == true, lesson = spec.lesson == true, bossId = e.bossId, boss = e.isBoss, species = e.species, name = e.name, retry = again, well = spec.well and true, trial = spec.trial == true or nil }
	for _, p in b.participants do
		if p.player.Parent then
			local msg: any = table.clone(over)
			msg.result, msg.rewards, msg.rank = mine[p.userId] or result, rewards[p.userId], CM.rankOf(p.style)
			msg.retry = again and p.couldFace -- quem só veio ajudar volta quando o dono da luta chamar
			if msg.result == "Defeat" then
				local front = vanguard(p)
				local st = p.stats
				local slot = slotOf(p)
				local team, owned = {}, {}
				for _, c in p.deck do if c ~= front then table.insert(team, { species = c.species, element = Cards.Species[c.species].element }) end end
				for _, c in if slot then slot.cards else {} do owned[Cards.Species[c.species].element] = true end
				local tr = if slot then slot.trainer else nil
				local grown = tr and tr.level >= 2 -- no nível 1 a pessoa ainda não conhece a Dona Brasa nem os Talentos
				msg.why = DefeatTip.reasons({ talent = grown and #tr.talents < math.floor(tr.level / B.Progression.LevelsPerTalent), gold = if slot then slot.gold else 0, armCost = if grown then Gear.UpgradeCosts[Gear.weaponLevel(tr, tr.weapon) + 1] else nil,
					level = if tr then tr.level else nil, foeLevel = if spec.daily then nil else e.level, flask = p.flask, ap = p.ap, parries = st.parries, parryTries = st.parryTries or 0, dodges = st.dodges or 0, dodgeTries = st.dodgeTries or 0,
					purple = st.purple or 0, fakes = st.fakes or 0, held = st.held or 0, elite = e.elite, streak = b.streak,
					mine = if front then Cards.Species[front.species].element else nil, foe = e.element, team = team, owned = owned })
			end
			Router.send("CombatEnded", p.player, msg)
			byPlayer[p.player] = nil
			if not spec.well then p.player:SetAttribute("InBattle", nil) end -- no Poço a descida segue: quem solta é o WellService
		end
	end
	for w in b.watchers do
		local msg: any = table.clone(over)
		msg.result, msg.retry, msg.watch = result, false, true
		Router.send("CombatEnded", w, msg)
		watching[w] = nil
		local floor = b.arena and b.arena.PrimaryPart
		if floor then task.delay(5, function() if w.Parent then pcall(function() w:RemoveReplicationFocus(floor) end) end end) end -- depois do fim da cena
	end
	table.clear(b.watchers)
	for _, p in b.participants do
		if p.player.Parent then
			if emitEnded and not spec.loan then emitEnded(p.player, b.id, mine[p.userId] or result, CM.rankIndex(p.style), summary(b, p, mine[p.userId] or result)) end
			if emitBoss and e.isBoss and won and not spec.daily and not spec.well and not spec.trial then emitBoss(p.player, e.bossId, {}, CM.rankIndex(p.style)) end
		end
	end
	social("closed", b)
	local arena = Registry.Arena
	if arena and arena.exit then pcall(arena.exit, b) end
	battles[b.id] = nil
	if b.onEnd then pcall(b.onEnd, result, b) end
end

-- ===== API =====
-- quantas vitórias seguidas no mapa contam para esta pessoa
local function streakOf(p: any): number
	local slot = Data.slot(p.player)
	return if slot and slot.trainer.level >= B.Streak.FromLevel then math.min(B.Streak.Max, slot.stats.streak or 0) else 0
end
-- medido na entrada: subir de nível no meio da luta não muda quem podia enfrentar o Boss
local function markCouldFace(b: any, p: any)
	local slot = Data.slot(p.player)
	p.styleGain = if b.enemy.isBoss then 1 else B.Style.CommonGain -- luta curta: o Estilo sobe mais depressa
	p.couldFace = b.enemy.isBoss ~= true or (slot ~= nil and (Enemies.canFace(b.enemy.bossId, slot.trainer.level, slot.stats.bossWins)))
	-- Garra: cada derrota para este Chefe dá mais vida e mais dano na próxima tentativa (o dano entra em hitEnemy); some quando ele cai
	if b.enemy.isBoss and not b.spec.daily and not b.spec.well and not b.spec.trial and slot then
		p.grit = math.min(B.Combat.GritMax, slot.stats.bossLosses[b.enemy.bossId] or 0)
		p.maxHp = math.floor(p.maxHp * (1 + B.Combat.GritHP * p.grit))
		p.hp = p.maxHp
	end
end
-- o que o cliente precisa para montar a cena
local function startInfo(b: any, me: any, watch: boolean?): any
	local e = b.enemy
	return { battleId = b.id, arena = b.arenaInfo, me = me.userId, watch = watch, rule = b.rule and b.rule.id, daily = b.spec.daily == true, lesson = b.spec.tutorial == true or b.spec.lesson == true,
		trial = b.spec.trial == true or nil, enemy = foeInfo(e), twist = Twists.info(b), well = b.spec.well }
end
-- a pessoa entrou nesta luta: o save anota (se o servidor cair, ninguém é punido; se ela sair, conta como cair)
local function enlist(b: any, p: any)
	byPlayer[p.player] = b
	C.unwatch(p.player)
	p.player:SetAttribute("InBattle", b.id)
	weakKnownFor(b, p)
	markCouldFace(b, p)
	if has(p, "k_broth") then p.shield = math.floor(p.maxHp * Keep.Num.broth) end
	local slot = slotOf(p)
	if not slot then return end
	if b.enemy.isBoss and not b.spec.well and not b.spec.trial and not slot.flags["cut_" .. b.enemy.bossId] then b.newcomer = true end -- vai ver a apresentação do Chefe
	slot.album.seen[b.enemy.species] = true
	if safe(b.spec) then return end
	slot.activeBattle = { id = b.id, kind = b.spec.kind, status = "InProgress", at = os.time(), boss = b.enemy.bossId }
	-- começou outra luta em vez da revanche: metade da bolsa ficou para trás
	if slot.pouchRisk and riskOf[p.player] ~= nil and riskOf[p.player] ~= foeKey(b.spec) then
		riskOf[p.player] = nil
		local n = Pouch.lose(slot)
		if n > 0 then Router.send("TrainerNotice", p.player, { key = "pouchlost", extra = n }) end
	end
	Data.touch(p.player)
end
-- spec: kind, bossId | species + level + elite, firstStrike, ambush, tutorial, lesson, daily, prizeFor, retry, contract, onEnd,
-- rule (uma das regras de Logic/DailyRules), comboSeed (os mesmos combos para todos) e foeHp (com que fração da vida o inimigo começa)
-- o Poço (Plugins/WellService): well = { n, stage, guard }, carry e keeps por UserId (o que passa de um andar para o outro e as Lembranças da descida), hpMul e hitMul,
-- duel/team/hps/manias/grade = Liga (LeagueService) e loan = Provas do Bento (TrialService), regra em Core/Twists (R.duelo)
-- hold = a arena da descida (Plugins/Arena). O fim da luta deixa b.carry pronto para o próximo andar
-- twist = id de um cartaz de Configs/Wanted ou de Configs/Steps.Fights: a luta ganha a regra dele (Core/Twists), sem Selo no cartaz, sem emboscada e sem contar a Sequência
function C.begin(players: { Player }, spec: any): any?
	if not Flags.isOn("Combat") then return nil end
	if #players == 0 or #players > B.Coop.MaxPlayers then return nil end
	for _, pl in players do if byPlayer[pl] or not Data.slot(pl) then return nil end end
	local b: any = {
		id = HttpService:GenerateGUID(false), kind = spec.kind, participants = {}, byUser = {}, turn = 0, phase = "start", phaseToken = 0, done = false,
		firstStrike = spec.firstStrike == true, parryDelta = {}, onEnd = spec.onEnd, spec = spec, scaledFor = #players, rule = spec.rule, watchers = {},
		rng = if spec.comboSeed then Random.new(spec.comboSeed) else rng,
	}
	for _, pl in players do
		local p = buildParticipant(pl, b.rule, spec)
		if not p then return nil end
		table.insert(b.participants, p)
		b.byUser[p.userId] = p
	end
	local veteran, wins = true, math.huge
	for _, p in b.participants do
		veteran = veteran and p.veteran == true
		local slot = Data.slot(p.player)
		wins = math.min(wins, slot and slot.stats.wins or 0)
	end
	-- common: onde o Supremo pede mais vida. O golpe mais forte (LateHit) é só das lutas soltas do mapa: o mural já tem a conta dele
	local common = not spec.tutorial and not spec.lesson and not spec.daily and not spec.well
	b.enemy = buildEnemy(spec, #players, b.rule, veteran and common and not spec.twist, common)
	-- avisa o que vai fazer: criatura comum ou Elite, a partir da 2ª luta. Chefe, mural, aula e Memória do Dia têm o seu jeito
	b.reads = not b.enemy.isBoss and not spec.twist and not spec.tutorial and not spec.lesson and not spec.daily and wins >= Intents.FromWins
	b.newHand = wins <= Intents.HeavyFirst
	if spec.tutorial or spec.lesson then
		local late = b.enemy
		late.maxPosture = math.floor(late.maxPosture * B.Lesson.SecondPosture)
		late.posture = late.maxPosture
		local first = buildEnemy({ kind = "mob", species = B.Lesson.First, level = spec.level }, #players)
		first.baseHp *= B.Lesson.FirstHP
		first.maxHp = math.floor(first.maxHp * B.Lesson.FirstHP)
		first.hp = first.maxHp
		first.hit *= B.Lesson.FirstHit
		b.wave, b.enemy, b.second = 1, first, late
	end
	if spec.twist then Twists.open(b, spec.twist, function(ev) fx(b, ev) end, function(species: string, elite: string?): any return buildEnemy({ kind = "mob", species = species, level = spec.level, elite = elite }, #players, if spec.duel or spec.loan then b.rule else nil, false, common) end) end
	for _, p in b.participants do enlist(b, p) end
	b.streak = 0
	if not b.enemy.isBoss and not spec.tutorial and not spec.lesson and not spec.well and not b.tw then
		b.streak = B.Streak.Max
		for _, p in b.participants do b.streak = math.min(b.streak, streakOf(p)) end
		b.enemy.hit *= 1 + B.Streak.Hit * b.streak
	end
	battles[b.id] = b
	local arena = Registry.Arena
	if arena and arena.enter then pcall(arena.enter, b, spec) end
	if emitStarted and not spec.loan then for _, p in b.participants do emitStarted(p.player, b.id, b.enemy.species) end end
	for _, p in b.participants do Router.send("CombatStarted", p.player, startInfo(b, p)) end
	social("opened", b)
	-- ambush: acordada no susto, ela golpeia antes da 1ª rodada (com mais tempo para a cena entrar)
	if spec.ambush and not b.tw then task.delay(B.Combat.AmbushDelay, function() if not b.done then beginEnemyPhase(b) end end)
	else task.delay(1.2, function() if not b.done then beginPlayerPhase(b) end end) end
	return b
end

-- XP de fora da luta (passo da Jornada): o passe Ganhos 2x vale aqui também. Devolve o nível, quantos subiu e o XP que entrou
function C.giveXP(pl: Player, xp: number): (number, number, number)
	local slot = Data.slot(pl)
	if not slot or xp ~= xp or xp <= 0 or xp > 1e6 then return if slot then slot.trainer.level else 1, 0, 0 end
	local n = math.floor(xp * (if Registry.ShopService then Registry.ShopService.gainsMult(pl) else 1))
	local lv, ups = learn(pl, slot, n)
	return lv, ups, n
end
-- Entrar em uma luta que já começou: só até o fim da 1ª rodada, e nunca na aula nem na Memória do Dia
function C.canJoin(b: any): boolean
	return not b.done and b.turn <= B.Coop.JoinUntilTurn and #b.participants < B.Coop.MaxPlayers and present(b) > 0 and not noRisk(b.spec)
end
function C.join(player: Player, b: any): boolean
	if not C.canJoin(b) or byPlayer[player] then return false end
	local p = buildParticipant(player, b.rule, b.spec)
	if not p then return false end
	table.insert(b.participants, p)
	b.byUser[p.userId] = p
	p.lateTurns = b.turn
	if b.phase == "enemy" then
		-- chegou no meio do golpe: este combo não é com ela
		p.sinceToken = b.seedToken
		b.reportsUsed[p.userId] = true
	end
	enlist(b, p)
	rescaleEnemy(b) -- mantém a fração de vida e de Postura
	if emitStarted then emitStarted(player, b.id, b.enemy.species) end
	local arena = Registry.Arena
	if arena and arena.join then pcall(arena.join, b, player) end
	Router.send("CombatStarted", player, startInfo(b, p))
	fx(b, { type = "joined", userId = p.userId, name = player.DisplayName })
	push(b)
	return true
end
-- a arena fica longe do mapa: quem assiste precisa que o Roblox mande também aquele pedaço
local function focusOn(player: Player, b: any, on: boolean)
	local floor = b.arena and b.arena.PrimaryPart
	if not floor then return end
	pcall(function() if on then player:AddReplicationFocus(floor) else player:RemoveReplicationFocus(floor) end end)
end
-- Assistir: a pessoa recebe a mesma luta, vista por quem começou, sem poder agir
function C.watch(player: Player, b: any): boolean
	if b.done or byPlayer[player] or b.spec.lesson or b.spec.tutorial then return false end
	C.unwatch(player)
	watching[player] = b
	b.watchers[player] = true
	focusOn(player, b, true)
	Router.send("CombatStarted", player, startInfo(b, eyes(b), true))
	Router.send("CombatStateUpdated", player, snapshot(b, eyes(b)))
	return true
end
function C.unwatch(player: Player)
	local b = watching[player]
	watching[player] = nil
	if b then b.watchers[player] = nil focusOn(player, b, false) end
end
-- Pular a aula no meio dela: a luta some, sem derrota
function C.quit(player: Player): boolean
	local b = byPlayer[player]
	if not b or not (b.spec.tutorial or b.spec.lesson) then return false end
	finish(b, "Abandoned")
	return true
end
-- o Poço fechou no meio de um andar: a luta some, sem derrota
function C.close(b: any) if not b.done then finish(b, "Abandoned") end end
function C.watched(player: Player): any? return watching[player] end
-- recado para todos os que estão na luta (avisos rápidos)
function C.tell(b: any, ev: any) if not b.done then fx(b, ev) end end
function C.present(b: any): number return present(b) end
function C.leader(b: any): Player? local p = eyes(b) return if p and not p.gone then p.player else nil end
function C.battleOf(player: Player): any? return byPlayer[player] end
function C.act(player: Player, d: any) handleAction(player, d) end
function C.all(): { [string]: any } return battles end
function C.snapshotOf(player: Player): any? local b = byPlayer[player] return b and snapshot(b, b.byUser[player.UserId]) end

function C.init()
	Router.declare("CombatStarted") Router.declare("CombatStateUpdated") Router.declare("CombatEnemyPatternSeed")
	Router.declare("CombatQTESeed") Router.declare("CombatJuiceFeedback") Router.declare("CombatEnded") Router.declare("CombatDefenseResult")
end
function C.start()
	Router.register("CombatAction", {
		limit = { MaxRequests = 8, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.action) == "string" and type(d.battleId) == "string" and (d.idx == nil or type(d.idx) == "number") and (d.target == nil or type(d.target) == "number") end,
		handler = handleAction,
	})
	Router.register("CombatQTEReport", {
		validate = function(_, d) return type(d) == "table" and type(d.nonce) == "string" and type(d.atMs) == "number" end,
		handler = handleQTE,
	})
	Router.register("CombatDefenseReport", {
		validate = function(_, d) return type(d) == "table" and type(d.nonce) == "string" and type(d.turn) == "number" and type(d.battleId) == "string" and type(d.presses) == "table" end,
		handler = handleDefense,
	})
	Players.PlayerRemoving:Connect(function(pl) C.leave(pl) C.unwatch(pl) audit[pl] = nil riskOf[pl] = nil end)
	-- voltou depois de sair no meio de uma luta: vale como ter caído (docs/jogo/5-modos.md). Servidor que caiu não pune ninguém
	Bus.on("PlayerDataLoaded", function(pl: Player)
		local slot = Data.slot(pl)
		local was = slot and slot.activeBattle
		if not slot or not was or byPlayer[pl] then return end
		slot.activeBattle = nil
		if was.status == "PlayerLeft" then
			slot.stats.streak = 0
			local n = Pouch.lose(slot)
			if n > 0 then task.delay(8, function() if pl.Parent then Router.send("TrainerNotice", pl, { key = "pouchlost", extra = n }) end end) end
		end
		Data.touch(pl)
	end)
end
-- Quem sai do jogo no meio da luta
function C.leave(pl: Player)
	local b = byPlayer[pl]
	if not b then return end
	local p = b.byUser[pl.UserId]
	if p then p.gone = true p.downed = true p.mainDone = true p.qte = nil p.breath = nil end
	byPlayer[pl] = nil
	local slot = Data.slot(pl)
	if slot and p and big() and not noRisk(b.spec) then slot.stats.surge = math.floor(p.overdrive) Data.touch(pl) end
	if slot and slot.activeBattle then slot.activeBattle.status = "PlayerLeft" Data.touch(pl) end
	if #aliveParticipants(b) == 0 then finish(b, if present(b) > 0 then "Defeat" else "Abandoned") return end
	rescaleEnemy(b)
	if b.phase == "player" and allMainDone(b) then endPlayerPhase(b)
	elseif b.phase == "enemy" then
		-- se só faltava a defesa de quem saiu, resolve já
		for _, q in aliveParticipants(b) do if not b.reportsUsed[q.userId] then push(b) return end end
		resolveEnemyPhase(b)
	else push(b) end
end
return C
