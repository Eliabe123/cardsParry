--!strict
-- Os Achados (Configs/Finds): baús, nomes perdidos e lunetas espalhados pelo vale. A tela desenha; aqui se confere e se paga.
-- O pedido só traz o nome do achado. Lugar, noite, chuva, carta da frente, luta e "já pegou" quem sabe é o servidor (Logic/FindRules).
-- Também cuida da criatura que dorme ao lado de três baús: uma por pessoa, só na tela dela, e só enquanto ela está por perto.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local F = require(RS.Shared.Configs.Finds)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local Events = require(RS.Shared.Configs.Events)
local Flags = require(RS.Shared.Configs.Flags)
local J = require(RS.Shared.Configs.Journey)
local R = require(RS.Shared.Logic.FindRules)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local S = {}
local rng = Random.new()
local TICK, LOOK = 0.1, 0.5 -- a criatura que espia é conferida 10 vezes por segundo; quem chegou perto de qual baú, 2

-- phase: snore (ronca) → warn (parou de roncar) → peek (espia) → snore... · wake (acordou) · deep (baú aberto: dorme de vez)
type Guard = { find: F.Find, c: any, phase: string, from: number, till: number, mark: Vector3? }
local guards: { [Player]: Guard } = {}
local beaten: { [Player]: { [string]: boolean } } = {} -- quem já venceu a criatura: o baú é dela
local calm: { [Player]: number } = {} -- acabou de lutar: até quando nada a percebe

local function rootOf(pl: Player): BasePart? return pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function sneak(pl: Player, on: boolean)
	local want = if on then F.Nap.tiptoe else nil
	if pl:GetAttribute("Sneak") == want then return end
	pl:SetAttribute("Sneak", want)
	if Registry.FieldService then Registry.FieldService.apply(pl) end
end

-- ===== Prêmio =====
-- paga e devolve o que saiu, para a tela mostrar o número certo
local function pay(pl: Player, p: F.Prize): any
	local out: any = {}
	local gold = p.gold or 0
	if p.relic then
		local slot = Data.slot(pl)
		local id = R.relic(slot)
		if id and Data.giveGear(pl, "relic", id, "achado") then out.relic = id else gold += B.Economy.Prices.relic end
	end
	if gold > 0 and Data.gold(pl, gold, "achado") then out.gold = gold end
	if p.seals then
		local slot = Data.slot(pl)
		if slot then slot.seals += p.seals out.seals = p.seals Data.touch(pl) end
	end
	if p.mat and p.n then Data.addMaterial(pl, p.mat, p.n) out.mat = p.mat out.n = p.n end
	return out
end
local function front(slot: any): string?
	local c = slot.vanguard and slot.cards[slot.vanguard]
	return if c and Cards.Species[c.species] then c.species else nil
end
local function now(pl: Player, f: F.Find?, slot: any): R.Now
	local r = rootOf(pl)
	local w, sp = RS:GetAttribute("Weather"), front(slot)
	local g = guards[pl]
	return {
		dist = if r and f then R.flat(r.Position, f.pos) else nil, battle = pl:GetAttribute("InBattle") ~= nil,
		night = RS:GetAttribute("Night") == true, rain = w == "Rain" or w == "Storm", still = not Flags.isOn("WorldLife"),
		element = if sp then Cards.Species[sp].element else nil,
		awake = g ~= nil and f ~= nil and g.find.id == f.id and g.phase == "wake",
	}
