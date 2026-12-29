--!nocheck
-- Obras do Lume (K1): a conta, o pedido no servidor de verdade (certo, repetido, longe, em luta, dado torto, chave desligada, save velho),
-- os descontos, a cesta e o sino, a luta, o lugar de tudo no mapa montado e as telas de verdade.
-- uso: lune run K1_obras
local M = require("./servidor")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(7)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end

-- ===== servidor =====
local W, R, B, Gear
local function now() return 1766600000 + math.floor(M.clock) end -- o relógio do servidor da bancada
local n = 0
local function world(attrs)
	attrs = attrs or {}
	attrs.Flag_Happenings, attrs.Flag_Road = false, false
	attrs.Flag_Renown, attrs.Flag_Notes = false, false -- a patente paga prêmio próprio: aqui contam só as obras
	n += 1
	local s = M.server("obras" .. n, { studio = true, attrs = attrs })
	s.start() M.runFor(3)
	s.R = s.Registry()
	W, R = s.req("ReplicatedStorage/Shared/Configs/Works"), s.req("ReplicatedStorage/Shared/Logic/WorkRules")
	B, Gear = s.req("ReplicatedStorage/Shared/Configs/BalanceConfig"), s.req("ReplicatedStorage/Shared/Configs/Gear")
	local p = s.join(n * 100 + 1)
	M.runFor(3)
	local slot = s.R.DataService.slot(p)
	slot.tutorialDone = true slot.trainer.past = "cacador" slot.trainer.level = 8
	return s, p, slot
end
local function put(p, v) local r = p.Character:FindFirstChild("HumanoidRootPart") r.Position = v r.CFrame = CF.new(v) end
local function atBoard(p) put(p, W.Board.pos + V3.new(0, 3, 4)) end
local function at(p, id) local b = W.Buildings[id] put(p, b.pos + V3.new(0, 3, b.size.Z / 2 + 3)) end
local function said(s, p, kind) local l = {} for _, m in s.heard(p, "WorkDone") do if not kind or m.d.s == kind then table.insert(l, m.d) end end return l end
local function ask(s, p, d, remote) M.runFor(1.2) s.fire(p, remote or "WorkBuild", d) M.runFor(0.6) end
local function stock(slot, v) for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth" } do slot.materials[el] = v end end

