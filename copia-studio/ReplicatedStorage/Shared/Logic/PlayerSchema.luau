--!strict
-- Esquema versionado do save. AccountData nunca é apagado por wipe; SlotData é o personagem.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local S = {}
S.VERSION = 2

export type CardInstance = {
	uuid: string, species: string, sync: number, affinity: number, fusion: number, shiny: boolean,
	xp: number, focusPoints: number, focusNodes: { string }, origin: string, paidOrigin: boolean, obtainedAt: number,
}
export type SlotData = {
	id: string, name: string, createdAt: number, mode: string,
	trainer: { level: number, xp: number, talents: { string }, talentRolls: { string }, talentOffers: { [string]: { string } }, weapon: string, weaponLevels: { [string]: number }, relics: { string }, appearance: { body: number, hair: number, outfit: number, skin: number, hairColor: number }, past: string, attrs: { [string]: number } },
	gold: number, seals: number, materials: { [string]: number }, cards: { [string]: CardInstance },
	deck: { string }, vanguard: string?, album: { seen: { [string]: boolean }, weakness: { [string]: boolean }, tracked: string?, captured: { [string]: number } },
	campfire: { flask: number, lastFire: string?, meal: { id: string, untilTime: number }?, oils: { [string]: number } },
	contracts: { [string]: { state: string, choices: { [string]: string }, ending: string? } },
	friendship: { [string]: number }, activeBattle: any?, pendingTrades: { any },
	firstCaptureDone: boolean, tutorialDone: boolean, stats: { wins: number, bossWins: { [string]: number }, bossLosses: { [string]: number }, parries: number, playSeconds: number },
	flags: { [string]: boolean }, daily: { lastClaim: string?, scores: { [string]: number } },
}
export type AccountData = {
	version: number, createdAt: number, lastSlot: string?, echoes: number, slots: { [string]: SlotData },
	settings: { language: string, reducedShake: boolean, reducedFlash: boolean, assisted: boolean, musicVolume: number, sfxVolume: number },
	purchases: { [string]: boolean }, referrals: { [string]: boolean }, redeemed: { [string]: boolean }, analytics: { sessions: number, firstJoin: number, lastJoin: number },
}

function S.newAccount(now: number): AccountData
	return {
		version = S.VERSION, createdAt = now, lastSlot = nil, echoes = 0, slots = {},
		settings = { language = "pt", reducedShake = false, reducedFlash = false, assisted = false, musicVolume = 0.6, sfxVolume = 0.8 },
		purchases = {}, referrals = {}, redeemed = {}, analytics = { sessions = 0, firstJoin = now, lastJoin = now },
	}
end

function S.newSlot(id: string, name: string, now: number): SlotData
	return {
		id = id, name = name, createdAt = now, mode = "Journey",
		trainer = { level = 1, xp = 0, talents = {}, talentRolls = {}, talentOffers = {}, weapon = "crossbow", weaponLevels = {}, relics = {}, appearance = { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }, past = "", attrs = {} },
		gold = B.Economy.StartingGold, seals = B.Capture.StartingSeals, materials = {}, cards = {},
		deck = {}, vanguard = nil, album = { seen = {}, weakness = {}, tracked = nil, captured = {} },
		campfire = { flask = B.Combat.FlaskCharges, lastFire = nil, meal = nil, oils = {} },
		contracts = {}, friendship = {}, activeBattle = nil, pendingTrades = {},
		firstCaptureDone = false, tutorialDone = false, stats = { wins = 0, streak = 0, bossWins = {}, bossLosses = {}, parries = 0, playSeconds = 0 },
		flags = {}, daily = { lastClaim = nil, scores = {} },
	}
end

-- Migrações: cada passo leva a versão n para n+1 e nunca apaga dado.
local migrations: { [number]: (d: any) -> () } = {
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
}
function S.migrate(d: any): any
	local v = d.version or 1
	while v < S.VERSION do
		local m = migrations[v]
		if not m then error("sem migração da versão " .. v) end
		m(d)
		v += 1
		d.version = v
	end
	return d
end

-- Completa campos novos sem apagar nada (rede de segurança além da migração).
local function fill(dst: any, src: any)
	for k, v in src do
		if dst[k] == nil then dst[k] = if type(v) == "table" then table.clone(v) else v
		elseif type(v) == "table" and type(dst[k]) == "table" and next(v) ~= nil and #v == 0 then fill(dst[k], v) end
	end
end
function S.fillDefaults(d: any)
	fill(d, S.newAccount(d.createdAt or 0))
	for _, slot in d.slots do fill(slot, S.newSlot(slot.id, slot.name, slot.createdAt)) end
end
return S
