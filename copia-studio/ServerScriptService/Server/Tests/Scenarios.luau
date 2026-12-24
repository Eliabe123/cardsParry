--!strict
local S: { [string]: (any, Player) -> any } = {}
S.data1 = function(R, pl)
	local D = R.DataService
	local prof = D.waitFor(pl, 10)
	if not prof then return "sem perfil" end
	local slot = D.slot(pl)
	local out: any = { backend = D.backendName() }
	local n, firstUuid, firstSync = 0, "", 0
	for u, c in slot.cards do n += 1 firstUuid = u firstSync = c.sync end
	out.cards1 = n out.uuidLen = #firstUuid out.sync = firstSync out.deck = #slot.deck out.gold = slot.gold
	slot.gold = 777
	D.addCard(pl, D.newCard("pluma", { origin = "capture" }), "teste")
	local ok = D.reload(pl)
	local slot2 = D.slot(pl)
	local n2, same = 0, false
	for u, c in slot2.cards do n2 += 1 if u == firstUuid and c.sync == firstSync then same = true end end
	out.reloaded = ok out.cards2 = n2 out.gold2 = slot2.gold out.starterIntact = same
	local Schema = D.Schema
	local old: any = { version = 1, createdAt = 5, slots = { s = { id = "s", name = "x", createdAt = 5, album = { seen = {}, weakness = {} } } } }
	Schema.migrate(old) Schema.fillDefaults(old)
	out.migVersion = old.version out.migPending = type(old.slots.s.pendingTrades) == "table" out.migBattle = old.slots.s.activeBattle ~= nil
	-- travamento: outra sessão não pega o save enquanto a primeira está viva
	local store = D.mockStore()
	local key = "u_" .. pl.UserId
	local rec = store[key]
	out.lockedWhileAlive = rec ~= nil and rec.lock ~= nil
	return out
end
S.world1 = function(R, pl)
	local WS = R.WorldSpawns
	local out: any = {}
	local n, e, b = 0, 0, 0
	for _, c in WS.creatures() do n += 1 if c.elite then e += 1 end if c.boss then b += 1 end end
	out.total = n out.elites = e out.bosses = b
	local ch = pl.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local c = WS.spawnNow("pluma", root.Position + Vector3.new(10, 0, 0), 1)
	out.started = WS.startEncounter({ pl }, c.id, true)
	task.wait(0.5)
	out.inBattle = pl:GetAttribute("InBattle") ~= nil
	out.engaged = c.part:GetAttribute("Engaged")
	return out
end
S.story1 = function(R, pl)
	local St = R.StoryService
	local D = R.DataService
	local slot = D.slot(pl)
	local out: any = {}
	local cid = game.ReplicatedStorage:GetAttribute("FxContract") or "lagoa"
	for i = 1, 3 do St.investigate(pl, cid, i) end
	out.state = slot.contracts[cid] and slot.contracts[cid].state
	return out
end
-- liga um contrato (FxContract) para ver objetivo, seta e pistas no mapa
-- FxContract + FxEnding: contrato já terminado, para ver a marca que ele deixa no mapa
S.story_done = function(R, pl)
	local RSx = game.ReplicatedStorage
	local slot = R.DataService.slot(pl)
	slot.contracts[RSx:GetAttribute("FxContract") or "lagoa"] = { state = "done", clues = {}, ending = RSx:GetAttribute("FxEnding") or "talk" }
	R.DataService.push(pl)
	return "ok"
end
-- dado marcado (FxRoll), para ver o final que se quer; sem FxRoll volta ao acaso
S.fx_d20 = function(R)
	local v = game.ReplicatedStorage:GetAttribute("FxRoll")
	local rng = Random.new()
	R.StoryService.roll = function() return v or rng:NextInteger(1, 20) end
	return v or "acaso"
end
S.story_on = function(R, pl)
	local slot = R.DataService.slot(pl)
	local cid = game.ReplicatedStorage:GetAttribute("FxContract") or "lagoa"
	slot.tutorialDone = true
	slot.trainer.level = math.max(slot.trainer.level, 10)
	slot.contracts[cid] = { state = "active", clues = {} }
	R.DataService.push(pl)
	return cid
