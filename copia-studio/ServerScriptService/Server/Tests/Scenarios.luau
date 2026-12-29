--!strict
local S: { [string]: (any, Player) -> any } = {}
-- os robôs abrem o Domínio como gente: em luta que ainda vai durar e com AP que sobre para um golpe
local function domain(s: any): boolean
	local cost = require(game.ReplicatedStorage.Shared.Configs.BalanceConfig).Domain.AP
	return s.you.domain ~= nil and s.you.domain ~= false and not s.domain and s.you.ap >= cost + 1 and not s.enemy.broken and s.enemy.hp / s.enemy.maxHp > 0.3
end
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
-- DataStore falhando: o que foi ganho não se perde, e a saída tenta de novo até gravar
S.save_falha = function(R, pl)
	local D = R.DataService
	local out: any = {}
	local mock = D.mockBackend()
	local tries, failFor = 0, 0
	local fake = { name = "falso", load = mock.load, erase = mock.erase, save = function(...)
		tries += 1
		if tries <= failFor then if tries % 2 == 0 then error("queda de rede") end return false, "error" end
		return mock.save(...)
	end }
	D.save(pl, false)
	task.wait(0.5)
	D.useBackend(fake)
	local slot = D.slot(pl)
	slot.gold = 4321
	tries, failFor = 0, 2
	-- sai com 2 falhas seguidas (uma delas estoura) e volta
	local ok = D.reload(pl)
	out.voltou = ok out.tentativas = tries out.ouro = D.slot(pl).gold
	-- outra sessão com o save na mão não pode ser sobrescrita
	local store = D.mockStore()
	local key = "u_" .. pl.UserId
	local before = store[key].data
	local okSave, why = mock.save(key, { lixo = true }, "outra-sessao", false)
	out.outraSessaoRecusada = okSave == false and why == "lock" and store[key].data == before
	D.useBackend(nil)
	out.certo = ok and tries == 3 and out.ouro == 4321 and out.outraSessaoRecusada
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
-- FxLume = "2,1": venceu 2 Chefes e acendeu 1 chama
S.lume = function(R, pl)
	local slot = R.DataService.slot(pl)
	local v = string.split(game.ReplicatedStorage:GetAttribute("FxLume") or "0,0", ",")
	local won, lit = tonumber(v[1]) or 0, tonumber(v[2]) or 0
	slot.tutorialDone = true
	slot.trainer.level = math.max(slot.trainer.level, 3 + won * 4)
	slot.stats.bossWins = {}
	for i = 1, won do slot.stats.bossWins["boss" .. i] = 1 end
	for cid, need in { lagoa = 1, vento = 2, ruina = 2 } do slot.contracts[cid] = if won >= need then { state = "done", clues = {}, ending = "talk" } else nil end
	slot.lume = lit
	R.DataService.push(pl)
	return won .. " " .. slot.lume
end
-- os achados. FxFind = id do achado: leva a pessoa a 12 passos dele (do lado da frente), com carta de Água ou Fogo na frente se ele pedir.
-- "all" = tudo achado, menos o nome da Lurdes (no Pico): lembre o dela e volte ao Lume para a cena. "zero" = nada achado
S.achados = function(R, pl)
	local slot = R.DataService.slot(pl)
	local F = require(game.ReplicatedStorage.Shared.Configs.Finds)
	local id = game.ReplicatedStorage:GetAttribute("FxFind") or "praca"
	slot.tutorialDone = true
	if id == "zero" then slot.finds = {} R.DataService.push(pl) return "nada achado" end
	if id == "all" then
		slot.finds = {}
		for _, f in F.List do slot.finds[f.id] = if f.id ~= "lurdes" then true else nil end
		id = "lurdes"
	end
	local f = F.ById[id]
	if not f then return "achado desconhecido: " .. tostring(id) end
	slot.finds[id] = nil
	if f.lock == "Water" or f.lock == "Fire" then
		local card = R.DataService.newCard(if f.lock == "Water" then "gotinha" else "brasinha", { origin = "teste" })
		R.DataService.addCard(pl, card, "teste", true)
		if #slot.deck >= 5 then table.remove(slot.deck) end
		table.insert(slot.deck, card.uuid)
		slot.vanguard = card.uuid
	end
	R.DataService.push(pl)
	local a = math.rad(f.yaw)
	pl.Character:PivotTo(CFrame.lookAt(f.pos + Vector3.new(math.sin(a) * 12, 3.4, math.cos(a) * 12), f.pos + Vector3.new(0, 3.4, 0)))
	return f.name.pt .. ", a 12 passos"
