--!strict
-- Regras das lutas do mural de Procurados (Configs/Wanted) e dos passos da Jornada (Configs/Steps.Fights). A luta (Plugins/CombatService) só chama os ganchos daqui, sem saber qual é o cartaz.
-- Também os duelos da Liga (Configs/League) e das Provas do Bento (Configs/Trials), todos por R.duelo.
-- O estado mora em b.tw. Gancho que falhar avisa no registro e a luta segue como uma luta comum.
-- Ganchos: start(b) · turn(b) começo da vez da pessoa · acted(b, p, o que fez) · hit(b, p, ctx, dano) antes de conferir a Postura · parry(b, p)
-- over(b) fim da vez, true = foi embora · skip(b) true = não ataca · combo(b, golpes) · dealt(b)/taken(b) vezes de dano na criatura e na pessoa
-- down(b) vida em 0: a próxima criatura, se a luta continua · foes(b) as que esperam fora (para a vida delas acompanhar o grupo) · info(b) o que a tela vê
-- seal(b) true = o Selo pode ser usado agora (sem este gancho, não pode)
local RS = game:GetService("ReplicatedStorage")
local Wanted = require(RS.Shared.Configs.Wanted)
local Steps = require(RS.Shared.Configs.Steps)
local Pattern = require(RS.Shared.Logic.Pattern)
local Cards = require(RS.Shared.Configs.Cards)
local League = require(RS.Shared.Configs.League)
local Trials = require(RS.Shared.Configs.Trials)
local B = require(RS.Shared.Configs.BalanceConfig)
local T = {}
type Hooks = { [string]: (...any) -> any }
local R: { [string]: Hooks } = {}
T.Rules = R

local function tell(b: any, what: string, more: any?)
	local ev = more or {}
	ev.type, ev.id, ev.what = "twist", b.tw.id, what
	b.tw.emit(ev)
end
-- as cenas curtas: a rodada só fecha depois da pose
local function wait(b: any, secs: number) b.sealUntil = math.max(b.sealUntil or 0, os.clock()) + secs end
local function setElement(e: any, el: string)
	e.element = el
	for from, target in B.Elements.StrongAgainst :: any do if target == el then e.weak = from end end
end
local function front(p: any): any? local c = p.deck[p.vi] return if c and not c.fallen then c else nil end

-- ===== Brasinha, o Terrível: três poses e um tombo =====
R.brasao = {
	start = function(b) b.tw.form = 1 end,
	hit = function(b)
		local e, tw, n = b.enemy, b.tw, b.tw.num
		local frac = e.hp / e.maxHp
		local form = if frac <= n.third then 3 elseif frac <= n.second then 2 else 1
		if e.hp <= 0 or form <= tw.form then return end
		tw.form = form
		tell(b, "form", { n = form })
		wait(b, n.scene)
		if form == 3 then
			-- tropeçou na própria pose: se já estava no chão, fica mais um pouco
			if e.broken then e.breakSkips = math.max(e.breakSkips, B.Combat.BreakTurns) else e.posture = 0 end
		end
	end,
	taken = function(b) return if b.tw.form >= 2 then b.tw.num.rage else 1 end,
	down = function(b) b.tw.form = 4 tell(b, "form", { n = 4 }) return nil end,
	info = function(b) return { form = b.tw.form } end,
}

