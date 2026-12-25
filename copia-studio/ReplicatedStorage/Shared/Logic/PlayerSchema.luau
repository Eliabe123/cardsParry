--!strict
-- Esquema versionado do save. AccountData nunca é apagado por wipe; SlotData é o personagem.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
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
	materials: { [string]: number }, pouch: { [string]: number }, pouchRisk: boolean, look: { title: string?, frame: string? }, cards: { [string]: CardInstance },
	deck: { string }, vanguard: string?, album: { seen: { [string]: boolean }, weakness: { [string]: boolean }, tracked: string?, captured: { [string]: number }, goals: { [string]: boolean } },
	-- lastFire = id da última fogueira em que descansou (W.Fires)
	campfire: { flask: number, lastFire: string?, meal: { id: string, untilTime: number }?, oils: { [string]: number }, feastDay: number?, feastUntil: number? },
	contracts: { [string]: { state: string, choices: { [string]: string }, ending: string?, doneAt: number?, lateShown: boolean?, outcome: { k: string, ok: boolean, roll: number? }? } },
	road: { seen: { [string]: boolean }, last: number }, novelty: { [string]: boolean },
	friendship: { [string]: { points: number, claimed: number, lastTalk: number, talks: number?, quest: { lv: number, n: number, base: number, told: boolean? }? } }, activeBattle: { id: string, kind: string, status: string, at: number, boss: string? }?, pendingTrades: { any },
	firstCaptureDone: boolean, tutorialDone: boolean, stats: { wins: number, streak: number, bossWins: { [string]: number }, bossLosses: { [string]: number }, parries: number, playSeconds: number },
	-- daily.lastClaim = dia (contado de 1970) do último prêmio; scores["<dia>_<pessoas>"] = menor número de turnos
	flags: { [string]: boolean }, daily: { lastClaim: number?, scores: { [string]: number } },
}
export type AccountData = {
	version: number, createdAt: number, lastSlot: string?, echoes: number, slots: { [string]: SlotData },
	-- shake: 0, 0.5 ou 1 · textScale: 1, 1.15 ou 1.3
	settings: { language: string, shake: number, reducedFlash: boolean, assisted: boolean, textScale: number, swapSides: boolean, lowFx: boolean, musicVolume: number, sfxVolume: number },
	purchases: { [string]: boolean }, cosmetics: { [string]: boolean }, redeemed: { [string]: boolean },
	-- by = quem trouxe esta conta; paid = o prêmio dela já saiu; given = contas que ela trouxe e já renderam; pending = prêmios esperando ela entrar
	-- came = contas que entraram pelo convite dela e ainda não renderam; gone = quantas das que renderam pediram para ser apagadas
	referrals: { by: number?, paid: boolean, given: { [string]: boolean }, pending: number, came: { [string]: boolean }, gone: number },
	analytics: { sessions: number, firstJoin: number, lastJoin: number, playSeconds: number, steps: { [string]: boolean }, parryAudit: { sd: number, n: number, at: number }? },
}

function S.newAccount(now: number): AccountData
	return {
		version = S.VERSION, createdAt = now, lastSlot = nil, echoes = 0, slots = {},
		settings = { language = "pt", shake = 1, reducedFlash = false, assisted = false, textScale = 1, swapSides = false, lowFx = false, musicVolume = 0.6, sfxVolume = 0.8 },
		purchases = {}, cosmetics = {}, redeemed = {}, referrals = { by = nil, paid = false, given = {}, pending = 0, came = {}, gone = 0 },
		analytics = { sessions = 0, firstJoin = now, lastJoin = now, playSeconds = 0, steps = {}, parryAudit = nil },
	}
end