end
-- um Acontecimento já, perto da pessoa. FxHappen = golden | siege | brawl | star. Na vila ou ao lado de um Chefe não cabe nenhum:
-- nesse caso ela vai antes para a trilha da Mata
S.acontece = function(R, pl)
	local slot, Hap = R.DataService.slot(pl), R.HappeningService
	local G, W = require(game.ServerScriptService.Server.Map.Ground), require(game.ReplicatedStorage.Shared.Configs.World)
	slot.tutorialDone = true
	if (slot.trainer.past or "") == "" then slot.trainer.past = "cacador" end
	if pl:GetAttribute("InBattle") then return "em luta: termine antes" end
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
	if not r then return "sem corpo" end
	local bad = G.inVillage(r.Position.X, r.Position.Z)
	for _, b in W.Bosses do if (Vector3.new(b.pos.X, r.Position.Y, b.pos.Z) - r.Position).Magnitude < 60 then bad = true end end
	if bad then pl.Character:PivotTo(CFrame.new(104, 4, 16)) task.wait(0.6) end
	local kind = game.ReplicatedStorage:GetAttribute("FxHappen") or "golden"
	R.DataService.push(pl)
	return Hap.force(pl, kind) or ("sem lugar para " .. kind)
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
-- FxKeep = "janela" (abre a escolha de 3) ou "spark,cat" (já nas mãos)
S.lembra = function(R, pl)
	local slot = R.DataService.slot(pl)
	local v = game.ReplicatedStorage:GetAttribute("FxKeep") or "janela"
	slot.tutorialDone = true
	if v == "janela" then return R.KeepsakeService.gift(pl) end
	slot.keep.have = if v == "" then {} else string.split(v, ",")
	slot.keep.picks = math.max(slot.keep.picks, #slot.keep.have)
	R.DataService.push(pl)
	return #slot.keep.have
end
-- luta de um Procurado na hora, com a regra dele. FxWanted = id do cartaz (Configs/Wanted.Order); no nível em que a pessoa a encontraria
S.procurado = function(R, pl)
	local Wanted = require(game.ReplicatedStorage.Shared.Configs.Wanted)
	local w = Wanted.Posters[game.ReplicatedStorage:GetAttribute("FxWanted") or "brasao"]
	if not w then return "cartazes: " .. table.concat(Wanted.Order, ", ") end
	local slot = R.DataService.slot(pl)
	slot.tutorialDone = true
	if w.night then game:GetService("Lighting").ClockTime = 22 end
	local level = require(game.ReplicatedStorage.Shared.Configs.Enemies).wildLevel(w.level, w.top, slot.trainer.level)
	local b = R.CombatService.begin({ pl }, { kind = "mob", species = w.species, level = level, twist = w.id })
	if not b then return "a luta nao comecou (ja esta em outra?)" end
	R.__fxB = b -- fx_hp, fx_end e os outros fx_ mexem nesta
	return { id = b.id, cartaz = w.id, nivel = level, vida = b.enemy.maxHp }
end
-- deixa quem testa com as chamas pedidas: os Chefes que as deram contam como vencidos
local function flames(R, pl, n: number)
	local slot = R.DataService.slot(pl)
	slot.tutorialDone = true
	if (slot.trainer.past or "") == "" then slot.trainer.past = "cacador" end
	slot.lume = math.clamp(n, 0, 3)
	for i = 1, slot.lume do slot.stats.bossWins["boss" .. i] = math.max(1, slot.stats.bossWins["boss" .. i] or 0) end
	return slot
end
-- o Poço. FxWell = andar em que a descida começa (0 = parada na borda, com a 1ª chama acesa); FxWellPot = ouro que já está no bolo;
-- FxWellDoor = keep | sip | pocket | seal | spark (o prêmio da 1ª porta); FxWellEvent = chest | fisher | trade (começa num acontecimento); FxWellLow = true: pouca vida
S.poco = function(R, pl)
	local a = game.ReplicatedStorage
	local W = require(a.Shared.Configs.Well)
	if pl:GetAttribute("InBattle") then return "em luta: termine antes" end
	flames(R, pl, math.max(1, tonumber(a:GetAttribute("FxFlames")) or 1))
	R.DataService.push(pl)
	local at, eye = W.Pos + Vector3.new(4.8, 3.4, 5.7), W.Pos + Vector3.new(0, 3.4, 0)
	pl.Character:PivotTo(CFrame.lookAt(at, eye))
	local n = math.floor(tonumber(a:GetAttribute("FxWell")) or 0)
	if n <= 0 then return "na borda do poço" end
	local prize, event = a:GetAttribute("FxWellDoor"), a:GetAttribute("FxWellEvent")
	if prize and not W.Prizes[prize] then return "prêmios: " .. table.concat(W.PrizeOrder, ", ") end
	if event and not W.Events[event] then return "acontecimentos: " .. table.concat(W.EventOrder, ", ") end
	local ok = R.WellService.force(pl, { from = math.min(n, 200), gold = tonumber(a:GetAttribute("FxWellPot")), door = prize, event = event, low = a:GetAttribute("FxWellLow") == true })
	return if ok then "descendo para o andar " .. n else "a descida nao comecou"
end
-- em frente ao mural da vila. FxFlames = quantas chamas acesas (0 a 3); FxDone = "brasao,gemeas" para já ter carimbos
S.mural = function(R, pl)
	local M = require(game.ReplicatedStorage.Shared.Configs.WantedBoard)
	local slot = flames(R, pl, tonumber(game.ReplicatedStorage:GetAttribute("FxFlames")) or 1)
	slot.wanted = {}
	for _, id in string.split(game.ReplicatedStorage:GetAttribute("FxDone") or "", ",") do if id ~= "" then slot.wanted[id] = true end end
	R.DataService.push(pl)
	local to = M.Pos + Vector3.new(0, 3.4, 0)
	pl.Character:PivotTo(CFrame.lookAt(to + Vector3.new(0, 0, 8), to))
	return "mural, chamas: " .. slot.lume
end
-- FxWanted = id do cartaz: deixa a uns 12 passos dele, com a chama certa, ainda por capturar e, no escuro, de noite
S.procurado_mapa = function(R, pl)
	local Wanted = require(game.ReplicatedStorage.Shared.Configs.Wanted)
	local w = Wanted.Posters[game.ReplicatedStorage:GetAttribute("FxWanted") or "brasao"]
	if not w then return "cartazes: " .. table.concat(Wanted.Order, ", ") end
	local slot = flames(R, pl, math.max(w.flame, R.DataService.slot(pl).lume or 0))
	slot.wanted[w.id] = nil
	if w.night then game:GetService("Lighting").ClockTime = 22 end
	R.DataService.push(pl)
	local at = require(game.ServerScriptService.Server.Map.Ground).near(w.pos + Vector3.new(0, 0, 12))
	pl.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3.4, 0), w.pos + Vector3.new(0, 3.4, 0)))
	return w.name.pt .. ", a 12 passos"
end
-- um passo próprio da Jornada. FxStep = id (Configs/Steps.Order); FxStepN = partes já feitas. Tudo o que vem antes fica pronto,
-- a pessoa no nível da hora e a uns 12 passos do lugar da vez. FxStepTired = derrotas que a criatura do passo já contou (0 a 4). Sem FxStep: a lista
S.passo = function(R, pl)
	local RS = game.ReplicatedStorage
	local Steps = require(RS.Shared.Configs.Steps)
	local J = require(RS.Shared.Configs.Journey)
	local Rules = require(RS.Shared.Logic.StepRules)
	local d = Steps.ById[RS:GetAttribute("FxStep") or "fuga"]
	if not d then return "passos: " .. table.concat(Steps.Order, ", ") end
	R.StepService.reset(pl)
	local slot = flames(R, pl, d.chapter - 1)
	for i = d.chapter, #J.Flames do slot.stats.bossWins[J.Flames[i].boss] = nil end -- com o Chefe vencido o passo não existiria
	slot.steps = {}
	for i = 1, d.chapter do
		for _, st in J.Chapters[i].steps do
			if st.step == d.id then break end
			if st.step then slot.steps[st.step] = Steps.ById[st.step].total
			elseif st.contract then
				local c = slot.contracts[st.contract] or { clues = {}, choices = {} }
				c.state, c.ending, c.heard = "done", c.ending or "fight", true
				slot.contracts[st.contract] = c
			end
		end
	end
	local n = math.clamp(math.floor(tonumber(RS:GetAttribute("FxStepN")) or 0), 0, d.total - 1)
	if n > 0 then slot.steps[d.id] = n end
	slot.tired = { [d.id] = if d.foe then math.clamp(math.floor(tonumber(RS:GetAttribute("FxStepTired")) or 0), 0, Steps.TiredMax) else nil }
	slot.trainer.level, slot.trainer.xp = d.level, 0
	R.DataService.push(pl)
	local to = Rules.place(d.id, n) :: Vector3
	local at = require(game.ServerScriptService.Server.Map.Ground).near(to + Vector3.new(0, 0, 12))
	pl.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3.4, 0), to + Vector3.new(0, 3.4, 0)))
	return ("%s, parte %d de %d, nivel %d"):format(d.id, n + 1, d.total, d.level)