-- ===== Pinga e Ping: trocam a cada rodada, e uma levanta a outra =====
local function twinLeft(b: any, e: any): number? return if e.fellAt then math.clamp(e.fellAt + b.tw.num.rise + 1 - b.turn, 0, b.tw.num.rise) else nil end
R.gemeas = {
	start = function(b)
		local a = b.enemy
		local z = table.clone(a)
		b.tw.pair = { a, z }
	end,
	turn = function(b)
		if b.turn < 2 then return end
		local pair = b.tw.pair
		local on = if b.enemy == pair[1] then 1 else 2
		local other = pair[3 - on]
		if other.hp <= 0 then
			if twinLeft(b, other) :: number > 0 then return end
			other.fellAt = nil
			other.falls = (other.falls or 0) + 1
			other.hp = math.max(1, math.floor(other.maxHp * b.tw.num.back ^ other.falls)) -- cada vez mais cansada: a luta tem fim
			other.posture, other.broken, other.breakSkips, other.status = other.maxPosture, false, 0, nil
			tell(b, "rise", { n = 3 - on })
			return
		end
		if b.enemy.broken then return end -- com a Postura quebrada ela não sai do lugar
		b.enemy = other
		tell(b, "swap", { n = 3 - on })
	end,
	down = function(b)
		local pair = b.tw.pair
		local other = if b.enemy == pair[1] then pair[2] else pair[1]
		if other.hp <= 0 then return nil end
		b.enemy.fellAt = b.turn
		return other
	end,
	foes = function(b) return b.tw.pair end,
	info = function(b)
		local out = {}
		for i, e in b.tw.pair do out[i] = { hp = e.hp, maxHp = e.maxHp, on = e == b.enemy, rise = twinLeft(b, e) } end
		return { twins = out }
	end,
}

-- ===== Pedraio Soneca: dorme, acorda de mau humor, dorme de novo =====
R.dorminhoco = {
	start = function(b) b.tw.asleep, b.tw.left = true, b.tw.num.first end,
	turn = function(b)
		local tw, n = b.tw, b.tw.num
		if b.turn < 2 or b.enemy.broken then return end -- com a Postura quebrada o relógio dele para
		tw.left -= 1
		if tw.left > 0 then return end
		tw.asleep = not tw.asleep
		tw.left = if tw.asleep then n.nap else n.awake
		tell(b, if tw.asleep then "sleep" else "wake")
	end,
	skip = function(b) if b.tw.asleep then tell(b, "snore") end return b.tw.asleep end,
	info = function(b) return { asleep = b.tw.asleep, left = b.tw.left } end,
}

-- ===== Zunido Atrasado: tem hora marcada =====
R.atrasado = {
	turn = function(b) if b.turn > 1 then tell(b, "tick", { left = b.tw.num.turns - b.turn + 1 }) end end,
	over = function(b)
		if b.turn < b.tw.num.turns then return false end
		tell(b, "leave")
		return true
	end,
	info = function(b) return { left = math.max(0, b.tw.num.turns - math.max(1, b.turn) + 1) } end,
}

-- ===== Fagulha Apaga-Luz: um Parry acende até o fim da próxima vez da pessoa =====
R.escuro = {
	start = function(b) b.tw.lit = false end,
	parry = function(b) if not b.tw.lit then b.tw.lit = true tell(b, "lit") end end,
	over = function(b) if b.tw.lit then b.tw.lit = false tell(b, "dark") end return false end,
	dealt = function(b) return if b.tw.lit then b.tw.num.lit else b.tw.num.dark end,
	info = function(b) return { lit = b.tw.lit } end,
}

-- ===== Pluma de Chumbo: um golpe só, com aviso comprido =====
R.chumbo = {
	combo = function(b) return { { gap = 700, kind = "Delayed", delay = b.tw.num.hold } } end,
	-- a Postura de uma pessoa: em grupo ela cresce, e cada Parry continua tirando o mesmo tanto
	parry = function(b)
		local e = b.enemy
		local n = math.ceil(e.tier.Posture * b.tw.num.crack)
		e.posture = math.max(0, e.posture - n)
		tell(b, "crack", { amount = n })
	end,
	info = function(b) return { crack = b.tw.num.crack * b.enemy.tier.Posture / b.enemy.maxPosture } end, -- parte da barra de agora: em grupo a Postura é maior
}

-- ===== Geodo Espelhado: vira o que bateu nele =====
R.espelho = {
	start = function(b) b.enemy.mask = true end, -- mask: a fraqueza muda, então aparece sempre e não ensina a do Álbum
	hit = function(b, _, ctx, dmg)
		if not ctx.element or dmg <= 0 or ctx.element == b.enemy.element then return end
		setElement(b.enemy, ctx.element)
		tell(b, "mirror", { element = ctx.element })
	end,
	info = function(b) return { element = b.enemy.element } end,
}