end
-- perfil cheio, para revisar as telas do Menu
S.rich = function(R, pl)
	local D = R.DataService
	local slot = D.slot(pl)
	slot.tutorialDone = true slot.gold = 4200 slot.seals = 14
	slot.trainer.level = 14 slot.trainer.xp = 60
	slot.stats.bossWins.boss1, slot.stats.bossWins.boss2 = 1, 1
	local n = 0
	for _, id in { "gotinha", "pluma", "cascalho", "maresia", "fagulha", "zunido", "chispa", "ventania", "tocaia", "raiz", "gotinha", "gotinha", "lume" } do
		if id == game:GetService("ReplicatedStorage"):GetAttribute("FxSkip") then continue end -- para ver o prêmio de Boss chegando
		local c = D.newCard(id, { origin = "capture" })
		c.focusPoints = 3 c.affinity = n * 9 c.shiny = n == 5
		D.addCard(pl, c, "teste") n += 1
	end
	local i = 0
	for u in slot.cards do if i < 4 and not table.find(slot.deck, u) then table.insert(slot.deck, u) i += 1 end end
	D.push(pl)
	return { cartas = n + 1, deck = #slot.deck }
end
S.story_info = function(R, pl)
	local slot = R.DataService.slot(pl)
	local out = {}
	for id, c in slot.contracts do local n = 0 for _ in c.clues do n += 1 end out[id] = c.state .. " " .. n .. (if c.ending then " " .. c.ending else "") end
	return out
end
S.storyState = function(R, pl)
	local slot = R.DataService.slot(pl)
	local c = slot.contracts.lagoa
	local f = slot.friendship.mara
	return { state = c and c.state, ending = c and c.ending, gold = slot.gold, seals = slot.seals, friend = f and f.points, claimed = f and f.claimed, flags = slot.flags, relics = slot.trainer.relics }
end
S.meal1 = function(R, pl)
	local T, D = R.TrainerService, R.DataService
	local slot = D.slot(pl)
	local out: any = {}
	slot.gold = 200
	slot.trainer.talents = {}
	out.far = T.cook(pl, "stew") -- longe da fogueira
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	local pos = if fire:IsA("BasePart") then fire.Position else (fire :: Model):GetPivot().Position
	pl.Character:PivotTo(CFrame.new(pos + Vector3.new(3, 3, 0)))
	task.wait(1)
	out.bad = T.cook(pl, "nada")
	out.ok = T.cook(pl, "stew")
	out.minSolo = math.floor((slot.campfire.meal.untilTime - os.time()) / 60 + 0.5)
	out.gold1 = slot.gold
	slot.trainer.talents = { "banquete" }
	T.cook(pl, "roast")
	out.minBanquete = math.floor((slot.campfire.meal.untilTime - os.time()) / 60 + 0.5)
	slot.gold = 5
	out.poor = T.cook(pl, "tea")
	return out
end
-- #38 laboratório de efeitos (só teste no Studio): luta comum longa, Break e Overdrive sob comando. FxDelay (RS) = espera antes do golpe; FxOdBreak = Overdrive que também quebra
-- a luta aberta pelo cenário ou, se não houver, a que o jogador está lutando agora
local function cur(R: any, pl: Player): any
	if R.__fxB then return R.__fxB end
	for _, b in R.CombatService.all() do if b.byUser[pl.UserId] then return b end end
	return nil
end
S.fx_go = function(R, pl)
	local C = R.CombatService
	local t = os.clock()
	while pl:GetAttribute("InBattle") and os.clock() - t < 10 do task.wait(0.3) end
	local RSx = game.ReplicatedStorage
	local boss = RSx:GetAttribute("FxBoss") -- "boss1".."boss3"; FxSpecies = outra criatura (para ver cada cenário)
	local b = C.begin({ pl }, if boss then { kind = "boss", bossId = boss, level = 5 } else { kind = "wild", species = RSx:GetAttribute("FxSpecies") or "brasinha", level = 1 })
	if not b then return "luta nao comecou" end
	R.__fxB = b
	b.enemy.maxHp *= 30 b.enemy.hp = b.enemy.maxHp
	local q = b.byUser[pl.UserId]
	q.maxHp *= 20 q.hp = q.maxHp
	pl:SetAttribute("DevBot", "parry")
	return { id = b.id, eHp = b.enemy.hp, post = b.enemy.posture, maxPost = b.enemy.maxPosture }
end
local function fxWait(R, pl)
	local b = cur(R, pl)
	if not b or b.done then return nil, "sem luta" end
	local t = os.clock()
	while (b.phase ~= "player" or b.byUser[pl.UserId].mainDone) and os.clock() - t < 25 do task.wait(0.2) end
	if b.phase ~= "player" then return nil, "fase " .. tostring(b.phase) end
	return b, b.byUser[pl.UserId]
end
S.fx_break = function(R, pl)
	local b, q = fxWait(R, pl)
	if not b then return q end
	local d = tonumber(game.ReplicatedStorage:GetAttribute("FxDelay")) or 1.5
	task.delay(d, function()
		local e = b.enemy
		e.broken = false e.breakSkips = 0 e.posture = 1
		R.CombatService.act(pl, { action = "Basic", battleId = b.id })
	end)
	return "break agendado em " .. d
end
S.fx_od = function(R, pl)
	local b, q = fxWait(R, pl)
	if not b then return q end
	local d = tonumber(game.ReplicatedStorage:GetAttribute("FxDelay")) or 1.5
	local brk = game.ReplicatedStorage:GetAttribute("FxOdBreak") == true
	task.delay(d, function()
		local e = b.enemy
		if brk then e.broken = false e.breakSkips = 0 e.posture = 1 elseif not e.broken then e.posture = e.maxPosture end
		q.overdrive = require(game.ReplicatedStorage.Shared.Configs.BalanceConfig).Combat.OverdriveMax
		R.CombatService.act(pl, { action = "Overdrive", battleId = b.id })
	end)
	return "overdrive agendado em " .. d .. (if brk then " (com break)" else "")
end
S.fx_status = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	local q = b.byUser[pl.UserId]
	return { done = b.done, phase = b.phase, turn = b.turn, broken = b.enemy.broken, post = b.enemy.posture, hp = b.enemy.hp, od = q.overdrive, mainDone = q.mainDone, pHp = q.hp }
end
S.fx_hp = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	b.enemy.hp = math.max(1, math.floor(b.enemy.maxHp * (tonumber(game.ReplicatedStorage:GetAttribute("FxHp")) or 0.5)))
	return b.enemy.hp
end
-- troca a carta da frente por outra espécie (atributo FxCard), só para ver técnicas e avisos na tela
S.fx_card = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	local q = b.byUser[pl.UserId]
	q.deck[q.vi].species = game.ReplicatedStorage:GetAttribute("FxCard") or "lume"
	q.ap = 9
	return q.deck[q.vi].species
end
-- muda o nível (atributo FxLevel), para ver o mapa como quem já jogou bastante
S.nivel = function(R, pl)
	local slot = R.DataService.slot(pl)
	slot.trainer.level = game.ReplicatedStorage:GetAttribute("FxLevel") or 10
	R.DataService.push(pl)
	return slot.trainer.level
end
-- a criatura mais perto: nome, nível próprio, distância e o que está fazendo
S.perto = function(R, pl)
	local me = pl.Character.HumanoidRootPart.Position
	local best, bd = nil, math.huge
	for _, c in R.WorldSpawns.creatures() do
		local d = (c.part.Position - me).Magnitude
		if not c.boss and d < bd then best, bd = c, d end
	end
	return { especie = best.species, nivel = best.level, teto = best.top, dist = math.floor(bd * 10) / 10, estado = best.state, brava = best.aggro, elite = best.elite, x = best.part.Position.X, y = best.part.Position.Y, z = best.part.Position.Z }
end
S.fx_lose = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	pl:SetAttribute("DevBot", nil)
	b.byUser[pl.UserId].hp = 1
	for _, c in b.byUser[pl.UserId].deck do c.hp = 1 end
	R.CombatService.act(pl, { action = "Basic", battleId = b.id })
	return "ok"
end
S.fx_seal = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	R.CombatService.act(pl, { action = "Seal", battleId = b.id })
	return "ok"
end
-- como fx_seal, mas sem a primeira captura garantida: numa criatura rara quase sempre escapa
S.fx_seal_fail = function(R, pl)
	local b = cur(R, pl)
	if not b then return "sem luta" end
	R.DataService.slot(pl).firstCaptureDone = true
	b.enemy.broken = false
	R.CombatService.act(pl, { action = "Seal", battleId = b.id })
	return { seals = R.DataService.slot(pl).seals, captured = b.captured ~= nil }
end
S.fx_end = function(R, pl)
	local b = cur(R, pl)
	pl:SetAttribute("DevBot", nil)
	if b and not b.done then b.enemy.hp = 1 end
	R.__fxB = nil
	return "ok"
end
return S
