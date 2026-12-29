--!strict
-- Esquema versionado do save. AccountData nunca é apagado por wipe; SlotData é o personagem.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local Cards = require(script.Parent.Parent.Configs.Cards)
local Gear = require(script.Parent.Parent.Configs.Gear)
local Keepsakes = require(script.Parent.Parent.Configs.Keepsakes)
local Steps = require(script.Parent.Parent.Configs.Steps)
local Trials = require(script.Parent.Parent.Configs.Trials)
local S = {}
S.VERSION = 3

export type CardInstance = {
	uuid: string, species: string, sync: number, affinity: number, fusion: number, shiny: boolean,
	xp: number, focusPoints: number, focusNodes: { string }, origin: string, paidOrigin: boolean, obtainedAt: number,
	focus: { [string]: string }?, relic: string?, -- relic = passiva de relíquia aprendida que esta carta carrega
}
export type GearInstance = { id: string, kind: string, obtainedAt: number, origin: string } -- kind: "weapon" | "relic"
export type SlotData = {
	id: string, name: string, createdAt: number, mode: string,
	trainer: { level: number, xp: number, talents: { string }, talentRolls: { string }, talentOffers: { [string]: { string } }, weapon: string, weaponLevels: { [string]: number }, relics: { string }, relicUse: { [string]: number }, appearance: { body: number, hair: number, outfit: number, skin: number, hairColor: number }, past: string, attrs: { [string]: number } },
	gold: number, seals: number, gear: { [string]: GearInstance },
	-- materials = guardado; pouch = na bolsa, ainda sem guardar; pouchRisk = perdeu a última luta: se começar outra coisa sem tentar de novo, a bolsa se perde
	materials: { [string]: number }, pouch: { [string]: number }, pouchRisk: boolean, look: { title: string?, frame: string? }, cards: { [string]: CardInstance }, parked: { [string]: CardInstance },
	deck: { string }, vanguard: string?, album: { seen: { [string]: boolean }, weakness: { [string]: boolean }, tracked: string?, captured: { [string]: number }, goals: { [string]: boolean } },
	-- lastFire = id da última fogueira em que descansou (W.Fires)
	campfire: { flask: number, lastFire: string?, meal: { id: string, untilTime: number }?, oils: { [string]: number }, feastDay: number?, feastUntil: number? },
	contracts: { [string]: { state: string, choices: { [string]: string }, ending: string?, doneAt: number?, lateShown: boolean?, outcome: { k: string, ok: boolean, roll: number? }? } },
	road: { seen: { [string]: boolean }, last: number }, novelty: { [string]: boolean },
	friendship: { [string]: { points: number, claimed: number, lastTalk: number, talks: number?, quest: { lv: number, n: number, base: number, told: boolean? }? } }, activeBattle: { id: string, kind: string, status: string, at: number, boss: string? }?, pendingTrades: { any },
	firstCaptureDone: boolean, tutorialDone: boolean, stats: { wins: number, streak: number, bossWins: { [string]: number }, bossLosses: { [string]: number }, parries: number, playSeconds: number, surge: number },
	-- daily.lastClaim = dia (contado de 1970) do último prêmio; scores["<dia>_<pessoas>"] = menor número de turnos
	flags: { [string]: boolean }, daily: { lastClaim: number?, scores: { [string]: number } },
	lume: number, -- chamas acesas no Lume da vila, de 0 a 3 (Logic/JourneyRules)
	keep: { have: { string }, offer: { string }, wins: number, picks: number }, -- Lembranças (Logic/KeepsakeRules)
	finds: { [string]: boolean }, -- os Achados do mapa que a pessoa já pegou (Logic/FindRules)
	wanted: { [string]: boolean }, -- os Procurados que a pessoa já capturou (Logic/WantedRules)
	steps: { [string]: number }, -- partes feitas de cada passo próprio da Jornada (Logic/StepRules)
	-- o Poço (Plugins/WellService): best = o andar mais fundo; weekBest = o desta semana (weekOf = por tamanho de grupo); got = primeiras vezes já pagas;
	-- pot = o bolo da descida em curso e at = o andar dela: se ainda estão aqui quando a pessoa entra, o servidor caiu, e o poço devolve tudo
	league: { beaten: { [string]: number }, badges: { [string]: boolean }, champion: number }, -- a Liga (Logic/LeagueRules)
	trials: { [string]: number }, -- Provas do Bento: estrelas por prova, 0 a 3
	well: { best: number, runs: number, week: number, weekBest: number, weekOf: { [string]: number }, got: { [string]: boolean }, pot: { gold: number, seals: number, mats: { [string]: number } }?, at: number? },
	tired: { [string]: number }, -- quantas vezes a criatura de um passo já cansou (Steps.Mercy); some quando o passo termina
	-- a Patente (Logic/RenownRules): rank = nome ganho (1 a 8); step = marcas já pagas; told = última Prova avisada; extra = Renome de recados; best = maior Renome já visto
	-- os Recados (Logic/NoteRules): notes = do dia; jobs = os três serviços; big = o da semana; day e week = até quando já chegou
	renown: { rank: number, step: number, told: number, extra: number, best: number, tries: number, seen: boolean, day: number, week: number, jobDraw: number, jobDay: number, jobN: number, done: number, notes: { any }, jobs: { any }, big: any? },
}
export type AccountData = {
	version: number, createdAt: number, lastSlot: string?, echoes: number, slots: { [string]: SlotData },
	-- shake: 0, 0.5 ou 1 · textScale: 1, 1.15 ou 1.3
	settings: { language: string, shake: number, reducedFlash: boolean, assisted: boolean, textScale: number, swapSides: boolean, lowFx: boolean, quietGuide: boolean, musicVolume: number, sfxVolume: number },
	purchases: { [string]: boolean }, cosmetics: { [string]: boolean }, redeemed: { [string]: boolean },
	-- by = quem trouxe esta conta; paid = o prêmio dela já saiu; given = contas que ela trouxe e já renderam; pending = prêmios esperando ela entrar
	-- came = contas que entraram pelo convite dela e ainda não renderam; gone = quantas das que renderam pediram para ser apagadas
	referrals: { by: number?, paid: boolean, given: { [string]: boolean }, pending: number, came: { [string]: boolean }, gone: number },
	analytics: { sessions: number, firstJoin: number, lastJoin: number, playSeconds: number, steps: { [string]: boolean }, parryAudit: { sd: number, n: number, at: number }? },
}