-- ===== Você?: repete a ação que mais marcou a última vez de quem agiu por último =====
local LOUD = { basic = 1, tech = 2, aim = 3, flask = 4, overdrive = 5 } -- Mira e Frasco não fecham a vez: sem esta ordem nunca seriam copiados
local MOVES = {
	basic = { { gap = 700, kind = "Normal" }, { gap = 750, kind = "Normal" } },
	tech = { { gap = 700, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 850, kind = "Special" } },
	flask = { { gap = 700, kind = "Normal" } },
	aim = { { gap = 700, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 420 } },
	overdrive = { { gap = 700, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 800, kind = "Normal" } },
} :: { [string]: { any } }
local function dressAs(b: any, p: any)
	b.tw.face = p.userId
	local c = front(p)
	if c then setElement(b.enemy, Cards.Species[c.species].element) end
end
R.voce = {
	start = function(b)
		local p = b.participants[1]
		local c = front(p)
		b.enemy.mask, b.enemy.hasSpecial = true, true
		b.enemy.prize = b.enemy.species -- a carta que ela deixa cair é a do cartaz: com uma Mítica na frente, sairiam Míticas sem fim
		if c then b.enemy.species = c.species end
		dressAs(b, p)
	end,
	acted = function(b, p, kind)
		local k = if LOUD[kind] then kind else "basic"
		local mine = p.copied
		if not mine or mine.turn ~= b.turn then mine = { turn = b.turn, kind = k } p.copied = mine
		elseif LOUD[k] > LOUD[mine.kind] then mine.kind = k end
		b.tw.copy = mine.kind
		dressAs(b, p)
	end,
	combo = function(b)
		local e = b.enemy
		local k = b.tw.copy or "basic"
		if k == "flask" and e.hp < e.maxHp then
			local amt = math.min(e.maxHp - e.hp, math.floor(e.maxHp * b.tw.num.heal))
			e.hp += amt
			tell(b, "heal", { amount = amt })
		end
		tell(b, "copy", { copy = k })
		return MOVES[k]
	end,
	info = function(b) return { copy = b.tw.copy, face = b.tw.face, element = b.enemy.element } end,
}

-- ===== Dona Cida em cima do muro: chá nas rodadas certas, açúcar em todo Parry =====
R.cha = {
	start = function(b) b.tw.weak, b.tw.struck, b.tw.cups = false, false, 0 end,
	turn = function(b)
		local tw, n, e = b.tw, b.tw.num, b.enemy
		if tw.struck then tw.weak, tw.struck = false, false end
		if not table.find(n.turns, b.turn) then return end
		tw.weak = true -- vale para o próximo ataque, mesmo que ela perca uma vez no chão
		tw.cups += 1
		local lost = if e.broken then 0 else math.min(e.posture, n.posture)
		e.posture -= lost -- em zero, o próximo toque quebra
		tell(b, "tea", { amount = lost, n = tw.cups })
	end,
	combo = function(b) b.tw.struck = true return nil end,
	taken = function(b) return if b.tw.weak then b.tw.num.weak else 1 end,
	parry = function(b, p)
		local e = b.enemy
		local n = math.min(e.hp, b.tw.num.sugar)
		if n <= 0 then return end
		e.hp -= n
		p.damageDealt += n
		tell(b, "sugar", { amount = n, userId = p.userId })
	end,
	seal = function() return true end,
	info = function(b)
		local nxt = nil
		for _, t in b.tw.num.turns do if t > b.turn then nxt = t - b.turn break end end
		return { weak = b.tw.weak, cups = b.tw.cups, next = nxt }
	end,
}