end
-- abre o baú, lembra o nome ou olha na luneta. Devolve o que a tela precisa, ou nil e o motivo
function S.open(pl: Player, id: any): (any?, string?)
	local slot = Data.slot(pl)
	if not slot then return nil, "save" end
	local f = if type(id) == "string" then F.ById[id] else nil
	local why = R.why(slot, id, now(pl, f, slot))
	-- nenhum bicho do mapa ataca quem está com a cena na tela
	if f and (why == nil or why == "again") and Registry.WorldSpawns then Registry.WorldSpawns.calm(pl, if f.kind == "scope" then F.Spy.secs + 3 else 5) end
	if not f or why == "again" then return if f then { id = f.id, again = true } else nil, if f then nil else "none" end
	if why then return nil, why end
	slot.finds[f.id] = true -- antes de pagar: pedido repetido nunca paga duas vezes
	local out: any = { id = f.id, prize = pay(pl, f.prize or {}) }
	if f.lock == "Water" or f.lock == "Fire" then out.by = front(slot) end
	if f.kind == "name" then
		out.names = R.names(slot)
		local m = R.mark(out.names)
		if m then out.mark = m.at out.bonus = pay(pl, m.prize) end
	end
	out.count = R.count(slot)
	local g = guards[pl]
	if g and g.find.id == f.id then g.phase = "deep" g.c.part:SetAttribute("Nap", "deep") g.c.part:SetAttribute("Asleep", true) sneak(pl, false) end
	Data.save(pl, false)
	Data.push(pl)
	return out, nil
end
-- os doze nomes voltaram e a pessoa chegou ao Lume: a cena toca uma vez, e o título é dela
function S.last(pl: Player): boolean
	local slot = Data.slot(pl)
	local r = rootOf(pl)
	if not slot or not r or not R.ready(slot) or pl:GetAttribute("InBattle") or R.flat(r.Position, J.Pos) > F.LastReach + 6 then return false end
	slot.finds[F.Last] = true
	Data.giveCosmetic(pl, F.Title)
	if Registry.WorldSpawns then Registry.WorldSpawns.calm(pl, 40) end
	Data.save(pl, false)
	Data.push(pl)
	return true
end

-- ===== A criatura que dorme =====
local function phase(g: Guard, name: string, secs: number)
	g.phase, g.from, g.till, g.mark = name, os.clock(), os.clock() + secs, nil
	local p = g.c.part
	p:SetAttribute("Asleep", if name == "snore" or name == "warn" then true else nil)
	p:SetAttribute("Nap", name)
end
local function snore(g: Guard) phase(g, "snore", rng:NextNumber(F.Nap.snore[1], F.Nap.snore[2])) end
local function drop(pl: Player)
	local g = guards[pl]
	guards[pl] = nil
	sneak(pl, false)
	if g and Registry.WorldSpawns then Registry.WorldSpawns.remove(g.c.id) end
end
local function wake(pl: Player, g: Guard)
	phase(g, "wake", math.huge)
	g.c.part:SetAttribute("Alert", true)
	sneak(pl, false)
	Router.send("FindWoke", pl, { id = g.find.id })
	task.delay(F.Nap.wake, function()
		if guards[pl] ~= g or g.phase ~= "wake" then return end
		local Spawns = Registry.WorldSpawns
		if not pl.Parent or not Spawns or not Spawns.startEncounter(Spawns.team(pl, true), g.c.id, false) then g.c.part:SetAttribute("Alert", nil) snore(g) end
	end)
end
-- o fim da luta: venceu, o baú é dela; perdeu, a criatura volta a dormir e dá para tentar de novo
local function over(pl: Player, g: Guard, result: string)
	if pl.Parent then calm[pl] = os.clock() + F.Nap.rest end
	if guards[pl] ~= g then task.defer(function() if Registry.WorldSpawns then Registry.WorldSpawns.remove(g.c.id) end end) return end
	if result == "Victory" or result == "Captured" then
		guards[pl] = nil
		sneak(pl, false)
		beaten[pl] = beaten[pl] or {}
		beaten[pl][g.find.id] = true
		Router.send("FindWon", pl, { id = g.find.id })
		return
	end
	task.defer(function()
		if guards[pl] ~= g or not g.c.part.Parent then return end
		g.c.prompt.Enabled = false
		snore(g)
	end)
