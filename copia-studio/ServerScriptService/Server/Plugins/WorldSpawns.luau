--!strict
-- Issue #10 e #47 (Elites): criaturas selvagens com patrulha leve, variação de dia/noite, Elites e entrada fluida na luta.
-- A criatura do mapa é a mesma carta que se captura. Só quem está perto é simulado.
-- Chaves: sem Creatures não nasce criatura comum (Chefes e caçadas de contrato continuam); sem Elites, toda criatura é comum.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local W = require(Shared.Configs.World)
local Cards = require(Shared.Configs.Cards)
local Enemies = require(Shared.Configs.Enemies)
local Flags = require(Shared.Configs.Flags)
local Events = require(Shared.Configs.Events)
local Rules = require(Shared.Logic.WorldRules)
local Core = script.Parent.Parent.Core
local Ground = require(script.Parent.Parent.Map.Ground)
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)

local S = {}
local rng = Random.new()
local creatures: { [string]: any } = {}
local eliteCount = 0
local root: Folder
local SIM_RANGE = 220
local AGGRO_RANGE = 14
local CALM = 26 -- a esta distância do passo da vez ninguém parte para cima da pessoa: a cena é do passo
local ROOM, SCENE = 14, 70 -- e ninguém passeia por dentro dela enquanto a pessoa está por perto
local SAFE_SECONDS = 6 -- depois de uma luta, dá tempo de se afastar antes de outra criatura perseguir
local READ_SECONDS, STEPPED = 120, 3 -- os 6 s só começam quando a pessoa anda: parada, ela lê o resultado, vê a festa do passo e escolhe a Lembrança (até 2 min)
local TICK = 2 -- de quanto em quanto tempo as vagas são conferidas
local LEAVE_SECONDS = 1.2 -- a criatura que vai embora encolhe na tela antes de sumir
local OWN_REACH = 12 -- no mesmo canto do mapa: o botão de uma abre a caçada da pessoa
-- por área: hora de volta de cada vaga vencida, hora em que a espécie prometida pode voltar, trocas que faltam na virada, poderes de Elite já liberados
type ZoneState = { waiting: { number }, promisedAt: number, swaps: number, moment: string, powers: number }
local zoneState: { [string]: ZoneState } = {}
local zoneById: { [string]: any } = {}
for _, z in W.Zones do
	zoneById[z.id] = z
	-- debut: poder de Elite que alguém acabou de abrir e ainda não estreou aqui · debuted: os que já estrearam (uma vez por área)
	zoneState[z.id] = { waiting = {}, promisedAt = 0, swaps = 0, moment = "day", powers = 0, debut = nil :: string?, debuted = {} :: { [string]: boolean } }
end
local safeUntil: { [Player]: number } = {}
local reading: { [Player]: { from: number, pos: Vector3? } } = {} -- quem acabou de lutar e ainda não saiu do lugar
local lost: { [Player]: { c: any, at: number } } = {} -- última derrota para um Chefe do mapa ou numa caçada de contrato, para a revanche na hora
local RETRY_SECONDS = 180
local LIFT = Vector3.new(0, 1.7, 0) -- do chão ao meio da peça da criatura

local function moment(): string return Rules.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm") end
local function condition(id: string): string? return Cards.Species[id].condition end
local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
-- quem acabou de lutar, está conversando, descansa na fogueira ou ainda lê o resultado não é perseguido
local function isSafe(pl: Player): boolean
	local w, now = reading[pl], os.clock()
	-- sentado na fogueira ninguém vira presa: duas das três ficam no meio das criaturas. Ao levantar, a mesma folga do fim de uma luta
	if pl:GetAttribute("Resting") then safeUntil[pl] = math.max(safeUntil[pl] or 0, now + SAFE_SECONDS) return true end
	if w and now >= w.from then
		local r = rootOf(pl)
		if r and not w.pos then w.pos = r.Position
		elseif r and w.pos and flat(r.Position, w.pos) > STEPPED then
			reading[pl] = nil
			safeUntil[pl] = math.min(safeUntil[pl] or 0, now + SAFE_SECONDS)
		end
	end
	return now < (safeUntil[pl] or 0)
