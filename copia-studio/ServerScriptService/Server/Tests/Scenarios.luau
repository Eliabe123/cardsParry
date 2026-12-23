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
	for i = 1, 3 do St.investigate(pl, "lagoa", i) end
	out.state = slot.contracts.lagoa and slot.contracts.lagoa.state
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
return S
