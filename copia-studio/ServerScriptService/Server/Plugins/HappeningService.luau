--!strict
-- Acontecimentos (docs/trabalho/graca/DESENHO.md, 6): a Dourada que foge, o cerco, a briga e a estrela que cai.
-- Cada pessoa tem o seu, um por vez; os outros não veem nem mexem. Tempos, prêmios e textos em Configs/Happenings; quando e qual em
-- Logic/HappeningRules. Aqui: achar o lugar, pôr no mapa, conferir, pagar uma vez só e limpar tudo. A tela é Controllers/HappeningsController.
-- A estrada (RoadService) conta como acontecimento: ela pergunta roadMay antes de pôr alguém no mapa.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Shared = RS.Shared
local H = require(Shared.Configs.Happenings)
local Finds = require(Shared.Configs.Finds)
local Wanted = require(Shared.Configs.Wanted)
local Steps = require(Shared.Configs.Steps)
local R = require(Shared.Logic.HappeningRules)
local W = require(Shared.Configs.World)
local Cards = require(Shared.Configs.Cards)
local Enemies = require(Shared.Configs.Enemies)
local Road = require(Shared.Configs.Road)
local Journey = require(Shared.Configs.Journey)
local JR = require(Shared.Logic.JourneyRules)
local WR = require(Shared.Logic.WorldRules)
local StepRules = require(Shared.Logic.StepRules)
local Flags = require(Shared.Configs.Flags)
local Events = require(Shared.Configs.Events)
local Core = script.Parent.Parent.Core
local Ground = require(script.Parent.Parent.Map.Ground)
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)

local S = {}
-- over = já acabou e só falta a despedida: bye = quando sai do mapa, last = no máximo até aqui
type Run = { hello: number, pass: number, dash: number, cross: Vector3, look: number, nextLook: number, dodge: number, nextDodge: number, dodges: number, way: Vector3, pace: number, at: number }
export type Live = {
	id: string, kind: string, phase: string, pos: Vector3, till: number, over: boolean, bye: number, last: number,
	parts: { Part }, foes: { any }, body: Part?, who: string?, chosen: any?, landed: number, run: Run?, zone: any,
}
local rng = Random.new()
local live: { [Player]: Live } = {}
local state: { [Player]: R.State } = {}
local hold: { [Player]: number } = {} -- antes desta hora nada começa (perdeu uma luta, ou não achou lugar)
local meeting: { [Player]: boolean } = {} -- havia alguém da estrada esperando por ela
local walked: { [Player]: { pos: Vector3, way: Vector3? } } = {} -- de onde veio e para onde vai
local lastWho: { [Player]: string } = {}
local root: Folder
local TICK, STEP = 0.5, 0.1
local LIFT = Vector3.new(0, 1.7, 0) -- do chão ao meio da peça, como nas criaturas
local EDGE = 14 -- longe da beira do mapa

local function rnd(): number return rng:NextNumber() end
local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function turn(d: Vector3, deg: number): Vector3
	local a = math.rad(deg)
	return Vector3.new(d.X * math.cos(a) + d.Z * math.sin(a), 0, d.Z * math.cos(a) - d.X * math.sin(a))
end
local function toward(from: Vector3, to: Vector3): Vector3
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	return if d.Magnitude > 0.05 then d.Unit else Vector3.xAxis
end
local function tell(pl: Player, d: any) Router.send("Happening", pl, d) end

-- ===== lugares =====
local function nearBoss(x: number, z: number, reach: number): boolean
	for _, b in W.Bosses do if Vector2.new(x - b.pos.X, z - b.pos.Z).Magnitude < reach then return true end end
	return false
end
-- chão que serve: dentro do vale, fora da água, da vila, dos Chefes e das fogueiras
local avoid: Vector3? = nil -- enquanto um começa: o lugar do passo da vez da pessoa, que fica livre
local function open(x: number, z: number): boolean
	if avoid and Vector2.new(x - avoid.X, z - avoid.Z).Magnitude < Steps.HapAway then return false end
	if x < W.Region.min.X + EDGE or x > W.Region.max.X - EDGE or z < W.Region.min.Z + EDGE or z > W.Region.max.Z - EDGE then return false end
	if Ground.inPond(x, z, 5) or Ground.inVillage(x, z) or nearBoss(x, z, H.BossAway) or Finds.close(x, z, 14) or Wanted.close(x, z, 14) then return false end -- nem em cima de um Achado ou de um Procurado
	for _, f in W.Fires do if Vector2.new(x - f.pos.X, z - f.pos.Z).Magnitude < H.FireAway then return false end end
	return true