function S.newAccount(now: number): AccountData
	return {
		version = S.VERSION, createdAt = now, lastSlot = nil, echoes = 0, slots = {},
		settings = { language = "pt", shake = 1, reducedFlash = false, assisted = false, textScale = 1, swapSides = false, lowFx = false, quietGuide = false, musicVolume = 0.6, sfxVolume = 0.8 },
		purchases = {}, cosmetics = {}, redeemed = {}, referrals = { by = nil, paid = false, given = {}, pending = 0, came = {}, gone = 0 },
		analytics = { sessions = 0, firstJoin = now, lastJoin = now, playSeconds = 0, steps = {}, parryAudit = nil },
	}
end

function S.newSlot(id: string, name: string, now: number): SlotData
	return {
		id = id, name = name, createdAt = now, mode = "Journey",
		trainer = { level = 1, xp = 0, talents = {}, talentRolls = {}, talentOffers = {}, weapon = "crossbow", weaponLevels = {}, relics = {}, relicUse = {}, appearance = { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }, past = "", attrs = {} },
		gold = B.Economy.StartingGold, seals = B.Capture.StartingSeals, gear = {}, materials = {}, pouch = {}, pouchRisk = false, look = { title = nil, frame = nil }, cards = {}, parked = {},
		deck = {}, vanguard = nil, album = { seen = {}, weakness = {}, tracked = nil, captured = {}, goals = {} },
		campfire = { flask = B.Combat.FlaskCharges, lastFire = nil, meal = nil, oils = {}, feastDay = nil, feastUntil = nil },
		contracts = {}, road = { seen = {}, last = 0 }, novelty = {}, friendship = {}, activeBattle = nil, pendingTrades = {},
		works = {}, worksDay = {}, firstCaptureDone = false, tutorialDone = false, stats = { wins = 0, streak = 0, bossWins = {}, bossLosses = {}, parries = 0, playSeconds = 0, surge = 0 },
		flags = {}, daily = { lastClaim = nil, scores = {} }, lume = 0, finds = {}, wanted = {}, steps = {}, tired = {}, keep = { have = {}, offer = {}, wins = 0, picks = 0 },
		well = { best = 0, runs = 0, week = 0, weekBest = 0, weekOf = {}, got = {} },
		league = { beaten = {}, badges = {}, champion = 0 }, trials = {},
		renown = { rank = 1, step = 0, told = 0, extra = 0, best = 0, tries = 0, seen = false, day = 0, week = 0, jobDraw = 0, jobDay = 0, jobN = 0, done = 0, notes = {}, jobs = {} },
	}
end

-- listas com chave (id -> valor)
local function only(t: any, kind: string)
	for k, v in t do if type(k) ~= "string" or type(v) ~= kind then t[k] = nil elseif kind == "number" then t[k] = math.clamp(v :: any, 0, 1e12) end end