-- ===== Três embaixo da árvore: uma atrás da outra =====
R.fila = {
	start = function(b)
		local tw, n = b.tw, b.tw.num
		tw.at, tw.line = 1, { b.enemy }
		for i = 2, #n.species do tw.line[i] = tw.build(n.species[i]) end
		for i, e in tw.line do
			local k = n.hps[i]
			e.baseHp *= k
			e.maxHp = math.max(1, math.floor(e.maxHp * k))
			e.hp = math.max(1, math.floor(e.maxHp * math.clamp(b.spec.foeHp or 1, 0.05, 1))) -- as três cansam juntas (Steps.Mercy)
		end
	end,
	turn = function(b) if b.turn == 1 then tell(b, "foe", { at = 1, left = #b.tw.line }) end end,
	-- a Postura gasta passa para a próxima; quebrada, não: ela chega inteira
	down = function(b)
		local tw, e = b.tw, b.enemy
		local nxt = tw.line[tw.at + 1]
		if not nxt then return nil end
		if not e.broken and e.posture > 0 then nxt.posture = math.max(1, math.floor(nxt.maxPosture * e.posture / e.maxPosture)) end
		tw.at += 1
		tell(b, "foe", { at = tw.at, left = #tw.line - tw.at + 1 })
		return nxt
	end,
	foes = function(b)
		local out = {}
		for i = b.tw.at, #b.tw.line do table.insert(out, b.tw.line[i]) end
		return out
	end,
	seal = function(b) return b.tw.at >= #b.tw.line end, -- prender antes acabaria a luta com duas de fora
	info = function(b)
		local line = {}
		for i, e in b.tw.line do line[i] = e.species end
		return { at = b.tw.at, left = #b.tw.line - b.tw.at + 1, line = line }
	end,
}

-- ===== Zunido do catavento: tudo mais depressa e mais fraco =====
R.pressa = {
	combo = function(b, combo)
		local k, D = b.tw.num.speed, B.Defense
		local out = {}
		for i, h in combo do
			local c = table.clone(h)
			c.gap = math.max(D.MinHitSpacingMs, math.floor(h.gap * k))
			c.delay = math.max(D.MinTelegraphMs, math.floor((Pattern.TELEGRAPH + (h.delay or 0)) * k)) - Pattern.TELEGRAPH
			if h.fake then c.fake = math.floor(h.fake * k) end
			out[i] = c
		end
		tell(b, "rush")
		return out
	end,
	taken = function(b) return b.tw.num.hurt end,
	seal = function() return true end,
	info = function() return {} end,
}

-- ===== Duelo (Liga do Vale e Provas do Bento): o time inimigo entra um de cada vez e não há Selo =====
-- spec.team = { { species, elite? } }, spec.hps = vida de cada um, spec.manias = a regra de cada bicho (a Campeã). count = o que a pessoa fez (estrelas das Provas)
local function mania(b: any, i: number)
	local r = b.spec.manias[i] or nil
	b.rule = r
	local e = b.tw.line[i]
	e.shieldFrac = e.mod.shield or (r and r.shield) or 0
	e.shieldMax = math.floor(e.maxHp * e.shieldFrac)
	e.shield = e.shieldMax
end
R.duelo = {
	start = function(b)
		local tw, spec = b.tw, b.spec
		tw.at, tw.line = 1, { b.enemy }
		tw.count = { basic = 0, aim = 0, flask = 0, swap = 0, tech = 0, overdrive = 0, domain = 0, sameElement = 0, breaks = 0, reactions = 0 }
		local team = spec.team or {}
		for i = 2, #team do tw.line[i] = tw.build(team[i].species, team[i].elite) end
		local k = spec.hps or 1
		for _, e in tw.line do
			e.baseHp *= k
			e.maxHp = math.max(1, math.floor(e.maxHp * k))
			e.hp = e.maxHp
			if e.shieldMax > 0 then e.shieldMax = math.floor(e.maxHp * e.shieldFrac) e.shield = e.shieldMax end
		end
		if spec.manias then mania(b, 1) end
	end,
	turn = function(b) if b.turn == 1 then tell(b, "foe", { at = 1, left = #b.tw.line }) end end,
	acted = function(b, _, kind) local c = b.tw.count if c[kind] then c[kind] += 1 end end,
	hit = function(b, _, ctx, dmg)
		local e, c = b.enemy, b.tw.count
		if ctx.kind == "domain" then c.domain += 1 end
		if ctx.reaction then c.reactions += 1 end
		if dmg > 0 and ctx.element == e.element then c.sameElement += 1 end
		if e.posture <= 0 and not e.broken and e.hp > 0 then c.breaks += 1 end
	end,
	-- a Postura gasta passa para o próximo, como na fila da árvore
	down = function(b)
		local tw, e = b.tw, b.enemy
		local nxt = tw.line[tw.at + 1]
		if not nxt then return nil end
		if not e.broken and e.posture > 0 then nxt.posture = math.max(1, math.floor(nxt.maxPosture * e.posture / e.maxPosture)) end
		tw.at += 1
		if b.spec.manias then mania(b, tw.at) end
		tell(b, "foe", { at = tw.at, left = #tw.line - tw.at + 1, mania = b.spec.manias and b.rule and b.rule.name or nil })
		return nxt
	end,
	foes = function(b)
		local out = {}
		for i = b.tw.at, #b.tw.line do table.insert(out, b.tw.line[i]) end
		return out
	end,
	info = function(b)
		local line = {}
		for i, e in b.tw.line do line[i] = e.species end
		return { at = b.tw.at, left = #b.tw.line - b.tw.at + 1, line = line, golden = b.spec.duel and b.spec.duel.golden or nil, mania = b.spec.manias and b.rule and b.rule.name or nil }
	end,
}
for id in League.Fights do R[id] = R.duelo end
for id in Trials.Fights do R[id] = R.duelo end

-- ===== O que a luta usa =====
local said: { [string]: boolean } = {}
-- chama um gancho sem deixar um erro parar a luta. Sem gancho, ou com erro, devolve nil
function T.run(hook: string, b: any, ...: any): any
	local tw = b.tw
	local fn = tw and R[tw.id][hook]
	if not fn then return nil end
	local ok, out = pcall(fn, b, ...)
	if ok then return out end
	local key = tw.id .. "." .. hook
	if not said[key] then said[key] = true warn("[Twists] " .. key .. ": " .. tostring(out)) end
	return nil
end
-- vezes de dano: dealt = na criatura; taken = na pessoa
function T.mult(hook: string, b: any): number
	local m = T.run(hook, b)
	return if type(m) == "number" and m == m and m >= 0 then m else 1
end
function T.combo(b: any, combo: any): any
	local c = T.run("combo", b, combo)
	return if type(c) == "table" and #c > 0 then c else combo
end
-- a luta começou: vida, golpe e nome do cartaz. Regra que não existe = luta comum. build(espécie) faz outra criatura do mesmo nível
function T.open(b: any, id: any, emit: (any) -> (), build: ((string, string?) -> any)?)
	if type(id) == "string" and (League.Fights[id] or Trials.Fights[id]) then
		b.tw = { id = id, num = { fall = 1.15, enter = 0.85 }, emit = emit, build = build, duel = true }
		T.run("start", b)
		return
	end
	local num = b.spec and b.spec.twistNum -- Prova de Patente: a regra de um passo ou cartaz, com os números dela (Configs/Renown)
	local w = if not num and type(id) == "string" then Wanted.Posters[id] else nil
	local step = num or (if type(id) == "string" and not w then Steps.Fights[id] else nil)
	if step and R[id] then
		b.tw = { id = id, num = step, emit = emit, build = build, step = true }
		local e, k = b.enemy, step.hp or 1
		e.baseHp *= k
		e.maxHp = math.floor(e.maxHp * k)
		e.hp = math.max(1, math.floor(e.hp * k))
		T.run("start", b)
		return
	end
	if not w or not R[w.id] then return end
	local n = (Wanted.Num :: any)[w.id]
	b.tw = { id = w.id, num = n, emit = emit }
	local e = b.enemy
	e.name = w.name
	e.baseHp *= n.hp
	e.maxHp = math.floor(e.maxHp * n.hp)
	e.hp = math.max(1, math.floor(e.hp * n.hp))
	e.hit *= n.hit
	if e.shieldFrac > 0 then e.shieldMax = math.floor(e.maxHp * e.shieldFrac) e.shield = e.shieldMax end -- a Casca Dura do Poço vale sobre a vida do cartaz
	T.run("start", b)
end
-- o pedaço do retrato: { id, ... }. nil em luta comum
function T.info(b: any): any?
	if not b.tw then return nil end
	local out = T.run("info", b)
	if type(out) ~= "table" then out = {} end
	out.id = b.tw.id
	if b.spec and b.spec.trial then out.trial = true end
	return out
end
return T
