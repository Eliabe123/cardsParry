--!nocheck
-- Revisao R3: saves de versoes antigas, com campo faltando, de tipo errado ou com numero absurdo, entrando no servidor de verdade.
-- Regra: a pessoa sempre entra, o que esta bom no save dela continua la, nada da erro, e o que e gravado depois cabe no DataStore.
-- uso: lune run R3_saves
math.randomseed(5)
local T = require("./c_teste")("R3_saves")
local M, test, eq = T.M, T.test, T.eq
local EPOCH = 1766600000

-- ===== saves de antes =====
local function carta(u, sp, x) local c = { uuid = u, species = sp, sync = 80, affinity = 3, fusion = 1, shiny = false, xp = 0, focusPoints = 0, focusNodes = {}, origin = "capture", paidOrigin = false, obtainedAt = 1 } for k, v in x or {} do c[k] = v end return c end
local function v2()
	return { version = 2, createdAt = 1700000000, lastSlot = "slot1", echoes = 0,
		settings = { language = "en", reducedShake = true, reducedFlash = false, assisted = true, musicVolume = 0.25, sfxVolume = 0.5 },
		purchases = {}, referrals = {}, redeemed = {}, analytics = { sessions = 4, firstJoin = 1700000000, lastJoin = 1700009000 },
		slots = { slot1 = { id = "slot1", name = "Lia", createdAt = 1700000000, mode = "Journey",
			trainer = { level = 9, xp = 40, talents = { "casca_grossa", "gatilho" }, talentRolls = {}, talentOffers = {}, weapon = "bow", weaponLevels = { bow = 2 }, relics = { "perola" }, appearance = { body = 1, hair = 2, outfit = 1, skin = 1, hairColor = 1 }, past = "cacador", attrs = {} },
			gold = 777, seals = 6, materials = {}, cards = { a = carta("a", "gotinha"), b = carta("b", "pluma"), c = carta("c", "fagulha") },
			deck = { "a", "b" }, vanguard = "a", album = { seen = { gotinha = true, pluma = true }, weakness = { gotinha = true }, captured = { gotinha = 2, pluma = 1 } },
			campfire = { flask = 1, lastFire = 12, oils = { Fire = 2 } }, contracts = { lagoa = { state = "done", choices = {}, ending = "talk" } },
			friendship = { mara = { points = 2, claimed = 1, lastTalk = 0 }, tito = 3 }, pendingTrades = {}, firstCaptureDone = true, tutorialDone = true,
			stats = { wins = 30, streak = 2, bossWins = { boss1 = 1 }, bossLosses = {}, parries = 90, playSeconds = 0 },
			flags = { own_bow = true, relic_perola = true, cut_boss1 = true }, daily = { lastClaim = "2025-12-20", scores = { ["2025-12-20_1"] = 9 } } } } }
end
local function v1()
	local d = v2()
	d.version = nil d.referrals = nil d.redeemed = nil d.analytics = nil d.purchases = nil d.echoes = nil
	local s = d.slots.slot1
	s.flags = nil s.stats = nil s.daily = nil s.pendingTrades = nil s.album = nil s.friendship = nil s.contracts = nil s.campfire = nil s.trainer.weapon = "crossbow" s.trainer.relics = {}
	return d
end
local function v3() -- save de hoje, cheio: v2 passado pela migracao e com as partes novas em uso
	local d = v2()
	local S = T.schema
	S.migrate(d) S.fillDefaults(d)
	local s = d.slots.slot1
	s.pouch = { Water = 3 } s.materials = { Fire = 5 } s.look = { title = "colecionador", frame = "dourada" } d.cosmetics = { colecionador = true, dourada = true }
	s.trainer.relicUse = { perola = 16 } s.cards.a.relic = "perola" s.cards.b.focus = { root = "a" } s.album.tracked = "gotinha" s.album.goals = { ["5"] = true }
	s.trainer.talentRolls = { "calma" } s.trainer.talentOffers = { gatilho = { "gatilho", "calma" } }
	s.campfire = { flask = 1, lastFire = "village", meal = { id = "stew", untilTime = EPOCH + 9999999 }, oils = { Fire = 2 }, feastDay = 5, feastUntil = 6 }
	s.contracts.vento = { state = "active", choices = {}, outcome = { k = "talk", ok = true, roll = 12 } }
	s.road = { seen = {}, last = 5 } s.novelty = { album = true } s.activeBattle = { id = "x", kind = "mob", status = "PlayerLeft", at = 1 }
	s.stats.bossLosses = { boss2 = 1 } s.daily = { lastClaim = 20000, scores = { ["20000_1"] = 9 } }
	d.referrals = { by = 77, paid = true, given = { ["5"] = true }, pending = 0, came = {}, gone = 0 } d.redeemed = { FAISCA50 = true }
	d.analytics.steps = { ["1"] = true } d.analytics.parryAudit = { sd = 20, n = 60, at = 1 }
	return d