end
local function tab(x: any): any return if type(x) == "table" then x else {} end
-- Migrações: cada passo leva a versão n para n+1 e nunca apaga dado.
local migrations: { [number]: (d: any, uuid: () -> string) -> () } = {
	[1] = function(d) -- v1 -> v2: ActiveBattle presente desde sempre (os campos novos quem põe é o fillDefaults)
		for _, slot in d.slots do if slot.activeBattle == nil then slot.activeBattle = false end end
	end,
	[2] = function(d, uuid) -- v2 -> v3: armas e relíquias viram peças com UUID, tremor em 3 níveis, indicação com contas
		for _, slot in d.slots do
			if type(slot.gear) ~= "table" then
				slot.gear = { [uuid()] = { id = "crossbow", kind = "weapon", obtainedAt = slot.createdAt or 0, origin = "starter" } }
				for flag, on in tab(slot.flags) do
					local kind, id = nil, nil
					flag = tostring(flag)
					if flag:sub(1, 4) == "own_" then kind, id = "weapon", flag:sub(5) elseif flag:sub(1, 6) == "relic_" then kind, id = "relic", flag:sub(7) end
					if on and kind then slot.gear[uuid()] = { id = id, kind = kind, obtainedAt = slot.createdAt or 0, origin = "antes" } end
				end
			end
			if slot.activeBattle == false then slot.activeBattle = nil end
		end
		local st = tab(d.settings)
		if st.shake == nil then st.shake = if st.reducedShake then 0.5 else 1 end
		st.reducedShake = nil
		d.settings = st
		if type(d.referrals) ~= "table" or d.referrals.given == nil then d.referrals = { paid = false, given = {}, pending = 0 } end
	end,
}
-- uuid: quem gera o número único das peças (o DataService passa o do Roblox; sem ele, uma conta simples serve para teste)
function S.migrate(d: any, uuid: (() -> string)?): any
	local count = 0
	local make = uuid or function(): string count += 1 return ("peca-%d-%d"):format(d.createdAt or 0, count) end
	-- número da versão estragado: refaz os passos, que só completam o que falta
	local v = if type(d.version) == "number" and d.version >= 1 and d.version % 1 == 0 then d.version else 1
	d.version = v
	if type(d.createdAt) ~= "number" then d.createdAt = 0 end
	d.slots = tab(d.slots)
	only(d.slots, "table")
	while v < S.VERSION do
		local m = migrations[v]
		if not m then error("sem migração da versão " .. v) end
		m(d, make)
		v += 1
		d.version = v
	end
	return d
end

-- Toda arma ou relíquia marcada em flags tem de ter a sua peça com UUID, mesmo que uma porta antiga só tenha posto a marca
function S.gearFromFlags(slot: any, uuid: () -> string)
	local has: { [string]: boolean } = {}
	for _, g in slot.gear do has[g.kind .. ":" .. g.id] = true end
	for flag, on in slot.flags do
		local kind, id = nil, nil
		if flag:sub(1, 4) == "own_" then kind, id = "weapon", flag:sub(5) elseif flag:sub(1, 6) == "relic_" then kind, id = "relic", flag:sub(7) end
		if on and kind and id and not has[kind .. ":" .. id] then slot.gear[uuid()] = { id = id, kind = kind, obtainedAt = slot.createdAt or 0, origin = "antes" } end
	end
end
function S.copy(v: any): any
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = S.copy(x) end
	return out
end

-- Completa o que falta e troca pelo padrão o que veio com o tipo errado: um campo estragado custa só aquele campo, nunca a entrada no jogo.
local function fill(dst: any, src: any)
	for k, v in src do
		local x = dst[k]
		if type(x) ~= type(v) then dst[k] = S.copy(v)
		elseif type(x) == "number" then dst[k] = math.clamp(x, 0, 1e12)
		elseif type(v) == "table" and next(v) ~= nil and #v == 0 then fill(x, v) end
	end
end
-- campos que podem não existir: só ficam se tiverem o tipo certo
local function maybe(t: any, kinds: { [string]: string }) for k, kind in kinds do if type(t[k]) ~= kind then t[k] = nil end end end
-- listas em ordem, só de textos (com keep, só dos que passam), sem buraco
local function texts(t: any, keep: ((string) -> boolean)?): { string }
	local out = {}
	for _, v in t do if type(v) == "string" and (not keep or keep(v)) then table.insert(out, v) end end
	return out
