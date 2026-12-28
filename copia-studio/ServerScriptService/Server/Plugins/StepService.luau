--!strict
-- Os passos próprios da Jornada (Configs/Steps): só o passo DA VEZ existe, para cada pessoa. O servidor decide tudo pela posição do corpo dela:
-- chegou, pegou, pisou na pedra certa, passou na argola a tempo, venceu. O cliente só pede "começar", "responder" e "espera, tenho uma tela aberta".
-- As contas estão em Logic/StepRules; as regras de luta, em Core/Twists. O desenho é da tela.
-- Mensagem Step = { id, what, n, total, ... }: start, touch, hop, show, play, good, bad, race, late, ask, roll, hat, lost, off, gift, done.
-- Pedido StepAct = { id, what, i, on }: go, answer, close, wait.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local D = require(Shared.Configs.Steps)
local R = require(Shared.Logic.StepRules)
local Dice = require(Shared.Logic.Dice)
local Keep = require(Shared.Logic.KeepsakeRules)
local Enemies = require(Shared.Configs.Enemies)
local Events = require(Shared.Configs.Events)
local Flags = require(Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local C = require(script.Parent.Parent.Story.Common)
local S = {}
local rng = Random.new()
local function rnd(n: number): number return rng:NextInteger(1, n) end

-- uma sequência, corrida ou pergunta em andamento. Gente do grupo no mesmo passo divide a mesma
type Act = {
	kind: string, id: string, members: { [Player]: boolean }, phase: string, at: number, till: number,
	seq: { number }, k: number, round: number, misses: number, idle: number, last: number, stone: number?, on: { [Player]: number },
	prev: { [Player]: Vector3 }, from: Vector3, pos: Vector3?,
}
-- id = passo que já começou para ela; armed = encostar vale (já esteve longe); hop = papéis que já fugiram; wait = tela aberta
type One = { id: string?, slot: any, n: number, armed: boolean, nextAt: number, hop: { [number]: boolean }, fly: number, tries: number, act: Act?, foe: any?, crowd: { any }, level: number, wait: { pos: Vector3, at: number }? }
local all: { [Player]: One } = {}
-- onde a última luta de passo acabou: a festa dela só acontece depois do painel da vitória, quando o passo da vez já é outro
local PARTY = 90
local party: { [Player]: { at: Vector3, till: number } } = {}

local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function on(): boolean return Flags.isOn("Steps") and Flags.isOn("Combat") end
local function calm(pl: Player, secs: number)
	local Spawns = Registry.WorldSpawns
	if Spawns and Spawns.calm then Spawns.calm(pl, secs) end
end
local function tell(pl: Player, id: string, what: string, more: { [string]: any }?)
	local q = all[pl]
	local m: { [string]: any } = more or {}
	m.id, m.what, m.total = id, what, D.ById[id].total
	if m.n == nil then m.n = if q then q.n else 0 end
	Router.send("Step", pl, m)
end
local function tellAll(act: Act, what: string, more: () -> { [string]: any })
	for pl in act.members do tell(pl, act.id, what, more()) end
end
-- em luta, sentada na fogueira ou com uma tela aberta: o passo espera
local function free(pl: Player, q: One?): boolean
	return pl:GetAttribute("InBattle") == nil and pl:GetAttribute("Resting") == nil and not (q and q.wait)
end

-- ===== o grupo =====
-- quem anda junto com pl agora: o mesmo passo, na mesma parte, perto e livre. pl vem primeiro
local function crew(pl: Player, q: One): { Player }
	local out = { pl }
	local Party = Registry.PartyService
	for _, o in if Party then Party.nearParty(pl, D.Party) else {} do
		local oq = all[o]
		if o ~= pl and oq and oq.id == q.id and oq.n == q.n and free(o, oq) then table.insert(out, o) end
	end
	return out
end

-- ===== limpar =====
local function leaveAct(pl: Player, q: One, why: string?)
	local a = q.act
	if not a then return end
	q.act = nil
	a.members[pl], a.on[pl], a.prev[pl] = nil, nil, nil
	if why then tell(pl, a.id, "off", { why = why }) end
end
local function dropFoe(q: One)
	local Spawns = Registry.WorldSpawns
	local c = q.foe
	q.foe = nil
	if Spawns then
		if c then Spawns.remove(c.id) end -- a que está em luta sai pela própria luta
		for _, x in q.crowd do Spawns.remove(x.id) end
	end
	q.crowd = {}
end
local function clear(pl: Player, q: One)
	leaveAct(pl, q)
	dropFoe(q)
	q.id, q.wait = nil, nil
end
local function forget(pl: Player)
	local q = all[pl]
	all[pl], party[pl] = nil, nil
	if q then clear(pl, q) end
end

-- ===== prêmio =====
local owed = R.owed
-- a Lembrança prometida: espera a mesa ficar livre; com as mãos cheias vira ouro. Fica no save até sair, então sair do jogo não perde nada
local function gifts(pl: Player, slot: any)
	local KS = Registry.KeepsakeService
	if not KS or not Flags.isOn("Keepsakes") or pl:GetAttribute("InBattle") then return end
	for _, id in D.Order do
		if not D.ById[id].gift or slot.flags[owed(id)] ~= true then continue end
		if Keep.full(slot.keep) then
			slot.flags[owed(id)] = nil
			C.give(pl, D.Full, "step:" .. id)
			tell(pl, id, "gift", { gold = D.Full.gold, n = D.ById[id].total })
		elseif KS.gift(pl) then
			slot.flags[owed(id)] = nil
			tell(pl, id, "gift", { n = D.ById[id].total })
		end
		return -- uma de cada vez
	end
end
-- marca antes de pagar: cada passo paga uma vez só
local function finish(pl: Player, id: string, give: D.Give?, more: { [string]: any }?): boolean
	local d, slot, q = D.ById[id], Data.slot(pl), all[pl]
	if not on() or not slot or R.current(slot) ~= id then return false end
	local scene = if d.kind == "fight" then R.place(id, R.count(slot, id)) else nil
	if scene then party[pl] = { at = scene, till = os.clock() + PARTY } end
	slot.steps[id] = d.total
	if type(slot.tired) == "table" then slot.tired[id] = nil end
	if q then clear(pl, q) q.n, q.nextAt = d.total, os.clock() + D.Rest end
	local g = give or d.give
	local mult = if Registry.ShopService then Registry.ShopService.gainsMult(pl) else 1
	local before = slot.trainer.level
	C.give(pl, g, "step:" .. id)
	if d.gift then slot.flags[owed(id)] = true end
	calm(pl, 8)
	local m: { [string]: any } = more or {}
	m.n, m.xp, m.gold, m.seals, m.gift, m.vane, m.note = d.total, math.floor((g.xp or 0) * mult), math.floor((g.gold or 0) * mult), g.seals or 0, d.gift == true, d.vane, d.note
	m.level, m.ups = slot.trainer.level, slot.trainer.level - before
	tell(pl, id, "done", m)
	C.keep(pl)
	gifts(pl, slot)
	return true
end
-- mais uma parte feita, para a pessoa e para quem anda junto
local function part(pl: Player, q: One, more: { [string]: any }?)
	local id, n = q.id :: string, q.n + 1
	local d = D.ById[id]
	for _, o in crew(pl, q) do
		local oq, slot = all[o], Data.slot(o)
		if not slot or R.current(slot) ~= id then continue end
		oq.n, oq.nextAt, oq.fly = n, os.clock() + D.Part, 0
		if n < d.total then slot.steps[id] = n Data.touch(o) end
		local m = table.clone(more or {})
		m.i, m.n, m.by = n, n, pl.UserId
		tell(o, id, "touch", m)
		if n >= d.total then finish(o, id) end
	end
end

-- ===== lutas =====
-- a vida com que a criatura dela começa a próxima luta: a do passo, menos o que já cansou
local function weary(q: One, d: D.Def, slot: any)
	local n = R.tired(slot, d.id)
	local hp = (d.foe :: D.Foe).hp
	q.foe.foeHp = if n > 0 then (hp or 1) * R.mercy(n) else hp
	q.foe.part:SetAttribute("Tired", if n > 0 then n else nil)
end
-- mais uma derrota no passo. Devolve quantas vezes ela já cansou, contando esta
local function tire(slot: any, id: string): number
	if type(slot.tired) ~= "table" then slot.tired = {} end
	local n = math.min(D.TiredMax, R.tired(slot, id) + 1)
	slot.tired[id] = n
	return n
end
local function over(id: string, result: string, battle: any)
	local won = result == "Victory" or result == "Captured"
	for _, p in battle.participants do
		local pl = p.player
		if p.gone or not pl.Parent then continue end
		local slot, q = Data.slot(pl), all[pl]
		if not slot or R.current(slot) ~= id then continue end -- veio ajudar: a luta já pagou o dela
		if won then
			if battle.eligible and battle.eligible[p.userId] then finish(pl, id) end
		else
			-- só apanhar cansa: fugir e abandonar não contam
			local n = if result == "Defeat" and on() then tire(slot, id) else 0
			if n > 0 then Data.touch(pl) end
			if not q or q.id ~= id then continue end
			q.armed = false
			if q.foe then weary(q, D.ById[id], slot) end
			tell(pl, id, "lost", { how = result, tired = n })
		end
	end
end
local function label(q: One, foe: D.Foe, level: number)
	q.level = level
	local pp, lv = q.foe.prompt, Enemies.wildLevel(foe.level, foe.top, level)
	pp:SetAttribute("SubPt", ("%s  Nv %d"):format(foe.sub.pt, lv)) pp:SetAttribute("SubEn", ("%s  Lv %d"):format(foe.sub.en, lv))
end
local function mark(pl: Player, c: any, id: string)
	c.ownerId, c.only, c.step = pl.UserId, true, id
	local p: Part = c.part
	p:SetAttribute("Owner", pl.UserId) p:SetAttribute("Only", true) p:SetAttribute("Step", id)
end
local function put(pl: Player, q: One, d: D.Def, level: number)
	local foe = d.foe :: D.Foe
	local Spawns = Registry.WorldSpawns
	local c = Spawns.spawnNow(foe.species, foe.at, foe.level, foe.elite)
	mark(pl, c, d.id)
	c.twist, c.top = foe.twist, foe.top -- o nível acompanha quem entrar na luta
	if foe.top then c.part:SetAttribute("Top", foe.top) end
	local pp: ProximityPrompt = c.prompt
	pp.MaxActivationDistance = D.Prompt
	pp:SetAttribute("Pt", "Lutar") pp:SetAttribute("En", "Fight") pp:SetAttribute("Tint", Color3.fromRGB(255, 208, 92))
	c.extraOnEnd = function(result: string, battle: any)
		over(d.id, result, battle)
		-- trocou de aventura (ou de passo) no meio da luta: ninguém mais cuida desta criatura
		if not all[pl] or all[pl].foe ~= c then task.defer(function() Spawns.remove(c.id) end) end
	end
	q.foe = c
	weary(q, d, Data.slot(pl))
	label(q, foe, level)
	for i, x in foe.crowd or {} do
		local e = Spawns.spawnNow(x.species, x.at, foe.level)
		mark(pl, e, d.id)
		e.part:SetAttribute("StepExtra", i + 1) -- só espera a vez dela: quem abre a luta é a da frente
		e.extra = true -- apertar o botão dela abre a da frente (WorldSpawns.meant)
		e.prompt.Enabled = false
		table.insert(q.crowd, e)
	end
end
local function fight(pl: Player): boolean
	local q = all[pl]
	local Spawns = Registry.WorldSpawns
	if not q or not q.foe or q.foe.engaged then return false end
	q.armed = false
	return Spawns.startEncounter(Spawns.team(pl), q.foe.id, false)
end

-- ===== sequência das pedras =====
local function show(act: Act, why: string)
	local now, gap = os.clock(), R.gap(act.misses)
	act.phase, act.k = "show", 1
	act.till = now + D.Tune.lead + #act.seq * gap
	tellAll(act, "show", function() return { round = act.round, seq = table.clone(act.seq), lead = D.Tune.lead, gap = gap, why = why } end)
end
local function press(act: Act, pl: Player, i: number)
	local d, now = D.ById[act.id], os.clock()
	local got = R.press(act.seq, act.k, i)
	act.last, act.idle, act.stone = now, now + D.Tune.idle, i
	if got == "bad" then
		act.misses += 1
		act.phase, act.till = "rest", now + D.Tune.bad
		tellAll(act, "bad", function() return { i = i, misses = act.misses, by = pl.UserId } end)
		return
	end
	local k = act.k
	tellAll(act, "good", function() return { i = i, k = k, of = #act.seq, by = pl.UserId } end)
	act.k += 1
	if got ~= "end" then return end
	local q = all[pl]
	act.phase, act.till = "rest", now + D.Tune.next
	part(pl, q) -- quem terminou o passo sai da roda sozinho
	if next(act.members) == nil then return end
	act.round, act.misses = act.round + 1, 0
	act.seq = R.round(d.tune :: D.Tune, act.round, rnd, i)
end
local function tune(act: Act)
	local t, now = D.ById[act.id].tune :: D.Tune, os.clock()
	local at: { [Player]: number } = {}
	for pl in table.clone(act.members) do
		local q, r = all[pl], rootOf(pl)
		if not q or not r or flat(r.Position, t.center) > D.Tune.leave then
			if q then leaveAct(pl, q, "far") else act.members[pl] = nil end
			continue
		end
		if q.n + 1 ~= act.round then leaveAct(pl, q, "far") continue end -- o grupo andou por outro caminho
		calm(pl, 2)
		at[pl] = R.stone(t, r.Position.X, r.Position.Z) or 0
	end
	if next(act.members) == nil then return end
	if act.phase == "show" and now >= act.till then
		act.phase, act.idle, act.last = "play", now + D.Tune.idle, 0
		act.on = at
		tellAll(act, "play", function() return { round = act.round, of = #act.seq } end)
		-- já estava em cima da primeira: vale. Em cima de outra: só conta depois de sair
		for pl, i in at do if i == act.seq[1] then press(act, pl, i) break end end
		return
	elseif act.phase == "rest" then
		act.on = at
		if now >= act.till then show(act, if act.misses > 0 then "again" else "next") end
		return
	elseif act.phase ~= "play" then return end
	for pl, i in at do
		if act.on[pl] == i then continue end
		if i > 0 and now - act.last < D.Tune.quick then continue end -- depressa demais: confere de novo na próxima volta
		act.on[pl] = i
		if i > 0 then press(act, pl, i) end
		if act.phase ~= "play" then return end
	end
	if now >= act.idle then show(act, "idle") end
end

-- ===== corrida =====
local function race(act: Act)
	local d, now = D.ById[act.id], os.clock()
	local rings = d.rings :: { Vector3 }
	for pl in table.clone(act.members) do
		local q, r = all[pl], rootOf(pl)
		if not q or not r or flat(r.Position, d.places[1]) > D.Race.leave then
			if q then q.armed = false leaveAct(pl, q, "far") else act.members[pl] = nil end
			continue
		end
		calm(pl, 2)
		local prev = act.prev[pl] or r.Position
		act.prev[pl] = r.Position
		local ring = rings[act.k + 1]
		if ring and R.through(prev, r.Position, ring) and R.fair(act.from, ring, now - act.last) then
			act.k += 1
			act.from, act.last = ring, now
			local k = act.k
			tellAll(act, "good", function() return { i = k, k = k, of = #rings, by = pl.UserId } end)
			if k >= #rings then part(pl, q) return end
		end
	end
	if now < act.till then return end
	for pl in table.clone(act.members) do
		local q = all[pl]
		q.tries += 1
		q.armed = false
		leaveAct(pl, q)
		tell(pl, act.id, "late", { tries = q.tries, secs = R.secs(q.tries) })
	end
end

-- ===== pergunta do vento =====
local function asking(act: Act)
	local d = D.ById[act.id]
	for pl in table.clone(act.members) do
		local q, r = all[pl], rootOf(pl)
		if not q or not r then if q then leaveAct(pl, q, "far") else act.members[pl] = nil end continue end -- sem corpo por um instante: larga, e a pergunta volta depois
		calm(pl, 2)
		local away = flat(r.Position, d.places[1])
		if act.phase == "hat" and act.pos and flat(r.Position, act.pos) <= D.Ask.hat then
			for _, o in crew(pl, q) do finish(o, act.id, d.give, { how = "hat" }) end
		elseif away > (if act.phase == "ask" then D.Ask.near else D.Ask.leave) then leaveAct(pl, q, "far") end
	end
end
local function settle(pl: Player, act: Act, i: number, ok: boolean)
	local q = all[pl]
	if not q or q.act ~= act then return end -- saiu, entrou em luta ou trocou de aventura: a pergunta volta depois
	local d = D.ById[act.id]
	local opt = (d.options :: { D.Option })[i]
	if ok then
		for _, o in crew(pl, q) do finish(o, act.id, opt.give or d.give, { how = "answer", i = i }) end
		return
	end
	act.phase, act.pos = "hat", d.hat
	tell(pl, act.id, "hat", { i = i, pos = d.hat })
end
local function answer(pl: Player, q: One, i: number)
	local act = q.act
	local r, slot = rootOf(pl), Data.slot(pl)
	if not act or act.kind ~= "ask" or act.phase ~= "ask" or not r or not slot then return end
	local d = D.ById[act.id]
	local opt = (d.options :: { D.Option })[i]
	if not opt or os.clock() - act.at < D.Ask.read or flat(r.Position, d.places[1]) > D.Ask.near then return end
	act.phase = "roll"
	if not opt.d20 then settle(pl, act, i, true) return end
	local b = Dice.byAttr(slot, opt.attr :: string)
	if not Flags.isOn("D20") then settle(pl, act, i, Dice.steady(opt.d20, b.total)) return end
	local roll, need = rng:NextInteger(1, 20), Dice.need(opt.d20, b.total)
	local ok = Dice.passes(roll, need)
	tell(pl, act.id, "roll", { i = i, roll = roll, need = need, ok = ok, bonus = b.total, secs = D.Ask.die })
	task.delay(D.Ask.die, settle, pl, act, i, ok)
end

local TICKS: { [string]: (Act) -> () } = { tune = tune, race = race, ask = asking }
local function newAct(kind: string, q: One, list: { Player }): Act
	local now = os.clock()
	local a: Act = { kind = kind, id = q.id :: string, members = {}, phase = "", at = now, till = now, seq = {}, k = 0, round = q.n + 1, misses = 0, idle = 0, last = now, stone = nil, on = {}, prev = {}, from = Vector3.zero, pos = nil }
	for _, o in list do
		local oq = all[o]
		leaveAct(o, oq)
		oq.act = a
		a.members[o] = true
	end
	return a
end
-- começa o que o passo pede. Quem do grupo já começou o mesmo: entra na roda dele
local function open(pl: Player, q: One, d: D.Def)
	for _, o in crew(pl, q) do
		local a = all[o].act
		if o ~= pl and a and a.kind == d.kind and a.kind == "tune" then
			q.act = a
			a.members[pl] = true
			show(a, "join")
			return
		end
	end
	if d.kind == "tune" then
		local t = d.tune :: D.Tune
		local list = {}
		for _, o in crew(pl, q) do local r = rootOf(o) if r and flat(r.Position, t.center) <= D.Tune.leave then table.insert(list, o) end end
		local a = newAct("tune", q, list)
		a.seq = R.round(t, a.round, rnd)
		show(a, "new")
	elseif d.kind == "race" then
		local a = newAct("race", q, crew(pl, q))
		local secs = R.secs(q.tries)
		a.till, a.from = a.at + D.Race.lead + secs + 0.3, d.places[1] -- 0,3: o caminho da rede
		tellAll(a, "race", function() return { secs = secs, lead = D.Race.lead, of = #(d.rings :: { Vector3 }), tries = q.tries, by = pl.UserId } end)
	elseif d.kind == "ask" then
		local a = newAct("ask", q, { pl })
		a.phase = "ask"
		tell(pl, d.id, "ask")
	end
end
local START: { [string]: number } = { tune = D.Tune.touch, race = D.Race.touch, ask = D.Ask.touch }

-- ===== o passo de cada pessoa =====
local function refresh(pl: Player, q: One, slot: any)
	local want = if on() then R.current(slot) else nil
	if q.id and q.id ~= want then
		local was = q.id
		clear(pl, q)
		tell(pl, was, "off", { why = "gone" })
	end
	if not want or q.id or os.clock() < q.nextAt then return end
	if not free(pl, q) or not rootOf(pl) then return end -- espera a pessoa estar livre no mapa
	if type(slot.steps) ~= "table" then slot.steps = {} end
	local fresh = slot.steps[want] == nil
	q.id, q.n, q.armed, q.nextAt, q.hop, q.fly, q.tries = want, R.count(slot, want), true, os.clock() + 0.5, {}, 0, 0
	if fresh then slot.steps[want] = 0 Data.touch(pl) end
	tell(pl, want, "start", { fresh = fresh })
end
local function step(pl: Player, slow: boolean)
	local slot = Data.slot(pl)
	local q = all[pl]
	if not slot then if q then forget(pl) end return end
	if not q or q.slot ~= slot then
		if q then clear(pl, q) end
		q = { id = nil, slot = slot, n = 0, armed = true, nextAt = 0, hop = {}, fly = 0, tries = 0, act = nil, foe = nil, crowd = {}, level = 0, wait = nil }
		all[pl] = q
	end
	local now, r = os.clock(), rootOf(pl)
	local w = q.wait
	if w and (now - w.at > D.Wait or not r or flat(r.Position, w.pos) > D.WaitWalk) then q.wait = nil end
	if slow then
		refresh(pl, q, slot)
		if Flags.isOn("Steps") then gifts(pl, slot) end
	end
	if not q.id or not r then return end
	if not free(pl, q) then leaveAct(pl, q, "busy") return end
	local d = D.ById[q.id]
	local me = r.Position
	if d.kind == "fight" then
		if not slow and q.foe == nil then return end
		local foe = d.foe :: D.Foe
		local Spawns = Registry.WorldSpawns
		if not Spawns or not Spawns.ready() then return end
		local away = flat(me, foe.at)
		if q.foe and not q.foe.part.Parent then dropFoe(q) end
		if not q.foe then if away < D.Spawn then put(pl, q, d, slot.trainer.level) end return end
		if q.foe.engaged then return end
		if away > D.Leave then dropFoe(q) return end
		if q.level ~= slot.trainer.level then label(q, foe, slot.trainer.level) end
		if away > D.Arm then q.armed = true elseif away < foe.touch and q.armed then fight(pl) end
		return
	end
	if q.act or now < q.nextAt or now < q.fly then return end
	if d.kind == "torch" or d.kind == "paper" then
		local i = q.n + 1
		local at = R.place(d.id, q.n, q.hop[i])
		if not at or flat(me, at) > d.near then return end
		local to = d.hops and d.hops[i]
		if to and not q.hop[i] then
			for _, o in crew(pl, q) do
				local oq = all[o]
				oq.hop[i], oq.fly = true, now + D.Hop
				tell(o, d.id, "hop", { i = i, from = d.places[i], to = to, secs = D.Hop })
			end
			return
		end
		part(pl, q)
		return
	end
	local away = flat(me, d.places[1])
	if away > D.Arm then q.armed = true elseif away <= START[d.kind] and q.armed then open(pl, q, d) end
end

-- ===== o que o cliente pede =====
local function act(pl: Player, m: any)
	local q, r = all[pl], rootOf(pl)
	if not q or q.id ~= m.id or not r or pl:GetAttribute("InBattle") then return end
	local d = D.ById[m.id]
	if m.what == "wait" then
		if m.on ~= true then q.wait = nil
		elseif not q.act or q.act.kind ~= "ask" then q.wait = { pos = r.Position, at = os.clock() } end -- a própria pergunta é uma tela: não segura a si mesma
	elseif m.what == "answer" then if m.i then answer(pl, q, m.i) end
	elseif m.what == "close" then
		if q.act and q.act.kind == "ask" and q.act.phase == "ask" then q.armed = false leaveAct(pl, q, "close") end
	elseif m.what == "go" then
		if not free(pl, q) or q.act then return end
		if d.kind == "fight" then
			if q.foe and flat(r.Position, q.foe.part.Position) <= D.Prompt + 4 then fight(pl) end
		elseif START[d.kind] and flat(r.Position, d.places[1]) <= (if d.kind == "race" then D.Race.go else START[d.kind] + 4) then open(pl, q, d) end
	end
end

-- ===== para os outros =====
-- lugar do passo da vez, para os acontecimentos ficarem longe. nil = a vez não é de um passo próprio
function S.place(pl: Player): Vector3?
	local slot = Data.slot(pl)
	local id = if on() and slot then R.current(slot) else nil
	if not id then return nil end
	local q = all[pl]
	local n = R.count(slot, id)
	return R.place(id, n, q ~= nil and q.id == id and q.hop[n + 1] == true)
end
-- as cenas que nenhuma criatura do mapa atravessa: a do passo da vez e a da festa
function S.scenes(pl: Player): { Vector3 }
	local out, at, was = {}, S.place(pl), party[pl]
	if at then table.insert(out, at) end
	if was then if os.clock() < was.till then table.insert(out, was.at) else party[pl] = nil end end
	return out
end
function S.live(pl: Player): One? return all[pl] end
S.reset = forget -- cenário de teste mudou o save na mão

local WHAT = { go = true, answer = true, close = true, wait = true }
function S.init()
	Router.declare("Step")
	Router.register("StepAct", {
		limit = { MaxRequests = 6, WindowSeconds = 2 }, flag = "Steps",
		validate = function(_, m)
			if type(m) ~= "table" or type(m.id) ~= "string" or D.ById[m.id] == nil or type(m.what) ~= "string" or not WHAT[m.what] then return false end
			if m.i ~= nil and (type(m.i) ~= "number" or m.i ~= m.i or m.i % 1 ~= 0 or m.i < 1 or m.i > 8) then return false end
			return m.on == nil or type(m.on) == "boolean"
		end,
		handler = act,
	})
end
function S.start()
	Players.PlayerRemoving:Connect(forget)
	Bus.on(Events.SlotChanged, forget) -- cada aventura tem a sua
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		local turn = 0
		while true do
			task.wait(D.Tick)
			turn = (turn + 1) % 5
			for _, pl in Players:GetPlayers() do
				local ok, err = pcall(step, pl, turn == 0)
				if not ok then warn("[StepService] " .. tostring(err)) end
			end
			local seen: { [Act]: boolean } = {}
			for _, q in all do if q.act then seen[q.act] = true end end
			for a in seen do
				local ok, err = pcall(TICKS[a.kind], a)
				if not ok then
					warn("[StepService] " .. a.kind .. ": " .. tostring(err))
					for pl in table.clone(a.members) do if all[pl] then leaveAct(pl, all[pl], "gone") end end
				end
			end
		end
	end)
end
return S