end
-- alguém que está no mapa vê este ponto?
local function watched(pos: Vector3, reach: number): boolean
	for _, pl in Players:GetPlayers() do
		local r = rootOf(pl)
		if r and not pl:GetAttribute("InBattle") and flat(r.Position, pos) < reach then return true end
	end
	return false
end

-- espécies que alguém ali perto está seguindo no Álbum
local function trackedNear(zone: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, pl in Players:GetPlayers() do
		local r, slot = rootOf(pl), Data.slot(pl)
		local id = slot and slot.album.tracked
		if r and type(id) == "string" and flat(r.Position, zone.center) < zone.radius + 60 then out[id] = true end
	end
	return out
end
local function pickSpecies(zone: any): string?
	local pool, total = Rules.pool(zone, moment(), condition, trackedNear(zone), B.Capture.TrackedSpeciesWeight)
	return Rules.pick(pool, total, rng:NextNumber())
end

local function groundPoint(zone: any, away: number?): Vector3
	local spare: Vector3? = nil
	for _ = 1, 40 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, zone.radius)
		local x, z = zone.center.X + math.cos(a) * d, zone.center.Z + math.sin(a) * d
		if Ground.inPond(x, z, 4) or Ground.inVillage(x, z) then continue end
		local p = Ground.free(x, z)
		if p then
			-- nunca nasce na cara de alguém, se der para evitar
			if not away or not watched(p, away) then return p end
			spare = spare or p
		end
	end
	return spare or Ground.near(zone.center)
end
-- beira da Lagoa, do mesmo lado em que a criatura está (ela não atravessa a água)
local function shorePoint(from: Vector3): Vector3?
	local c = W.Pond.center
	local base = math.atan2(from.Z - c.Z, from.X - c.X)
	for _ = 1, 8 do
		local a, d = base + rng:NextNumber(-0.7, 0.7), W.Pond.radius + 4.6
		local p = Ground.free(c.X + math.cos(a) * d, c.Z + math.sin(a) * d)
		if p and not Ground.inVillage(p.X, p.Z) then return p end
	end
	return nil
end

local function destroyCreature(id: string)
	local c = creatures[id]
	if not c then return end
	if c.elite and not c.forced then eliteCount -= 1 end
	c.part:Destroy()
	creatures[id] = nil
end
-- vai embora à vista de quem estiver olhando: a tela encolhe o desenho antes de a peça sumir
local function leave(c: any)
	if c.engaged or c.leaving then return end
	c.leaving = true
	c.prompt.Enabled = false
	c.part:SetAttribute("Leaving", true)
	task.delay(LEAVE_SECONDS, destroyCreature, c.id)
end

local function levelOf(pl: Player): number
	local slot = Data.slot(pl)
	return if slot then slot.trainer.level else 1
end
-- em grupo vale o nível mais baixo: ninguém é atropelado por andar com um amigo forte
local function levelFor(c: any, players: { Player }): number
	local low = math.huge
	for _, pl in players do low = math.min(low, levelOf(pl)) end
	return Enemies.wildLevel(c.level, c.top, low)
end

-- quem entra na luta com pl: o grupo perto, só quem já está jogando e livre
-- calm: a criatura é que veio atrás; amigo que ainda lê o resultado da luta passada fica de fora
local function team(pl: Player, calm: boolean?): { Player }
	local out = { pl }
	for _, o in if Registry.PartyService then Registry.PartyService.group(pl) else { pl } do
		if o ~= pl and #out < B.Coop.MaxPlayers and not o:GetAttribute("InBattle") and Data.slot(o) and not (calm and isSafe(o)) then table.insert(out, o) end
	end
	return out
end
-- criatura de contrato: é de quem pegou o contrato e de quem do grupo dele está junto
local function belongs(c: any, pl: Player): boolean
	if not c.ownerId or c.ownerId == pl.UserId then return true end
	if c.only and not c.twist and not c.step then return false end -- criatura de um acontecimento: nem o grupo mexe (num Procurado e num passo da Jornada, o grupo ajuda)
	for _, o in team(pl) do if o.UserId == c.ownerId then return true end end
	return false