end
local STATES = { none = true, active = true, ready = true, rolling = true, hunt = true, done = true } -- andamento de um contrato
local CARD = { species = "", sync = B.SyncRate.StarterCard, affinity = 0, fusion = 0, shiny = false, xp = 0, focusPoints = 0, focusNodes = {}, origin = "antes", paidOrigin = false, obtainedAt = 0 }

-- o Poço: andar é inteiro e de 0 a 999; bolo estragado perde só a parte estragada
local function whole(x: any, max: number): number return if type(x) == "number" and x == x then math.clamp(math.floor(x), 0, max) else 0 end
local function tidyWell(w: any)
	w.best, w.weekBest, w.runs, w.week = whole(w.best, 999), whole(w.weekBest, 999), whole(w.runs, 1e9), whole(w.week, 1e6)
	w.weekBest = math.min(w.weekBest, w.best)
	only(w.got, "boolean") only(w.weekOf, "number")
	for k, n in w.weekOf do w.weekOf[k] = whole(n, 999) end
	maybe(w, { pot = "table", at = "number" })
	local pot = w.pot
	if not pot then w.at = nil return end
	local mats = {}
	for el, n in tab(pot.mats) do if Cards.Elements[el] and whole(n, 999) > 0 then mats[el] = whole(n, 999) end end
	w.pot = { gold = whole(pot.gold, 1e6), seals = whole(pot.seals, 999), mats = mats }
	w.at = whole(w.at, 999)
	if w.pot.gold <= 0 and w.pot.seals <= 0 and next(mats) == nil then w.pot, w.at = nil, nil end
end
-- Patente e Recados: número torto volta ao começo, recado sem pé nem cabeça sai da lista
local function tidyRenown(r: any)
	r.rank = math.max(1, whole(r.rank, 8))
	r.step, r.told, r.tries = whole(r.step, 99), whole(r.told, 8), whole(r.tries, 99)
	r.extra, r.best = whole(r.extra, 1e9), whole(r.best, 1e9)
	r.day, r.week, r.jobDraw, r.jobDay, r.jobN, r.done = whole(r.day, 1e7), whole(r.week, 1e6), whole(r.jobDraw, 1e9), whole(r.jobDay, 1e7), whole(r.jobN, 1e6), whole(r.done, 1e9)
	if type(r.seen) ~= "boolean" then r.seen = false end
	local function entry(e: any): any?
		if type(e) ~= "table" or type(e.id) ~= "string" then return nil end
		return { id = e.id, n = whole(e.n, 999), els = if type(e.els) == "string" then e.els else nil, done = if e.done == true then true else nil }
	end
	for _, k in { "notes", "jobs" } do
		local out = {}
		if type(r[k]) == "table" then for i = 1, 9 do local e = entry(r[k][i]) if e then table.insert(out, e) end end end
		r[k] = out
	end
	r.big = entry(r.big)