end
local function put(pl: Player, f: F.Find, slot: any)
	local def = f.guard :: F.Guard
	local Spawns = Registry.WorldSpawns
	local c = Spawns.spawnNow(def.species, f.pos + def.at, Enemies.wildLevel(def.level, def.top, slot.trainer.level))
	c.ownerId = pl.UserId
	c.nap = true -- a patrulha não mexe nela, e a luta começa com o golpe dela
	c.prompt.Enabled = false -- quem está aqui veio pelo baú: o botão de lutar tomaria o lugar do dele
	c.part:SetAttribute("NapFor", f.id)
	local g: Guard = { find = f, c = c, phase = "snore", from = 0, till = 0, mark = nil }
	c.extraOnEnd = function(result: string) over(pl, g, result) end
	guards[pl] = g
	snore(g)
end
local function tend(pl: Player)
	local g, slot, r = guards[pl], Data.slot(pl), rootOf(pl)
	if g and g.c.engaged then return end
	local on = Flags.isOn("Finds") and Flags.isOn("Combat")
	if g and (not on or not slot or not r or not g.c.part.Parent or R.flat(r.Position, g.find.pos) > F.Nap.leave) then drop(pl) return end
	if g or not on or not slot or not r or pl:GetAttribute("InBattle") then return end
	local Spawns = Registry.WorldSpawns
	if not Spawns or not Spawns.ready() then return end
	for _, f in F.List do
		if f.guard and not R.has(slot, f.id) and not (beaten[pl] and beaten[pl][f.id]) and R.flat(r.Position, f.pos) < F.Nap.spawn then put(pl, f, slot) return end
	end
end
local function watch(pl: Player, g: Guard)
	if g.phase == "wake" or g.phase == "deep" or g.c.engaged then return end
	local r = rootOf(pl)
	if not r or pl:GetAttribute("InBattle") then calm[pl] = os.clock() + F.Nap.rest return end
	local t = os.clock()
	local hap = Registry.HappeningService and Registry.HappeningService.live and Registry.HappeningService.live(pl)
	if hap and hap.kind == "golden" and not hap.over then -- correr atrás da Dourada não acorda ninguém: a dorminhoca ronca até a corrida acabar
		calm[pl] = t + F.Nap.rest
		sneak(pl, false)
		if g.phase ~= "snore" then snore(g) end
		return
	end
	local near = R.flat(r.Position, g.find.pos) < F.Nap.near
	sneak(pl, near)
	if g.phase == "peek" and t >= (calm[pl] or 0) and t - g.from >= F.Nap.slack then
		if not g.mark then g.mark = r.Position
		elseif R.caught(g.mark, r.Position, g.find.pos, t - g.from) then wake(pl, g) return end
	end
	if t < g.till then return end
	if g.phase == "snore" then phase(g, "warn", F.Nap.warn)
	elseif g.phase == "warn" then phase(g, "peek", rng:NextNumber(F.Nap.peek[1], F.Nap.peek[2]))
	else snore(g) end
end
S.guards = guards

function S.init()
	for _, n in { "FindGot", "FindNo", "FindWoke", "FindWon", "FindLit" } do Router.declare(n) end
	Router.register("FindOpen", {
		limit = { MaxRequests = 3, WindowSeconds = 1 }, flag = "Finds",
		validate = function(_, d) return type(d) == "table" and type(d.id) == "string" and F.ById[d.id] ~= nil end,
		handler = function(pl: Player, d: any)
			local got, why = S.open(pl, d.id)
			if got then Router.send("FindGot", pl, got) else Router.send("FindNo", pl, { id = d.id, why = why }) end
		end,
	})
	Router.register("FindLast", {
		limit = { MaxRequests = 1, WindowSeconds = 2 }, flag = "Finds",
		validate = function(_, d) return d == true end,
		handler = function(pl: Player) if S.last(pl) then Router.send("FindLit", pl, true) end end,
	})
end
function S.start()
	Players.PlayerRemoving:Connect(function(pl) drop(pl) beaten[pl] = nil calm[pl] = nil end)
	Bus.on(Events.SlotChanged, function(pl: Player) drop(pl) beaten[pl] = nil end)
	task.spawn(function()
		local acc = 0
		while true do
			task.wait(TICK)
			acc += TICK
			if acc >= LOOK then acc = 0 for _, pl in Players:GetPlayers() do tend(pl) end end
			for pl, g in guards do watch(pl, g) end
		end
	end)
end
return S