end
-- várias caçadas podem estar no mesmo ponto e o Roblox mostra um botão só: qualquer um deles abre a caçada certa
local function meant(c: any, pl: Player): any?
	if not c.ownerId or c.ownerId == pl.UserId and not c.extra then return c end
	local shared: any? = nil
	for _, o in creatures do
		if not o.ownerId or o.extra or o.engaged or o.leaving or flat(o.part.Position, c.part.Position) > OWN_REACH then continue end
		if o.ownerId == pl.UserId then return o end
		if not shared and belongs(o, pl) then shared = o end
	end
	return shared
end

-- Para quem a área cria Elite: o nível mais baixo e o mais alto de quem está nela. Área vazia: o mais alto do servidor
local function levelsIn(zone: any): (number, number)
	local lo, hi, top = math.huge, 0, 1
	for _, pl in Players:GetPlayers() do
		local r, lv = rootOf(pl), levelOf(pl)
		top = math.max(top, lv)
		if r and flat(r.Position, zone.center) < zone.radius + 15 then lo, hi = math.min(lo, lv), math.max(hi, lv) end
	end
	if hi == 0 then return top, top end
	return lo, hi
end
local function eliteFrom(id: string): number return Enemies.Elites[id].from or 1 end
-- o jogo avisou "NOVO: Elite Furiosa": a próxima criatura da área onde a pessoa anda é ela. Só muda a ordem de chegada,
-- porque ela ocupa uma das vagas de Elite de sempre
local function announce(level: number, ups: number)
	local new: string? = nil
	for _, id in Enemies.elitesFor(level) do if eliteFrom(id) > level - ups then new = id end end
	if not new then return end
	for _, st in zoneState do
		if not st.debuted[new] then st.debut = new st.swaps = math.max(st.swaps, 1) end
	end
end

-- a estreia espera ter gente na área, e que todos dali já conheçam o poder
local function debutHere(zone: any): boolean
	local st = zoneState[zone.id]
	if not st.debut then return false end
	local someone = false
	for _, pl in Players:GetPlayers() do
		local r = rootOf(pl)
		if r and flat(r.Position, zone.center) < zone.radius + 15 then someone = true end
	end
	return someone and (levelsIn(zone)) >= eliteFrom(st.debut)
end

local startEncounter: (players: { Player }, c: any, first: boolean) -> boolean