end
local function tidySlot(slot: any)
	local tr, al = slot.trainer, slot.album
	tr.level = math.clamp(math.floor(tr.level), 1, B.Progression.MaxLevel)
	tr.talents, tr.talentRolls = texts(tr.talents), texts(tr.talentRolls)
	tr.relics = texts(tr.relics, function(id) return Gear.Relics[id] ~= nil end)
	if not Gear.Weapons[tr.weapon] then tr.weapon = "crossbow" end
	only(tr.talentOffers, "table") for k, l in tr.talentOffers do tr.talentOffers[k] = texts(l) end
	for _, t in { tr.weaponLevels, tr.relicUse, tr.attrs, slot.materials, slot.pouch, slot.campfire.oils, al.captured, slot.stats.bossWins, slot.stats.bossLosses, slot.daily.scores } do only(t, "number") end
	for _, t in { slot.flags, slot.novelty, slot.finds, slot.wanted, slot.road.seen, al.seen, al.weakness, al.goals } do only(t, "boolean") end
	for id, n in slot.steps do
		local d = Steps.ById[id]
		slot.steps[id] = if d and type(n) == "number" and n == n then math.clamp(math.floor(n), 0, d.total) else nil
	end
	for id, n in slot.tired do
		local d = Steps.ById[id]
		slot.tired[id] = if d and d.foe and (slot.steps[id] or 0) < d.total and type(n) == "number" and n >= 1 then math.floor(math.min(n, Steps.TiredMax)) else nil
	end
	for npc, f in slot.friendship do if type(f) == "number" then slot.friendship[npc] = { points = f } end end -- nos primeiros saves a amizade era só um número
	for _, t in { slot.contracts, slot.friendship, slot.gear, slot.cards, slot.parked } do only(t, "table") end
	maybe(slot, { vanguard = "string", activeBattle = "table" }) maybe(slot.look, { title = "string", frame = "string" }) maybe(al, { tracked = "string" })
	maybe(slot.campfire, { lastFire = "string", meal = "table", feastDay = "number", feastUntil = "number" }) maybe(slot.daily, { lastClaim = "number" })
	local known = function(id: string): boolean return Keepsakes.Items[id] ~= nil end
	local mine: { [string]: boolean } = {}
	slot.keep.have = texts(slot.keep.have, function(id) local ok = known(id) and not mine[id] mine[id] = true return ok end)
	slot.keep.offer = texts(slot.keep.offer, function(id) return known(id) and not mine[id] end)
	while #slot.keep.have > Keepsakes.Max do table.remove(slot.keep.have) end
	if slot.keep.wins ~= slot.keep.wins then slot.keep.wins = 0 end
	tidyWell(slot.well)
	-- Obras do Lume (Configs/Works): só degraus 1 a 3; worksDay = dia da cesta e do sino, e as festas já feitas
	for _, t in { slot.works, slot.worksDay } do only(t, "number") end
	for id, n in slot.works do slot.works[id] = if n == n then math.clamp(math.floor(n), 0, 3) else nil end
	local lg = slot.league
	only(lg.beaten, "number") only(lg.badges, "boolean")
	for k, n in lg.beaten do lg.beaten[k] = if type(k) == "string" then whole(n, 1e9) else nil end
	lg.champion = whole(lg.champion, 1e9)
	for id, n in slot.trials do slot.trials[id] = if Trials.Fights[id] then whole(n, 3) else nil end
	local surge = slot.stats.surge -- o Supremo guardado: 0 a 100, inteiro
	slot.stats.surge = if surge == surge then math.clamp(math.floor(surge), 0, B.Combat.OverdriveMax) else 0
	tidyRenown(slot.renown)
	local meal = slot.campfire.meal
	if meal and (type(meal.id) ~= "string" or type(meal.untilTime) ~= "number") then slot.campfire.meal = nil end
	for k, g in slot.gear do if type(g.id) ~= "string" or type(g.kind) ~= "string" then slot.gear[k] = nil end end
	for _, c in slot.contracts do
		if not STATES[c.state] then c.state = "none" end
		fill(c, { clues = {} }) only(c.clues, "boolean")
		maybe(c, { choices = "table", ending = "string", doneAt = "number", lateShown = "boolean", heard = "boolean", outcome = "table" })
	end
	for _, f in slot.friendship do
		fill(f, { points = 0, claimed = 0, lastTalk = 0 }) maybe(f, { talks = "number", quest = "table", hello = "string", losses = "number", said = "table" })
		if f.said then only(f.said, "boolean") end
		if f.quest then fill(f.quest, { lv = 0, n = 0, base = 0 }) end
	end
	-- Carta de espécie que esta versão do jogo não conhece (o dono voltou uma versão): fica guardada à parte e volta sozinha quando a espécie existir.
	for uuid, c in slot.parked do if Cards.Species[c.species] then slot.cards[uuid] = c slot.parked[uuid] = nil end end
	for uuid, c in slot.cards do
		if not Cards.Species[c.species] then slot.parked[uuid] = c slot.cards[uuid] = nil continue end
		fill(c, CARD) maybe(c, { focus = "table", relic = "string" })
		c.uuid = uuid
		c.focusNodes = texts(c.focusNodes)
		if c.focus then only(c.focus, "string") end
	end
	local used: { [string]: boolean } = {}
	slot.deck = texts(slot.deck, function(uuid) local ok = slot.cards[uuid] ~= nil and not used[uuid] used[uuid] = true return ok end)
	if #slot.deck == 0 then local first = next(slot.cards) if first then slot.deck = { first } end end
	if not (slot.vanguard and slot.cards[slot.vanguard]) then slot.vanguard = slot.deck[1] end
end
function S.fillDefaults(d: any, uuid: (() -> string)?)
	fill(d, S.newAccount(if type(d.createdAt) == "number" then d.createdAt else 0))
	maybe(d, { lastSlot = "string" }) maybe(d.referrals, { by = "number" }) maybe(d.analytics, { parryAudit = "table" })
	for _, t in { d.purchases, d.cosmetics, d.redeemed, d.referrals.given, d.referrals.came, d.analytics.steps } do only(t, "boolean") end
	only(d.slots, "table")
	for id, slot in d.slots do
		fill(slot, S.newSlot(id, "", d.createdAt))
		slot.id = id
		tidySlot(slot)
		if uuid then S.gearFromFlags(slot, uuid) end
	end
end
return S
