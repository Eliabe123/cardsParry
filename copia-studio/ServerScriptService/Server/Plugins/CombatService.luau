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
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Bus = require(Core.EventBus)
local Data = require(Core.DataService)
local Mods = require(Core.ModifierRegistry)
local Focus = require(game:GetService("ReplicatedStorage").Shared.Logic.Focus)
local Registry = require(Core.Registry)

local C = { Flag = "Combat" }
local battles: { [string]: any } = {}
local byPlayer: { [Player]: any } = {}
local rng = Random.new()
-- precisão do Parry somada por jogador na sessão inteira: numa luta só nunca dá as 60 amostras
local audit: { [Player]: { n: number, sum: number, sq: number } } = {}
local emitStarted = Bus.claim("CombatStarted")
local emitEnded = Bus.claim("CombatEnded")
local emitBoss = Bus.claim("BossDefeated")
local emitParry = Bus.claim("PerfectParryLanded")
local emitCaptured = Bus.claim("CardCaptured")

local function now(): number return os.clock() end
local function has(p: any, id: string): boolean return p.sources[id] == true end

-- ===== Envio ao cliente =====
local function fx(b: any, ev: any) for _, p in b.participants do if p.player.Parent then Router.send("CombatJuiceFeedback", p.player, ev) end end end
local function vanguard(p: any): any? return p.deck[p.vi] end

-- preço de verdade da técnica: o mesmo número aparece no botão e é cobrado
local function techCost(p: any, t: any): number return if has(p, "economia") and t.ap >= 3 then t.ap - 1 else t.ap end
local function techList(p: any): { any }
	local v = vanguard(p)
	if not v or v.fallen then return {} end
	local sp = Cards.Species[v.species]
	local out = {}
	for i, t in sp.techs do
		out[i] = { idx = i, name = t.name, ap = techCost(p, t), kind = t.kind, power = t.power, qte = t.qte, element = sp.element }
	end
	return out
end

-- fase do Boss pela vida que resta (1, 2 ou 3); inimigo comum fica sempre na 1
local function stageOf(e: any): number
	local n = 1
	if e.isBoss and e.def then for i, ph in e.def.phases do if e.hp / e.maxHp <= ph.below then n = i end end end
	return n
end