-- forced: criatura de contrato ou de teste. Não entra na conta de Elites do mapa nem persegue ninguém.
local function makeCreature(zone: any, speciesId: string, boss: string?, forced: { elite: string? }?): any
	local sp = Cards.Species[speciesId]
	local id = HttpService:GenerateGUID(false)
	local lv = if boss then Enemies.Bosses[boss].level else rng:NextInteger(zone.level[1], zone.level[2])
	local elite: string? = nil
	if not Flags.isOn("Elites") then elite = nil
	elseif forced then elite = forced.elite
	elseif not boss and zoneState[zone.id].debut and eliteCount < B.World.MaxElites and debutHere(zone) then
		local st = zoneState[zone.id]
		elite = st.debut
		st.debuted[elite :: string], st.debut = true, nil
		eliteCount += 1
	elseif not boss and eliteCount < B.World.MaxElites and rng:NextNumber() < B.Elite.SpawnChance then
		local pool = Enemies.elitesFor((levelsIn(zone))) -- antes do nível 3 não há nenhuma: nasce criatura comum
		if #pool > 0 then
			elite = pool[rng:NextInteger(1, #pool)]
			eliteCount += 1
		end
	end
	local pos = if boss then Vector3.new(W.Bosses[boss].pos.X, Ground.y(W.Bosses[boss].pos.X, W.Bosses[boss].pos.Z, 8), W.Bosses[boss].pos.Z) else groundPoint(zone, 24)
	local p = Instance.new("Part")
	p.Name = if boss then "Boss_" .. boss else "Creature"
	p.Size = Vector3.new(3, 3, 3)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true
	local scale = if boss then Enemies.Bosses[boss].scale else sp.size
	p.Position = pos + LIFT
	p:SetAttribute("Id", id)
	p:SetAttribute("Species", speciesId)
	p:SetAttribute("Level", lv)
	local topLv: number? = if zone and not boss and not forced then zone.top else nil
	if topLv then p:SetAttribute("Top", topLv) end
	if elite then p:SetAttribute("Elite", elite) end
	if boss then p:SetAttribute("Boss", boss) end
	p:SetAttribute("Size", if boss then scale * 5.6 else scale * 2.4)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = if boss then "Desafiar" else "Atacar"
	pp.ObjectText = sp.name.pt .. (if boss then " (Chefe)" else (if elite then " (" .. Enemies.Elites[elite].pt .. ")" else ""))
	pp.HoldDuration = 0
	pp.MaxActivationDistance = if boss then 18 else 10
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp.Parent = p
	CollectionService:AddTag(p, "Creature")
	p.Parent = root
	local c = { id = id, part = p, species = speciesId, level = lv, top = topLv, elite = elite, zone = zone and zone.id, boss = boss, state = "wander", target = pos, waitUntil = 0, home = pos, aggro = (not boss) and not forced and rng:NextNumber() < 0.3, forced = forced ~= nil, engaged = false, leaving = false, sleeper = not boss and not elite and not forced and rng:NextNumber() < B.Map.SleepChance, prompt = pp }
	creatures[id] = c
	pp.Triggered:Connect(function(pl)
		if pl:GetAttribute("InBattle") then return end
		local mine = meant(c, pl)
		if not mine then Router.send("WorldNotice", pl, { text = { pt = "Esta criatura faz parte do contrato de outra pessoa.", en = "This creature belongs to someone else's contract." } }) return end
		if mine.engaged or mine.leaving or mine.nap or mine.away then return end -- away: Procurado que saiu por um minuto
		local r = rootOf(pl)
		if mine.only and (not r or flat(r.Position, mine.part.Position) > mine.prompt.MaxActivationDistance + 6) then return end -- acontecimento: só de perto
		if boss then
			-- chefes pedem nível e o Chefe anterior vencido
			local slot = Data.slot(pl)
			if not slot then return end
			local ok, why = Enemies.canFace(boss, slot.trainer.level, slot.stats.bossWins)
			if not ok then
				Router.send("WorldNotice", pl, { text = if why == "level" then { pt = ("Este Chefe pede nível %d."):format(Enemies.Bosses[boss].needLevel), en = ("This Boss needs level %d."):format(Enemies.Bosses[boss].needLevel) } else { pt = "Vença o Chefe anterior primeiro.", en = "Beat the previous Boss first." } })
				return
			end
		end
		startEncounter(team(pl), mine, mine.state ~= "chase")
	end)
	-- quem cria a criatura de contrato põe o dono logo em seguida; o atributo deixa a tela dos outros escondê-la
	if forced then task.defer(function() if c.ownerId then p:SetAttribute("Owner", c.ownerId) end end) end
	return c
end

local function spawnInZone(zone: any, species: string?)
	local sid = species or pickSpecies(zone)
	if not sid then return end
	makeCreature(zone, sid, nil)
end

-- quem está andando no mapa agora. safe = está de folga: a criatura segue a vida perto dela, sem perseguir nem fugir
type Walker = { pl: Player, pos: Vector3, safe: boolean }
local function walkers(): { Walker }
	local out = {}
	for _, pl in Players:GetPlayers() do
		local r = rootOf(pl)
		if r and not pl:GetAttribute("InBattle") then table.insert(out, { pl = pl, pos = r.Position, safe = isSafe(pl) }) end
	end
	return out
end
-- a pessoa mais perto que pode ser perseguida, e a distância até qualquer uma
local function nearest(list: { Walker }, pos: Vector3): (Player?, number, number)
	local best, bd, any = nil :: Player?, math.huge, math.huge
	for _, w in list do
		local d = flat(w.pos, pos)
		if d < any then any = d end
		if not w.safe and d < bd then best, bd = w.pl, d end
	end
	return best, bd, any
end

startEncounter = function(players: { Player }, c: any, first: boolean): boolean
	local Combat = Registry.CombatService
	if not Combat or c.engaged or c.leaving then return false end
	local spec
	-- retry: Chefe do mapa e caçada de contrato sempre aceitam "Tentar de novo"; a revanche também, por isso vale em toda luta com eles
	if c.boss then spec = { kind = "boss", bossId = c.boss, level = c.level, retry = true }
	else spec = { kind = "mob", species = c.species, level = levelFor(c, players), elite = if Flags.isOn("Elites") then c.elite else nil, firstStrike = first and not c.twist, contract = c.part:GetAttribute("ContractId"), retry = c.ownerId ~= nil and not c.only or c.twist ~= nil or c.step ~= nil, ambush = c.nap, foeHp = c.foeHp, twist = c.twist } end
	-- Boss é de cada jogador ou grupo, sem fila: ele continua no mapa para os outros. Criatura comum fica reservada.
	if not c.boss then
		c.engaged = true
		c.fighters = players
		c.prompt.Enabled = false
		c.part:SetAttribute("Engaged", true)
	end
	spec.onEnd = function(result: string, battle: any)
		local crew = {} -- quem terminou a luta, inclusive quem entrou no meio dela
		for _, p in battle.participants do if not p.gone and p.player.Parent then table.insert(crew, p.player) end end
		for _, pl in crew do
			safeUntil[pl] = os.clock() + READ_SECONDS
			reading[pl] = { from = os.clock() + 1, pos = nil } -- 1 s: o corpo volta para o mapa antes de marcar o lugar
		end
		if c.extraOnEnd then
			local ok, err = pcall(c.extraOnEnd, result, battle)
			if not ok then warn("[WorldSpawns] fim de contrato: " .. tostring(err)) end
		end
		if c.boss or c.ownerId then
			for _, pl in crew do lost[pl] = if result == "Defeat" then { c = c, at = os.clock() } else nil end
		end
		if c.boss then return end
		c.engaged = false
		if c.part.Parent then
			c.prompt.Enabled = true
			c.part:SetAttribute("Engaged", nil)
			c.part:SetAttribute("Alert", nil)
			c.part:SetAttribute("Asleep", nil)
			c.state = "wander"
		end
		-- contrato de quem já saiu do servidor: a criatura vai embora com o dono (e volta quando ele voltar)
		if c.ownerId and not Players:GetPlayerByUserId(c.ownerId) then destroyCreature(c.id) return end
		if result == "Victory" or result == "Captured" then
			local st = zoneState[c.zone or ""]
			if st and not c.forced then
				local back = os.clock() + B.World.MobRespawnSeconds
				table.insert(st.waiting, back)
				if condition(c.species) then st.promisedAt = back end
			end
			destroyCreature(c.id)
		end
	end
	local b = Combat.begin(players, spec)
	if not b then
		if c.boss then return false end
		c.engaged = false
		c.prompt.Enabled = true
		c.part:SetAttribute("Engaged", nil)
		return false
	end
	return true
end

function S.startEncounter(players: { Player }, id: string, first: boolean): boolean
	local c = creatures[id]
	return c ~= nil and startEncounter(players, c, first)
end
S.team = team
function S.creatures() return creatures end
function S.spawnNow(speciesId: string, pos: Vector3, level: number?, elite: string?): any
	pos = Ground.near(pos)
	local zone = { id = "dev", center = pos, radius = 4, level = { level or 1, level or 1 } }
	local c = makeCreature(zone, speciesId, nil, { elite = elite })
	c.part.Position = pos + LIFT
	c.home = pos c.target = pos
	return c
end
-- Tira do mapa uma criatura que não está em luta (contrato encerrado, dono saiu)
function S.remove(id: string)
	local c = creatures[id]
	if c and not c.engaged then destroyCreature(id) end
end
function S.ready(): boolean return root ~= nil and root.Parent ~= nil end
-- quem está conversando na estrada não é perseguido
function S.calm(pl: Player, secs: number) safeUntil[pl] = math.max(safeUntil[pl] or 0, os.clock() + secs) end
S.isSafe = isSafe

function S.init()
	Router.declare("WorldNotice")
	-- "Tentar de novo" na tela de derrota: volta para a luta com quem estava junto e ainda está livre
	Router.register("BossRetry", {
		limit = { MaxRequests = 2, WindowSeconds = 1 },
		validate = function(_, d) return d == true end,
		handler = function(pl) S.retry(pl) end,
	})
end
function S.retry(pl: Player): boolean
	local l = lost[pl]
	if not l or os.clock() - l.at > RETRY_SECONDS or pl:GetAttribute("InBattle") then return false end
	-- a caçada acabou, o dono saiu do servidor ou o grupo se desfez: não há mais revanche
	if creatures[l.c.id] ~= l.c or not belongs(l.c, pl) then lost[pl] = nil return false end
	local crew = {}
	for _, o in team(pl) do
		local ol = lost[o]
		if o == pl or ol and ol.c == l.c then table.insert(crew, o) end
	end
	for _, o in crew do lost[o] = nil end
	return startEncounter(crew, l.c, false)
end

-- Uma conferida em uma área: quem sobra vai embora, quem falta nasce. No máximo uma chegada por vez.
local function tend(z: any)
	local st, now = zoneState[z.id], os.clock()
	local on, elites = Flags.isOn("Creatures"), Flags.isOn("Elites")
	local mom = moment()
	if mom ~= st.moment then st.moment = mom st.swaps = math.ceil(z.cap / 2) end
	local _, best = levelsIn(z)
	-- chegou quem já conhece mais poderes de Elite: metade da área se renova fora da vista, senão a novidade só viria depois de muita luta
	local powers = #Enemies.elitesFor(best)
	if elites and powers > st.powers then st.powers = powers st.swaps = math.max(st.swaps, math.ceil(z.cap / 2)) end
	-- as vagas de Elite estão cheias: uma de longe dos olhos sai para a estreia caber
	if elites and st.debut and eliteCount >= B.World.MaxElites and debutHere(z) then
		for id, c in creatures do
			if c.elite and not c.forced and not c.engaged and not c.leaving and c.state ~= "chase" and not watched(c.part.Position, B.Map.SwapDistance) then destroyCreature(id) break end
		end
	end
	local weights = Rules.table(z, mom)
	for i = #st.waiting, 1, -1 do if st.waiting[i] <= now then table.remove(st.waiting, i) end end
	-- pessoas na área: as que andam nela e as que lutam com criatura dela (o corpo delas está na arena)
	local heads = 0
	for _, pl in Players:GetPlayers() do
		local r = rootOf(pl)
		if r and not pl:GetAttribute("InBattle") and flat(r.Position, z.center) < z.radius + 15 then heads += 1 end
	end
	local free: { any } = {}
	local alive: { [string]: number } = {}
	for _, c in creatures do
		if c.zone ~= z.id or c.leaving then continue end
		alive[c.species] = (alive[c.species] or 0) + 1
		if c.engaged then heads += #(c.fighters or {}) continue end
		-- chave desligada: some quem depende dela
		if not on or (c.elite and not elites) then leave(c) continue end
		-- fora de hora (Geodo de dia): vai embora mesmo com gente olhando
		if condition(c.species) == "night_or_storm" and mom == "day" then leave(c) continue end
		table.insert(free, c)
	end
	if not on then return end
	local cap = Rules.cap(z.cap, heads, B.Map.CrowdFrom, B.Map.CrowdStep, B.Map.CrowdMax)
	-- a espécie desta hora não falta: nasce mesmo com a área cheia, e a sobra sai depois sem ninguém ver
	local promised = Rules.promised(z, mom, condition)
	if promised and (alive[promised] or 0) == 0 and now >= st.promisedAt then
		spawnInZone(z, promised)
		return
	end
	-- sobra (a área esvaziou) ou virada de hora: troca uma por vez, só longe dos olhos
	local over = #free > cap
	for _, c in free do
		-- Elite que sobrou de gente mais forte: ninguém daqui conhece esse poder ainda
		if c.elite and not c.forced and eliteFrom(c.elite) > best and c.state ~= "chase" and not watched(c.part.Position, B.Map.SwapDistance) then
			destroyCreature(c.id)
			spawnInZone(z)
			return
		end
		if c.elite or c.species == promised or c.state == "chase" then continue end
		local misfit = (weights[c.species] or 0) <= 0
		if (over or misfit or st.swaps > 0) and not watched(c.part.Position, B.Map.SwapDistance) then
			if not over and not misfit then st.swaps -= 1 end
			destroyCreature(c.id)
			if not over then spawnInZone(z) end
			return
		end
	end
	if Rules.wants(#free, #st.waiting, cap, heads > B.Map.CrowdFrom) then spawnInZone(z) end
end

function S.start()
	local f = workspace:FindFirstChild("Creatures")
	if f then f:Destroy() end
	root = Instance.new("Folder") root.Name = "Creatures" root.Parent = workspace
	Players.PlayerRemoving:Connect(function(pl)
		safeUntil[pl] = nil
		reading[pl] = nil
		lost[pl] = nil
		for id, c in creatures do if c.ownerId == pl.UserId and not c.engaged then destroyCreature(id) end end
	end)
	-- trocou de aventura: a revanche e a folga eram da outra
	Bus.on(Events.SlotChanged, function(pl) safeUntil[pl] = nil reading[pl] = nil lost[pl] = nil end)
	Bus.on(Events.LevelUp, function(_, level: number, ups: number) announce(level, ups) end)
	-- chefes ficam sempre no lugar
	for _, bid in Enemies.BossOrder do
		local def = Enemies.Bosses[bid]
		local c = makeCreature(nil, def.species, bid)
		c.state = "boss"
	end
	task.spawn(function()
		-- só depois do mapa pronto: antes disso o morro e as pedras ainda não existem
		repeat task.wait(0.25) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		for _, c in creatures do
			if c.boss then c.part.Position = Vector3.new(c.home.X, Ground.y(c.home.X, c.home.Z, 8), c.home.Z) + LIFT end
		end
		if Flags.isOn("Creatures") then for _, z in W.Zones do for _ = 1, z.cap do spawnInZone(z) end end end
		-- vagas, troca de dia/noite/tempestade e chaves
		while true do
			task.wait(TICK)
			for _, z in W.Zones do tend(z) end
		end
	end)
	-- patrulha leve: 10 vezes por segundo, só perto de jogadores
	task.spawn(function()
		local dt = 0.1
		local calm, calmAt = {} :: { [Player]: boolean }, 0
		local scenes: { Vector3 } = {}
		while true do
			task.wait(dt)
			local now = os.clock()
			if now >= calmAt then
				calmAt = now + 0.5
				table.clear(calm)
				table.clear(scenes)
				local Step = Registry.StepService
				if Step and Step.scenes then
					for _, p in Players:GetPlayers() do
						local r, far = rootOf(p), p:GetAttribute("InBattle") ~= nil -- na luta o corpo está longe, na arena, e vai voltar para a cena
						for _, at in Step.scenes(p) do
							local gap = if r then flat(at, r.Position) else math.huge
							if gap < CALM then calm[p] = true end
							-- a câmera olha de trás da pessoa: quem passa entre as duas, ou logo ao lado dela, tapa a cena inteira
							if far or gap < SCENE then for i = 0, 2 do table.insert(scenes, at + Vector3.new(0, 0, ROOM * i)) end end
						end
					end
				end
			end
			local habit = Rules.habit((RS:GetAttribute("Clock") :: number?) or 12)
			local around = walkers()
			for _, c in creatures do
				if c.boss or c.engaged or c.leaving or c.nap or c.twist or c.step then continue end -- twist e step: ficam no lugar deles (WantedService, StepService) -- nap: dorme ao lado de um baú, quem cuida dela é o FindService
				local part: Part = c.part
				local pos = part.Position
				local pl, dist, seen = nearest(around, pos)
				if pl and pl:GetAttribute("InBattle") then pl, dist = nil, math.huge end -- entrou em luta agora mesmo, neste passo
				if c.state == "chase" and (not pl or calm[pl] or dist > AGGRO_RANGE * 2) then c.state = "wander" part:SetAttribute("Alert", nil) end
				if seen > SIM_RANGE then continue end
				-- de madrugada algumas dormem no lugar: não perseguem nem fogem. Dá para chegar de mansinho e bater primeiro
				local shy: Vector3? = nil -- está dentro da cena de um passo: acorda e dá licença
				for _, at in scenes do if (at.X - pos.X) ^ 2 + (at.Z - pos.Z) ^ 2 < ROOM * ROOM then shy = at break end end
				local rest = c.sleeper and c.state ~= "chase" and habit == "sleep" and not shy
				if rest ~= (c.state == "sleep") then
					c.state = if rest then "sleep" else "wander"
					part:SetAttribute("Asleep", if rest then true else nil)
					if rest then part:SetAttribute("Moving", false) part:SetAttribute("Drinking", nil) end
				end
				if rest then continue end
				-- fraca demais para quem chegou perto: foge (Elite e criatura de contrato não têm medo)
				if pl and dist < AGGRO_RANGE and not c.elite and not c.forced and Enemies.isWeak(levelFor(c, { pl }), levelOf(pl)) then
					local r = rootOf(pl) :: BasePart
					local away = Vector3.new(pos.X - r.Position.X, 0, pos.Z - r.Position.Z)
					if c.state == "chase" then c.state = "wander" part:SetAttribute("Alert", nil) end
					if away.Magnitude > 0.1 then
						local to, way = Ground.step(pos - LIFT, away.Unit, 7 * dt)
						if to then part.Position = to + LIFT end
						part:SetAttribute("Dir", way)
					end
					c.waitUntil = 0
					continue
				end
				-- Elite acima do nível da pessoa não vai atrás dela: só luta com ela quem quiser
				if c.aggro and pl and dist < AGGRO_RANGE and c.state ~= "chase" and not calm[pl] and not (c.elite and eliteFrom(c.elite) > levelOf(pl)) then c.state = "chase" part:SetAttribute("Alert", true) part:SetAttribute("Drinking", nil) end
				if c.state == "chase" and pl then
					local r = rootOf(pl) :: BasePart
					local dir = (Vector3.new(r.Position.X, pos.Y, r.Position.Z) - pos)
					if dir.Magnitude < 4 then
						part:SetAttribute("Alert", nil)
						startEncounter(team(pl, true), c, false) -- ela alcança um, a luta é do grupo que está perto
					else
						local to, way = Ground.step(pos - LIFT, dir.Unit, 8.5 * dt)
						if to then part.Position = to + LIFT end
						part:SetAttribute("Dir", way)
					end
				else
					if shy then
						local out = Vector3.new(pos.X - shy.X, 0, pos.Z - shy.Z)
						c.target = pos + (if out.Magnitude > 0.5 then out.Unit else Vector3.xAxis) * 6
						c.waitUntil, c.thirsty = 0, false
						part:SetAttribute("Drinking", nil)
					end
					if now >= c.waitUntil then
						local to = c.target - pos
						to = Vector3.new(to.X, 0, to.Z)
						if to.Magnitude < 1.2 then
							part:SetAttribute("Moving", false)
							-- chegou à beira d'água de manhã: bebe um pouco antes de seguir
							if c.thirsty then
								c.thirsty = false
								part:SetAttribute("Drinking", true)
								c.waitUntil = now + rng:NextNumber(8, 14)
								c.target = pos
								continue
							end
							part:SetAttribute("Drinking", nil)
							c.waitUntil = now + rng:NextNumber(2, 6)
							local z = zoneById[c.zone or ""]
							local shore = if z and z.id == "pond" and habit == "drink" and not c.elite and rng:NextNumber() < 0.7 then shorePoint(pos) else nil
							c.thirsty = shore ~= nil
							c.target = shore or (if z then groundPoint(z) else c.home)
						else
							local step, way = Ground.step(pos - LIFT, to.Unit, (if shy then 7 else 3.2) * dt)
							if step then
								part.Position = step + LIFT
								part:SetAttribute("Moving", true)
								part:SetAttribute("Dir", way)
								-- contornando demais: desiste deste destino
								c.detour = if way:Dot(to.Unit) < 0.9 then (c.detour or 0) + dt else 0
							end
							if not step or c.detour > 4 then c.target = pos c.detour = 0 c.thirsty = false end
						end
					end
				end
			end
		end
	end)
end
return S