end
-- nenhuma criatura solta corre atrás de quem testa por FxSecs segundos (padrão 600): para olhar o mapa com calma
S.calma = function(R, pl)
	local secs = tonumber(game.ReplicatedStorage:GetAttribute("FxSecs")) or 600
	R.WorldSpawns.calm(pl, secs)
	return secs
end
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
-- luta de verdade contra o Chefe do mapa (atributo FxBoss), do jeito que o jogador começa
S.chefe = function(R, pl)
	local id = game.ReplicatedStorage:GetAttribute("FxBoss") or "boss1"
	for _, c in R.WorldSpawns.creatures() do
		if c.boss == id then
			local slot = R.DataService.slot(pl)
			return { ok = R.WorldSpawns.startEncounter({ pl }, c.id, false), frasco = slot.campfire.flask, perdas = slot.stats.bossLosses[id] or 0 }
		end
	end
	return "sem chefe"
end
-- a luta com emoção, a um toque de cada novidade: barra do Supremo cheia e a criatura mais perto já em luta (ela avisa o que vai fazer).
-- FxVida = fração da vida com que o inimigo começa (padrão 0.3: o Supremo derruba e o golpe final aparece)
S.emocao = function(R, pl)
	local slot = R.DataService.slot(pl)
	slot.tutorialDone = true
	slot.stats.surge, slot.stats.wins = 100, math.max(slot.stats.wins, 8)
	R.DataService.push(pl)
	local me = pl.Character.HumanoidRootPart.Position
	local best, bd = nil, math.huge
	for _, c in R.WorldSpawns.creatures() do
		local d = (c.part.Position - me).Magnitude
		if not c.boss and d < bd then best, bd = c, d end
	end
	if not best or not R.WorldSpawns.startEncounter({ pl }, best.id, false) then return "sem criatura" end
	local b = R.CombatService.battleOf(pl)
	if b then b.enemy.hp = math.max(1, math.floor(b.enemy.maxHp * (tonumber(game.ReplicatedStorage:GetAttribute("FxVida")) or 0.3))) end
	return { especie = best.species, barra = 100, vida = b and b.enemy.hp }
end
-- na luta aberta: deixa a pessoa com 32% de vida. O próximo golpe que entrar liga o Por um Fio
S.porumfio = function(R, pl)
	local b = R.CombatService.battleOf(pl)
	if not b then return "sem luta" end
	local p = b.byUser[pl.UserId]
	p.hp, p.shield = math.floor(p.maxHp * 0.32), 0
	p.veteran, p.thread = true, nil
	return p.hp
end
-- a primeira luta de verdade outra vez (Supremo antes do Selo), sem passar pela criação do save
S.primeiraluta = function(R, pl)
	if R.CombatService.battleOf(pl) then return "já em luta" end
	local slot = R.DataService.slot(pl)
	slot.firstCaptureDone, slot.seals = false, math.max(slot.seals, 2)
	local L = require(game.ReplicatedStorage.Shared.Configs.BalanceConfig).Lesson
	return R.CombatService.begin({ pl }, { kind = "mob", species = L.Second, level = 1, firstStrike = true, tutorial = true }) ~= nil
end
-- joga a luta atual até o fim, em tempo real, como um jogador médio: a defesa é do robô do cliente, as ações são daqui.
-- Serve para comparar o relógio de verdade com o do simulador (ferramentas/simula). Resultado em RS:GetAttribute("FxJoga").
S.joga = function(R, pl)
	local RSx = game.ReplicatedStorage
	local b = cur(R, pl)
	if not b then return "sem luta" end
	local think = tonumber(RSx:GetAttribute("FxThink")) or 3.5
	pl:SetAttribute("DevBot", "parry") pl:SetAttribute("DevBotP", tonumber(RSx:GetAttribute("FxP")) or 0.8) pl:SetAttribute("DevBotQTE", true)
	RSx:SetAttribute("FxJoga", nil)
	local t0 = os.clock()
	task.spawn(function()
		local C, q = R.CombatService, b.byUser[pl.UserId]
		local minHp, fases = 1, {}
		while not b.done and os.clock() - t0 < 900 do
			task.wait(0.1)
			minHp = math.min(minHp, q.hp / q.maxHp)
			local snap = C.snapshotOf(pl)
			if snap and snap.enemy.stage and not fases[snap.enemy.stage] then fases[snap.enemy.stage] = math.floor(os.clock() - t0) end
			if b.phase == "player" and not q.mainDone and not q.qte and snap then
				task.wait(think * (0.6 + math.random() * 0.8))
				if b.done or b.phase ~= "player" or q.mainDone then continue end
				snap = C.snapshotOf(pl)
				local y = snap.you
				local best
				for _, t in y.techs do if t.ap <= y.ap and (not best or t.power > best.power) then best = t end end
				local d
				if y.hp / y.maxHp < 0.5 and y.flask > 0 and not y.flaskUsed then d = { action = "Flask" }
				elseif y.overdrive >= y.overdriveMax then d = { action = "Overdrive" }
				elseif domain(snap) then d = { action = "Domain" }
				elseif not snap.enemy.status and y.aimShots < 1 and y.ap >= 3 then d = { action = "Aim" }
				elseif best then d = { action = "Tech", idx = best.idx }
				else d = { action = "Basic" } end
				d.battleId = b.id
				C.act(pl, d)
				task.wait(0.5)
			end
		end
		RSx:SetAttribute("FxJoga", game:GetService("HttpService"):JSONEncode({ segundos = math.floor(os.clock() - t0), turnos = b.turn, venceu = b.enemy.hp <= 0, vidaMin = math.floor(minHp * 100), fases = fases, estilo = C.snapshotOf(pl) and C.snapshotOf(pl).style.rank }))
		pl:SetAttribute("DevBot", nil)
	end)
	return "jogando"
