--!strict
-- Issue #10 e #47 (Elites): criaturas selvagens com patrulha leve, variação de dia/noite, Elites e entrada fluida na luta.
-- A criatura do mapa é a mesma carta que se captura. Só quem está perto é simulado.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local W = require(Shared.Configs.World)
local Cards = require(Shared.Configs.Cards)
local Enemies = require(Shared.Configs.Enemies)
local Core = script.Parent.Parent.Core
local Ground = require(script.Parent.Parent.Map.Ground)
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)

local S = { Flag = "Capture" }
local rng = Random.new()
local creatures: { [string]: any } = {}
local zoneCount: { [string]: number } = {}
local eliteCount = 0
local root: Folder
local SIM_RANGE = 220
local AGGRO_RANGE = 14
local SAFE_SECONDS = 6 -- depois de uma luta, dá tempo de se afastar antes de outra criatura perseguir
local safeUntil: { [Player]: number } = {}
local lost: { [Player]: { c: any, at: number } } = {} -- última derrota para um Chefe do mapa, para a revanche na hora
local RETRY_SECONDS = 180
local LIFT = Vector3.new(0, 1.7, 0) -- do chão ao meio da peça da criatura

local function isNight(): boolean return RS:GetAttribute("Night") == true end
local function isStorm(): boolean return RS:GetAttribute("Weather") == "Storm" end

local function pickSpecies(zone: any): string?
	local pool: { { string | number } } = {}
	local total = 0
	for id, w in zone.species do
		local sp = Cards.Species[id]
		if sp.condition == "night_or_storm" and not (isNight() or isStorm()) then continue end
		table.insert(pool, { id, w })
		total += w :: number
	end
	if total == 0 then return nil end
	local r = rng:NextNumber(0, total)
	for _, e in pool do r -= e[2] :: number if r <= 0 then return e[1] :: string end end
	return pool[1][1] :: string
end

local function groundPoint(zone: any): Vector3
	for _ = 1, 40 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, zone.radius)
		local x, z = zone.center.X + math.cos(a) * d, zone.center.Z + math.sin(a) * d
		if Ground.inPond(x, z, 4) or Ground.inVillage(x, z) then continue end
		local p = Ground.free(x, z)
		if p then return p end
	end
	return Ground.near(zone.center)
end

local function destroyCreature(id: string)
	local c = creatures[id]
	if not c then return end
	if c.elite and not c.forced then eliteCount -= 1 end
	if c.zone then zoneCount[c.zone] = (zoneCount[c.zone] or 1) - 1 end
	c.part:Destroy()
	creatures[id] = nil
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

local startEncounter: (players: { Player }, c: any, first: boolean) -> boolean