end

-- ===== o que o DataStore aceita de verdade =====
local function cabe(v, path, bad)
	local t = type(v)
	if t == "number" then if v ~= v or math.abs(v) == math.huge then table.insert(bad, path .. " = " .. tostring(v)) end
	elseif t == "string" then if utf8.len(v) == nil then table.insert(bad, path .. " texto torto") end
	elseif t == "table" then
		local n, arr = 0, #v
		for k, x in v do
			n += 1
			if type(k) == "number" and (k < 1 or k > arr or k % 1 ~= 0) then table.insert(bad, path .. " buraco " .. tostring(k)) end
			cabe(x, path .. "." .. tostring(k), bad)
		end
		if arr > 0 and arr ~= n then table.insert(bad, path .. " lista misturada") end
	elseif t ~= "boolean" then table.insert(bad, path .. " " .. t) end
end

local srv = T.server()
T.schema = srv.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
local Fires = srv.req("ReplicatedStorage/Shared/Configs/World").Fires
-- entra, faz um pouco de tudo, sai. Devolve o problema ou nil
local function vida(d)
	local uid = T.id()
	M.store.data["u_" .. uid] = { data = M.deep(d) }
	local w0, l0 = #srv.warns, #M.log
	local pl = srv.join(uid)
	local t0 = M.clock
	while not srv.D.slot(pl) and not pl.kicked and M.clock - t0 < 5 do M.runFor(0.25) end
	if pl.kicked then return "nao entrou: " .. pl.kicked .. " | " .. tostring(srv.warns[#srv.warns]) end
	if not srv.D.slot(pl) then return "sem aventura | " .. tostring(M.log[#M.log] or srv.warns[#srv.warns]) end
	T.fire(srv, pl)
	M.runFor(0.4)
	local function go(remote, x) srv.fire(pl, remote, x) M.runFor(0.3) end
	go("RequestSelectSlot", { id = srv.D.get(pl).slotId })
	go("CampRest", true) go("Cook", { id = "tea" }) go("Cook", { id = "feast" }) go("MakeOil", { element = "Fire" }) go("OfferTalents", true)
	local a = next(srv.D.slot(pl).cards)
	go("SetDeck", { deck = { a }, vanguard = a }) go("CardFuse", { uuid = a }) go("FocusSet", { uuid = a, focus = { root = "a" } }) go("SetRelicPassive", { uuid = a, relic = "perola" })
	go("EquipRelic", { id = "perola", idx = 1 }) go("EquipWeapon", { id = "bow" }) go("SetLook", { title = "colecionador" }) go("TrackSpecies", { id = "gotinha" }) go("DailyStart", { info = true })
	go("SetSetting", { key = "lowFx", value = true }) go("RedeemCode", { code = "FAISCA50" })
	for _, p in srv.tags.NpcSpot do local pp = p:FindFirstChildOfClass("ProximityPrompt") if pp then srv.go(pl, p.Position) pp.Triggered:Fire(pl) M.runFor(0.2) end end
	local C = srv.R.CombatService
	local b = C.battleOf(pl) or C.begin({ pl }, { kind = "mob", species = "gotinha", level = 3 }) -- uma criatura brava pode ter chegado antes
	if not b then return "a luta nao comeca " .. tostring(pl:GetAttribute("InBattle")) end
	M.runFor(2)
	b.enemy.hp = 1
	srv.fire(pl, "CombatAction", { battleId = b.id, action = "Basic" })
	M.runFor(8)
	srv.leave(pl)
	M.runFor(2)
	local rec = T.rec(uid)
	if not rec or not rec.data or rec.lock then return "nao gravou a saida" end
	local bad = {}
	cabe(rec.data, "conta", bad)
	if #bad > 0 then return "o DataStore recusaria: " .. bad[1] end
	if #M.log > l0 then return "erro: " .. M.log[#M.log]:sub(1, 300) end
	if #srv.warns > w0 then return "aviso: " .. srv.warns[w0 + 1]:sub(1, 300) end
	return nil, rec.data
end

local function vive(d) local ok, why, data = pcall(vida, d) if not ok then return "quebrou: " .. tostring(why) end return why, data end

test("versao 1, 2 e 3 entram, jogam e guardam tudo", function()
	for n, f in { v1, v2, v3 } do
		local why, after = vive(f())
		assert(not why, "versao " .. n .. ": " .. tostring(why))
		local s = after.slots.slot1
		eq(after.version, 3, "versao") eq(s.name, "Lia", "nome") assert(s.gold > 600, "ouro " .. s.gold) eq(s.trainer.level >= 9, true, "nivel") eq(s.cards.a.species, "gotinha", "carta")
		eq(after.settings.language, "en", "idioma")
	end
end)
test("save vazio e aventura vazia", function()
	for i, d in { {}, { slots = {} }, { slots = { slot1 = {} } }, { slots = { slot2 = { gold = 50 } }, lastSlot = "slot1" } } do local why = vive(d) assert(not why, i .. ": " .. tostring(why)) end
end)

-- ===== cada campo, um por vez, estragado de varios jeitos =====
local function campos(d)
	local out = {}
	local function walk(v, path) for k, x in v do local p = table.clone(path) table.insert(p, k) table.insert(out, p) if type(x) == "table" then walk(x, p) end end end
	walk(d, {})
	table.sort(out, function(a, b) return table.concat(a, ".") < table.concat(b, ".") end)
	return out
end
-- a lista toda leva uns 8 minutos: a bancada roda 1 campo de cada 12; "lune run R3_saves campo 4 0" roda um quarto dela
local args = require("@lune/process").args
local PARTES, PARTE = tonumber(args[2]) or 12, tonumber(args[3]) or 0
local estragos = { { "sumiu", nil }, { "texto", "x" }, { "tabela", {} }, { "numero", 7 }, { "negativo", -1e15 }, { "enorme", 1e300 }, { "quebrado", 0.5 }, { "verdadeiro", true } }
test("save de cada versao com um campo estragado passa pela migracao e sai com a forma certa", function()
	local fails, n = {}, 0
	local modelo = T.schema.newAccount(1) modelo.slots.slot1 = T.schema.newSlot("slot1", "x", 1)
	local function forma(x, m, p) for k, v in m do if type(x[k]) ~= type(v) then return p .. "." .. k end if type(v) == "table" then local r = forma(x[k], v, p .. "." .. k) if r then return r end end end return nil end
	for ver, make in { v1, v2, v3 } do
		for _, path in campos(make()) do
			for _, e in estragos do
				local d = make()
				local t = d for i = 1, #path - 1 do t = t[path[i]] end
				t[path[#path]] = M.deep(e[2]) n += 1
				local ok, err = pcall(function() T.schema.migrate(d) T.schema.fillDefaults(d, function() return "p" .. math.random(1e9) end) end)
				if ok then err = d.version < 3 and "versao" or next(d.slots) and forma(d, modelo, "conta") if err and not d.slots.slot1 then err = nil end end
				if err then table.insert(fails, ("v%d %s %s -> %s"):format(ver, table.concat(path, "."), e[1], tostring(err))) end
			end
		end
	end
	print(("  %d saves estragados pela migracao, %d com problema"):format(n, #fails))
	for i = 1, math.min(20, #fails) do print("   " .. fails[i]) end
	assert(#fails == 0, #fails .. " com problema")
end)
test("amizade guardada como numero nao se perde", function() local d = v2() T.schema.migrate(d) T.schema.fillDefaults(d) eq(d.slots.slot1.friendship.tito.points, 3, "pontos do Tito") eq(d.slots.slot1.friendship.mara.claimed, 1, "a da Mara") end)
test("carta de uma versao mais nova do jogo fica guardada e volta", function()
	local S = T.schema local d = v3() d.slots.slot1.cards.z = carta("z", "do_futuro") d.slots.slot1.deck = { "z", "a" } d.slots.slot1.vanguard = "z"
	S.fillDefaults(d) local s = d.slots.slot1
	assert(not s.cards.z and s.parked.z, "guardada a parte") eq(#s.deck, 1, "deck sem ela") eq(s.vanguard, "a", "da frente")
	s.parked.z.species = "pluma" S.fillDefaults(d) assert(s.cards.z and not s.parked.z, "voltou")
end)
test("um campo estragado por vez nunca prende a pessoa do lado de fora nem quebra o jogo", function()
	local base = v3()
	local fails, tried, kinds = {}, 0, {}
	for n, path in campos(base) do
		if n % PARTES ~= PARTE then continue end
		for _, e in estragos do
			local d = v3()
			local t = d
			for i = 1, #path - 1 do t = t[path[i]] end
			t[path[#path]] = M.deep(e[2])
			tried += 1
			local why = vive(d)
			if why then
				local key = table.concat(path, ".")
				table.insert(fails, ("%s %s -> %s"):format(key, e[1], why))
			end
		end
	end
	print(("  %d saves estragados, %d com problema"):format(tried, #fails))
	for i, f in fails do if i <= 400 then print("   " .. (f:gsub("\n.*", ""):sub(1, 230))) end end
	assert(#fails == 0, #fails .. " saves com problema")
end)
T.done()
