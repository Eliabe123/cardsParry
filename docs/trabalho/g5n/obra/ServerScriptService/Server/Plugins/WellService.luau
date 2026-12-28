--!strict
-- O Poço (Configs/Well, contas em Logic/WellRules): a descida inteira, decidida aqui. Cada andar é uma luta comum do CombatService; o que passa de um para o outro
-- (vida, AP, Frasco, cartas) vai em spec.carry e as Lembranças da descida em spec.keeps. Entre um andar e outro ninguém sai da arena (Plugins/Arena.hold).
-- O bolo mora no save (slot.well.pot) desde o andar vencido e é zerado ANTES de pagar: nunca paga duas vezes, e se o servidor cair o poço devolve tudo.
-- Telas: Controllers/WellController (lá dentro) e Controllers/WellWorld (na praça). Mensagens: docs/trabalho/g5/OBRA-POCO.md.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")
local Shared = RS.Shared
local W = require(Shared.Configs.Well)
local R = require(Shared.Logic.WellRules)
local JR = require(Shared.Logic.JourneyRules)
local Keepsakes = require(Shared.Configs.Keepsakes)
local KeepRules = require(Shared.Logic.KeepsakeRules)
local Road = require(Shared.Configs.Road)
local Events = require(Shared.Configs.Events)
local Flags = require(Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Store = require(Core.SaveStore)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local Vote = require(script.Parent.Parent.Story.Vote)
local S = {}

type Member = { pl: Player, uid: number, slot: any, before: number, keeps: { string }, carry: R.Carry, xp: number, offer: { string }?, conn: RBXScriptConnection?, out: any? }
-- phase: "fall" | "fight" | "rest" | "pick" | "doors" | "dive" | "event" | "told" | "end". token = a vez de agora: relógio de uma vez passada não faz nada
type Run = {
	id: string, crew: { Member }, size: number, n: number, phase: string, token: number, over: boolean, since: number, till: number,
	mem: R.Memory, level: number, hold: any, rule: any?, name: any, door: W.Door?, doors: { W.Door }?, event: any?, battle: any?, stuck: boolean?, beat: number?,
}
type Ask = { leader: Player, slot: any, with: { Player }, token: number }
local mine: { [Player]: Run } = {}
local asks: { [Player]: Ask } = {} -- quem pulou e ainda espera o grupo
local closing = false
local count = 0
local rng = Random.new()
local function rnd(n: number): number return rng:NextInteger(1, n) end

local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function gap(pl: Player): number
	local r = rootOf(pl)
	return if r then Vector2.new(r.Position.X - W.Pos.X, r.Position.Z - W.Pos.Z).Magnitude else math.huge
end
local function on(): boolean return Flags.isOn("Well") and Flags.isOn("Combat") end
local function isOpen(slot: any): boolean return slot ~= nil and slot.tutorialDone == true and JR.lit(slot) >= W.Flames end -- a mesma conta que acende o poço na praça
-- quem está votando num contrato, ou assistindo à luta de alguém, não cai no poço
local function free(pl: Player): boolean
	return pl.Parent ~= nil and not mine[pl] and pl:GetAttribute("InBattle") == nil and isOpen(Data.slot(pl)) and rootOf(pl) ~= nil and not Vote.of(pl)
		and not (Registry.CombatService and Registry.CombatService.watched(pl))
end

-- ===== recados =====
local function tell(run: Run, make: (Member) -> any) for _, m in run.crew do if m.pl.Parent then Router.send("Well", m.pl, make(m)) end end end
local function copy(p: W.Pot?): W.Pot return if p then { gold = p.gold, seals = p.seals, mats = table.clone(p.mats) } else R.pot() end
local function potOf(m: Member): W.Pot return copy(m.slot.well.pot) end
-- a vida de cada um depois do prêmio: a última que a luta mostrou já não vale
local function life(run: Run): { any }
	local out = {}
	for _, m in run.crew do table.insert(out, { userId = m.uid, hp = m.carry.hp, ap = m.carry.ap, over = m.carry.over, flask = m.carry.flask }) end
	return out
end

-- ===== placar da semana (no molde do DailyService; as contas estão em WellRules) =====
type Cache = { week: number, at: number, all: boolean, rows: { R.Row }, busy: boolean }
local cache: { [number]: Cache } = {} -- por tamanho de grupo
local here: { [number]: { R.Row } } = {} -- marcas feitas neste servidor nesta semana
local hereWeek = 0
local names: { [number]: string } = {}
local function weekNow(): number return R.week(os.time()) end
local function localRows(size: number): { R.Row }
	if hereWeek ~= weekNow() then hereWeek = weekNow() table.clear(here) end
	here[size] = here[size] or {}
	return here[size]
end
local function fillNames(rows: { R.Row })
	local miss = {}
	for _, r in rows do
		local pl = Players:GetPlayerByUserId(r.userId)
		if pl then names[r.userId] = pl.DisplayName elseif not names[r.userId] then table.insert(miss, r.userId) end
	end
	if #miss == 0 then return end
	local ok, list = pcall(function() return UserService:GetUserInfosByUserIdsAsync(miss) end)
	if ok and list then for _, u in list :: { any } do names[u.Id] = u.DisplayName end end
end
local function refresh(size: number): boolean
	local week = weekNow()
	local c = cache[size]
	if c and (c.busy or c.week == week and os.clock() - c.at < W.Board.refresh) then return false end
	if not c or c.week ~= week then c = { week = week, at = 0, all = false, rows = {}, busy = false } cache[size] = c end
	c.busy = true
	local ok, rows = pcall(function()
		local store = Store.board(size, Store.WELL)
		if not store then error("sem placar") end
		local lo, hi = R.range(week)
		local out: { R.Row } = {}
		for _, e in (store:GetSortedAsync(false, W.Board.size, lo, hi) :: any):GetCurrentPage() do
			local id = tonumber(tostring(e.key):match("^u_(%-?%d+)$"))
			if id then table.insert(out, { userId = id, n = R.floorOf(e.value) }) end
		end
		return out
	end)
	if ok then fillNames(rows) c.rows, c.all = rows, true end -- caiu agora: o que já foi lido nesta semana continua valendo
	c.at = os.clock()
	c.busy = false
	return true
end
local function submit(uid: number, size: number, week: number, n: number)
	for attempt = 1, 4 do
		local ok = pcall(function()
			local store = Store.board(size, Store.WELL)
			if not store then error("sem placar") end
			store:UpdateAsync(Store.key(uid), function(old: any) return R.better(old, week, n) end)
		end)
		if ok then return end
		if attempt < 4 then task.wait(attempt * 3) end
	end
end
local function mark(pl: Player, size: number, n: number)
	local uid, rows, old = pl.UserId, localRows(size), nil
	for _, r in rows do if r.userId == uid then old = r end end
	names[uid] = pl.DisplayName
	if old and old.n >= n then return end
	if old then old.n = n else table.insert(rows, { userId = uid, n = n }) end
	task.spawn(submit, uid, size, weekNow(), n)
end
-- a conta foi apagada: some também do que este servidor lembra
local function scrub(uid: number)
	names[uid] = nil
	local lists = {}
	for _, c in cache do table.insert(lists, c.rows) end
	for _, l in here do table.insert(lists, l) end
	for _, l in lists do for i = #l, 1, -1 do if l[i].userId == uid then table.remove(l, i) end end end
end
-- o fundo desta semana, no save. Semana nova começa do zero
local function weekly(w: any, size: number, n: number)
	local week, k = weekNow(), tostring(size)
	if w.week ~= week then w.week, w.weekBest, w.weekOf = week, 0, {} end
	w.weekBest = math.max(w.weekBest, n)
	w.weekOf[k] = math.max(w.weekOf[k] or 0, n)
end
local function sizeNow(pl: Player): number
	if mine[pl] then return mine[pl].size end
	return math.clamp(if Registry.PartyService then #Registry.PartyService.nearParty(pl, W.Party) else 1, 1, Store.MAX_GROUP)
end
function S.board(pl: Player): any
	local size, slot, c = sizeNow(pl), Data.slot(pl), nil :: Cache?
	c = cache[size]
	local fresh = c ~= nil and c.week == weekNow()
	local rows, place = {}, nil :: number?
	for i, r in R.merge({ if fresh and c then c.rows else {}, localRows(size) }, W.Board.size) do
		table.insert(rows, { name = names[r.userId] or "???", n = r.n })
		if r.userId == pl.UserId then place = i end
	end
	local w = slot and slot.well
	return { s = "board", rows = rows, mine = { n = if w and w.week == weekNow() then w.weekOf[tostring(size)] or 0 else 0, place = place, best = if w then w.best else 0 }, here = not (fresh and c and c.all), size = size }
end
local function sendBoard(pl: Player)
	if not Data.slot(pl) then return end
	Router.send("Well", pl, S.board(pl))
	if refresh(sizeNow(pl)) and pl.Parent then Router.send("Well", pl, S.board(pl)) end
end

-- ===== o bolo =====
-- a pessoa pode já ter trocado de aventura: o prêmio é da aventura que desceu
local function give(pl: Player, slot: any, pot: W.Pot): W.Pot
	local live = Data.slot(pl) == slot
	local ok, mult = pcall(function() return if Registry.ShopService then Registry.ShopService.gainsMult(pl) else 1 end)
	local paid = copy(pot)
	paid.gold = math.floor(pot.gold * (if ok then mult else 1))
	if live then Data.gold(pl, paid.gold, "poco") else slot.gold += paid.gold end
	slot.seals += paid.seals
	for el, n in paid.mats do if live then Data.addMaterial(pl, el, n) else slot.pouch[el] = (slot.pouch[el] or 0) + n end end
	return paid
end
-- a descida acabou para uma pessoa. frac = a parte do bolo que sobe com ela
local function settle(run: Run, m: Member, how: string, frac: number)
	if m.out then return end
	local w = m.slot.well
	local pot = copy(w.pot)
	w.pot, w.at = nil, nil -- antes de pagar
	local up, lost = R.split(pot, frac)
	local firsts = {}
	for _, f in R.firsts(w.got, w.best) do
		if f.id and not Data.account(m.pl) then continue end -- a conta já foi embora: fica para a próxima vez
		w.got[tostring(f.at)] = true
		if f.seals then m.slot.seals += f.seals end
		local new = if f.id then Data.giveCosmetic(m.pl, f.id) else true -- o visual vale para a conta toda: outra aventura pode já ter ganhado
		if new or f.seals then table.insert(firsts, f) end
	end
	local paid = give(m.pl, m.slot, up)
	-- conta apagada no meio da descida (o save já não é desta sessão, e ninguém está gravando a saída): a linha dela não volta ao placar
	local prof = Data.get(m.pl)
	if not prof or prof.released and not prof.leaving then scrub(m.uid)
	elseif run.n > 0 then weekly(w, run.size, run.n) mark(m.pl, run.size, run.n) end
	-- o que se aprende lá embaixo serve para o Chefe: a descida também conta para a próxima Lembrança do mapa
	local KS = Registry.KeepsakeService
	local keep = if KS and run.beat and Data.slot(m.pl) == m.slot then KS.deep(m.slot, run.beat) else nil
	m.out = { s = "over", how = how, n = run.n, best = w.best, record = run.n > m.before, paid = paid, lost = lost, xp = m.xp, firsts = firsts, keep = keep, secs = math.floor(os.clock() - run.since) }
	Data.touch(m.pl)
	task.spawn(Data.save, m.pl, false)
end
-- o servidor caiu no meio de uma descida: o que estava no bolo é da pessoa
local function refund(pl: Player)
	local slot = Data.slot(pl)
	local w = slot and slot.well
	if not slot or not w or not w.pot or mine[pl] then return end
	local pot = copy(w.pot)
	w.pot, w.at = nil, nil
	local paid = give(pl, slot, pot)
	-- o servidor que caiu não chegou a anotar no placar
	if w.week == weekNow() then for size = 1, Store.MAX_GROUP do local n = w.weekOf[tostring(size)] if n and n > 0 then mark(pl, size, n) end end end
	Data.touch(pl)
	task.spawn(Data.save, pl, false)
	task.delay(S.REFUND, function() if pl.Parent then Router.send("Well", pl, { s = "refund", paid = paid }) end end)
end
S.REFUND = 4 -- segundos depois de entrar: a tela já está ouvindo

-- ===== a borda =====
local function edge(i: number): CFrame
	local a = math.rad(50 + (i - 1) * 32)
	local p = W.Pos + Vector3.new(math.cos(a) * 7.5, 0, math.sin(a) * 7.5)
	local ok, ground = pcall(function() return (require(script.Parent.Parent.Map.Ground) :: any).near(p) end)
	if ok and typeof(ground) == "Vector3" then p = ground end
	return CFrame.lookAt(p + Vector3.new(0, 3.2, 0), Vector3.new(W.Pos.X, p.Y + 3.2, W.Pos.Z))
end
-- tudo o que a descida pôs na pessoa sai aqui, por qualquer caminho
local function loose(m: Member, i: number)
	if m.conn then m.conn:Disconnect() m.conn = nil end
	mine[m.pl] = nil
	if not m.pl.Parent then return end
	m.pl:SetAttribute("InWell", nil)
	m.pl:SetAttribute("InBattle", nil)
	Registry.Arena.put(m.pl, edge(i))
end
local function close(run: Run)
	run.phase = "end"
	for i, m in run.crew do
		if m.out and m.pl.Parent then Router.send("Well", m.pl, m.out) end
		loose(m, i)
	end
	table.clear(run.crew)
	Registry.Arena.release(run.hold)
end
local function step(run: Run, phase: string): number run.token += 1 run.phase = phase return run.token end
local function later(run: Run, secs: number, fn: () -> ())
	local token = run.token
	run.till = os.clock() + secs
	task.delay(secs, function() if not run.over and run.token == token then fn() end end)
end
-- fim para todos. wait = o tempo da corda subindo, ou da queda, antes do painel
local function finish(run: Run, how: string, frac: number, wait: number)
	if run.over then return end
	run.beat = if how == "fell" or run.phase == "fight" or run.phase == "fall" then run.n - 1 else run.n -- andares que ficaram para trás
	run.over = true
	run.token += 1
	run.phase = "end"
	for _, m in run.crew do settle(run, m, how, frac) end
	local b = run.battle
	run.battle = nil
	if b and not b.done and Registry.CombatService then Registry.CombatService.close(b) end
	if wait <= 0 then close(run) return end
	-- o pedaço do mapa em volta do poço chega antes das pessoas
	for _, m in run.crew do task.spawn(function() pcall(function() m.pl:RequestStreamAroundAsync(W.Pos, 2) end) end) end
	task.delay(wait, close, run)
end

-- ===== a descida =====
local enter: (run: Run, door: W.Door) -> ()
local choose: (run: Run) -> ()
local function context(run: Run): R.Context
	local c: R.Context = { level = run.level, low = 1, has = false, room = false, front = nil }
	for _, m in run.crew do
		c.low = math.min(c.low, m.carry.hp)
		if #m.keeps > 0 then c.has = true end
		if #m.keeps < #Keepsakes.Order and Flags.isOn("Keepsakes") then c.room = true end
	end
	local slot = run.crew[1].slot
	local card = slot.vanguard and slot.cards[slot.vanguard]
	c.front = card and card.species
	return c
end
local function store(run: Run)
	for _, m in run.crew do
		m.slot.well.at = if m.slot.well.pot then run.n else nil
		Data.touch(m.pl)
		task.spawn(Data.save, m.pl, false)
	end
end
-- chegou no andar n: já conta como fundo
local function arrive(run: Run)
	for _, m in run.crew do
		local w = m.slot.well
		w.best = math.max(w.best, run.n)
		weekly(w, run.size, run.n)
		m.pl:SetAttribute("InWell", run.n)
		Data.touch(m.pl)
	end
end
local function sayFloor(run: Run, kind: string, prize: string?)
	tell(run, function(m) return { s = "floor", n = run.n, name = run.name, kind = kind, rule = run.rule and run.rule.id, pot = potOf(m), prize = if prize == "sip" then nil else prize, sip = prize == "sip" or nil, stage = R.stage(run.n) } end)
end

-- a corda ou uma porta, por quem lidera ou pelo relógio
local function take(run: Run, i: number, auto: boolean?)
	local door = run.doors and run.doors[i]
	if run.phase ~= "doors" or not door then return end
	step(run, "dive")
	run.doors = nil
	tell(run, function() return { s = "go", i = i, auto = auto } end)
	later(run, W.Dive, function() run.n += 1 run.name = nil enter(run, door) end)
end
local function rope(run: Run)
	if run.phase ~= "doors" then return end
	tell(run, function() return { s = "go", rope = true } end)
	finish(run, "rope", 1, W.Dive)
end
local function sayDoors(run: Run)
	local secs = math.max(0, run.till - os.clock())
	tell(run, function(m) return { s = "doors", n = run.n, doors = run.doors, pot = potOf(m), leader = run.crew[1].uid, secs = secs, life = life(run) } end)
end
choose = function(run: Run)
	step(run, "doors")
	run.doors = R.doors(run.n + 1, context(run), run.mem, rnd)
	later(run, W.Choose, function() take(run, 1, true) end)
	sayDoors(run)
end

-- ===== a Lembrança: 1 de 3, cada um a sua =====
local function afterPick(run: Run)
	for _, m in run.crew do if m.offer then return end end
	step(run, "told")
	choose(run)
end
local function pick(run: Run, m: Member, id: string)
	if run.phase ~= "pick" or not m.offer or not table.find(m.offer, id) then return end
	m.offer = nil
	table.insert(m.keeps, id)
	tell(run, function() return { s = "picked", who = m.uid, id = id } end)
	afterPick(run)
end
local function askPick(run: Run)
	step(run, "pick")
	local any = false
	for _, m in run.crew do
		local o = KeepRules.roll(m.keeps, rnd)
		m.offer = if #o > 0 then o else nil
		any = any or m.offer ~= nil
	end
	if not any then afterPick(run) return end
	later(run, W.Pick, function() for _, m in table.clone(run.crew) do if m.offer then pick(run, m, m.offer[1]) end end end)
	for _, m in run.crew do if m.offer and m.pl.Parent then Router.send("Well", m.pl, { s = "pick", options = m.offer, secs = W.Pick }) end end
end

-- ===== a luta do andar =====
local function won(run: Run, b: any, door: W.Door)
	run.mem.species = door.species
	local up, got = {}, {}
	for _, m in run.crew do
		local c = b.carry[m.uid]
		if c then m.carry = c m.xp += c.xp or 0 end
		if R.reward(m.carry, door) then up[m.uid] = true end
		if door.kind == "guard" then R.land(m.carry) end
		-- quem passou o andar parado não ganha a parte dele, como em qualquer luta
		local pay = if b.eligible[m.uid] then R.pay(run.n, door, table.find(m.keeps, "hunter") ~= nil) else R.pot()
		local pot = potOf(m)
		R.add(pot, pay)
		m.slot.well.pot = pot
		got[m.uid] = pay
	end
	store(run)
	step(run, "rest")
	later(run, W.Rest, function()
		tell(run, function(m) return { s = "clear", n = run.n, pot = potOf(m), got = got[m.uid], prize = if door.prize == "sip" then nil else door.prize, up = up, life = life(run) } end)
		if door.kind == "guard" then
			run.rule = R.rule(run.mem, rnd)
			if #run.crew > 1 then table.insert(run.crew, table.remove(run.crew, 1) :: Member) end -- em grupo, a cada patamar outra pessoa passa a escolher
			tell(run, function() return { s = "land", n = run.n, rule = run.rule.id, heal = W.Guard.heal, seals = W.Guard.seals, flask = W.Guard.flask, life = life(run) } end)
		end
		if door.prize == "keep" and Flags.isOn("Keepsakes") then askPick(run) else choose(run) end
	end)
end
local function fight(run: Run, door: W.Door)
	local token = step(run, "fight")
	run.door = door
	if door.prize == "sip" then for _, m in run.crew do R.sip(m.carry) end end
	sayFloor(run, door.kind, door.prize)
	local pls, spec = {}, R.spec(door, run.n, #run.crew)
	spec.carry, spec.keeps, spec.rule, spec.hold = {}, {}, run.rule, run.hold
	for _, m in run.crew do
		table.insert(pls, m.pl)
		spec.carry[m.uid], spec.keeps[m.uid] = m.carry, if Flags.isOn("Keepsakes") then m.keeps else {}
	end
	spec.onEnd = function(result: string, b: any)
		if run.over or closing or run.token ~= token then return end
		run.battle = nil
		if result == "Defeat" or result == "Abandoned" then
			for _, m in run.crew do local c = b.carry[m.uid] if c then m.xp += c.xp or 0 end end
			finish(run, "fell", W.Keep, W.Rest)
		else won(run, b, door) end
	end
	local Combat = Registry.CombatService
	local ok, b = pcall(function() return Combat.begin(pls, spec) end)
	if not ok then warn("[WellService] a luta não abriu: " .. tostring(b)) end
	run.battle = if ok then b else nil
	-- a luta não abriu (chave da luta desligada, alguém sem save): ninguém perde por isso
	if not run.battle and not run.over then finish(run, "rope", 1, 0) end
end

-- ===== andar sem luta =====
local function sayEvent(run: Run)
	local e = run.event
	tell(run, function() return { s = "event", id = e.id, n = run.n, who = e.who, off = e.off, secs = math.max(0, run.till - os.clock()), leader = run.crew[1].uid, life = life(run) } end)
end
local function gift(m: Member): string?
	local o = KeepRules.roll(m.keeps, rnd)
	if #o == 0 then return nil end
	table.insert(m.keeps, o[1])
	return o[1]
end
local function decide(run: Run, i: number)
	local e = run.event
	local opt = e and W.Events[e.id].options[i]
	if run.phase ~= "event" or not opt or e.off[i] then return end
	step(run, "told")
	run.event = nil
	local good, got = true, {}
	local function shake(m: Member, o: any) R.spark(m.carry, o.ap, o.over) got[m.uid] = { ap = o.ap, over = o.over } end
	if opt.act == "open" then
		good = R.chance(opt.luck, rnd)
		if good then for _, m in run.crew do got[m.uid] = { keeps = { gift(m) } } end end
	elseif opt.act == "heal" then for _, m in run.crew do R.heal(m.carry, opt.amount) got[m.uid] = { heal = opt.amount } end
	elseif opt.act == "door" then run.mem.extra = true for _, m in run.crew do got[m.uid] = { door = true } end
	elseif opt.act == "trade" then
		for _, m in run.crew do
			-- quem não tem o que trocar só aperta a mão
			if #m.keeps == 0 then shake(m, W.Events.trade.options[2]) continue end
			local gone = table.remove(m.keeps, rnd(#m.keeps)) :: string
			local not_ = table.clone(m.keeps)
			table.insert(not_, gone)
			local two = KeepRules.roll(not_, rnd) -- duas que não sejam a que ela acabou de dar
			while #two > 2 do table.remove(two) end
			if #two == 0 then table.insert(m.keeps, gone) shake(m, W.Events.trade.options[2]) continue end -- já tem todas
			for _, id in two do table.insert(m.keeps, id) end
			got[m.uid] = { lost = gone, keeps = two }
		end
	elseif opt.act == "spark" then for _, m in run.crew do shake(m, opt) end end
	tell(run, function(m) return { s = "eventEnd", id = e.id, who = e.who, i = i, good = good, got = got[m.uid], life = life(run) } end)
	later(run, W.Told, function() if good then choose(run) else fight(run, R.snorer(run.n, context(run), run.mem, rnd)) end end)
end
local function happen(run: Run, id: string)
	sayFloor(run, "event")
	local off = {}
	for i, o in W.Events[id].options do if o.off == "keeps" and not context(run).has then off[i] = true end end
	run.event = { id = id, off = off, who = if id == "fisher" then Road.Order[rnd(#Road.Order)] else nil }
	step(run, "event")
	later(run, W.Decide, function() for i in W.Events[id].options do if not off[i] then decide(run, i) return end end end)
	sayEvent(run)
end
enter = function(run: Run, door: W.Door)
	run.name = R.name(run.n, run.mem, rnd)
	arrive(run)
	if door.kind == "event" then store(run) happen(run, door.event :: string) else fight(run, door) end
end

-- ===== começar =====
-- o corpo novo de quem usou Resetar (ou caiu do mapa) volta para o lugar dele na arena
local function reseat(run: Run, m: Member)
	m.conn = m.pl.CharacterAdded:Connect(function(ch)
		ch:WaitForChild("HumanoidRootPart", 10)
		local i = table.find(run.crew, m)
		if i and not run.over and run.phase ~= "fall" and mine[m.pl] == run then Registry.Arena.seat(run.hold, m.pl, i, #run.crew) end
	end)
end
-- opts só vem do cenário de teste: from = andar, gold = já no bolo, door = prêmio da 1ª porta, event = acontecimento, low = pouca vida
local function open(crew: { Player }, opts: any?): Run
	local o = opts or {}
	count += 1
	local run: Run = {
		id = "poco-" .. count, crew = {}, size = #crew, n = (o.from or 1) - 1, phase = "fall", token = 0, over = false, since = os.clock(), till = 0,
		mem = R.memory(), level = math.huge, hold = Registry.Arena.hold("poco-" .. count), rule = nil, name = nil, door = nil, doors = nil, event = nil, battle = nil,
	}
	local who = {}
	for _, pl in crew do
		local slot = Data.slot(pl) :: any
		local m: Member = { pl = pl, uid = pl.UserId, slot = slot, before = slot.well.best, keeps = {}, carry = R.carry(), xp = 0, offer = nil, conn = nil, out = nil }
		slot.well.runs += 1
		if slot.well.runs == 1 then run.mem.newcomer = true end
		if o.low then m.carry.hp = 0.25 end
		if o.gold then slot.well.pot = { gold = o.gold, seals = 0, mats = {} } slot.well.at = run.n end
		run.level = math.min(run.level, slot.trainer.level)
		table.insert(run.crew, m)
		table.insert(who, m.uid)
		mine[pl] = run
		pl:SetAttribute("InBattle", "well") -- até o fim da descida: entre um andar e outro ela também está ocupada
		if Registry.PresenceService and Registry.PresenceService.stand then Registry.PresenceService.stand(pl) end
		reseat(run, m)
		Data.touch(pl)
	end
	local first: W.Door
	local ctx = context(run)
	if run.n >= W.Guard.every then run.rule = R.rule(run.mem, rnd) end
	if o.event then first = { kind = "event", event = o.event }
	elseif R.isGuard(run.n + 1) then first = R.guard(run.n + 1, ctx, run.mem, rnd)
	elseif run.n == 0 and not o.door then first = R.first(ctx, rnd)
	else first = R.fight(run.n + 1, o.door or "keep", ctx, {}, rnd) end
	tell(run, function(m) return { s = "jump", who = who, leader = run.crew[1].uid, best = m.before } end)
	later(run, W.Fall + 0.4, function() run.n += 1 enter(run, first) end)
	return run
end
local function call(pl: Player)
	if closing or not on() or asks[pl] or not free(pl) or gap(pl) > W.Near + 2 then return end
	for _, a in asks do if table.find(a.with, pl) then return end end -- já vai junto com alguém
	local with = {}
	for _, o in if Registry.PartyService then Registry.PartyService.group(pl) else { pl } do
		if o ~= pl and #with < Store.MAX_GROUP - 1 and not asks[o] and free(o) and gap(o) <= W.Party then table.insert(with, o) end
	end
	for _, a in asks do for i = #with, 1, -1 do if table.find(a.with, with[i]) then table.remove(with, i) end end end -- já convidada por outra pessoa
	if #with == 0 then open({ pl }) return end
	local a: Ask = { leader = pl, slot = Data.slot(pl), with = with, token = 0 }
	asks[pl] = a
	for _, o in with do Router.send("Well", o, { s = "ask", by = pl.DisplayName, secs = W.Ready }) end
	Router.send("WorldNotice", pl, { text = W.Wait })
	task.delay(W.Ready, S.answered, a)
end
-- os segundos do convite acabaram (ou todos disseram que ficam): desce quem continua aqui e livre
function S.answered(a: Ask)
	local pl = a.leader
	if asks[pl] ~= a then return end
	asks[pl] = nil
	if closing or not on() or not free(pl) or Data.slot(pl) ~= a.slot or gap(pl) > W.Party then return end
	local crew = { pl }
	for _, o in a.with do if free(o) and gap(o) <= W.Party then table.insert(crew, o) end end
	open(crew)
end
local function stay(pl: Player)
	if asks[pl] then asks[pl] = nil return end -- quem pulou desistiu
	for _, a in asks do
		local i = table.find(a.with, pl)
		if not i then continue end
		table.remove(a.with, i)
		if #a.with == 0 then S.answered(a) end
	end
end

-- ===== sair =====
-- saiu do jogo, trocou de aventura: na luta sobe metade, em qualquer outra hora sobe tudo. Os outros continuam
local function leave(pl: Player)
	asks[pl] = nil
	for _, a in asks do local i = table.find(a.with, pl) if i then table.remove(a.with, i) end end
	local run = mine[pl]
	if not run then return end
	local i = 0
	for k, m in run.crew do if m.pl == pl then i = k end end
	local m = run.crew[i]
	if not m then mine[pl] = nil return end
	if closing then -- o servidor está fechando: o bolo fica no save, e o poço devolve inteiro na volta
		table.remove(run.crew, i)
		loose(m, i)
		return
	end
	settle(run, m, "left", if run.phase == "fight" then W.Keep else 1)
	table.remove(run.crew, i)
	if pl.Parent then
		if run.phase == "fight" and Registry.CombatService then Registry.CombatService.leave(pl) end
		Router.send("Well", pl, m.out)
	end
	loose(m, 1)
	if #run.crew == 0 then
		if not run.over then run.over = true run.token += 1 run.phase = "end" Registry.Arena.release(run.hold) end
		return
	end
	if run.over then return end
	-- a liderança passa para o próximo, com o tempo que ainda resta
	if run.phase == "doors" and i == 1 then sayDoors(run)
	elseif run.phase == "event" and i == 1 then sayEvent(run)
	elseif run.phase == "pick" then afterPick(run) end
end

-- em grupo, quem não está escolhendo pode subir sozinho pela corda, com o bolo dele inteiro. Os outros seguem descendo
local function solo(pl: Player, run: Run)
	local i = 0
	for k, m in run.crew do if m.pl == pl then i = k end end
	if run.phase ~= "doors" or i < 2 then return end
	local m = table.remove(run.crew, i) :: Member
	run.beat = run.n
	settle(run, m, "rope", 1)
	run.beat = nil
	Router.send("Well", pl, { s = "go", rope = true })
	tell(run, function() return { s = "up", who = pl.UserId } end)
	task.spawn(function() pcall(function() pl:RequestStreamAroundAsync(W.Pos, 2) end) end)
	task.delay(W.Dive, function()
		if mine[pl] ~= run then return end -- já saiu por outro caminho
		if pl.Parent then Router.send("Well", pl, m.out) end
		loose(m, i)
	end)
end

-- ===== pedidos =====
local WHAT = { jump = true, stay = true, door = true, rope = true, solo = true, hint = true, pick = true, event = true, board = true }
local function act(pl: Player, d: any)
	local what = d.what
	if what == "board" then sendBoard(pl) return end
	if what == "jump" then call(pl) return end
	if what == "stay" then stay(pl) return end
	local run = mine[pl]
	if not run or run.over then return end
	local inside = false
	for _, m in run.crew do if m.pl == pl then inside = true end end
	if not inside then return end -- já está subindo
	local leader = run.crew[1].pl == pl
	if what == "door" then if leader and d.i then take(run, d.i) end
	elseif what == "rope" then if leader then rope(run) end
	elseif what == "solo" then solo(pl, run)
	elseif what == "event" then if leader and d.i then decide(run, d.i) end
	elseif what == "hint" then
		if leader or run.phase ~= "doors" or not d.i or d.i < 0 or d.i > #(run.doors :: any) then return end
		tell(run, function() return { s = "hint", who = pl.UserId, i = d.i } end)
	elseif what == "pick" and d.id then
		for _, m in run.crew do if m.pl == pl then pick(run, m, d.id) return end end
	end
end

-- ===== para os cenários e a bancada =====
function S.live(pl: Player): any? return mine[pl] end
function S.asking(pl: Player): any? return asks[pl] end
function S.force(pl: Player, opts: any): boolean
	assert(RunService:IsStudio(), "só no Studio")
	if mine[pl] or pl:GetAttribute("InBattle") ~= nil or not isOpen(Data.slot(pl)) then return false end
	open({ pl }, opts)
	return true
end
S.refund = refund

function S.init()
	Router.declare("Well")
	Router.register("WellAct", {
		limit = { MaxRequests = 6, WindowSeconds = 1 }, flag = "Well",
		validate = function(_, d)
			return type(d) == "table" and type(d.what) == "string" and WHAT[d.what] == true and (d.i == nil or type(d.i) == "number" and d.i % 1 == 0 and math.abs(d.i) < 100) and (d.id == nil or type(d.id) == "string")
		end,
		handler = act,
	})
end
function S.start()
	Players.PlayerRemoving:Connect(leave)
	Data.registerScrubber(scrub)
	Bus.on(Events.SlotChanged, function(pl: Player) leave(pl) refund(pl) end)
	Bus.on("PlayerDataLoaded", refund)
	for _, pl in Players:GetPlayers() do if Data.get(pl) then refund(pl) end end
	-- chave desligada no meio: todos sobem com o bolo inteiro
	local function shut()
		if on() then return end
		table.clear(asks)
		local seen = {}
		for _, run in mine do seen[run] = true end
		for run in seen do finish(run, "rope", 1, 0) end
	end
	Flags.onChange("Well", shut) Flags.onChange("Combat", shut)
	game:BindToClose(function() closing = true end)
	-- rede de segurança: descida parada fora do relógio sobe inteira. Nunca deveria acontecer, e ninguém pode ficar preso lá embaixo
	task.spawn(function()
		while true do
			task.wait(5)
			local seen = {}
			for _, run in mine do seen[run] = true end
			for run in seen do
				local b = run.battle
				local stuck = if run.phase == "fight" then b == nil or b.done else os.clock() > run.till + 5
				if stuck and not run.over then
					if run.stuck then warn("[WellService] descida parada em " .. run.phase .. ", andar " .. run.n) finish(run, "rope", 1, 0) end
					run.stuck = true
				else run.stuck = nil end
			end
		end
	end)
end
return S