-- forced: criatura de contrato ou de teste. Não entra na conta de Elites do mapa nem persegue ninguém.
local function makeCreature(zone: any, speciesId: string, boss: string?, forced: { elite: string? }?): any
	local sp = Cards.Species[speciesId]
	local id = HttpService:GenerateGUID(false)
	local lv = if boss then Enemies.Bosses[boss].level else rng:NextInteger(zone.level[1], zone.level[2])
	local elite: string? = nil
	if forced then elite = forced.elite
	elseif not boss and eliteCount < B.World.MaxElites and rng:NextNumber() < B.Elite.SpawnChance then
		elite = Enemies.EliteOrder[rng:NextInteger(1, #Enemies.EliteOrder)]
		eliteCount += 1
	end
	local pos = if boss then Vector3.new(W.Bosses[boss].pos.X, Ground.y(W.Bosses[boss].pos.X, W.Bosses[boss].pos.Z, 8), W.Bosses[boss].pos.Z) else groundPoint(zone)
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
	pp.ObjectText = sp.name.pt .. (if boss then " (Chefe)" else (if elite then " (Elite)" else ""))
	pp.HoldDuration = 0
	pp.MaxActivationDistance = if boss then 18 else 10
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp.Parent = p
	CollectionService:AddTag(p, "Creature")
	p.Parent = root
	local c = { id = id, part = p, species = speciesId, level = lv, top = topLv, elite = elite, zone = zone and zone.id, boss = boss, state = "wander", target = pos, waitUntil = 0, home = pos, aggro = (not boss) and not forced and rng:NextNumber() < 0.3, forced = forced ~= nil, engaged = false, prompt = pp }
	creatures[id] = c
	if zone then zoneCount[zone.id] = (zoneCount[zone.id] or 0) + 1 end
	pp.Triggered:Connect(function(pl)
		if c.engaged or pl:GetAttribute("InBattle") then return end
		if c.ownerId and c.ownerId ~= pl.UserId then Router.send("WorldNotice", pl, { text = { pt = "Esta criatura faz parte do contrato de outra pessoa.", en = "This creature belongs to someone else's contract." } }) return end
		if boss then
			-- chefes pedem nível e o chefe anterior vencido
			local slot = Data.slot(pl)
			if not slot then return end
			local ok, why = Enemies.canFace(boss, slot.trainer.level, slot.stats.bossWins)
			if not ok then
				Router.send("WorldNotice", pl, { text = if why == "level" then { pt = ("Este chefe pede nível %d."):format(Enemies.Bosses[boss].needLevel), en = ("This boss needs level %d."):format(Enemies.Bosses[boss].needLevel) } else { pt = "Vença o chefe anterior primeiro.", en = "Beat the previous boss first." } })
				return
			end
		end
		startEncounter(if Registry.PartyService then Registry.PartyService.group(pl) else { pl }, c, c.state ~= "chase")
	end)
	return c
end

local function spawnInZone(zone: any)
	local sid = pickSpecies(zone)
	if not sid then return end
	makeCreature(zone, sid, nil)
end

local function nearestPlayer(pos: Vector3): (Player?, number)
	local best, bd = nil, math.huge
	for _, pl in Players:GetPlayers() do
		local ch = pl.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and not pl:GetAttribute("InBattle") and os.clock() >= (safeUntil[pl] or 0) then
			local d = (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < bd then best, bd = pl, d end
		end
	end
	return best, bd
end

startEncounter = function(players: { Player }, c: any, first: boolean): boolean
	local Combat = Registry.CombatService
	if not Combat or c.engaged then return false end
	local spec
	if c.boss then spec = { kind = "boss", bossId = c.boss, level = c.level, retry = true }
	else spec = { kind = "mob", species = c.species, level = levelFor(c, players), elite = c.elite, firstStrike = first } end
	-- Boss é de cada jogador ou grupo, sem fila: ele continua no mapa para os outros. Criatura comum fica reservada.
	if not c.boss then
		c.engaged = true
		c.prompt.Enabled = false
		c.part:SetAttribute("Engaged", true)
	end
	spec.onEnd = function(result: string, battle: any)
		for _, pl in players do if pl.Parent then safeUntil[pl] = os.clock() + SAFE_SECONDS end end
		if c.extraOnEnd then
			local ok, err = pcall(c.extraOnEnd, result, battle)
			if not ok then warn("[WorldSpawns] fim de contrato: " .. tostring(err)) end
		end
		if c.boss then
			for _, pl in players do if pl.Parent then lost[pl] = if result == "Defeat" then { c = c, at = os.clock() } else nil end end
			return
		end
		c.engaged = false
		if c.part.Parent then
			c.prompt.Enabled = true
			c.part:SetAttribute("Engaged", nil)
			c.part:SetAttribute("Alert", nil)
			c.state = "wander"
		end
		-- contrato de quem já saiu do servidor: a criatura vai embora com o dono (e volta quando ele voltar)
		if c.ownerId and not Players:GetPlayerByUserId(c.ownerId) then destroyCreature(c.id) return end
		if result == "Victory" or result == "Captured" then
			local zid = c.zone
			destroyCreature(c.id)
			task.delay(B.World.MobRespawnSeconds, function()
				for _, z in W.Zones do if z.id == zid and (zoneCount[z.id] or 0) < z.cap then spawnInZone(z) end end
			end)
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
function S.isSafe(pl: Player): boolean return os.clock() < (safeUntil[pl] or 0) end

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
	local team = {}
	for _, o in if Registry.PartyService then Registry.PartyService.group(pl) else { pl } do
		local ol = lost[o]
		if o == pl or ol and ol.c == l.c and not o:GetAttribute("InBattle") then table.insert(team, o) end
	end
	for _, o in team do lost[o] = nil end
	return startEncounter(team, l.c, false) == true
end

function S.start()
	local f = workspace:FindFirstChild("Creatures")
	if f then f:Destroy() end
	root = Instance.new("Folder") root.Name = "Creatures" root.Parent = workspace
	Players.PlayerRemoving:Connect(function(pl)
		safeUntil[pl] = nil
		lost[pl] = nil
		for id, c in creatures do if c.ownerId == pl.UserId and not c.engaged then destroyCreature(id) end end
	end)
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
		for _, z in W.Zones do for _ = 1, z.cap do spawnInZone(z) end end
		-- reposição e troca dia/noite
		while true do
			task.wait(5)
			for _, z in W.Zones do
				if (zoneCount[z.id] or 0) < z.cap then spawnInZone(z) end
			end
			-- criaturas de noite somem de dia (se não estão em luta)
			for id, c in creatures do
				if not c.boss and not c.engaged then
					local sp = Cards.Species[c.species]
					if sp.condition == "night_or_storm" and not (isNight() or isStorm()) then destroyCreature(id) end
				end
			end
		end
	end)
	-- patrulha leve: 10 vezes por segundo, só perto de jogadores
	task.spawn(function()
		local dt = 0.1
		while true do
			task.wait(dt)
			local now = os.clock()
			for _, c in creatures do
				if c.boss or c.engaged then continue end
				local part: Part = c.part
				local pos = part.Position
				local pl, dist = nearestPlayer(pos)
				if c.state == "chase" and (not pl or dist > AGGRO_RANGE * 2) then c.state = "wander" part:SetAttribute("Alert", nil) end
				if not pl or dist > SIM_RANGE then continue end
				-- fraca demais para quem chegou perto: foge (Elite e criatura de contrato não têm medo)
				if dist < AGGRO_RANGE and not c.elite and not c.forced and Enemies.isWeak(levelFor(c, { pl }), levelOf(pl)) then
					local r = (pl.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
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
				if c.aggro and dist < AGGRO_RANGE and c.state ~= "chase" then c.state = "chase" part:SetAttribute("Alert", true) end
				if c.state == "chase" then
					do
						local r = (pl.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
						local dir = (Vector3.new(r.Position.X, pos.Y, r.Position.Z) - pos)
						if dir.Magnitude < 4 then
							part:SetAttribute("Alert", nil)
							startEncounter(if Registry.PartyService then Registry.PartyService.group(pl) else { pl }, c, false) -- ela alcança um, a luta é do grupo
						else
							local to, way = Ground.step(pos - LIFT, dir.Unit, 8.5 * dt)
							if to then part.Position = to + LIFT end
							part:SetAttribute("Dir", way)
						end
					end
				else
					if now >= c.waitUntil then
						local to = c.target - pos
						to = Vector3.new(to.X, 0, to.Z)
						if to.Magnitude < 1.2 then
							c.waitUntil = now + rng:NextNumber(2, 6)
							local z = nil
							for _, zz in W.Zones do if zz.id == c.zone then z = zz end end
							c.target = if z then groundPoint(z) else c.home
							part:SetAttribute("Moving", false)
						else
							local step, way = Ground.step(pos - LIFT, to.Unit, 3.2 * dt)
							if step then
								part.Position = step + LIFT
								part:SetAttribute("Moving", true)
								part:SetAttribute("Dir", way)
								-- contornando demais: desiste deste destino
								c.detour = if way:Dot(to.Unit) < 0.9 then (c.detour or 0) + dt else 0
							end
							if not step or c.detour > 4 then c.target = pos c.detour = 0 end
						end
					end
				end
			end
		end
	end)
end
return S