do
	local s, p, slot = world()
	-- a conta do ritmo
	local gold, mats = 0, 0
	for _, c in W.Stages do gold += c.gold mats += c.mats end
	check("vila inteira: 3440 de ouro e 128 materiais", gold * #W.Order == 3440 and mats * #W.Order == 128, gold * #W.Order .. " " .. mats * #W.Order)
	local per = {}
	for _, id in W.Order do
		local b = W.Buildings[id]
		check(id .. " tem 3 degraus com texto nas duas línguas", #b.stages == 3 and b.stages[1].gain.pt ~= "" and b.stages[3].line.en ~= "")
		for _, el in b.elements do per[el] = (per[el] or 0) + mats / #b.elements end
	end
	for el, v in per do check("nenhum elemento pesa demais: " .. el, v >= 24 and v <= 32, v) end
	check("save novo nasce sem obras", type(slot.works) == "table" and next(slot.works) == nil)
	slot.gold, slot.materials = 100, { Fire = 3 }
	local pos, line = R.next(slot)
	check("next aponta a forja quando dá para pagar", pos == W.Buildings.forja.pos and line.pt:find("Forja") ~= nil and line.en:find("Forge") ~= nil, line and line.pt)
	slot.materials = { Fire = 2 } slot.pouch = { Fire = 5 }
	check("o que está na bolsa não paga", R.next(slot) == nil and not R.can(slot, "forja"))
	slot.materials, slot.pouch = { Fire = 3 }, {}
	-- longe
	put(p, V3.new(200, 3, 200)) ask(s, p, { id = "forja", stage = 1 })
	check("longe não constrói", R.level(slot, "forja") == 0 and slot.gold == 100 and said(s, p, "no")[1].why == "far")
	-- em luta
	atBoard(p) p:SetAttribute("InBattle", 1) ask(s, p, { id = "forja", stage = 1 })
	check("em luta não constrói", R.level(slot, "forja") == 0 and slot.gold == 100 and slot.materials.Fire == 3)
	p:SetAttribute("InBattle", nil)
	-- dado torto
	for _, d in { { id = "xx", stage = 1 }, { id = 5, stage = 1 }, { id = "forja", stage = "1" }, { id = "forja", stage = 99 }, { id = "forja", stage = 0 / 0 }, { id = "forja" }, {}, "forja", 3 } do ask(s, p, d) end
	check("dado torto não custa nada", R.level(slot, "forja") == 0 and slot.gold == 100 and slot.materials.Fire == 3)
	-- certo, e de novo
	ask(s, p, { id = "forja", stage = 1 })
	check("constrói o 1º degrau", slot.works.forja == 1 and slot.gold == 40 and (slot.materials.Fire or 0) == 0, slot.gold)
	local d = said(s, p, "built")[1]
	check("o servidor avisa a obra", d and d.id == "forja" and d.stage == 1 and d.total == 1)
	slot.gold, slot.materials = 500, { Fire = 20 }
	M.runFor(1.2) s.fire(p, "WorkBuild", { id = "forja", stage = 1 }) s.fire(p, "WorkBuild", { id = "forja", stage = 1 }) M.runFor(1)
	check("pedido repetido nunca paga duas vezes", slot.works.forja == 1 and slot.gold == 500 and slot.materials.Fire == 20)
	-- falta ouro, falta material
	slot.gold = 10 ask(s, p, { id = "forja", stage = 2 })
	check("sem ouro não sobe", slot.works.forja == 1 and slot.gold == 10 and slot.materials.Fire == 20)
	slot.gold, slot.materials = 500, { Fire = 4, Water = 30 } ask(s, p, { id = "forja", stage = 2 })
	check("sem o elemento certo não sobe", slot.works.forja == 1 and slot.gold == 500)
	-- dois elementos: paga com a mistura, do que há mais primeiro
	slot.materials = { Fire = 1, Water = 2 } at(p, "cozinha") ask(s, p, { id = "cozinha", stage = 1 })
	check("cozinha paga com Fogo e Água misturados, no próprio prédio", slot.works.cozinha == 1 and slot.materials.Fire == nil and slot.materials.Water == nil)

	-- ===== descontos =====
	local T = s.R.TrainerService
	local Fires = s.req("ServerScriptService/Server/Core/Fires")
	local fire = s.req("ReplicatedStorage/Shared/Configs/World").Fires.village.pos
	put(p, fire + V3.new(0, 3, 3))
	if not Fires.near(p) then for _, q in s.tags.Fogueira or {} do end end
	check("perto da fogueira", Fires.near(p) == true)
	slot.materials = { Water = 2 }
	check("óleo por 2 com a forja", T.makeOil(p, "Water") == "oilmade" and slot.materials.Water == nil and slot.campfire.oils.Water == 3)
	slot.works.forja = 2 slot.materials = { Water = 2 }
	check("óleo dura 4 lutas na forja II", T.makeOil(p, "Water") == "oilmade" and slot.campfire.oils.Water == 4)
	slot.works.cozinha = 1 slot.gold = 100
	check("refeição 10 mais barata", (T.cook(p, "stew")) == "cooked" and slot.gold == 80, slot.gold)
	check("Pão de Brasa só com a cozinha II", T.cook(p, "bread") == nil and slot.gold == 80)
	slot.works.cozinha = 3 slot.campfire.meal = nil slot.gold = 100
	check("Pão de Brasa na cozinha II, com desconto", (T.cook(p, "bread")) == "cooked" and slot.campfire.meal.id == "bread" and slot.gold == 70, slot.gold)
	local left = slot.campfire.meal.untilTime - now()
	check("cozinha III: comida dura o dobro", left > B.Economy.MealMinutes * 60 * 1.9, left)
	check("Frasco normal sem o cais", T.rest(p) ~= "far" and slot.campfire.flask == B.Combat.FlaskCharges, slot.campfire.flask)
	slot.works.cais = 2
	check("Cais II: um gole a mais", T.rest(p) ~= "far" and slot.campfire.flask == B.Combat.FlaskCharges + 1, slot.campfire.flask)
	check("preço da arma, do Selo, da relíquia e da troca sem obra", R.price({ works = {} }, "upgrade", 280) == 280 and R.price({ works = {} }, "seal", 40) == 40 and R.talentSwap({ works = {} }) == B.Economy.TalentSwapPrice)
	slot.works.forja, slot.works.iris = 3, 3
	check("com as obras: arma -15%, Selo 30, relíquia -25%, Talento 75", R.price(slot, "upgrade", 280) == 238 and R.price(slot, "seal", 40) == 30 and R.price(slot, "relic", 180) == 135 and R.talentSwap(slot) == 75)
	put(p, V3.new(24, 3, -14))
	slot.gold, slot.seals = 30, 0
	T.buy(p, { item = "seal" })
	check("banca vende o Selo por 30", slot.seals == 1 and slot.gold == 0, slot.gold)

	-- ===== cesta e sino =====
	slot.works = { cais = 1 } slot.worksDay = {} slot.materials = {} slot.gold, slot.seals = 0, 0
	put(p, V3.new(200, 3, 200)) ask(s, p, { what = "cais" }, "WorkUse")
	check("cesta longe não vem", next(slot.materials) == nil)
	at(p, "cais") ask(s, p, { what = "cais" }, "WorkUse")
	local got = 0 for _, v in slot.materials do got += v end
	check("a cesta traz 4 materiais", got == W.Num.basket and slot.gold == 0 and said(s, p, "basket")[1] ~= nil, got)
	ask(s, p, { what = "cais" }, "WorkUse")
	local again = 0 for _, v in slot.materials do again += v end
	check("cesta: uma por dia", again == got)
	slot.works.cais = 3 slot.worksDay.cais -= 1 ask(s, p, { what = "cais" }, "WorkUse")
	check("no dia seguinte volta, com ouro e Selos no III", slot.gold == 100 and slot.seals == 2, slot.gold .. " " .. slot.seals)
	slot.works = { sino = 1 } at(p, "sino") ask(s, p, { what = "sino" }, "WorkUse")
	check("sino I ainda não toca", slot.campfire.feastUntil == nil)
	slot.works.sino = 2 ask(s, p, { what = "sino" }, "WorkUse")
	local t1 = slot.campfire.feastUntil
	check("sino II: Banquete de 30 min sem gastar o do dia", t1 and t1 - now() > 1700 and t1 - now() < 1900 and slot.campfire.feastDay == nil)
	ask(s, p, { what = "sino" }, "WorkUse")
	check("sino: um toque por dia", slot.campfire.feastUntil == t1)
	slot.works.sino = 3 slot.worksDay.sino -= 1 slot.campfire.feastUntil = nil slot.seals = 0 ask(s, p, { what = "sino" }, "WorkUse")
	check("sino III: 1 hora e 3 Selos", slot.seals == 3 and slot.campfire.feastUntil - now() > 3500)

	-- ===== marcos =====
	slot.works = { forja = 3, cozinha = 3, cais = 1 } slot.worksDay = {} slot.gold = 1000 stock(slot, 40)
	atBoard(p) ask(s, p, { id = "arena", stage = 1 })
	local acc = s.R.DataService.account(p)
	check("8 degraus: título Mão na Massa", acc.cosmetics.o_pedreiro == true and said(s, p, "built")[#said(s, p, "built")].mark == 8)
	slot.works = {} local k = 0
	for _, id in W.Order do slot.works[id] = 3 end
	slot.works.salao = 2 ask(s, p, { id = "salao", stage = 3 })
	check("24 degraus: título Refez a Vila, uma vez", acc.cosmetics.o_fundador == true and R.total(slot) == 24 and said(s, p, "built")[#said(s, p, "built")].mark == 24 and slot.worksDay.m24 ~= nil)
	check("nada mais para levantar", R.next(slot) == nil and #R.ready(slot) == 0)
	-- o cenário do Studio deixa a um passo da novidade
	local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
	s.node("ReplicatedStorage", "ReplicatedStorage", nil):SetAttribute("FxWorks", 23)
	put(p, V3.new(200, 3, 200))
	Sc.obras(s.R, p) M.runFor(1)
	check("cenário obras: 23 degraus, dá para o último, ao lado do quadro", R.total(slot) == 23 and #R.ready(slot) == 1 and (p.Character.HumanoidRootPart.Position - W.Board.pos).Magnitude < 12, R.total(slot))
	ask(s, p, { id = R.ready(slot)[1], stage = 3 })
	check("cenário obras: o último sobe com o marco 24", R.total(slot) == 24 and said(s, p, "built")[#said(s, p, "built")].mark == 24)

	-- ===== na luta =====
	local C = s.R.CombatService
	local function fight(win)
		local WS = s.R.WorldSpawns
		local root = p.Character:FindFirstChild("HumanoidRootPart")
		local c = WS.spawnNow("pluma", root.Position + V3.new(8, 0, 0), 1)
		WS.startEncounter({ p }, c.id, true)
		M.runFor(1)
		local b = C.battleOf(p)
		if not b then return nil end
		local me = b.byUser[p.UserId]
		local state = { ap = me.ap, over = me.overdrive, early = me.early, weak = me.weakKnown, study = me.sources.work_study == true }
		if win then
			local t = 0
			while not b.done and t < 120 do
				b.enemy.hp = 1 b.enemy.shield = 0
				if b.phase == "player" and not me.mainDone then C.act(p, { action = "Basic", battleId = b.id }) end
				M.runFor(0.5) t += 0.5
			end
		end
		M.runFor(3)
		return state, b
	end
	put(p, V3.new(30, 3, 110))
	slot.works = {} slot.campfire.meal = nil slot.trainer.level = 8 slot.stats.wins = 50
	local plain = fight(true)
	check("sem obra a luta é a de sempre", plain and plain.over == 0 and plain.ap == B.Combat.StartingAP and plain.early == 0 and not plain.study, plain and plain.over)
	slot.works = { arena = 3, salao = 3, cozinha = 2, iris = 1, ninho = 2 }
	slot.campfire.meal = { id = "bread", untilTime = now() + 600 }
	slot.album.seen.pluma = true slot.album.weakness.pluma = nil
	local front = slot.cards[slot.vanguard] front.affinity = 0
	local gold0 = slot.gold
	local st = fight(true)
	check("Overdrive 25, +1 AP do pão, fraqueza, Postura e janela", st and st.over == 25 and st.ap == B.Combat.StartingAP + 1 and st.early == W.Num.early and st.weak and st.study, st and (st.over .. " " .. st.ap .. " " .. st.early .. " " .. tostring(st.weak)))
	local bonus = said(s, p, "bonus")[#said(s, p, "bonus")]
	check("vitória: +6 XP e +5 de gorjeta", bonus and bonus.xp == W.Num.xp and bonus.gold == W.Num.tip, bonus and (bonus.xp .. " " .. bonus.gold))
	check("ninho II: a carta da frente cria laço em dobro", front.affinity >= 2, front.affinity)

	-- ===== save velho e torto =====
	local Schema = s.R.DataService.Schema
	local old = { version = 1, createdAt = 5, slots = { s = { id = "s", name = "x", createdAt = 5 } } }
	Schema.migrate(old) Schema.fillDefaults(old)
	check("save velho abre sem obras", type(old.slots.s.works) == "table" and type(old.slots.s.worksDay) == "table" and R.total(old.slots.s) == 0)
	old.slots.s.works = { forja = "3", cozinha = 99, cais = 0 / 0, arena = -4, iris = 2.7, sino = {} }
	old.slots.s.worksDay = { cais = "ontem" }
	Schema.fillDefaults(old)
	local w = old.slots.s.works
	check("save torto é limpo", w.forja == nil and w.cozinha == 3 and w.cais == nil and w.arena == 0 and w.iris == 2 and w.sino == nil and old.slots.s.worksDay.cais == nil, R.total(old.slots.s))
	check("nível de qualquer lixo é 0", R.level({ works = 5 }, "forja") == 0 and R.level({ works = { forja = "x" } }, "forja") == 0 and R.level({ works = { nada = 3 } }, "nada") == 0)
end

do -- chave desligada: tudo como antes
	local s, p, slot = world({ Flag_Works = false })
	slot.gold, slot.works = 500, { forja = 3, iris = 3, cozinha = 3, cais = 3 } stock(slot, 20)
	atBoard(p) M.runFor(1.2) s.fire(p, "WorkBuild", { id = "arena", stage = 1 }) M.runFor(1)
	check("desligada: não constrói", slot.works.arena == nil and slot.gold == 500)
	check("desligada: sem desconto, sem gole, sem seta", R.oilCost(slot) == B.Materials.OilCost and R.price(slot, "seal", 40) == 40 and R.flask(slot) == B.Combat.FlaskCharges and R.next(slot) == nil and R.mealPrice(slot, 30) == 30)
	check("desligada: o nível continua guardado", R.level(slot, "forja") == 3)
end

-- ===== o lugar de tudo no mapa montado =====
do
	local s = M.server("mapa_obras", { studio = true })
	s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
	M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
	M.runFor(60)
	local World = s.req("ReplicatedStorage/Shared/Configs/World")
	local W2 = s.req("ReplicatedStorage/Shared/Configs/Works")
	local Art = s.req("StarterPlayer/StarterPlayerScripts/Lib/WorksArt")
	local parts = {}
	local function walk(x, top) for _, c in x:GetChildren() do
		if c.ClassName == "Part" then table.insert(parts, { o = c, top = top or c.Name }) end
		walk(c, top or c.Name) end end
	walk(s.workspace:FindFirstChild("World"), nil)
	local boxes = {}
	for _, e in parts do
		local o = e.o
		local cf = o.CFrame or CF.new(o.Position)
		local h = o.Size / 2
		local r, u, l = cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z
		local ex, ey, ez = math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z)
		local q = cf.Position
		if q.Y + ey > 0.95 and q.Y - ey < 14 and ex < 60 and ez < 60 and (o.Transparency or 0) < 0.9 then
			table.insert(boxes, { x0 = q.X - ex, x1 = q.X + ex, z0 = q.Z - ez, z1 = q.Z + ez, top = e.top, solid = o.CanCollide })
		end
	end
	local function hit(x0, x1, z0, z1) for _, b in boxes do if b.x1 > x0 and b.x0 < x1 and b.z1 > z0 and b.z0 < z1 then return b.top end end return nil end
	local J = s.req("ReplicatedStorage/Shared/Configs/Journey")
	local keep = {
		{ World.Fires.village.pos, 9, "fogueira" }, { V3.new(9, 0, 3), 4.5, "poço" }, { J.Pos, 5, "Lume" }, { V3.new(-22, 0, 3), 6, "mural" },
	}
	for id, f in J.Folk do table.insert(keep, { f.pos, 2, "morador " .. id }) end
	for id, q in World.Npcs do table.insert(keep, { q.pos, 3, "npc " .. id }) table.insert(keep, { q.seat, 1.5, "banco " .. id }) table.insert(keep, { q.home, 2, "porta " .. id }) end
	for _, f in s.req("ReplicatedStorage/Shared/Configs/Finds").List do table.insert(keep, { f.pos, 2, "achado " .. f.id }) end
	local function clear(name, x0, x1, z0, z1)
		local what = hit(x0, x1, z0, z1)
		check(name .. ": nada do mapa atravessa", what == nil, what)
		for _, c in keep do
			local q = c[1]
			local dx, dz = math.clamp(q.X, x0, x1) - q.X, math.clamp(q.Z, z0, z1) - q.Z
			check(name .. ": longe de " .. c[3], dx * dx + dz * dz >= c[2] * c[2])
		end
		local path = 99
		for i = 0, 8 do for k = 0, 8 do path = math.min(path, World.pathGap(x0 + (x1 - x0) * i / 8, z0 + (z1 - z0) * k / 8)) end end
		check(name .. ": fora da trilha", path >= 0, path)
	end
	local foot = {}
	for _, id in W2.Order do
		local b = W2.Buildings[id]
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		local tall = 0
		for _, q in Art.specs(id) do
			local wide = if q.yaw then math.max(q.sx, q.sz) else nil
			local sx, sz = wide or q.sx, wide or q.sz
			x0, x1, z0, z1 = math.min(x0, q.x - sx / 2), math.max(x1, q.x + sx / 2), math.min(z0, q.z - sz / 2), math.max(z1, q.z + sz / 2)
			tall = math.max(tall, q.y + q.sy)
		end
		check(id .. ": cabe no chão dele", x0 >= -b.size.X / 2 - 0.3 and x1 <= b.size.X / 2 + 0.3 and z0 >= -b.size.Z / 2 - 0.3 and (id == "cais" or z1 <= b.size.Z / 2 + 0.3), ("%.1f %.1f %.1f %.1f"):format(x0, x1, z0, z1))
		check(id .. ": até 14 de altura e a 62 da vila", tall <= b.size.Y + 0.5 and (b.pos - V3.new(0, 0, 8)).Magnitude <= 62, tall)
		foot[id] = { b.pos.X + x0, b.pos.X + x1, b.pos.Z + z0, b.pos.Z + z1 }
		clear(id, table.unpack(foot[id]))
		-- o botão: dá para ficar na frente dele
		local a = b.pos + V3.new(0, 0, b.size.Z / 2 + 2.6)
		local block = nil
		for _, q in boxes do if q.solid and a.X > q.x0 - 1 and a.X < q.x1 + 1 and a.Z > q.z0 - 1 and a.Z < q.z1 + 1 then block = q.top end end
		check(id .. ": dá para chegar na frente", block == nil, block)
	end
	foot.board = { W2.Board.pos.X - 3, W2.Board.pos.X + 3, W2.Board.pos.Z - 0.7, W2.Board.pos.Z + 1.2 }
	clear("quadro", table.unpack(foot.board))
	foot.statue = { W2.Statue.X - 1.9, W2.Statue.X + 1.9, W2.Statue.Z - 1.9, W2.Statue.Z + 2 }
	clear("estátua", table.unpack(foot.statue))
	for a, q in foot do
		for b, r in foot do
			if a < b then check("não se atravessam: " .. a .. " e " .. b, not (q[2] > r[1] and q[1] < r[2] and q[4] > r[3] and q[3] < r[4])) end
		end
	end
end

-- ===== as telas de verdade =====
do
	local X = require("./telas")
	local TW = X.W
	local function run(sec) TW.run(function() return false end, sec) end
	local d = X.new({ noIntro = true, players = { { level = 8, deck = { "brasinha", "bolha" }, past = "cacador" } }, plugins = { "WorkService" } })
	d.RS:SetAttribute("Flag_Renown", false) d.RS:SetAttribute("Flag_Notes", false) -- a tela das obras sem o cartão de patente por cima
	do local r0 = run run = function(sec) r0(sec) local c = d.pg:FindFirstChild("RenownCard") if c then c:Destroy() d.all[1]:SetAttribute("Dialog", nil) r0(0.3) end end end -- patente nova: fecha o cartão, como a pessoa faria
	d.G.Data.giveCosmetic = d.G.Data.giveCosmetic or function() return true end
	local me = d.all[1]
	local slot = me.slot
	local function push() d.G.Data.push(me) end
	local Cfg = d.req(d.RS.Shared.Configs.Works)
	local Rules = d.req(d.RS.Shared.Logic.WorkRules)
	local function works() local out = {} local f = d.ws:FindFirstChild("World") for _, m in (f or d.ws):GetChildren() do if m.Name == "Work" then out[m:GetAttribute("Work")] = m end end return out end
	local function count() local c = 0 for _ in works() do c += 1 end return c end
	local function named(root, nm) if not root then return nil end for _, o in root:GetDescendants() do if o.Name == nm then return o end end return nil end
	local function all(root, class) local out = {} for _, o in root:GetDescendants() do if o.ClassName == class then table.insert(out, o) end end return out end
	local function hasText(root, txt) if not root then return false end for _, l in all(root, "TextLabel") do if l.Text:find(txt, 1, true) then return true end end return false end
	slot.gold, slot.materials = 100, { Fire = 3 }
	d.go(me, Cfg.Board.pos + V3.new(0, 3, 6)) push() run(3)
	check("tela: 8 canteiros e o quadro", count() == 9, count())
	local m = works()
	check("tela: canteiro da forja tem placa", m.forja and named(m.forja, "Sign") ~= nil and hasText(m.forja, "obra parada"))
	check("tela: o quadro conta a vila", m.board and hasText(m.board, "Vila: 0 de 24") and hasText(m.board, "para levantar"))
	check("tela: o quadro avisa com o ! ", m.board and named(m.board, "Ready") ~= nil and named(m.board, "Ready").Enabled == true)
	local pp = named(m.board, "Anchor"):FindFirstChildOfClass("ProximityPrompt")
	check("tela: botão Obras", pp and pp:GetAttribute("Pt") == "Obras" and pp.Style == X.K.Enum.ProximityPromptStyle.Custom and pp.RequiresLineOfSight == false)
	pp.Triggered:Fire(me) run(1)
	local g = d.pg:FindFirstChild("Works")
	check("tela: abre OBRAS DO LUME", g ~= nil and hasText(g, "OBRAS DO LUME") and me:GetAttribute("Dialog") == true)
	local tiles = 0 for _, b in all(g, "TextButton") do if b.Name:sub(1, 5) == "Work_" then tiles += 1 end end
	check("tela: 8 obras na lista, com selo na que dá", tiles == 8 and named(named(g, "Work_forja"), "Can") ~= nil and named(named(g, "Work_cais"), "Can") == nil, tiles)
	d.click(named(g, "Work_cais")) run(0.6)
	check("tela: cais explica o que falta", named(g, "Build").Active == false and hasText(named(g, "Build").Parent, "Cai nas lutas: Lagoa do Eco"), named(g, "Build").Text)
	d.click(named(g, "Work_forja")) run(0.6)
	check("tela: forja pronta para construir", named(g, "Build").Active == true and named(g, "Build").Text == "Construir", named(g, "Build").Text)
	d.click(named(g, "Build")) run(0.7)
	check("tela: construiu e fechou", slot.works.forja == 1 and d.pg:FindFirstChild("Works") == nil and me:GetAttribute("Dialog") == nil, slot.works.forja)
	run(6)
	m = works()
	local shown, sign = 0, named(m.forja, "Sign")
	for _, part in all(m.forja, "Part") do if part.Name ~= "Anchor" and part.Name ~= "Voice" and part.Transparency == 0 then shown += 1 end end
	check("tela: a forja subiu inteira e o canteiro saiu", shown >= 9 and sign == nil, shown)
	check("tela: o quadro atualiza", hasText(works().board, "Vila: 1 de 24"))
	-- botão do prédio fecha no X
	named(m.forja, "Anchor"):FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me) run(1)
	d.go(me, Cfg.Buildings.forja.pos + V3.new(0, 3, 6)) run(1)
	if not d.pg:FindFirstChild("Works") then named(works().forja, "Anchor"):FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me) run(1) end
	g = d.pg:FindFirstChild("Works")
	check("tela: abre pelo prédio", g ~= nil)
	d.click(named(g, "Close")) run(0.5)
	check("tela: fecha no X", d.pg:FindFirstChild("Works") == nil and me:GetAttribute("Dialog") == nil)
	-- tudo pronto, patente alta: cada coisa aparece
	for _, id in Cfg.Order do slot.works[id] = 3 end
	slot.renown = { rank = 8 }
	for _, sp in { "pluma", "cascalho", "gotinha" } do local c = d.G.Data.newCard(sp, { origin = "teste" }) slot.cards[c.uuid] = c end
	d.go(me, V3.new(0, 3, 20)) push() run(3)
	m = works()
	check("tela: vila inteira de pé", count() == 9, count())
	local walkers = 0 for _, o in m.ninho:GetChildren() do if o.Name == "Walker" then walkers += 1 end end
	check("tela: cartas do banco no ninho", walkers == 3, walkers)
	check("tela: time pintado no muro da arena", named(m.arena, "Painted") ~= nil)
	local fame = d.ws:FindFirstChild("Fame")
	check("tela: giz, cartaz, bandeira, caneca, lampiões e estátua", fame ~= nil and named(fame, "Chalk") and named(fame, "Paper") and named(fame, "Banner") and named(fame, "Mug") and named(fame, "Lantern") and named(fame, "Plaque") ~= nil)
	check("tela: os textos levam o nome", fame and hasText(fame, me.DisplayName .. " esteve aqui") and hasText(fame, "O vale não esquece"))
	local function followers() local c = 0 for _, o in d.ws:GetChildren() do if o.ClassName == "Part" and o:FindFirstChildOfClass("BillboardGui") and o.Name == "Walker" then c += 1 end end return c end
	local follower = nil for _, o in d.ws:GetChildren() do if o.ClassName == "Part" and o.Transparency == 1 and o:FindFirstChildOfClass("BillboardGui") and o.Name ~= "Pavio" then follower = o end end
	check("tela: a carta da frente vem atrás", follower ~= nil and (follower.Position - me.Character.HumanoidRootPart.Position).Magnitude < 9, follower and (follower.Position - me.Character.HumanoidRootPart.Position).Magnitude)
	-- os botões de cada dia
	d.go(me, Cfg.Buildings.cais.pos + V3.new(0, 3, 5)) run(1)
	local cais = named(works().cais, "Anchor"):FindFirstChildOfClass("ProximityPrompt")
	check("tela: cesta esperando", cais:GetAttribute("Pt") == "Pegar cesta" and named(works().cais, "Basket").Transparency == 0, cais:GetAttribute("Pt"))
	cais.Triggered:Fire(me) run(1.5)
	check("tela: pegou a cesta", slot.worksDay.cais ~= nil and named(works().cais, "Basket").Transparency == 1 and cais:GetAttribute("Pt") ~= "Pegar cesta", cais:GetAttribute("Pt"))
	d.go(me, Cfg.Buildings.sino.pos + V3.new(0, 3, 5)) run(1)
	local bell = named(works().sino, "Anchor"):FindFirstChildOfClass("ProximityPrompt")
	check("tela: sino para tocar", bell:GetAttribute("Pt") == "Tocar o sino", bell:GetAttribute("Pt"))
	bell.Triggered:Fire(me) run(3)
	check("tela: tocou", slot.worksDay.sino ~= nil and bell:GetAttribute("Pt") ~= "Tocar o sino")
	-- festa dos 16 e o marco dos 24
	me.hear("WorkDone", { s = "built", id = "salao", stage = 3, total = 16, mark = 16 }) run(8)
	check("tela: festa com a vila na praça", d.ws:FindFirstChild("WorksParty") ~= nil)
	run(14)
	check("tela: a festa acaba", d.ws:FindFirstChild("WorksParty") == nil)
	me.hear("WorkDone", { s = "built", id = "salao", stage = 3, total = 24, mark = 24 }) run(6)
	me.hear("WorkDone", { s = "bonus", xp = 6, gold = 5, seals = 1 })
	me.hear("WorkDone", { s = "no", why = "far" }) run(2)
	-- some de longe e volta
	d.go(me, V3.new(320, 3, 100)) run(2)
	check("tela: de longe nada fica desenhado", count() == 0, count())
	d.go(me, V3.new(0, 3, 20)) run(2)
	check("tela: de volta, de pé", count() == 9, count())
	-- em luta a tela fecha (a vila pronta rende um nome novo: o cartão da patente sai da frente antes)
	if d.pg:FindFirstChild("RenownCard") then d.pg.RenownCard:Destroy() me:SetAttribute("Dialog", nil) end
	named(works().board, "Anchor"):FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me) run(0.5)
	d.go(me, Cfg.Board.pos + V3.new(0, 3, 5)) run(0.5)
	if not d.pg:FindFirstChild("Works") then named(works().board, "Anchor"):FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me) run(0.5) end
	check("tela: aberta antes da luta", d.pg:FindFirstChild("Works") ~= nil)
	me:SetAttribute("InBattle", 1) run(0.5)
	check("tela: em luta fecha", d.pg:FindFirstChild("Works") == nil and me:GetAttribute("Dialog") == nil)
	me:SetAttribute("InBattle", nil) run(0.5)
	-- em inglês
	me.account.settings.language = "en" push() run(2)
	check("tela: quadro em inglês", hasText(works().board, "LUME WORKS") or hasText(works().board, "Village: 24 of 24"), "")
	me.account.settings.language = "pt" push() run(1)
	-- o Menu mostra o preço com desconto e o prato novo
	slot.gold = 500
	d.go(me, V3.new(0, 3, 28)) push() run(1)
	d.mod.HubController.openTab("meals") run(1.5)
	local hub = d.pg:FindFirstChild("Hub")
	check("menu: Pão de Brasa na cozinha, a 30", hasText(hub, "Pão de Brasa") and d.findBtn("^30$") ~= nil and d.findBtn("^20$") ~= nil)
	check("menu: óleo por 2 materiais e 4 lutas", hasText(hub, "junte 2 de um elemento") and hasText(hub, "por 4 lutas"))
	d.mod.HubController.toggle(false) run(1)
	-- chave desligada: some tudo
	X.flags.set("Works", false) run(2)
	check("tela: desligada, nada de obras", count() == 0 and d.ws:FindFirstChild("Fame") == nil, count())
	X.flags.set("Works", true) run(2)
	check("tela: ligada de novo, volta", count() == 9, count())
	check("tela: sem avisos de erro", #d.warns == 0, table.concat(d.warns, " | "))
	check("tela: sem erros em tarefa", #X.K.errors == 0, tostring(X.K.errors[1]))
end

print(("K1_obras: %d conferências, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