function S.newSlot(id: string, name: string, now: number): SlotData
	return {
		id = id, name = name, createdAt = now, mode = "Journey",
		trainer = { level = 1, xp = 0, talents = {}, talentRolls = {}, talentOffers = {}, weapon = "crossbow", weaponLevels = {}, relics = {}, relicUse = {}, appearance = { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }, past = "", attrs = {} },
		gold = B.Economy.StartingGold, seals = B.Capture.StartingSeals, gear = {}, materials = {}, pouch = {}, pouchRisk = false, look = { title = nil, frame = nil }, cards = {},
		deck = {}, vanguard = nil, album = { seen = {}, weakness = {}, tracked = nil, captured = {}, goals = {} },
		campfire = { flask = B.Combat.FlaskCharges, lastFire = nil, meal = nil, oils = {}, feastDay = nil, feastUntil = nil },
		contracts = {}, road = { seen = {}, last = 0 }, novelty = {}, friendship = {}, activeBattle = nil, pendingTrades = {},
		firstCaptureDone = false, tutorialDone = false, stats = { wins = 0, streak = 0, bossWins = {}, bossLosses = {}, parries = 0, playSeconds = 0 },
		flags = {}, daily = { lastClaim = nil, scores = {} },
	}
end

-- Migrações: cada passo leva a versão n para n+1 e nunca apaga dado.
local migrations: { [number]: (d: any, uuid: () -> string) -> () } = {
	[1] = function(d) -- v1 -> v2: ActiveBattle e PendingTrades presentes desde sempre; sinal de Álbum e diário
		for _, slot in d.slots or {} do
			if slot.activeBattle == nil then slot.activeBattle = false end
			slot.pendingTrades = slot.pendingTrades or {}
			slot.album = slot.album or { seen = {}, weakness = {}, captured = {} }
			slot.album.captured = slot.album.captured or {}
			slot.daily = slot.daily or { scores = {} }
			slot.flags = slot.flags or {}
			slot.stats = slot.stats or { wins = 0, bossWins = {}, parries = 0, playSeconds = 0 }
		end
		d.referrals = d.referrals or {}
		d.redeemed = d.redeemed or {}
		d.analytics = d.analytics or { sessions = 0, firstJoin = d.createdAt or 0, lastJoin = d.createdAt or 0 }
	end,
	[2] = function(d, uuid) -- v2 -> v3: armas e relíquias viram peças com UUID, tremor em 3 níveis, indicação com contas
		for _, slot in d.slots or {} do
			if type(slot.gear) ~= "table" then
				slot.gear = { [uuid()] = { id = "crossbow", kind = "weapon", obtainedAt = slot.createdAt or 0, origin = "starter" } }
				for flag, on in slot.flags or {} do
					local kind, id = nil, nil
					if flag:sub(1, 4) == "own_" then kind, id = "weapon", flag:sub(5) elseif flag:sub(1, 6) == "relic_" then kind, id = "relic", flag:sub(7) end
					if on and kind then slot.gear[uuid()] = { id = id, kind = kind, obtainedAt = slot.createdAt or 0, origin = "antes" } end
				end
			end
			if slot.activeBattle == false then slot.activeBattle = nil end
		end
		local st = d.settings or {}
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
	local v = d.version or 1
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

-- Completa campos novos sem apagar nada (rede de segurança além da migração).
local function fill(dst: any, src: any)
	for k, v in src do
		if dst[k] == nil then dst[k] = if type(v) == "table" then table.clone(v) else v
		elseif type(v) == "table" and type(dst[k]) == "table" and next(v) ~= nil and #v == 0 then fill(dst[k], v) end
	end
end
function S.fillDefaults(d: any, uuid: (() -> string)?)
	fill(d, S.newAccount(d.createdAt or 0))
	for id, slot in d.slots do
		fill(slot, S.newSlot(slot.id or id, slot.name or "", slot.createdAt or d.createdAt or 0))
		-- estes dois mudaram de forma sem mudar de nome
		if type(slot.campfire.lastFire) ~= "string" then slot.campfire.lastFire = nil end
		if type(slot.daily.lastClaim) ~= "number" then slot.daily.lastClaim = nil end
		for k, v in slot.daily.scores do if type(v) ~= "number" then slot.daily.scores[k] = nil end end
		if uuid then S.gearFromFlags(slot, uuid) end
	end
end
return S