end
-- dá para ir andando? O mesmo passo das criaturas, em linha quase reta
local function reachable(from: Vector3, to: Vector3): boolean
	local at = Vector3.new(from.X, Ground.y(from.X, from.Z, from.Y + 2), from.Z)
	for _ = 1, math.ceil(flat(from, to) / 3 * 1.4) + 2 do
		if flat(at, to) < 4 then return true end
		local nxt = Ground.step(at, toward(at, to), 3)
		if not nxt then return false end
		at = nxt
	end
	return flat(at, to) < 4
end
local function spot(from: Vector3, way: Vector3?, near: number, far: number): Vector3?
	local list: { { p: Vector3, s: number } } = {}
	for _ = 1, H.Tries do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(near, far)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local x, z = from.X + dir.X * d, from.Z + dir.Z * d
		if not open(x, z) then continue end
		local p = Ground.free(x, z)
		if p then table.insert(list, { p = p, s = R.score(d, near, far, if way then way:Dot(dir) else 0) }) end
	end
	table.sort(list, function(a, b) return a.s > b.s end)
	for i = 1, math.min(4, #list) do if reachable(from, list[i].p) then return list[i].p end end
	return nil
end
-- um segundo lugar, colado no primeiro
local function beside(p: Vector3, dist: number): Vector3?
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 0, 7 do
		local a = a0 + i * math.pi / 4
		local x, z = p.X + math.cos(a) * dist, p.Z + math.sin(a) * dist
		local q = if open(x, z) then Ground.free(x, z) else nil
		if q then return q end
	end
	return nil
end
local function zoneAt(p: Vector3): any
	local best, bk = W.Zones[1] :: any, math.huge
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z, k end end
	return best
end
local function moment(): string return WR.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm") end
local function condition(id: string): string? return Cards.Species[id].condition end
local function pool(zone: any): ({ { id: string, w: number } }, number) return WR.pool(zone, moment(), condition) end
local function idsOf(zone: any): { string }
	local out = {}
	for _, e in (pool(zone)) do table.insert(out, e.id) end
	return out
end

-- ===== peças =====
local function piece(pl: Player, m: Live, kind: string, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Happening_" .. kind
	p.Size = Vector3.new(2, 3, 2)
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1
	p.Position = pos + LIFT
	p:SetAttribute("Owner", pl.UserId) -- só a tela do dono desenha e deixa mexer
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Hap", m.id)
	table.insert(m.parts, p)
	return p
end
local function put(p: Part) CollectionService:AddTag(p, "Happening") p.Parent = root end
local function ask(pp: ProximityPrompt, verb: any, sub: any, a: { any }, tint: Color3?)
	local pt, en = {}, {}
	for _, n in a do table.insert(pt, n.pt) table.insert(en, n.en) end
	pp:SetAttribute("Pt", verb.pt) pp:SetAttribute("En", verb.en)
	pp:SetAttribute("SubPt", sub.pt:format(table.unpack(pt))) pp:SetAttribute("SubEn", sub.en:format(table.unpack(en)))
	if tint then pp:SetAttribute("Tint", tint) end
end
-- criatura do acontecimento: a luta é a de sempre, mas só o dono a vê e a começa (only)
local function foe(pl: Player, m: Live, species: string, pos: Vector3): any?
	local Spawns = Registry.WorldSpawns
	local slot = Data.slot(pl)
	if not Spawns or not Spawns.ready() or not slot then return nil end
	local c = Spawns.spawnNow(species, pos, Enemies.wildLevel(m.zone.level[1], m.zone.top, slot.trainer.level))
	c.ownerId, c.only = pl.UserId, true
	c.part:SetAttribute("Owner", pl.UserId) c.part:SetAttribute("Only", true) c.part:SetAttribute("Hap", m.id)
	c.prompt.MaxActivationDistance = 12
	table.insert(m.foes, c)
	return c
end
-- some à vista da pessoa: a tela encolhe o desenho antes
local function sendOff(c: any)
	if c.engaged or c.leaving then return end
	c.leaving = true
	c.prompt.Enabled = false
	c.part:SetAttribute("Leaving", true)
	task.delay(1.2, function() Registry.WorldSpawns.remove(c.id) end)
end
local function removeSoon(c: any) task.defer(function() Registry.WorldSpawns.remove(c.id) end) end

-- ===== começo e fim =====
local function calm(pl: Player, secs: number)
	local Spawns = Registry.WorldSpawns
	if Spawns and Spawns.calm then Spawns.calm(pl, secs) end
end
local function pay(pl: Player, g: H.Give)
	local slot = Data.slot(pl)
	if not slot then return end
	if g.gold then Data.gold(pl, g.gold, "acontecimento") end
	if g.seals then slot.seals += g.seals end
	if g.mat then Data.addMaterial(pl, g.mat, g.n or 1) end
	Data.touch(pl)
end
-- tira tudo do mapa. A criatura que está em luta sai sozinha quando a luta acabar (ver settle)
local function wipe(pl: Player)
	local m = live[pl]
	if not m then return end
	live[pl] = nil
	for _, p in m.parts do p:Destroy() end
	local Spawns = Registry.WorldSpawns
	if Spawns then for _, c in m.foes do Spawns.remove(c.id) end end
end
local function finish(pl: Player, m: Live, how: string, more: { [string]: any }?, stay: number?)
	if m.over then return end
	local now = os.clock()
	m.over, m.bye, m.last = true, now + (stay or H.Bye), now + H.ByeMax
	if state[pl] then R.ended(state[pl], m.kind, rnd()) end
	local d: { [string]: any } = more or {}
	d.s, d.id, d.how = "end", m.id, how
	tell(pl, d)
end
-- acabou sem despedida: afastou demais ou caiu em outra luta
local function drop(pl: Player, m: Live, how: string) finish(pl, m, how) wipe(pl) end
-- liga o fim da luta desta criatura ao acontecimento. won só vale para o dono que ficou até o fim
local function settle(pl: Player, m: Live, c: any, done: (won: boolean) -> ())
	c.extraOnEnd = function(result: string, battle: any)
		local here = false
		for _, p in battle.participants do if p.player == pl and not p.gone then here = true end end
		local won = here and (result == "Victory" or result == "Captured")
		if not won or live[pl] ~= m then removeSoon(c) end
		if live[pl] == m and not m.over then done(won) end
	end
end

local MAKE: { [string]: (Player, Live, Vector3, Vector3?, boolean) -> any? } = {}
-- a Dourada nasce ao lado, ri, cruza a frente da pessoa e foge
MAKE.golden = function(pl, m, me, way, _)
	local g = H.Golden
	local dir = way or turn(Vector3.xAxis, rng:NextNumber(0, 360))
	local at: Vector3? = nil
	for _, deg in if rnd() < 0.5 then { 60, -60, 90, -90, 20, 140, -140, 180 } else { -60, 60, -90, 90, -20, -140, 140, 180 } do
		local d = turn(dir, deg)
		local x, z = me.X + d.X * g.Side, me.Z + d.Z * g.Side
		local p = if open(x, z) then Ground.free(x, z) else nil
		if p and reachable(me, p) then at = p break end
	end
	if not at then return nil end
	m.zone = zoneAt(at)
	local species = R.golden(idsOf(m.zone), function(id) return Cards.Species[id].size end, rnd()) or Cards.Starter
	local now = os.clock()
	local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid") :: Humanoid?
	m.pos, m.till = at, now + g.Hello + g.Pass + g.Seconds
	m.run = { hello = now + g.Hello, pass = now + g.Hello + g.Pass, dash = 0, cross = me + dir * g.Ahead, look = 0, nextLook = now + g.Hello + g.Pass + 1.4, dodge = 0, nextDodge = 0, dodges = g.Dodges, way = toward(at, me), pace = R.pace(if hum then hum.WalkSpeed else 16), at = now }
	local p = piece(pl, m, "golden", at)
	p:SetAttribute("Species", species)
	put(p)
	m.body = p
	calm(pl, m.till - now + 2)
	return { species = species }
end
MAKE.siege = function(pl, m, me, way, close)
	local slot = Data.slot(pl)
	local at = spot(me, way, if close then 15 else H.Siege.Near, if close then 26 else H.Siege.Far)
	local q = at and beside(at, H.Siege.Apart)
	if not slot or not at or not q then return nil end
	local seen = type(slot.road) == "table" and type(slot.road.seen) == "table" and slot.road.seen or {}
	local flags = type(slot.flags) == "table" and slot.flags or {}
	local lit = JR.lit(slot)
	local id = R.victim(StepRules.folk(slot, Road.Order), function(id) -- quem está preso num passo não está também aqui
		local home = Journey.Folk[id]
		return { saved = flags["saved_" .. id] == true, met = seen[id] == true, home = home ~= nil and lit >= home.flame }
	end, lastWho[pl], rnd())
	local folk = id and H.Siege.Folk[id]
	if not id or not folk then return nil end
	m.zone = zoneAt(at)
	local list, total = pool(m.zone)
	local species = WR.pick(list, total, rnd()) or Cards.Starter
	local c = foe(pl, m, species, q)
	if not c then return nil end
	m.pos, m.who, m.till = at, id, os.clock() + H.Siege.Seconds
	calm(pl, H.Siege.Seconds) -- nenhuma criatura solta corta o caminho até lá
	lastWho[pl] = id
	ask(c.prompt, H.Ask.help, H.Ask.helpSub, { Road.Meets[id].name, Cards.Species[species].name }, Cards.Species[species].color)
	local p = piece(pl, m, "folk", at)
	p:SetAttribute("Who", id)
	put(p)
	m.body = p
	settle(pl, m, c, function(won)
		local s = Data.slot(pl)
		if not won or not s then finish(pl, m, "lost", { who = id }) return end
		if type(s.flags) ~= "table" then s.flags = {} end
		local again = s.flags["saved_" .. id] == true
		s.flags["saved_" .. id] = true
		pay(pl, folk.give)
		finish(pl, m, "saved", { who = id, again = again, give = folk.give }, 45)
	end)
	return { who = id, species = species }
end
MAKE.brawl = function(pl, m, me, way, close)
	local at = spot(me, way, if close then 15 else H.Brawl.Near, if close then 26 else H.Brawl.Far)
	local q = at and beside(at, H.Brawl.Apart)
	if not at or not q then return nil end
	m.zone = zoneAt(at)
	local more = {}
	for _, sp in Cards.mapCreatures() do if not sp.condition then table.insert(more, sp.id) end end
	local a, b = R.pair(idsOf(m.zone), more, function(id) return Cards.Species[id].element end, rnd(), rnd())
	if not a or not b then return nil end
	m.pos, m.till = (at + q) / 2, os.clock() + H.Brawl.Seconds
	calm(pl, H.Brawl.Seconds)
	for i, e in { { a, at }, { b, q } } do
		local id = e[1] :: string
		local sp = Cards.Species[id]
		local c = foe(pl, m, id, e[2] :: Vector3)
		if not c then return nil end
		c.foeHp = H.Brawl.Hp
		c.part:SetAttribute("Side", i)
		ask(c.prompt, H.Ask.fight, H.Ask.fightSub, { sp.name }, sp.color)
		settle(pl, m, c, function(won) finish(pl, m, "chosen", { other = if id == a then b else a, won = won }, 1) end)
	end
	return { a = a, b = b }
end
MAKE.star = function(pl, m, me, way, close)
	local at = spot(me, way, if close then 28 else H.Star.Near, if close then 38 else H.Star.Far)
	if not at then return nil end
	m.zone = zoneAt(at)
	m.pos, m.landed = at, os.clock() + H.Star.Fall
	m.till = m.landed + H.Star.Seconds
	local p = piece(pl, m, "star", at)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = H.Ask.take.pt pp.ObjectText = "Estrela"
	pp.MaxActivationDistance = H.Star.Reach pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp.Enabled = false -- só depois de cair
	ask(pp, H.Ask.take, H.Ask.takeSub, {}, nil)
	pp.Parent = p
	pp.Triggered:Connect(function(who)
		local r = rootOf(pl)
		if who ~= pl or live[pl] ~= m or m.over or os.clock() < m.landed or pl:GetAttribute("InBattle") or not r or flat(r.Position, m.pos) > H.Star.Reach + 4 then return end
		local gift: H.Give = if H.Star.gifts[rng:NextInteger(1, #H.Star.gifts)] == "seal" then H.Star.seal else { mat = Cards.Species[idsOf(m.zone)[1] or Cards.Starter].element, n = H.Star.mats }
		pp.Enabled = false
		pay(pl, gift)
		p:SetAttribute("Took", true)
		finish(pl, m, "took", { give = gift }, 3)
	end)
	put(p)
	m.body = p
	task.delay(H.Star.Fall, function() if live[pl] == m and not m.over then pp.Enabled = true end end)
	calm(pl, H.Star.Fall + H.Star.Seconds)
	return { fall = H.Star.Fall }
end

-- close = perto da pessoa (cenário de teste)
local function begin(pl: Player, want: string?, close: boolean): string?
	local r, st = rootOf(pl), state[pl]
	if not r or not st or live[pl] then return nil end
	local kind = want or R.pick(st, rnd(), function() return true end)
	if not kind or not MAKE[kind] then return nil end
	local w = walked[pl]
	local m: Live = { id = HttpService:GenerateGUID(false), kind = kind, phase = "on", pos = r.Position, till = 0, over = false, bye = 0, last = 0, parts = {}, foes = {}, body = nil, who = nil, chosen = nil, landed = 0, run = nil, zone = nil }
	local Step = Registry.StepService
	avoid = if not close and Step and Step.place then Step.place(pl) else nil
	local ok, info = pcall(MAKE[kind], pl, m, r.Position, w and w.way, close)
	avoid = nil
	live[pl] = m
	if not ok or not info then
		if not ok then warn("[HappeningService] " .. kind .. ": " .. tostring(info)) end
		wipe(pl)
		return nil
	end
	info.s, info.id, info.kind, info.pos, info.secs = "on", m.id, kind, m.pos, m.till - os.clock()
	tell(pl, info)
	return kind
end

-- ===== a corrida da Dourada, 10 vezes por segundo =====
local ESCAPE = { 0, 35, -35, 70, -70, 110, -110, 150, -150, 180 }
local function run(pl: Player, m: Live)
	local r, q, body = rootOf(pl), m.run, m.body
	if not r or not q or m.over or pl:GetAttribute("InBattle") then return end
	local g, now = H.Golden, os.clock()
	local me = r.Position
	local gap = flat(me, m.pos)
	if m.phase == "drop" then
		if gap <= g.DropNear then
			pay(pl, g.drop)
			if body then body:SetAttribute("Took", true) end
			finish(pl, m, "drop", { give = g.drop }, 1.5)
		elseif now >= m.till then drop(pl, m, "off") end
		return
	end
	if not body then return end
	if gap <= g.Catch then
		pay(pl, g.give)
		body:SetAttribute("Caught", true)
		finish(pl, m, "caught", { give = g.give, pos = m.pos }, 3.5)
		return
	end
	if now >= m.till then
		body:SetAttribute("Fled", true)
		if gap > 70 then finish(pl, m, "fled", nil, 3) return end
		-- some no buraco e o troco fica: quem correu atrás não sai de mãos vazias
		m.phase, m.till = "drop", now + g.DropSeconds
		m.body = piece(pl, m, "drop", m.pos)
		put(m.body :: Part)
		tell(pl, { s = "drop", id = m.id, pos = m.pos, secs = g.DropSeconds })
		task.delay(3, function() body:Destroy() end)
		return
	end
	local dt = math.min(0.25, now - q.at)
	q.at = now
	-- quem vai para cima dela logo de saída assusta: ela pula o resto da graça e dispara
	if now < q.pass and gap < g.Scare then q.hello, q.pass = math.min(q.hello, now), now end
	if now < q.hello or now < q.look then return end
	local pace = q.pace * R.tired(now - q.pass)
	local dir, speed = nil :: Vector3?, pace
	if now < q.pass then
		if flat(m.pos, q.cross) < 3 then q.pass = now else dir, speed = toward(m.pos, q.cross), g.Fast + 1 end
	end
	if q.dash == 0 and now >= q.pass then q.dash = now + g.DashFor end
	if now >= q.pass and now < q.dash then speed = g.Dash end
	if not dir then
		local away = toward(me, m.pos)
		if now < q.dodge then dir, speed = q.way, pace * g.DodgePace
		elseif gap < g.DodgeFrom and now >= q.dash and q.dodges > 0 and now >= q.nextDodge then
			q.dodges -= 1
			q.dodge, q.nextDodge = now + g.DodgeFor, now + g.DodgeEvery
			dir, speed = turn(away, if rnd() < 0.5 then g.DodgeTurn else -g.DodgeTurn), pace * g.DodgePace
			body:SetAttribute("Dodge", (body:GetAttribute("Dodge") or 0) + 1)
		elseif gap > g.Wait and now < q.nextLook then return -- espera, para a graça não acabar cedo
		elseif gap > g.LookFrom and now >= q.nextLook then
			q.look, q.nextLook = now + g.LookFor, now + g.LookEvery
			body:SetAttribute("Look", (body:GetAttribute("Look") or 0) + 1)
			return
		else dir = turn(away, R.zig(now)) end
	end
	-- o lado mais perto do que ela quer que continua em chão bom
	for _, deg in ESCAPE do
		local d = turn(dir :: Vector3, deg)
		if not open(m.pos.X + d.X * 6, m.pos.Z + d.Z * 6) then continue end
		local to, way = Ground.step(m.pos, d, speed * dt)
		if to then
			m.pos, q.way = to, way
			body.Position = to + LIFT
			return
		end
	end
end

-- ===== o passo de cada pessoa =====
local FORGET: { [string]: number } = { golden = H.Golden.Forget, siege = H.Siege.Forget, brawl = H.Brawl.Forget, star = H.Star.Forget }
local function peace(pl: Player, m: Live)
	for _, c in m.foes do c.part:SetAttribute("Peace", true) end
	finish(pl, m, "peace", nil, H.Brawl.Hug + H.Brawl.Stroll + 1.5)
	-- saem juntas para o lado oposto ao da pessoa e somem no caminho
	task.delay(H.Brawl.Hug, function()
		if live[pl] ~= m then return end
		local r = rootOf(pl)
		local way = if r then toward(r.Position, m.pos) else Vector3.xAxis
		for _, c in m.foes do
			if c.engaged or c.leaving then continue end
			local p = c.part.Position + way * 16
			c.home, c.target, c.waitUntil = p, p, 0
		end
		task.delay(H.Brawl.Stroll, function() if live[pl] == m then for _, c in m.foes do sendOff(c) end end end)
	end)
end
local function advance(pl: Player, m: Live, dt: number)
	local now, r = os.clock(), rootOf(pl)
	local fighting = pl:GetAttribute("InBattle") ~= nil
	if m.over then
		-- a despedida espera a pessoa voltar da luta
		if fighting then m.bye = now + H.Bye return end
		if now >= m.bye or now >= m.last then wipe(pl) end
		return
	end
	if fighting then
		for _, c in m.foes do
			if not c.engaged then continue end
			m.till += dt -- o relógio para
			if m.kind == "brawl" and not m.chosen then
				m.chosen = c
				for _, o in m.foes do if o ~= c then sendOff(o) end end
			end
			return
		end
		drop(pl, m, "off")
		return
	end
	if not r then return end
	if flat(r.Position, m.pos) > FORGET[m.kind] then drop(pl, m, "far") return end
	if m.kind == "golden" or now < m.till then return end
	if m.kind == "siege" then
		for _, c in m.foes do sendOff(c) end
		finish(pl, m, "alone", { who = m.who })
	elseif m.kind == "brawl" then peace(pl, m)
	elseif m.kind == "star" then
		local p = m.body
		local pp = p and p:FindFirstChildOfClass("ProximityPrompt")
		if pp then pp.Enabled = false end
		if p then p:SetAttribute("Cold", true) end
		finish(pl, m, "cold", nil, 4)
	end
end

-- quem está na aula não é interrompido
local function playing(slot: any): boolean return slot.tutorialDone == true and (slot.trainer.past or "") ~= "" end
local function watch(pl: Player, dt: number)
	local slot, r = Data.slot(pl), rootOf(pl)
	if not slot then return end
	local st = state[pl]
	if not st then st = R.new(rnd()) state[pl] = st end
	if r then
		local w = walked[pl]
		if not w then walked[pl] = { pos = r.Position, way = nil }
		else
			local d = flat(r.Position, w.pos)
			if d > 1 then
				if d < 30 then w.way = toward(w.pos, r.Position) end -- mais do que isso é viagem, não caminhada
				w.pos = r.Position
			end
		end
	end
	local m = live[pl]
	if m then advance(pl, m, dt) return end
	-- alguém da estrada no mapa: espera a pessoa ir embora e conta o intervalo daí
	local Folk = Registry.RoadService
	if Folk and Folk.live and Folk.live(pl) then meeting[pl] = true return end
	if meeting[pl] then meeting[pl] = nil R.ended(st, "road", rnd()) return end
	if not r or not playing(slot) then return end
	local free = pl:GetAttribute("InBattle") == nil and pl:GetAttribute("Resting") == nil
	R.tick(st, dt, free)
	local now = os.clock()
	if not free or not R.ready(st) or now < (hold[pl] or 0) then return end
	if Ground.inVillage(r.Position.X, r.Position.Z) or nearBoss(r.Position.X, r.Position.Z, H.BossAway) then return end
	-- nada começa com a pessoa na ponta dos pés, lendo o resultado, escolhendo Lembrança, na luneta ou conversando
	local Spawns = Registry.WorldSpawns
	if pl:GetAttribute("Sneak") ~= nil or Spawns and Spawns.isSafe and Spawns.isSafe(pl) then return end
	-- nem em cima do passo da Jornada
	local Step = Registry.StepService
	local spotNow = if Step and Step.place then Step.place(pl) else nil
	if spotNow and flat(r.Position, spotNow) < Steps.HapAway then return end
	if R.roadTurn(st) and Folk and Folk.wants and Folk.wants(pl) then return end
	hold[pl] = now + H.Retry
	begin(pl, nil, false)
end

-- ===== para os outros =====
function S.live(pl: Player): Live? return live[pl] end
function S.state(pl: Player): R.State? return state[pl] end
-- a estrada pode pôr alguém no mapa agora?
function S.roadMay(pl: Player): boolean
	if not Flags.isOn("Happenings") then return true end
	local st = state[pl]
	return live[pl] == nil and st ~= nil and R.roadMay(st)
end
-- começa um já, perto da pessoa (cenário de teste). Devolve o tipo, ou nil se não coube
function S.force(pl: Player, kind: string): string?
	wipe(pl)
	tell(pl, { s = "off" })
	state[pl] = state[pl] or R.new(rnd())
	for _ = 1, 8 do local k = begin(pl, kind, true) if k then return k end end
	return nil
end
local function forget(pl: Player)
	wipe(pl)
	state[pl], hold[pl], meeting[pl], walked[pl], lastWho[pl] = nil, nil, nil, nil, nil
end

function S.init() Router.declare("Happening") end
function S.start()
	local f = workspace:FindFirstChild("Happenings")
	if f then f:Destroy() end
	root = Instance.new("Folder") root.Name = "Happenings" root.Parent = workspace
	Players.PlayerRemoving:Connect(forget)
	-- cada aventura tem o seu relógio
	Bus.on(Events.SlotChanged, function(pl: Player) if live[pl] then tell(pl, { s = "off" }) end forget(pl) end)
	Bus.on(Events.CombatEnded, function(pl: Player, _: string, result: string) if result == "Defeat" then hold[pl] = os.clock() + H.Lost end end)
	Flags.onChange("Happenings", function(on)
		if on then return end
		for _, pl in Players:GetPlayers() do if live[pl] then tell(pl, { s = "off" }) end forget(pl) end
	end)
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		local acc = 0
		while true do
			task.wait(STEP)
			if not Flags.isOn("Happenings") then acc = 0 continue end
			for pl, m in live do
				if m.run then
					local ok, err = pcall(run, pl, m)
					if not ok then warn("[HappeningService] corrida: " .. tostring(err)) wipe(pl) end
				end
			end
			acc += STEP
			if acc < TICK then continue end
			for _, pl in Players:GetPlayers() do
				local ok, err = pcall(watch, pl, acc)
				if not ok then warn("[HappeningService] " .. tostring(err)) end
			end
			acc = 0
		end
	end)
end
return S