end
-- robô jogando sem parar por FxMin minutos (padrão 60): criaturas e Chefes de verdade, uma luta atrás da outra.
-- Conta lutas, erros do servidor e memória. Resultado parcial a cada minuto em RS:GetAttribute("FxMaratona").
S.maratona = function(R, pl)
	local RSx, Http, LogS = game.ReplicatedStorage, game:GetService("HttpService"), game:GetService("LogService")
	local minutes = tonumber(RSx:GetAttribute("FxMin")) or 60
	local out: any = { lutas = 0, vitorias = 0, derrotas = 0, capturas = 0, presas = 0, erros = 0, memInicio = math.floor(game:GetService("Stats"):GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.Internal)), chefes = 0 }
	local first: { string } = {}
	local conn = LogS.MessageOut:Connect(function(msg, kind)
		if kind == Enum.MessageType.MessageError then out.erros += 1 if #first < 5 then table.insert(first, msg:sub(1, 160)) end end
	end)
	local t0 = os.clock()
	local function report(done: boolean)
		out.minutos = math.floor((os.clock() - t0) / 6) / 10
		out.mem = math.floor(game:GetService("Stats"):GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.Internal))
		out.lua = math.floor(gcinfo() / 102.4) / 10 out.partes = #workspace:GetDescendants() out.tela = #pl.PlayerGui:GetDescendants()
		out.fps = math.floor(workspace:GetRealPhysicsFPS()) out.nivel = R.DataService.slot(pl).trainer.level
		out.fim = done out.primeiros = first
		RSx:SetAttribute("FxMaratona", Http:JSONEncode(out))
	end
	pl:SetAttribute("DevBotQTE", true)
	task.spawn(function()
		local C, WS = R.CombatService, R.WorldSpawns
		local lastReport = 0
		while os.clock() - t0 < minutes * 60 and pl.Parent do
			if os.clock() - lastReport > 60 then lastReport = os.clock() report(false) end
			local slot = R.DataService.slot(pl)
			slot.seals = math.max(slot.seals, 5) slot.campfire.flask = 2
			-- a coleção não pode encher e travar a captura
			local n = 0
			for u in slot.cards do n += 1 if n > 60 and not table.find(slot.deck, u) then R.DataService.removeCard(pl, u) end end
			local pool, bosses = {}, {}
			for _, c in WS.creatures() do if c.boss then table.insert(bosses, c) elseif not c.engaged then table.insert(pool, c) end end
			local boss = out.lutas % 6 == 5
			local c = if boss then bosses[math.random(1, #bosses)] else pool[math.random(1, math.max(1, #pool))]
			pl:SetAttribute("DevBot", if math.random() < 0.3 then "dodge" else "parry") pl:SetAttribute("DevBotP", 0.6 + math.random() * 0.38)
			if c and WS.startEncounter({ pl }, c.id, math.random() < 0.5) then
				out.lutas += 1
				if c.boss then out.chefes += 1 end
				local b = C.battleOf(pl)
				local q = b.byUser[pl.UserId]
				local f0 = os.clock()
				while not b.done and os.clock() - f0 < 900 do
					task.wait(0.2)
					if b.phase == "player" and not q.mainDone and not q.qte and not q.downed then
						task.wait(0.4)
						local snap = C.snapshotOf(pl)
						if snap and not b.done and b.phase == "player" and not q.mainDone then
							local y = snap.you
							local opts = { { action = "Basic" } }
							for _, t in y.techs do if t.ap <= y.ap then table.insert(opts, { action = "Tech", idx = t.idx }) end end
							if y.overdrive >= y.overdriveMax then table.insert(opts, { action = "Overdrive" }) end
							if y.ap >= 1 and y.aimShots < 3 then table.insert(opts, { action = "Aim" }) end
							if y.flask > 0 and not y.flaskUsed and y.hp < y.maxHp then table.insert(opts, { action = "Flask" }) end
							if snap.enemy.broken and not snap.enemy.isBoss then table.insert(opts, { action = "Seal" }) end
							if #q.deck > 1 then table.insert(opts, { action = "Swap", idx = math.random(1, #q.deck) }) end
							local d: any = opts[math.random(1, #opts)]
							-- metade das vezes joga a sério: Overdrive cheio ou a técnica mais forte
							if math.random() < 0.5 then for _, o in opts do if o.action == "Overdrive" then d = o break elseif o.action == "Tech" then d = o end end end
							d.battleId = b.id
							C.act(pl, d)
						end
					end
				end
				if not b.done then out.presas += 1 C.leave(pl) elseif b.captured then out.capturas += 1 elseif b.enemy.hp <= 0 then out.vitorias += 1 else out.derrotas += 1 end
				task.wait(6)
			else task.wait(1) end
		end
		conn:Disconnect()
		pl:SetAttribute("DevBot", nil)
		report(true)
	end)
	return "correndo por " .. minutes .. " min"
end
-- regras que já quebraram uma vez (docs/trabalho/REVISAO-CODIGO.md), conferidas com o jogo ligado
S.regras_vivas = function(R, pl)
	local D, C, WS, St, Tr = R.DataService, R.CombatService, R.WorldSpawns, R.StoryService, R.TrainerService
	local Story = require(game.ReplicatedStorage.Shared.Configs.Story)
	local Gear = require(game.ReplicatedStorage.Shared.Configs.Gear)
	local CS = game:GetService("CollectionService")
	local out: any = {}
	local slot = D.slot(pl)
	slot.tutorialDone = true
	slot.trainer.level = math.max(slot.trainer.level, 10)
	for _, c in WS.creatures() do if not c.boss then WS.remove(c.id) end end
	local function check(name: string, ok: any, extra: any?) out[name] = if ok then "ok" else "FALHOU " .. tostring(extra) end
	local function go(pos: Vector3) pl.Character:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 4))) task.wait(0.3) end
	local function npc(id: string): BasePart for _, p in CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == id then return p end end error("sem " .. id) end
	local function free() local t = os.clock() while (pl:GetAttribute("InBattle") or not pl.Character) and os.clock() - t < 20 do task.wait(0.2) end task.wait(0.5) end
	local function win(b: any)
		local q = b.byUser[pl.UserId]
		local t = os.clock()
		while not b.done and os.clock() - t < 60 do
			b.enemy.hp = 1 q.hp = q.maxHp
			if b.phase == "player" and not q.mainDone and not q.qte then C.act(pl, { action = "Basic", battleId = b.id }) end
			task.wait(0.2)
		end
		free()
	end
	-- 3: o dado paga uma vez, mesmo com o botão apertado seis vezes
	local cid = Story.Order[1]
	local ct = Story.Contracts[cid]
	slot.contracts[cid] = { state = "ready", clues = {} }
	local f = slot.friendship[ct.npc]
	local pts0 = f and f.points or 0
	St.roll = function() return 20 end
	go(npc(ct.npc).Position)
	for _ = 1, 6 do St.choose(pl, { npc = ct.npc, opt = "end_talk" }) end
	task.wait(3.6)
	St.choose(pl, { npc = ct.npc, opt = "end_talk" })
	task.wait(3.6)
	local pts = slot.friendship[ct.npc].points - pts0
	check("dado_paga_uma_vez", slot.contracts[cid].state == "done" and pts == ct.endings.talk.friend, pts)
	-- 4: caçada volta depois de sair, e nunca em dobro
	local c2 = Story.Order[2]
	slot.contracts[c2] = { state = "hunt", clues = {} }
	local function hunted(): number local n = 0 for _, c in WS.creatures() do if c.ownerId == pl.UserId and c.part:GetAttribute("ContractId") == c2 then n += 1 end end return n end
	St.resume(pl) St.resume(pl)
	local h1 = hunted()
	for _, c in WS.creatures() do if c.ownerId == pl.UserId then WS.remove(c.id) end end
	St.resume(pl)
	check("cacada_volta", h1 == 1 and hunted() == 1, h1 .. "/" .. hunted())
	for _, c in WS.creatures() do if c.ownerId == pl.UserId then WS.remove(c.id) end end
	slot.contracts[c2] = nil
	-- 5: de noite a conversa acontece onde o morador está
	local L = game:GetService("Lighting")
	local clock = L.ClockTime
	local home = npc("mara").Position
	L.ClockTime = 20
	local t = os.clock()
	local lastPos = Vector3.zero
	while os.clock() - t < 60 do task.wait(1) local p = npc("mara").Position if (p - lastPos).Magnitude < 0.05 and (p - home).Magnitude > 3 then break end lastPos = p end
	slot.friendship.mara = slot.friendship.mara or { points = 0, claimed = 0, lastTalk = 0 }
	slot.friendship.mara.lastTalk = 0
	local before = slot.friendship.mara.points
	go(npc("mara").Position)
	St.choose(pl, { npc = "mara", opt = "talk_npc" })
	check("morador_de_noite", (npc("mara").Position - home).Magnitude > 3 and slot.friendship.mara.points == before + 1, math.floor((npc("mara").Position - home).Magnitude))
	L.ClockTime = clock
	-- 15: descansar na fogueira enche o Frasco
	go(CS:GetTagged("Fogueira")[1].Position)
	slot.campfire.flask = 0
	Tr.rest(pl)
	check("fogueira_enche_frasco", slot.campfire.flask > 0, slot.campfire.flask)
	-- 6: perdeu? a criatura brava ao lado espera alguns segundos
	local r = pl.Character.HumanoidRootPart
	local wild = WS.spawnNow("cascalho", r.Position + Vector3.new(3, 0, 0), 3)
	wild.aggressive = true
	WS.startEncounter({ pl }, wild.id, false)
	local b = C.battleOf(pl)
	b.byUser[pl.UserId].hp = 1 for _, c in b.byUser[pl.UserId].deck do c.hp = 1 end
	pl:SetAttribute("DevBot", nil)
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 60 do
		b.enemy.hp = b.enemy.maxHp
		local q = b.byUser[pl.UserId] q.hp = math.min(q.hp, 1)
		if b.phase == "player" and not q.mainDone and not q.qte then C.act(pl, { action = "Basic", battleId = b.id }) end
		task.wait(0.2)
	end
	free()
	local again = false
	local t1 = os.clock()
	while os.clock() - t1 < 3 do if pl:GetAttribute("InBattle") then again = true end task.wait(0.1) end
	check("derrota_da_folga", b.done and WS.isSafe(pl) and not again, tostring(b.done) .. tostring(again))
	WS.remove(wild.id)
	free()
	-- 11: óleo dura 3 lutas
	pl:SetAttribute("DevBot", "parry") pl:SetAttribute("DevBotP", 1)
	slot.campfire.oils = { Fire = 3 }
	local left = {}
	for _ = 1, 3 do
		local w = C.begin({ pl }, { kind = "wild", species = "pluma", level = 1 })
		if not w then break end
		local t2 = os.clock()
		while w.phase ~= "player" and os.clock() - t2 < 10 do task.wait(0.1) end
		C.act(pl, { action = "Aim", battleId = w.id })
		task.wait(0.3)
		win(w)
		table.insert(left, slot.campfire.oils.Fire or 0)
	end
	check("oleo_dura_3", #left == 3 and left[1] == 2 and left[2] == 1 and left[3] == 0, table.concat(left, ","))
	-- 9: a Memória do Dia não conta como Chefe vencido nem dá a carta dele
	local w0 = slot.stats.bossWins.boss3 or 0
	local function has(sp: string): number local n = 0 for _, c in slot.cards do if c.species == sp then n += 1 end end return n end
	local v0 = has("ventania")
	local day = C.begin({ pl }, { kind = "boss", bossId = "boss3", level = 8, daily = true })
	win(day)
	check("memoria_do_dia", (slot.stats.bossWins.boss3 or 0) == w0 and has("ventania") == v0, has("ventania"))
	-- 16: Chefe do mapa não fica preso com quem está lutando
	local free1 = false
	for _, c in WS.creatures() do
		if c.boss == "boss1" then
			WS.startEncounter({ pl }, c.id, false)
			free1 = not c.engaged and pl:GetAttribute("InBattle") ~= nil
			win(C.battleOf(pl))
		end
	end
	check("chefe_sem_fila", free1)
	-- melhorar a arma: cobra o preço certo, para no teto e nunca fica devendo
	local Buy = Tr.buy
	if Buy then
		go(npc("brasa").Position)
		slot.gold = 1000 slot.trainer.weaponLevels = {}
		for _ = 1, 9 do Buy(pl, { item = "upgrade" }) end
		local lv = Gear.weaponLevel(slot.trainer, slot.trainer.weapon)
		check("melhorar_arma", lv == 3 and slot.gold == 1000 - 120 - 280 - 600, lv .. " " .. slot.gold)
	end
	pl:SetAttribute("DevBot", nil)
	return out
end
-- volta inteira: do perfil zerado até vencer o último Chefe, em tempo real, com cada robô de FxVoltaRobos.
-- Usa as portas do jogo: criaturas do mapa, contratos, banca, fogueira. Só o caminho andado é teleporte. Resultado em RS:GetAttribute("FxVolta").
local ROBOS = {
	novato = { style = "parry", p = 0.25, qte = 0.45, think = 3 }, iniciante = { style = "dodge", p = 0.70, qte = 0.65, think = 2.6 },
	medio = { style = "parry", p = 0.80, qte = 0.85, think = 2.2 }, experiente = { style = "parry", p = 0.95, qte = 0.97, think = 1.6 },
}
S.volta = function(R, pl)
	local RSx, Http, CS = game.ReplicatedStorage, game:GetService("HttpService"), game:GetService("CollectionService")
	local D, C, WS, St, Tr = R.DataService, R.CombatService, R.WorldSpawns, R.StoryService, R.TrainerService
	local Sh = RSx.Shared
	local Cards, Enemies, Story, Gear, Talents = require(Sh.Configs.Cards), require(Sh.Configs.Enemies), require(Sh.Configs.Story), require(Sh.Configs.Gear), require(Sh.Configs.Talents)
	local DV, CM = require(Sh.Logic.DeckValidator), require(Sh.Logic.CombatMath)
	local names = string.split(RSx:GetAttribute("FxVoltaRobos") or "iniciante,medio,experiente", ",")
	local cap = (tonumber(RSx:GetAttribute("FxVoltaMin")) or 150) * 60
	local rng = Random.new()
	local all: any = { erros = 0, robos = {} }
	local conn = game:GetService("LogService").MessageOut:Connect(function(msg, kind) if kind == Enum.MessageType.MessageError then all.erros += 1 all.ultimoErro = msg:sub(1, 160) end end)
	local function save() RSx:SetAttribute("FxVolta", Http:JSONEncode(all)) end
	local function go(pos: Vector3) if pl.Character then pl.Character:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 4))) end task.wait(0.4) end
	local function npc(id: string): Vector3 for _, p in CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == id then return p.Position end end return Vector3.zero end
	local function one(name: string)
		local me = ROBOS[name]
		D.restoreTestProfile(pl) task.wait(1)
		local slot = D.slot(pl)
		slot.tutorialDone = true
		local t0 = os.clock()
		local out: any = { robo = name, lutas = 0, capturas = 0, derrotas = 0, chefes = {}, contratos = 0 }
		table.insert(all.robos, out)
		pl:SetAttribute("DevBot", me.style) pl:SetAttribute("DevBotP", me.p)
		local function fight(want: boolean): boolean
			local b = C.battleOf(pl)
			if not b then return false end
			local q = b.byUser[pl.UserId]
			local f0 = os.clock()
			out.lutas += 1
			while not b.done and os.clock() - f0 < 900 do
				task.wait(0.15)
				if b.phase == "player" and not q.mainDone and not q.qte and not q.downed then
					task.wait(me.think * rng:NextNumber(0.6, 1.4))
					local s = C.snapshotOf(pl)
					if b.done or b.phase ~= "player" or q.mainDone or not s then continue end
					pl:SetAttribute("DevBotQTE", rng:NextNumber() < me.qte)
					local y, best = s.you, nil
					for _, t in y.techs do if t.ap <= y.ap and (not best or t.power > best.power) then best = t end end
					local d: any
					if want and s.enemy.broken and y.seals > 0 then d = { action = "Seal" }
					elseif y.hp / y.maxHp < 0.5 and y.flask > 0 and not y.flaskUsed then d = { action = "Flask" }
					elseif y.overdrive >= y.overdriveMax then d = { action = "Overdrive" }
					elseif domain(s) then d = { action = "Domain" }
					elseif not s.enemy.status and y.aimShots < 1 and y.ap >= 3 then d = { action = "Aim" }
					elseif best then d = { action = "Tech", idx = best.idx } else d = { action = "Basic" } end
					d.battleId = b.id
					C.act(pl, d)
					task.wait(0.4)
				end
			end
			if not b.done then out.presas = (out.presas or 0) + 1 C.leave(pl) end
			if b.captured then out.capturas += 1 end
			local win = b.done and (b.enemy.hp <= 0 or b.captured ~= nil)
			if not win then out.derrotas += 1 end
			task.wait(5)
			local offer = slot.keep.offer
			if #offer > 0 then task.wait(1) if R.KeepsakeService.pick(pl, offer[rng:NextInteger(1, #offer)]) then out.lembrancas = (out.lembrancas or 0) + 1 end end
			out.minutos, out.nivel, out.ouro = math.floor((os.clock() - t0) / 6) / 10, slot.trainer.level, slot.gold
			save()
			return win
		end
		-- fogueira e banca: descansa, escolhe Talento, monta o deck, compra
		local function camp(enemyEl: string?)
			local tr = slot.trainer
			go(CS:GetTagged("Fogueira")[1].Position) Tr.rest(pl)
			while #tr.talents < Tr.allowedTalents(tr.level) do
				local r = Talents.roll(rng, tr.talents, nil, 3)
				if #r == 0 then break end
				table.insert(tr.talents, r[rng:NextInteger(1, #r)])
			end
			local lim, list, bestU = CM.deckCostLimit(tr.level), {}, {}
			for u, c in slot.cards do local o = bestU[c.species] if not o or c.sync > slot.cards[o].sync then bestU[c.species] = u end end
			for _, u in bestU do table.insert(list, u) end
			local bs, bd, bv = -1, nil, nil
			for _ = 1, 40 do
				local bag, d, cost = table.clone(list), {}, 0
				while #bag > 0 and #d < 6 do local u = table.remove(bag, rng:NextInteger(1, #bag)) :: string local sp = Cards.Species[slot.cards[u].species] if cost + sp.cost <= lim then table.insert(d, u) cost += sp.cost end end
				local r = DV.validate(d, slot.cards, tr.level)
				local van, vs = d[1], -1
				for _, u in d do
					local sp = Cards.Species[slot.cards[u].species]
					local v = sp.atk * (if enemyEl then require(Sh.Logic.Elements).multiplier(sp.element, enemyEl) else 1) * (if sp.class == "Support" then 0.6 else 1)
					if v > vs then vs, van = v, u end
				end
				local score = (r.atkBonus or 0) * 100 + #d * 6 + vs * 0.6
				if r.ok and score > bs then bs, bd, bv = score, d, van end
			end
			if bd then slot.deck, slot.vanguard = bd, bv end
			go(npc("brasa"))
			while slot.seals < 5 and slot.gold >= 80 do Tr.buy(pl, { item = "seal" }) end
			if slot.gold >= 320 and not slot.flags.own_bow then Tr.buy(pl, { item = "bow" }) if slot.flags.own_bow then tr.weapon = "bow" end end
			while true do local c = Gear.UpgradeCosts[Gear.weaponLevel(tr, tr.weapon) + 1] if tr.weapon == "crossbow" or not c or slot.gold < c + 150 then break end Tr.buy(pl, { item = "upgrade" }) end
			D.push(pl)
		end
		local nextBoss, cool, lastLv, tries = 1, 0, 0, {}
		while Enemies.BossOrder[nextBoss] and os.clock() - t0 < cap and pl.Parent do
			local lv = slot.trainer.level
			if lv ~= lastLv or slot.campfire.flask < 1 then lastLv = lv camp() end
			-- contrato: aceita, acha as pistas e escolhe um final
			local did = false
			for _, cid in Story.Order do
				local ct = Story.Contracts[cid]
				local st = slot.contracts[cid]
				if lv >= ct.level and (not st or st.state ~= "done") then
					did = true
					go(npc(ct.npc)) St.choose(pl, { npc = ct.npc, opt = "accept" })
					for i = 1, #ct.clues do St.investigate(pl, cid, i) end
					go(npc(ct.npc)) St.choose(pl, { npc = ct.npc, opt = if rng:NextNumber() < 0.5 then "end_talk" else "end_fight" })
					task.wait(4)
					for _ = 1, 4 do
						if slot.contracts[cid].state ~= "hunt" then break end
						St.resume(pl)
						for _, c in WS.creatures() do if c.ownerId == pl.UserId and not c.only and WS.startEncounter({ pl }, c.id, true) then fight(false) camp() break end end
					end
					if slot.contracts[cid].state == "done" then out.contratos += 1 else out.preso = cid .. " " .. slot.contracts[cid].state end
					break
				end
			end
			if did and not out.preso then continue end
			local id = Enemies.BossOrder[nextBoss]
			local def = Enemies.Bosses[id]
			if lv >= math.max(def.needLevel, def.level - 1) and cool <= 0 then
				camp(def.element)
				for _, c in WS.creatures() do
					if c.boss == id and WS.startEncounter({ pl }, c.id, false) then
						tries[id] = (tries[id] or 0) + 1
						local f0 = os.clock()
						if fight(false) then
							out.chefes[id] = { tentativas = tries[id], segundos = math.floor(os.clock() - f0), aosMinutos = math.floor((os.clock() - t0) / 6) / 10, nivel = lv }
							nextBoss += 1
							-- leva a chama para casa
							go(require(Sh.Configs.Journey).Pos + Vector3.new(0, 0, 6)) task.wait(1)
							out.chamas = R.LumeService.light(pl) or out.chamas
							task.wait(6)
						else cool = if tries[id] % 2 == 1 then 0 else 4 end
						break
					end
				end
			else
				cool -= 1
				local pool = {}
				for _, c in WS.creatures() do if not c.boss and not c.engaged and not c.ownerId then table.insert(pool, c) end end
				local c = pool[rng:NextInteger(1, math.max(1, #pool))]
				if not c then task.wait(3) continue end
				go(c.part.Position)
				task.wait(8) -- o tempo de andar até ela
				if not pl:GetAttribute("InBattle") then WS.startEncounter({ pl }, c.id, rng:NextNumber() < 0.5) end
				local known = false
				for _, k in slot.cards do if k.species == c.species then known = true end end
				fight(not known)
			end
		end
		out.fim = if Enemies.BossOrder[nextBoss] then "parou no " .. Enemies.BossOrder[nextBoss] else "venceu os 3 Chefes"
		out.minutos = math.floor((os.clock() - t0) / 6) / 10
		save()
	end
	task.spawn(function()
		for _, n in names do if ROBOS[n] then local ok, err = pcall(one, n) if not ok then all.erros += 1 all.ultimoErro = tostring(err):sub(1, 200) end end end
		all.acabou = true
		save()
		conn:Disconnect()
		pl:SetAttribute("DevBot", nil)
	end)
	return "dando a volta com " .. table.concat(names, ", ")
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
-- Obras do Lume: deixa a um passo da novidade, ao lado do quadro. FxWorks = degraus já feitos (0, 7, 15 ou 23: título, festa, estátua);
-- FxRank = patente (2 a 8) para ver a vila que lembra, enquanto o sistema de patentes não a escreve
S.obras = function(R, pl)
	local RS = game:GetService("ReplicatedStorage")
	local W = require(RS.Shared.Configs.Works)
	local slot = R.DataService.slot(pl)
	local done = math.clamp(tonumber(RS:GetAttribute("FxWorks")) or 0, 0, 23)
	local rank = tonumber(RS:GetAttribute("FxRank"))
	slot.tutorialDone = true
	slot.works, slot.worksDay = {}, {}
	for n = 0, done - 1 do local id = W.Order[n % #W.Order + 1] slot.works[id] = (slot.works[id] or 0) + 1 end
	for _, mark in W.Marks do if done >= mark.n then slot.worksDay["m" .. mark.n] = 1 end end
	slot.gold = math.max(slot.gold, 600)
	for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth" } do slot.materials[el] = math.max(slot.materials[el] or 0, 12) end
	if rank then slot.renown = { rank = rank } end
	R.DataService.push(pl)
	local at = W.Board.pos + Vector3.new(0, 3.4, 0)
	pl.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 0, 7), at))
	return "quadro das obras, degraus: " .. done
end

-- Liga do Vale. FxLiga = caio | pipo ... toupeira | alzira (vazio = pipo); deixa a um passo dele, com o que ele exige. FxLigaBeat = "brasa" (os outros do
-- mesmo brasão já vencidos: a próxima vitória dá o brasão) ou "todos" (os nove e o Caio vencidos, para a Campeã e a Volta de Ouro)
S.liga = function(R, pl)
	local a = game.ReplicatedStorage
	local L = require(a.Shared.Configs.League)
	local npc = a:GetAttribute("FxLiga") or "pipo"
	local who = L.person(npc)
	if not who then return "quem: " .. table.concat(L.Npcs, ", ") end
	if pl:GetAttribute("InBattle") then return "em luta: termine antes" end
	local r = L.Rivals[npc]
	local beat = a:GetAttribute("FxLigaBeat")
	local need = if npc == "alzira" or beat == "todos" then 3 elseif r then L.Badges[r.badge].flames else 0
	local slot = flames(R, pl, math.max(need, tonumber(a:GetAttribute("FxFlames")) or need))
	slot.firstCaptureDone = true
	slot.league = { beaten = {}, badges = {}, champion = 0 }
	if npc == "alzira" or beat == "todos" then
		for _, id in L.Order do slot.league.beaten[id] = 1 end
		for _, id in L.BadgeOrder do slot.league.badges[id] = true end
		for i = 1, 4 do slot.league.beaten["caio" .. i] = 1 end
	elseif beat == "brasa" and r then
		for _, id in L.Order do if id ~= npc and L.Rivals[id].badge == r.badge then slot.league.beaten[id] = 1 end end
	end
	slot.trainer.level = math.max(slot.trainer.level, if npc == "alzira" then 18 elseif r then L.Badges[r.badge].min + 2 else 4)
	for _, sp in { "brasinha", "gotinha", "pluma", "cascalho", "zunido" } do
		local has = false
		for _, c in slot.cards do if c.species == sp then has = true end end
		if not has then
			local c = R.DataService.newCard(sp, { origin = "teste", sync = 85 })
			slot.cards[c.uuid] = c
			if #slot.deck < 5 then table.insert(slot.deck, c.uuid) end
		end
	end
	R.DataService.push(pl)
	local at = require(game.ServerScriptService.Server.Map.Ground).near(who.pos + Vector3.new(0, 0, 7))
	pl.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3.4, 0), who.pos + Vector3.new(0, 3.4, 0)))
	return who.name.pt .. ", a 7 passos: aperte o aviso"
end
-- Provas do Bento. FxProva = 1 a 24 (vazio = 1); as anteriores ficam com 2 estrelas. FxProvaJa = true começa a luta na hora
S.provas = function(R, pl)
	local a = game.ReplicatedStorage
	local C = require(a.Shared.Configs.Trials)
	if pl:GetAttribute("InBattle") then return "em luta: termine antes" end
	local n = math.clamp(math.floor(tonumber(a:GetAttribute("FxProva")) or 1), 1, #C.List)
	local slot = flames(R, pl, tonumber(a:GetAttribute("FxFlames")) or 0)
	slot.trainer.level = math.max(slot.trainer.level, C.MinLevel)
	slot.trials = {}
	for i = 1, n - 1 do slot.trials[C.List[i].id] = 2 end
	R.DataService.push(pl)
	local at = require(game.ServerScriptService.Server.Map.Ground).near(C.Pos + Vector3.new(0, 0, 6))
	pl.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3.4, 0), C.Pos + Vector3.new(0, 3.4, 0)))
	if a:GetAttribute("FxProvaJa") == true then return if R.TrialService.begin(pl, C.List[n].id) then "prova " .. n else "a prova nao comecou" end
	return "no posto do Bento, prova " .. n .. " aberta"