local function stylePts(p: any, n: number) p.style = math.clamp(p.style + n * (p.styleGain or 1), 0, B.Style.Steps[#B.Style.Steps] + 60) end
local function snapshot(b: any, p: any): any
	local e = b.enemy
	local others = {}
	for _, o in b.participants do
		if o ~= p and not o.gone then
			local v = vanguard(o)
			table.insert(others, { name = o.player.DisplayName, userId = o.userId, hp = o.hp, maxHp = o.maxHp, downed = o.downed, away = o.away, acted = o.mainDone, canRevive = o.downed and o.revivesLeft > 0, card = if v and not v.fallen then v.species else nil })
		end
	end
	local deck = {}
	for i, c in p.deck do table.insert(deck, { uuid = c.uuid, species = c.species, hp = c.hp, maxHp = c.maxHp, fallen = c.fallen, front = i == p.vi, trap = p.trapIdx == i }) end
	local slot = Data.slot(p.player)
	local first = slot and not slot.firstCaptureDone
	local chance = 0
	if not e.isBoss then
		chance = CM.captureChance(Cards.Species[e.species].rarity, e.broken, first == true)
		chance = math.min(1, chance + (if has(p, "trevo") then 0.10 else 0))
	end
	return {
		id = b.id, turn = b.turn, phase = b.phase, timeLeft = math.max(0, (b.deadlineAt or 0) - now()),
		enemy = { name = e.name, species = e.species, element = e.element, hp = e.hp, maxHp = e.maxHp, posture = e.posture, maxPosture = e.maxPosture, broken = e.broken, shield = e.shield, shieldMax = e.shieldMax, elite = e.elite, isBoss = e.isBoss, level = e.level, status = e.status and e.status.element, statusTurns = e.status and e.status.turns, weakKnown = p.weakKnown, weak = if p.weakKnown then e.weak else nil, scale = e.scale, stage = stageOf(e), bossId = e.bossId },
		you = { hp = p.hp, maxHp = p.maxHp, ap = p.ap, overdrive = p.overdrive, overdriveMax = B.Combat.OverdriveMax, flask = p.flask, flaskUsed = p.flaskUsed, shield = p.shield, boon = p.boon, grit = p.grit, aimShots = p.aimShots, aimMax = B.Combat.FreeAimMaxShots, mainDone = p.mainDone, downed = p.downed, seals = slot and slot.seals or 0, techs = techList(p), deck = deck, trap = p.trapIdx ~= nil, weapon = p.weapon, qte = p.qte ~= nil, revives = p.revivesLeft, weaponName = Gear.Weapons[p.weapon].name },
		streak = b.streak, away = p.away, trapUseful = e.hasSpecial == true, daily = b.spec.daily == true,
		others = others, style = { rank = CM.rankOf(p.style), pts = p.style, frac = CM.rankFrac(p.style), idx = CM.rankIndex(p.style) },
		captureChance = chance, group = #b.participants,
	}
end
local function push(b: any) for _, p in b.participants do if p.player.Parent then Router.send("CombatStateUpdated", p.player, snapshot(b, p)) end end end

-- ===== Participantes =====
local function buildParticipant(player: Player, group: number): any?
	local slot = Data.slot(player)
	if not slot then return nil end
	local tr = slot.trainer
	local sc = CM.levelScale(tr.level)
	local sources: { [string]: boolean } = {}
	for _, t in tr.talents do sources[t] = true end
	for _, r in tr.relics do sources[r] = true end
	do local ml = slot.campfire.meal if ml and type(ml.untilTime) == "number" and ml.untilTime > os.time() then sources["meal_" .. ml.id] = true if sources["banquete"] then sources["feast_" .. ml.id] = true end end end
	sources["weapon_" .. tr.weapon] = true
	local bond = if sources["laco_forte"] then B.Deck.StrongBond else 1
	local dv = DV.validate(slot.deck, slot.cards, tr.level, bond)
	local deck = {}
	for _, uuid in slot.deck do
		local c = slot.cards[uuid]
		if c then
			local sp = Cards.Species[c.species]
			local fa, fh = Focus.bonus(c.focus)
			local hp = math.floor(sp.hp * B.Combat.CardHPScale * sc * (1 + dv.hpBonus + fh))
			table.insert(deck, { uuid = uuid, species = c.species, hp = hp, maxHp = hp, atk = sp.atk * B.Combat.CardATKScale * sc * (1 + dv.atkBonus + fa), def = sp.def * B.Combat.CardDEFScale, fallen = false, sync = Ops.sync(c), apex = Ops.sync(c) >= B.SyncRate.Apex })
			if sp.passive then sources[sp.passive] = true end
			for _, n in c.focusNodes do sources["focus_" .. n] = true end
		end
	end
	local vi = 1
	for i, c in deck do if c.uuid == slot.vanguard then vi = i end end
	local p: any = {
		player = player, userId = player.UserId, level = tr.level, sources = sources, weapon = tr.weapon, weaponMult = Gear.weaponMult(Gear.weaponLevel(tr, tr.weapon)), deck = deck, vi = vi,
		atkBase = B.Combat.TrainerBaseATK * sc, def = B.Combat.TrainerDEF, ap = B.Combat.StartingAP, overdrive = 0,
		flask = slot.campfire.flask, flaskStart = slot.campfire.flask, flaskUsed = false, aimShots = 0, mainDone = false, actedTurns = 0, missed = 0, away = false, downed = false,
		revivesLeft = B.Coop.RevivesPerPlayer, style = 0, trapIdx = nil, swapUsed = false, reactionUsed = false, parryUsed = false, perfectDodges = 0,
		qte = nil, weakKnown = slot.album.weakness ~= nil, stats = { parries = 0, perfect = 0, hitsTaken = 0, counters = 0 }, markBonus = 0, shield = 0, muralha = 0, hurtNext = false,
		assisted = false, synergy = dv, techUsedAdvantage = false, boon = 0, streak = 0, damageDealt = 0,
	}
	local acc = Data.account(player)
	p.assisted = acc ~= nil and acc.settings.assisted
	local maxHp = B.Combat.TrainerBaseHP * sc * (1 + dv.hpBonus)
	maxHp = Mods.apply("maxHP", sources, p, maxHp)
	p.maxHp = math.floor(maxHp)
	p.hp = p.maxHp
	p.timing = if p.assisted then B.Defense.Presets.Assisted else B.Defense.Presets.Standard
	return p
end

local function trainerAtk(p: any): number
	local w = Gear.Weapons[p.weapon]
	return p.atkBase * w.basicMult * p.weaponMult
end
local function cardAtk(p: any): number local v = vanguard(p) return if v and not v.fallen then v.atk else 0 end
local function totalAtk(p: any): number return trainerAtk(p) + cardAtk(p) end

local function weakKnownFor(b: any, p: any)
	local slot = Data.slot(p.player)
	p.weakKnown = slot ~= nil and slot.album.weakness[b.enemy.species] == true
end

-- ===== Inimigo =====
local function buildEnemy(spec: any, group: number): any
	local sc = CM.levelScale(spec.level)
	local gs = CM.groupScale(group)
	local e: any
	if spec.kind == "boss" then
		local def = Enemies.Bosses[spec.bossId]
		local tier = (B.Enemies :: any)[def.tier]
		e = { name = def.name, species = def.species, element = def.element, level = spec.level, isBoss = true, bossId = def.id, tier = tier, def = def, scale = def.scale,
			maxHp = math.floor(tier.HP * sc * gs), maxPosture = math.floor(tier.Posture * (1 + (group - 1) * B.Coop.PosturePerExtraPlayer)), hit = tier.HitDamage * sc }
	else
		local sp = Cards.Species[spec.species]
		local tier = B.Enemies.CommonMob
		e = { name = sp.name, species = spec.species, element = sp.element, level = spec.level, isBoss = false, tier = tier, scale = sp.size * 0.9,
			maxHp = 0, maxPosture = math.floor(tier.Posture * (1 + (group - 1) * B.Coop.PosturePerExtraPlayer)), hit = tier.HitDamage * sc * (1 + (tier.GrowHit or 0) * (spec.level - 1)) }
	end
	e.baseHp = e.tier.HP * sc * (1 + (e.tier.GrowHP or 0) * (e.level - 1)) * (if spec.tutorial then B.Combat.TutorialHP else 1)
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
	if e.elite == "Armored" then e.shieldMax = math.floor(e.maxHp * 0.3) e.shield = e.shieldMax end
	return e
end

-- ===== Dano no inimigo =====
local function hitEnemy(b: any, p: any, ctx: any): number
	local e = b.enemy
	if e.hp <= 0 then return 0 end
	local element = ctx.element
	local mult = { element = 1, qte = ctx.qte, broken = e.broken, extra = (ctx.extra or 1) * (1 + (b.heat or 0)) }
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
	-- passiva do Duelista: cresce com Parries seguidos, zera ao levar um golpe
	if p.streak > 0 and has(p, "ParryStreak") then mult.extra *= 1 + math.min(p.streak, B.Passives.ParryStreakMax) * B.Passives.ParryStreakStep end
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
	if e.elite == "Reflective" and element == e.element and dmg > 0 then reflected = math.floor(dmg * 0.3) end
	e.hp = math.max(0, e.hp - dmg)
	p.damageDealt += dmg
	-- Postura
	local posture = ctx.posture or 0
	if blocked then posture = 0 end
	if advantage then posture *= B.Elements.AdvantageMultiplier end
	if posture > 0 then
		posture = Mods.apply("postureDealt", p.sources, ctx, posture)
		if e.broken then posture = 0 end
		e.posture = math.max(0, e.posture - math.floor(posture + 0.5))
	end
	if advantage and element then
		local slot = Data.slot(p.player)
		if slot and not slot.album.weakness[e.species] then slot.album.weakness[e.species] = true Data.touch(p.player) end
		for _, o in b.participants do weakKnownFor(b, o) end
	end
	fx(b, { type = "damage", target = "enemy", amount = dmg, element = element, advantage = advantage, blocked = blocked, qte = ctx.qte, broken = e.broken, kind = ctx.kind, from = p.userId })
	if e.posture <= 0 and not e.broken and e.hp > 0 then
		e.broken = true
		e.breakSkips = B.Combat.BreakTurns
		if e.shield > 0 then e.shield = 0 fx(b, { type = "shield", amount = 0, broken = true }) end -- o Break também estoura o escudo da Blindada
		fx(b, { type = "break" })
		stylePts(p, 25)
	end
	if reflected > 0 then
		-- o reflexo machuca, mas nunca derruba: para em 1 de vida
		p.hp = math.max(math.min(1, p.hp), p.hp - reflected)
		fx(b, { type = "damage", target = p.userId, amount = reflected, reflect = true })
	end
	return dmg
end

local function addAP(p: any, n: number) p.ap = math.clamp(p.ap + n, 0, B.Combat.MaxAP) end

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
local function rescaleEnemy(b: any)
	local e, n = b.enemy, headcount(b)
	if e.hp <= 0 or n == b.scaledFor then return end
	b.scaledFor = n
	local hpFrac, poFrac, shFrac = e.hp / e.maxHp, e.posture / e.maxPosture, if e.shieldMax > 0 then e.shield / e.shieldMax else 0
	e.maxHp = math.floor(e.baseHp * CM.groupScale(n) * (if e.elite then B.Elite.HP else 1))
	e.hp = math.max(1, math.floor(e.maxHp * hpFrac + 0.5))
	e.maxPosture = math.floor(e.tier.Posture * (1 + (n - 1) * B.Coop.PosturePerExtraPlayer))
	e.posture = math.floor(e.maxPosture * poFrac + 0.5)
	if e.shieldMax > 0 then e.shieldMax = math.floor(e.maxHp * 0.3) e.shield = math.floor(e.shieldMax * shFrac + 0.5) end
end

local finish: (b: any, result: string, extra: any?) -> ()
local beginPlayerPhase: (b: any) -> ()
local beginEnemyPhase: (b: any) -> ()

local function checkEnemyDead(b: any): boolean
	if b.enemy.hp <= 0 and not b.done then finish(b, "Victory") return true end
	return false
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
		-- só conta como "agiu" o que o jogador pediu; o golpe automático do tempo esgotado não conta
		if p.mainDone and p.manual then p.actedTurns += 1 p.missed = 0 end
	end
	if checkEnemyDead(b) then return end
	if b.captured then finish(b, "Captured") return end
	-- Postura reage sozinha um pouco se não está quebrada
	if not e.broken then e.posture = math.min(e.maxPosture, e.posture + math.floor(e.maxPosture * B.Combat.PostureRegenFraction)) end
	if e.status then e.status.turns -= 1 if e.status.turns <= 0 then e.status = nil end end
	if e.broken then
		if e.breakSkips > 0 then
			e.breakSkips -= 1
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
	beginEnemyPhase(b)
end

local function allMainDone(b: any): boolean
	local active = activeParticipants(b)
	-- todos ausentes: espera o relógio, que joga por eles (sem isto a luta nunca andava)
	for _, p in (if #active > 0 then active else aliveParticipants(b)) do if not p.mainDone then return false end end
	return true
end

local doBasic: (b: any, p: any, auto: boolean?) -> ()
local afterMain: (b: any, p: any) -> ()
afterMain = function(b: any, p: any)
	if b.done or b.phase ~= "player" then return end
	p.mainDone = true
	if checkEnemyDead(b) then return end
	if not allMainDone(b) then push(b) return end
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
	return if present(b) > 1 then B.Coop.ChooseSeconds else B.Combat.IdleTurnSeconds
end

local resolveTech: (b: any, p: any, techIdx: number, qteOk: boolean, cost: number, overdrive: boolean?) -> ()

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

beginPlayerPhase = function(b: any)
	if b.done then return end
	b.turn += 1
	b.phase = "player"
	b.heat = if b.enemy.isBoss then math.clamp((b.turn - B.Combat.HeatFrom) * B.Combat.HeatStep, 0, B.Combat.HeatMax) else 0
	b.phaseToken += 1
	local token = b.phaseToken
	for _, p in b.participants do
		p.mainDone = false
		p.manual = false
		p.flaskUsed = false
		p.aimShots = 0
		p.markBonus = 0
		p.qte = nil
		if not p.downed and not p.gone then
			if b.turn > 1 then addAP(p, B.Combat.TurnStartAP) end
			if b.turn == 1 and b.firstStrike then addAP(p, B.Combat.FirstStrikeAP) end
			if b.turn == 1 and has(p, "abertura") then addAP(p, 2) end
			p.swapUsed = false -- Rodízio vale uma vez por turno
			p.muralha = math.max(0, p.muralha - 1)
			p.boon = math.max(0, p.boon - 1)
			-- passiva do Suporte: um pouco de vida no começo de cada rodada
			if b.turn > 1 and p.hp < p.maxHp and has(p, "Warmth") then
				local amt = math.max(1, math.floor(p.maxHp * B.Passives.WarmthHeal))
				p.hp = math.min(p.maxHp, p.hp + amt)
				fx(b, { type = "heal", target = p.userId, amount = amt, passive = true })
			end
		end
	end
	-- Último Fôlego: o único de pé ganha AP
	local alive = aliveParticipants(b)
	if present(b) > 1 and #alive == 1 then addAP(alive[1], B.Coop.LastBreathAP) fx(b, { type = "lastBreath", userId = alive[1].userId }) end
	if b.enemy.isBoss and b.turn == B.Combat.HeatFrom + 1 then fx(b, { type = "heat" }) end
	b.deadlineAt = now() + turnTimeout(b)
	push(b)
	task.delay(turnTimeout(b) + 0.2, phaseTimeout, b, token)
end

-- ===== Ações do jogador =====
local function trainerAndCardPower(p: any): number return 1 end

doBasic = function(b: any, p: any, auto: boolean?)
	local sp = vanguard(p) and Cards.Species[(vanguard(p) :: any).species]
	local atk = totalAtk(p)
	local first = not auto
	hitEnemy(b, p, { kind = "basic", atk = atk, power = 100, element = sp and sp.element or nil, posture = 4, qte = false })
	addAP(p, B.Combat.BasicAttackAP)
	fx(b, { type = "attack", userId = p.userId, kind = "basic" })
	if sp then local slot = Data.slot(p.player) if slot then local c = slot.cards[(vanguard(p) :: any).uuid] if c and c.affinity < B.SyncRate.MaxAffinityBonus and rng:NextNumber() < 0.15 then c.affinity += 1 end end end
	afterMain(b, p)
end

local function doAim(b: any, p: any)
	if p.aimShots >= B.Combat.FreeAimMaxShots then return end
	if p.ap < B.Combat.FreeAimCost then return end
	local w = Gear.Weapons[p.weapon]
	addAP(p, -B.Combat.FreeAimCost)
	local n = p.aimShots
	local power = w.aimPower * (B.Combat.FreeAimRepeatMultiplier ^ n)
	if n == 0 then power = Mods.apply("aimFirstShot", p.sources, p, power) end
	local posture = w.aimPosture
	posture = Mods.apply("aimPosture", p.sources, { weak = true }, posture)
	p.aimShots += 1
	hitEnemy(b, p, { kind = "aim", atk = p.atkBase * p.weaponMult, power = power, element = nil, posture = posture * p.weaponMult * (B.Combat.FreeAimRepeatMultiplier ^ n) })
	-- aplica estado elemental (óleo da fogueira) ou "Marcado"
	local slot = Data.slot(p.player)
	local oil: string? = p.oilUsed
	if not oil and slot and slot.campfire.oils then for el, left in slot.campfire.oils do if left > 0 then oil = el end end end
	p.oilUsed = oil -- cada óleo vale 3 lutas: a conta desce no fim da luta em que ele foi usado
	local turns = 2 + w.statusBonus
	turns = Mods.apply("statusTurns", p.sources, p, turns)
	local old = b.enemy.status
	if oil or not old or old.element == "Mark" then b.enemy.status = { element = oil or "Mark", turns = turns, by = p.userId } end
	if has(p, "marcar_alvo") then for _, o in b.participants do o.markBonus = math.max(o.markBonus, 0.20) end end
	fx(b, { type = "aim", userId = p.userId, status = b.enemy.status.element })
	if checkEnemyDead(b) then return end
	push(b)
end

local function doFlask(b: any, p: any)
	if p.flaskUsed or p.flask <= 0 or p.hp >= p.maxHp then return end
	p.flask -= 1
	p.flaskUsed = true
	local heal = p.maxHp * B.Combat.FlaskHealFraction
	heal = Mods.apply("flaskHeal", p.sources, p, heal)
	p.hp = math.min(p.maxHp, p.hp + math.floor(heal))
	local slot = Data.slot(p.player)
	if slot then slot.campfire.flask = p.flask Data.touch(p.player) end
	fx(b, { type = "heal", target = p.userId, amount = math.floor(heal) })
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

local function swap(b: any, p: any, idx: number)
	local c = p.deck[idx]
	if not c or c.fallen or idx == p.vi then return end
	p.vi = idx
	fx(b, { type = "swap", userId = p.userId, species = c.species })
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

resolveTech = function(b: any, p: any, techIdx: number, qteOk: boolean, cost: number, overdrive: boolean?)
	if b.done or b.phase ~= "player" or p.gone or p.mainDone then return end
	local v = vanguard(p)
	if not v then return end
	local sp = Cards.Species[v.species]
	local t = sp.techs[techIdx]
	if not t then return end
	local od = if overdrive then B.Combat.OverdrivePower * (if v.apex then 1.3 else 1) else 1
	if t.kind == "heal" then
		for _, o in aliveParticipants(b) do
			local amt = math.floor(o.maxHp * B.Combat.MendHeal * (if overdrive then 2 else 1))
			o.hp = math.min(o.maxHp, o.hp + amt)
			fx(b, { type = "heal", target = o.userId, amount = amt })
		end
		hitEnemy(b, p, { kind = "tech", atk = totalAtk(p), power = B.Combat.SupportStrike * od, element = sp.element, posture = 4 })
	elseif t.kind == "buff" then
		for _, o in b.participants do o.boon = 3 end -- vale já no contra-ataque e nos 2 próximos turnos
		fx(b, { type = "buff", userId = p.userId })
		hitEnemy(b, p, { kind = "tech", atk = totalAtk(p), power = B.Combat.SupportStrike, element = sp.element, posture = 4 })
	elseif t.kind == "shield" then
		p.shield = math.floor(p.maxHp * B.Combat.WallShield)
		fx(b, { type = "shieldSelf", userId = p.userId, amount = p.shield })
		hitEnemy(b, p, { kind = "tech", atk = totalAtk(p), power = t.power, element = sp.element, posture = 6, qte = qteOk })
	else
		local power = t.power * (if overdrive then B.Combat.OverdrivePower else 1)
		local react = CM.reaction(b.enemy.status and b.enemy.status.element, sp.element)
		local extra = 1
		local posture = 6 + power / 20
		local hadStatus = b.enemy.status ~= nil
		if react or t.kind == "react" and b.enemy.status then
			if react then
				local rm = B.Combat.ReactionMultiplier
				rm = Mods.apply("reactionMult", p.sources, p, rm)
				extra = rm
				posture += B.Combat.ReactionPosture
				fx(b, { type = "reaction", userId = p.userId })
				payChain(b, p)
				b.enemy.status = nil
				stylePts(p, 20)
			elseif t.kind == "react" and b.enemy.status.element == "Mark" then
				-- a Explosão do Mago também detona o Marcado, com metade da força de uma reação
				extra = 1 + (Mods.apply("reactionMult", p.sources, p, B.Combat.ReactionMultiplier) - 1) * 0.5
				posture += B.Combat.ReactionPosture / 2
				fx(b, { type = "reaction", userId = p.userId })
				payChain(b, p)
				b.enemy.status = nil
				stylePts(p, 10)
			end
		end
		if overdrive and v.apex then extra *= 1.3 end
		hitEnemy(b, p, { kind = "tech", atk = totalAtk(p), power = power, element = sp.element, posture = posture, qte = qteOk, extra = extra, hadStatus = hadStatus })
	end
	if qteOk then p.overdrive = math.min(B.Combat.OverdriveMax, p.overdrive + B.Combat.OverdrivePerQTE) end
	fx(b, { type = "attack", userId = p.userId, kind = "tech", name = t.name, qte = qteOk })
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
	if not t.qte then resolveTech(b, p, techIdx, false, cost) return end
	local nonce = HttpService:GenerateGUID(false)
	local target = rng:NextInteger(700, B.Combat.QTEDurationMs - 300)
	p.qte = { nonce = nonce, startedAt = now(), target = target, tech = techIdx, cost = cost, token = b.phaseToken }
	Router.send("CombatQTESeed", p.player, { battleId = b.id, nonce = nonce, targetMs = target, windowMs = B.Combat.QTEWindowMs, durationMs = B.Combat.QTEDurationMs })
	task.delay((B.Combat.QTEDurationMs + B.Defense.NetworkGraceMs) / 1000 + 0.1, function()
		local q = p.qte
		if q and q.nonce == nonce and not b.done and q.token == b.phaseToken then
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
	fx(b, { type = "overdrive", userId = p.userId, species = v.species })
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
	if e.isBoss then return end
	local slot = Data.slot(p.player)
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
	elseif a == "Seal" then doSeal(b, p)
	elseif a == "Revive" and type(d.target) == "number" then doRevive(b, p, d.target)
	elseif a == "Wait" then afterMain(b, p) end
end

local function handleQTE(player: Player, d: any)
	local b = byPlayer[player]
	if not b or b.done then return end
	local p = b.byUser[player.UserId]
	if not p or not p.qte or p.qte.nonce ~= d.nonce then return end
	local q = p.qte
	if b.phase ~= "player" or q.token ~= b.phaseToken then p.qte = nil return end -- o turno já acabou: não vale mais
	local elapsed = (now() - q.startedAt) * 1000
	p.qte = nil
	local ok = false
	if type(d.atMs) == "number" and d.atMs == d.atMs and d.atMs >= 0 and d.atMs <= elapsed + B.Defense.FutureToleranceMs and elapsed <= B.Combat.QTEDurationMs + B.Defense.NetworkGraceMs then
		ok = math.abs(d.atMs - q.target) <= B.Combat.QTEWindowMs
	end
	resolveTech(b, p, q.tech, ok, q.cost)
end

-- ===== Turno do inimigo =====
local function pickCombo(b: any): { Pat.HitDef }
	local e = b.enemy
	if e.isBoss then
		local def = e.def
		local phase = def.phases[stageOf(e)]
		local idx = phase.combos[rng:NextInteger(1, #phase.combos)]
		return def.combos[idx]
	end
	return Pat.generateMob(rng, e.tier, { swift = e.elite == "Swift", treacherous = e.elite == "Treacherous" })
end

local function downParticipant(b: any, p: any)
	p.downed = true
	p.hp = 0
	p.mainDone = true
	fx(b, { type = "down", target = p.userId })
	rescaleEnemy(b)
end

local function resolveEnemyPhase(b: any)
	if b.done or b.phase ~= "enemy" then return end
	b.phase = "resolve"
	b.phaseToken += 1
	local e = b.enemy
	local seed = b.seed
	local counters = {}
	local drank: { [number]: boolean } = {} -- Sedenta: um golpe cura uma vez, acerte 1 ou 4 pessoas
	local hitDmg = e.hit * (1 + (b.heat or 0))
	if e.elite == "Furious" then e.furious = math.min(5, e.furious + 1) hitDmg *= (1 + B.Elite.FuryStep * e.furious) end
	for _, p in b.participants do
		if not p.downed and not p.gone then
			local rep = b.reports[p.userId]
			local presses = if rep then rep.presses else {}
			local hits: { J.Hit } = {}
			for _, h in seed.hits do table.insert(hits, { ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }) end
			local w = { ParryWindowMs = p.timing.ParryWindowMs, DodgeWindowMs = p.timing.DodgeWindowMs, LateGraceMs = B.Defense.LateGraceMs, TriesPerHit = p.timing.TriesPerHit }
			local results = J.judgeCombo(hits, presses, w, true)
			local resultsOut = {}
			local trapUsed = false
			for i, r in results do
				local h = seed.hits[i]
				local dmg = 0
				local outcome: string = r
				if r == "Hit" then
					-- errou a Esquiva: leva 60% (50% com Calma). Sem resposta: 100%
					local triedDodge = false
					for _, pr in presses do if pr.Action == "Dodge" and pr.AtMs >= h.ImpactMs - 500 and pr.AtMs <= h.ImpactMs + 200 then triedDodge = true end end
					local mult = 1
					if triedDodge then mult = Mods.apply("failedDodgeMult", p.sources, p, B.Combat.FailedDodgeDamageMultiplier) end
					dmg = hitDmg * mult
				elseif r == "TrapSuccess" then
					if p.trapIdx then
						local tc = p.deck[p.trapIdx]
						local tsp = Cards.Species[tc.species]
						trapUsed = true
						stylePts(p, B.Style.PerfectPoints)
						hitEnemy(b, p, { kind = "trap", atk = totalAtk(p), power = 150, element = tsp.element, posture = 14 })
					else outcome = "Hit" dmg = hitDmg end
				elseif r == "Parry" then
					p.stats.parries += 1
					p.streak += 1
					local gain = B.Combat.ParryAPGain
					if has(p, "apito") and not p.parryUsed then p.parryUsed = true gain += 2 end
					addAP(p, gain)
					p.overdrive = math.min(B.Combat.OverdriveMax, p.overdrive + B.Combat.OverdrivePerParry)
					stylePts(p, B.Style.ParryPoints)
					b.parryDelta[#b.parryDelta + 1] = presses
					hitEnemy(b, p, { kind = "parry", atk = 0, power = 0, posture = B.Combat.ParryPosture })
					if emitParry then emitParry(p.player, b.id, false) end
					local slot = Data.slot(p.player) if slot then slot.stats.parries += 1 end
				elseif r == "PerfectDodge" then
					p.stats.perfect += 1
					p.perfectDodges += 1
					if p.perfectDodges % B.Combat.PerfectDodgesPerAP == 0 then addAP(p, 1) end
					local post = Mods.apply("perfectDodgePosture", p.sources, p, B.Combat.PerfectDodgePosture)
					stylePts(p, B.Style.PerfectPoints)
					hitEnemy(b, p, { kind = "dodge", atk = 0, power = 0, posture = post })
				elseif r == "Dodge" then
					-- sem dano, sem ganho
				end
				if dmg > 0 then
					-- a Defesa da Vanguarda protege o Treinador: é o papel do Tanque
					local front = vanguard(p)
					dmg = dmg * (100 / (100 + p.def + (if front and not front.fallen then front.def else 0)))
					if p.muralha > 0 then dmg *= 0.6 end
					dmg = Mods.apply("damageTaken", p.sources, p, dmg)
					dmg = math.max(1, math.floor(dmg + 0.5))
					if p.shield > 0 then local a = math.min(p.shield, dmg) p.shield -= a dmg -= a end
					if dmg <= 0 then table.insert(resultsOut, outcome) continue end -- o escudo segurou tudo: não conta como golpe levado
					p.hp = math.max(0, p.hp - dmg)
					p.stats.hitsTaken += 1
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
							if nxt then p.vi = nxt if has(p, "mao_amiga") and present(b) == 1 then addAP(p, 2) end fx(b, { type = "swap", userId = p.userId, species = p.deck[nxt].species }) end
						end
					end
					if e.elite == "Thirsty" and not drank[i] then drank[i] = true e.hp = math.min(e.maxHp, e.hp + math.floor(e.maxHp * B.Elite.ThirstHeal)) end
					fx(b, { type = "damage", target = p.userId, amount = dmg, hitIndex = i })
					if p.hp <= 0 then downParticipant(b, p) break end
				end
				table.insert(resultsOut, outcome)
			end
			if trapUsed then p.trapIdx = nil end
			if not p.downed and J.earnsCounter(results) then
				local n = #results
				local fullTrap = false
				table.insert(counters, { p = p, n = n })
				p.stats.counters += 1
			end
			Router.send("CombatDefenseResult", p.player, { battleId = b.id, nonce = b.nonce, results = resultsOut })
		end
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
	for _, p in b.participants do p.hurtNext = false end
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
	local combo = pickCombo(b)
	local seed = Pat.build(combo)
	b.seed = seed
	b.nonce = HttpService:GenerateGUID(false)
	b.reports = {}
	b.reportsUsed = {}
	b.enemyStart = now()
	b.deadlineAt = now() + (seed.durationMs + B.Defense.NetworkGraceMs) / 1000
	for _, p in b.participants do
		if not p.downed and not p.gone then
			Router.send("CombatEnemyPatternSeed", p.player, { battleId = b.id, nonce = b.nonce, turn = b.turn, hits = seed.hits, durationMs = seed.durationMs, windows = { ParryWindowMs = p.timing.ParryWindowMs, DodgeWindowMs = p.timing.DodgeWindowMs, TriesPerHit = p.timing.TriesPerHit, LateGraceMs = B.Defense.LateGraceMs }, canTrap = p.trapIdx ~= nil })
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
	local ok, why = Pat.validateReport(b.seed, b.nonce, b.turn, d, elapsed, b.reportsUsed[p.userId] == true, p.trapIdx ~= nil)
	if not ok then
		p.rejected = (p.rejected or 0) + 1
		warn(("[Combat] relatório recusado de %s: %s"):format(player.Name, why))
		return
	end
	b.reportsUsed[p.userId] = true
	b.reports[p.userId] = { presses = d.presses }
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
local function grant(b: any, p: any, result: string)
	local slot = Data.slot(p.player)
	if not slot then return end
	local e = b.enemy
	local rankIdx = CM.rankIndex(p.style)
	-- a rodada em que a luta acabou no meio conta para quem já agiu e não pesa contra quem ainda ia escolher
	local acted, turns = p.actedTurns, b.turn - (p.fallenTurns or 0) -- rodada em que estava caído não pesa contra
	if b.countedTurn ~= b.turn then
		if p.mainDone and p.manual then acted += 1 elseif not p.mainDone then turns -= 1 end
	end
	local fracActed = if turns <= 0 then (if p.away then 0 else 1) else acted / turns
	local eligible = fracActed >= B.Coop.MinActedFraction or #b.participants == 1
	local info = { xp = 0, gold = 0, seals = 0, drop = nil, eligible = eligible, rank = CM.rankOf(p.style) }
	if not eligible then return info end
	local sc = CM.levelScale(e.level)
	-- Memória do Dia: o prêmio dela é fixo e sai do DailyService. Aqui ela paga como criatura comum, sem carta nem vitória de Boss
	local boss = e.isBoss and not b.spec.daily
	-- quem só veio ajudar num Boss que ainda não podia enfrentar leva XP, ouro e 1 Selo, sem a carta
	local own = boss and p.couldFace
	local xp = if boss then e.def.rewards.xp else math.floor(B.Economy.XPPerMob * sc * (if e.elite then B.Elite.XP else 1))
	local gold = if boss then e.def.rewards.gold else B.Economy.GoldPerMob
	if e.elite then gold *= B.Elite.GoldMultiplier info.seals += B.Elite.BonusSeals end
	if result == "Captured" then xp = math.floor(xp * 0.6) end
	local bond = (B.Coop.BondBonus :: any)[math.min(#b.participants, 4)] or 0
	local run = b.streak or 0 -- Sequência: criatura mais brava paga mais
	xp = math.floor(xp * (1 + (rankIdx - 1) * B.Style.XPBonusPerRank) * (1 + bond) * (1 + B.Streak.XP * run))
	gold = math.floor(gold * (1 + bond) * (1 + B.Streak.Gold * run))
	if not e.isBoss and not b.spec.tutorial and slot.trainer.level >= B.Streak.FromLevel then slot.stats.streak = math.min(B.Streak.Max, (slot.stats.streak or 0) + 1) info.streak = slot.stats.streak end
	if boss then info.seals += if own then e.def.rewards.seal else 1 end
	local gm = if Registry.ShopService then Registry.ShopService.gainsMult(p.player) else 1
	xp = math.floor(xp * gm) gold = math.floor(gold * gm)
	info.xp, info.gold = xp, gold
	slot.gold += gold
	slot.seals += info.seals
	slot.stats.wins += 1
	if own then
		slot.stats.bossWins[e.bossId] = (slot.stats.bossWins[e.bossId] or 0) + 1
		slot.stats.bossLosses[e.bossId] = nil
		if e.def.drop and not (function() for _, c in slot.cards do if c.species == e.def.drop then return true end end return false end)() then
			local card = Data.newCard(e.def.drop, { origin = "boss" })
			if Data.addCard(p.player, card, "boss", true) then info.drop = card.species info.dropSync = card.sync end
		end
	end
	slot.album.seen[e.species] = true
	-- Sync por uso: a carta da Vanguarda ganha afinidade
	local v = vanguard(p)
	if v then local c = slot.cards[v.uuid] if c and c.affinity < B.SyncRate.MaxAffinityBonus then c.affinity += 1 end end
	local lv, nx, ups = CM.addXP(slot.trainer.level, slot.trainer.xp, xp)
	slot.trainer.level, slot.trainer.xp = lv, nx
	info.levelUps = ups
	info.level = lv
	Data.touch(p.player)
	return info
end

local streakOf: (any) -> number
finish = function(b: any, result: string, extra: any?)
	if b.done then return end
	b.done = true
	b.phase = "done"
	b.phaseToken += 1
	local won = result == "Victory" or result == "Captured" -- "Abandoned" não é vitória
	local rewards = {}
	local mine: { [number]: string } = {} -- resultado de cada um: quem capturou vê captura, os outros vêem vitória
	b.eligible = {}
	for _, p in b.participants do
		if not p.gone then
			local info: any = {}
			local cap = b.captured and b.captured[p.userId]
			mine[p.userId] = if not won then result elseif cap then "Captured" else "Victory"
			if won then
				info = grant(b, p, mine[p.userId]) or {}
				b.eligible[p.userId] = info.eligible == true
				if cap then info.captured = cap.species info.sync = cap.sync info.shiny = cap.shiny info.uuid = cap.uuid end
				if info.eligible and b.spec.prizeFor then info.prize = b.spec.prizeFor[p.userId] end -- Memória do Dia: quem ainda não recebeu hoje
			end
			rewards[p.userId] = info
			if result == "Defeat" and b.enemy.isBoss and not b.spec.daily then
				local sl = Data.slot(p.player)
				if sl then
					sl.stats.bossLosses[b.enemy.bossId] = math.min(B.Combat.GritMax, (sl.stats.bossLosses[b.enemy.bossId] or 0) + 1)
					info.grit = sl.stats.bossLosses[b.enemy.bossId]
					Data.touch(p.player)
				end
			end
			if not won and not b.enemy.isBoss then local sl = Data.slot(p.player) if sl then info.streakLost = sl.stats.streak or 0 sl.stats.streak = 0 Data.touch(p.player) end end
			-- óleo da fogueira: vale 3 lutas em que foi usado
			local slot = Data.slot(p.player)
			if p.oilUsed and slot and slot.campfire.oils[p.oilUsed] then
				local left = slot.campfire.oils[p.oilUsed] - 1
				slot.campfire.oils[p.oilUsed] = if left > 0 then left else nil
				info.oilLeft = math.max(0, left)
				Data.touch(p.player)
			end
			-- auditoria de precisão
			local au = audit[p.player]
			if au and au.n >= B.ParryAudit.MinSamples then
				local mean = au.sum / au.n
				local sd = math.sqrt(math.max(0, au.sq / au.n - mean * mean))
				if sd < B.ParryAudit.SuspiciousStdDevMs then p.player:SetAttribute("ParryAuditFlag", true) end
			end
		end
	end
	for _, p in b.participants do
		if p.player.Parent then
			local slot = Data.slot(p.player)
			-- perdeu para um Chefe do mapa: o Frasco volta ao que era, e a revanche pode ser na hora
			local again = result == "Defeat" and b.spec.retry == true
			if slot then slot.campfire.flask = if again then p.flaskStart else p.flask end
			Router.send("CombatEnded", p.player, { battleId = b.id, result = mine[p.userId] or result, win = won, daily = b.spec.daily == true, retry = again, bossId = b.enemy.bossId, rewards = rewards[p.userId], rank = CM.rankOf(p.style), boss = b.enemy.isBoss, species = b.enemy.species, name = b.enemy.name })
			byPlayer[p.player] = nil
			p.player:SetAttribute("InBattle", nil)
		end
	end
	if emitEnded then
		for _, p in b.participants do if p.player.Parent then emitEnded(p.player, b.id, if won then "Victory" else "Defeat", CM.rankOf(p.style)) end end
	end
	if b.enemy.isBoss and won and not b.spec.daily and emitBoss then
		for _, p in b.participants do if p.player.Parent then emitBoss(p.player, b.enemy.bossId, {}, CM.rankOf(p.style)) end end
	end
	local arena = Registry.Arena
	if arena and arena.exit then pcall(arena.exit, b) end
	battles[b.id] = nil
	if b.onEnd then pcall(b.onEnd, result, b) end
end

-- ===== API =====
-- quantas vitórias seguidas no mapa contam para esta pessoa
streakOf = function(p: any): number
	local slot = Data.slot(p.player)
	return if slot and slot.trainer.level >= B.Streak.FromLevel then math.min(B.Streak.Max, slot.stats.streak or 0) else 0
end
-- medido na entrada: subir de nível no meio da luta não muda quem podia enfrentar o Boss
local function markCouldFace(b: any, p: any)
	local slot = Data.slot(p.player)
	p.styleGain = if b.enemy.isBoss then 1 else B.Style.CommonGain -- luta curta: o Estilo sobe mais depressa
	p.couldFace = b.enemy.isBoss ~= true or (slot ~= nil and (Enemies.canFace(b.enemy.bossId, slot.trainer.level, slot.stats.bossWins)))
	-- Garra: cada derrota para este Chefe dá mais vida na próxima tentativa; some quando ele cai
	if b.enemy.isBoss and not b.spec.daily and slot then
		p.grit = math.min(B.Combat.GritMax, slot.stats.bossLosses[b.enemy.bossId] or 0)
		p.maxHp = math.floor(p.maxHp * (1 + B.Combat.GritHP * p.grit))
		p.hp = p.maxHp
	end
end
function C.begin(players: { Player }, spec: any): any?
	if not require(RS.Shared.Configs.Flags).isOn("Combat") then return nil end
	if #players == 0 or #players > B.Coop.MaxPlayers then return nil end
	for _, pl in players do if byPlayer[pl] or not Data.slot(pl) then return nil end end
	local b: any = {
		id = HttpService:GenerateGUID(false), kind = spec.kind, participants = {}, byUser = {}, turn = 0, phase = "start", phaseToken = 0, done = false,
		firstStrike = spec.firstStrike == true, parryDelta = {}, onEnd = spec.onEnd, spec = spec, scaledFor = #players,
	}
	for _, pl in players do
		local p = buildParticipant(pl, #players)
		if not p then return nil end
		table.insert(b.participants, p)
		b.byUser[p.userId] = p
	end
	b.enemy = buildEnemy(spec, #players)
	for _, p in b.participants do
		weakKnownFor(b, p)
		markCouldFace(b, p)
		byPlayer[p.player] = b
		p.player:SetAttribute("InBattle", b.id)
		local slot = Data.slot(p.player)
		if slot then slot.album.seen[b.enemy.species] = true end
	end
	b.streak = 0
	if not b.enemy.isBoss and not spec.tutorial then
		b.streak = B.Streak.Max
		for _, p in b.participants do b.streak = math.min(b.streak, streakOf(p)) end
		b.enemy.hit *= 1 + B.Streak.Hit * b.streak
	end
	battles[b.id] = b
	local arena = Registry.Arena
	if arena and arena.enter then pcall(arena.enter, b, spec) end
	if emitStarted then for _, p in b.participants do emitStarted(p.player, b.id, b.enemy.species) end end
	for _, p in b.participants do
		Router.send("CombatStarted", p.player, { battleId = b.id, arena = b.arenaInfo, enemy = { name = b.enemy.name, species = b.enemy.species, isBoss = b.enemy.isBoss, element = b.enemy.element, elite = b.enemy.elite, scale = b.enemy.scale, level = b.enemy.level } })
	end
	task.delay(1.2, function() if not b.done then beginPlayerPhase(b) end end)
	return b
end

function C.join(player: Player, b: any): boolean
	if b.done or b.turn > B.Coop.JoinUntilTurn or #b.participants >= B.Coop.MaxPlayers or byPlayer[player] then return false end
	local p = buildParticipant(player, #b.participants + 1)
	if not p then return false end
	table.insert(b.participants, p)
	b.byUser[p.userId] = p
	byPlayer[player] = b
	player:SetAttribute("InBattle", b.id)
	markCouldFace(b, p)
	rescaleEnemy(b) -- mantém a fração de vida e de Postura
	local e = b.enemy
	local arena = Registry.Arena
	if arena and arena.join then pcall(arena.join, b, player) end
	Router.send("CombatStarted", player, { battleId = b.id, arena = b.arenaInfo, enemy = { name = e.name, species = e.species, isBoss = e.isBoss, element = e.element, elite = e.elite, scale = e.scale, level = e.level } })
	push(b)
	return true
end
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
	Players.PlayerRemoving:Connect(function(pl) C.leave(pl) audit[pl] = nil end)
end
-- Quem sai do jogo no meio da luta
function C.leave(pl: Player)
	local b = byPlayer[pl]
	if not b then return end
	local p = b.byUser[pl.UserId]
	if p then p.gone = true p.downed = true p.mainDone = true p.qte = nil end
	byPlayer[pl] = nil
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