end

-- a patente: deixa ao lado do fogo, a um passo do próximo nome. FxRank = o nome que vem (1 = do zero, com o cartão da escada; 2 a 8; sem nada, 3).
-- FxRankShort = true: faltam 10 de Renome (sem a Prova pronta). Com FxRank = 2 sempre faltam 10: uma espécie nova dá o nome e abre os Recados
S.patente = function(R, pl)
	local a = game:GetService("ReplicatedStorage")
	local C = require(a.Shared.Configs.Renown)
	local RR = require(a.Shared.Logic.RenownRules)
	if pl:GetAttribute("InBattle") then return "em luta: termine antes" end
	local slot = R.DataService.slot(pl)
	local to = math.clamp(math.floor(tonumber(a:GetAttribute("FxRank")) or 3), 1, 8)
	local short = a:GetAttribute("FxRankShort") == true or to == 2
	slot.tutorialDone = true
	if (slot.trainer.past or "") == "" then slot.trainer.past = "cacador" end
	slot.trainer.level = math.max(slot.trainer.level, to * 3)
	for _, id in { "gotinha", "fagulha", "pluma" } do if #slot.deck < 4 then local c = R.DataService.newCard(id, { origin = "capture" }) R.DataService.addCard(pl, c, "teste") if not table.find(slot.deck, c.uuid) then table.insert(slot.deck, c.uuid) end end end
	local r = slot.renown
	r.rank, r.tries, r.told, r.seen = math.max(1, to - 1), 0, 0, to > 1
	r.best, r.extra, r.notes, r.jobs, r.big, r.day, r.week, r.jobDraw = 0, 0, {}, {}, nil, 0, 0, 0
	local want = if to == 1 then 0 else C.Ranks[to].need - (if short then 10 else 0)
	r.extra = math.max(0, want - RR.total(slot))
	r.step = RR.reached(RR.total(slot))
	R.DataService.push(pl)
	local at = require(a.Shared.Configs.World).Fires.village.pos + Vector3.new(3, 3, 0)
	pl.Character:PivotTo(CFrame.new(at))
	return ("ao lado do fogo: %s, %d de Renome, proximo %s"):format(C.Ranks[slot.renown.rank].name.pt, RR.total(slot), C.Ranks[math.min(8, slot.renown.rank + 1)].name.pt)
end
return S
