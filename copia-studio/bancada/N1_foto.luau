--!nocheck
-- Obra N1: a luta inteira na foto, com os bonecos, o aviso de golpe e os números no lugar em que a câmera os vê (D_tela.world).
-- uso: FOTO=N1_foto bash A_foto.sh <pasta> [cena] [w] [h]; EN=1 em inglês, TS=1.3 letra maior, PAD=1 com controle, CALM=1 com "Menos clarão"
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx" } do table.insert(A.Real, x) end
local out, only = process.args[1], process.args[2]
if only == "-" then only = nil end
local WW, HH = tonumber(process.args[3]) or 667, tonumber(process.args[4]) or 375
local W = A.W
local TINT = { boss1 = "#4a1c1c,#a14a28 45%,#4b2a22 60%", boss2 = "#3a2c22,#8c6a44 45%,#54402c 60%", boss3 = "#8a9cc4,#e6b4c4 45%,#6a6a74 60%" }
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local n, bad = 0, 0
local tint
-- caixa do desenho dentro do BillboardGui (a folga de 2,4 fica de fora)
local function box(d, part)
	local r = part and A.Tela.seen[part]
	if not r then return nil end
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, f in r.bb:GetDescendants() do
		local q = A.Tela.rect[f]
		local vis, up = true, f
		while up and up ~= r.bb do if up.Visible == false then vis = false end up = up.Parent end
		if q and vis and f.ClassName == "Frame" and (f.BackgroundTransparency or 0) < 1 then x0, y0, x1, y1 = math.min(x0, q.x), math.min(y0, q.y), math.max(x1, q.x + q.w), math.max(y1, q.y + q.h) end
	end
	return { x = x0, y = y0, x1 = x1, y1 = y1 }
end
local function foto(d, name)
	n += 1
	-- telas paradas esperam uma volta: quem se encaixa pelo tamanho dos outros precisa dela
	if name:find("^aula") and not name:find("defesa") then A.Tela.layout(d) wait(nil, 0.35) end
	A.Tela.layout(d)
	local back = A.Tela.world(d, tint)
	local foe, tell
	for part, r in A.Tela.seen do
		if part.Name == "PixelFx" and #r.bb:GetChildren() >= 12 then tell = part elseif d.foe and part == d.foe() then foe = part end
	end
	local e, t = box(d, foe), box(d, tell)
	A.Tela.layout(d)
	local top = A.Tela.rect[d.mod.CombatController.peek().els.top] or { x = 0, y = 0, w = 0, h = 0 }
	local function say(who, b) return if b then ("%s %.0f..%.0f em x, %.0f..%.0f em y"):format(who, b.x, b.x1, b.y, b.y1) else who .. " -" end
	print(("== %s | painel ate y %.0f (x %.0f..%.0f) | %s | %s"):format(name, top.y + top.h, top.x, top.x + top.w, say("inimigo", e), say("aviso", t)))
	A.save(d, ("%s/%02d_%s.html"):format(out, n, name), back)
	for _, x in A.Tela.audit(d) do print("  " .. x) end
	for _, x in A.errors(d) do bad += 1 print("  ERRO " .. x) end
	table.clear(A.K.errors) table.clear(d.warns)
end
local function quer(name) return not only or name:find(only) ~= nil end
local function peek(d) return d.mod.CombatController.peek() end
local function novo(o)
	o = o or {}
	math.randomseed(o.seed or 4)
	local ps = {}
	for i = 1, o.n or 1 do ps[i] = { level = o.level or 10, deck = o.deck or { "brasinha", "zunido", "bolha", "gotinha" }, past = "cacador", tutorialDone = true } end
	A.K.studio = process.env.PAD ~= nil
	local d = A.new({ players = ps, w = WW, h = HH, touch = WW < 900 and not process.env.PAD })
	if process.env.PAD then d.RS:SetAttribute("DevPad", true) end
	for _, p in d.all do
		p.slot.tutorialDone = true p.slot.firstCaptureDone = true
		if process.env.EN == "1" then p.account.settings.language = "en" end
		if process.env.CALM then p.account.settings.reducedFlash = true end
		if process.env.TS then p.account.settings.textScale = tonumber(process.env.TS) end
		d.G.Data.push(p)
	end
	wait(nil, 3)
	-- o Treinador de verdade no lugar do boneco de mentira
	local Real = d.req(d.top.Lib.SpriteAnimator)
	local HD = d.req(d.top.Controllers.HD2D)
	for _, p in d.all do
		local r = HD.rig(p)
		local bb, an = Real.billboard(r.root, { kind = "trainer", appearance = p.slot.trainer.appearance }, 6.2, 0.1)
		r.root.Parent = d.ws bb.Parent = r.root r.anim = an
	end
	local old = Real.billboard
	Real.billboard = function(part, spec, size, ...) if spec.kind == "creature" and (...) == size * 0.28 then d.foePart = part end return old(part, spec, size, ...) end
	d.foe = function() return d.foePart end
	return d
end
local function luta(d, spec)
	tint = TINT[spec.bossId]
	-- a arena da bancada: a do servidor usa CFrame, que aqui não vira posição
	local spotOf = A.K.arena(d.G)
	local b
	local walk = d.spotOf
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin(d.all, spec)
	assert(b, "não começou")
	wait(function() return peek(d).mode == "player" end, 30)
	wait(nil, if spec.kind == "boss" then 12 else 1)
	return b
end
local function ms(d) return (W.clock - d.t0) * 1000 end
local function ate(d, alvo) wait(function() return ms(d) >= alvo end, 20) end
for _, id in { "boss1", "boss2", "boss3" } do
	if quer(id) then
		local d = novo({ level = 14 })
		local b = luta(d, { kind = "boss", bossId = id, level = 9 })
		b.byUser[d.me.UserId].hp = 9999 b.byUser[d.me.UserId].maxHp = 9999
		foto(d, id .. "_turno")
		b.enemy.def.combos[1] = { { gap = 900, kind = "Normal" }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 900, kind = "Special" } }
		b.enemy.def.phases[1].combos = { 1 } b.enemy.def.phases[1].first = nil
		local seed
		d.Net.on("CombatEnemyPatternSeed", function(x) seed = x d.t0 = W.clock end)
		d.press("Attack")
		wait(function() return seed ~= nil end, 10)
		local h = seed.hits
		ate(d, h[1].CueMs + 130) foto(d, id .. "_aviso1")
		ate(d, h[1].ImpactMs - 100) foto(d, id .. "_ja1")
		ate(d, h[1].ImpactMs - 60) d.press("Parry") wait(nil, 0.1) foto(d, id .. "_parry1")
		ate(d, h[2].CueMs + 300) foto(d, id .. "_aviso2")
		ate(d, h[2].ImpactMs - 60) foto(d, id .. "_golpe2")
		ate(d, h[2].ImpactMs + 200) foto(d, id .. "_levou2")
		ate(d, h[3].CueMs + 300) foto(d, id .. "_especial")
		d.G.C.leave(d.me)
	end
end
if quer("aula") then
	local d = novo({ level = 1, deck = { "brasinha" } })
	d.me.slot.firstCaptureDone = false d.me.slot.seals = 10
	local b = luta(d, { kind = "mob", species = "pluma", level = 1, firstStrike = true, tutorial = true })
	foto(d, "aula_1o_turno")
	d.press("Attack") wait(function() return peek(d).mode == "defense" end, 10) wait(nil, 0.9) foto(d, "aula_defesa")
	b.learned = true b.enemy.hp = 1
	wait(function() return b.phase == "player" end, 20) wait(nil, 0.8) d.press("Attack")
	d.Net.on("CombatEnemyPatternSeed", function(x) for _, h in x.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press("Parry") end) end end)
	wait(function() return b.wave == 2 and b.phase == "player" end, 20) wait(nil, 1) foto(d, "aula_2o_inimigo")
	d.press("Attack") wait(function() return b.phase ~= "player" end, 5) wait(function() return b.phase == "player" and peek(d).mode == "player" end, 20) wait(nil, 1) foto(d, "aula_cartas_estreia")
	d.press("Cards") wait(nil, 0.4) foto(d, "aula_tecnica") d.press("Cancel") b.enemy.posture = 1 d.press("Attack")
	wait(function() return peek(d).state.turn == b.turn and b.enemy.broken and peek(d).mode == "player" and not peek(d).state.you.mainDone end, 20) wait(nil, 1) foto(d, "aula_quebrou")
	d.G.C.leave(d.me)
end
if quer("faixa") then
	-- Domínio e Overdrive entram sem tapar os heróis; o nome da técnica e o número do golpe se leem
	local d = novo({ level = 14, deck = { "forjao", "zunido" } })
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	local p = b.byUser[d.me.UserId] p.hp = 9999 p.maxHp = 9999 p.ap = 9 p.canDomain = true
	d.press("Tactic") wait(nil, 0.3) d.click(d.findBtn(if process.env.EN == "1" then "Domain" else "Domínio")) wait(nil, 0.6) foto(d, "faixa_dominio")
	wait(function() return b.turn == 2 and peek(d).mode == "player" end, 40) wait(nil, 0.8)
	p.overdrive = 100 d.press("Tactic") wait(nil, 0.2) d.press("Cancel") wait(nil, 0.2) p.hp = 20
	d.G.handlers.CombatAction(d.me, { action = "Aim", battleId = b.id }) wait(nil, 0.6) foto(d, "faixa_vida_baixa")
	d.press("Overdrive") wait(nil, 0.45) foto(d, "faixa_overdrive")
	d.G.C.leave(d.me)
end
if quer("numeros") then
	local d = novo({ level = 14 })
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	d.me.hear("CombatJuiceFeedback", { type = "attack", userId = d.me.UserId, kind = "tech", name = { pt = "Explosão", en = "Explosion" } })
	d.me.hear("CombatJuiceFeedback", { type = "damage", target = "enemy", amount = 864, kind = "tech", qte = true })
	d.me.hear("CombatJuiceFeedback", { type = "reaction" })
	wait(nil, 0.55) foto(d, "numeros_reacao")
	wait(nil, 0.4) foto(d, "numeros_reacao_sobe")
	b.enemy.hp = 1 d.press("Attack") wait(function() return b.done end, 5) wait(nil, 2.6) foto(d, "numeros_chefe_descansa")
end
-- o aviso em cima de uma criatura clara e de uma escura, e o golpe segurado
for _, q in { { "claro", "bolha", "#cfe4f4,#e9dcc0 45%,#a89a80 60%" }, { "escuro", "cascalho", "#20242e,#3a3a48 45%,#1c1a22 60%" } } do
	if quer(q[1]) then
		local d = novo({ level = 8 })
		local b = luta(d, { kind = "mob", species = q[2], level = 8 })
		tint = q[3]
		b.byUser[d.me.UserId].hp = 9999 b.byUser[d.me.UserId].maxHp = 9999
		local seed d.Net.on("CombatEnemyPatternSeed", function(x) seed = x d.t0 = W.clock end)
		d.press("Attack") wait(function() return seed ~= nil end, 10)
		local h = seed.hits
		ate(d, h[1].CueMs + 150) foto(d, q[1] .. "_aviso")
		ate(d, h[1].ImpactMs - 250) foto(d, q[1] .. "_engrossa")
		ate(d, h[1].ImpactMs - 90) foto(d, q[1] .. "_ja")
		ate(d, h[1].ImpactMs + 30) foto(d, q[1] .. "_golpe")
		d.G.C.leave(d.me)
	end
end
if quer("silencio") then
	-- a pausa comprida do Chefe 3: a mensagem velha sai e ele chega um passo mais perto
	local d = novo({ level = 14 })
	local b = luta(d, { kind = "boss", bossId = "boss3", level = 9 })
	b.byUser[d.me.UserId].hp = 9999 b.byUser[d.me.UserId].maxHp = 9999
	b.enemy.def.combos[1] = { { gap = 900, kind = "Normal" }, { gap = 2000, kind = "Normal" } }
	b.enemy.def.phases[1].combos = { 1 } b.enemy.def.phases[1].first = nil
	local seed d.Net.on("CombatEnemyPatternSeed", function(x) seed = x d.t0 = W.clock end)
	d.press("Attack") wait(function() return seed ~= nil end, 10)
	ate(d, seed.hits[1].ImpactMs - 60) d.press("Parry")
	ate(d, seed.hits[1].ImpactMs + 300) foto(d, "silencio_antes")
	ate(d, seed.hits[1].ImpactMs + 1500) foto(d, "silencio_passo")
	d.G.C.leave(d.me)
end
if quer("qte") then
	local d = novo({ level = 8 })
	luta(d, { kind = "mob", species = "pluma", level = 8 })
	for i, at in { 300, 1000 } do
		d.me.hear("CombatQTESeed", { battleId = peek(d).battleId, nonce = "x" .. i, targetMs = 1000, windowMs = 220, durationMs = 1600 })
		wait(nil, at / 1000) foto(d, if i == 1 then "qte_espere" else "qte_agora") wait(nil, 2)
	end
	d.G.C.leave(d.me)
end
if quer("combo") then
	-- criatura comum: a mensagem do golpe anterior sai quando o próximo começa
	local d = novo({ level = 8 }) d.me.slot.stats.streak = 7
	local b = luta(d, { kind = "mob", species = "pedraio", level = 8, elite = "Swift" })
	b.byUser[d.me.UserId].hp = 9999 b.byUser[d.me.UserId].maxHp = 9999
	local seed d.Net.on("CombatEnemyPatternSeed", function(x) seed = x d.t0 = W.clock end)
	d.press("Attack") wait(function() return seed ~= nil end, 10)
	local h = seed.hits
	ate(d, h[1].ImpactMs - 60) d.press("Parry") wait(nil, 0.1) foto(d, "combo_parry")
	ate(d, h[2].CueMs + 150) foto(d, "combo_proximo")
	d.G.C.leave(d.me)
end
if quer("final") then
	local d = novo({ level = 7 })
	d.me.slot.trainer.xp = 319 d.me.slot.campfire.flask = 0
	local Result = d.req(d.top.Lib.ResultPanel)
	local function painel(nome, r, retry)
		local g = A.K.inst("ScreenGui") g.Name = "Final" g.Parent = d.pg
		d.UI.scaleToFit(g, 820, 400)
		Result.show(g, r, { state = { enemy = { hp = 30, maxHp = 100 } }, slot = d.me.slot, retry = if retry then function() end else nil, close = function() end })
		wait(nil, 4) foto(d, "final_" .. nome) g:Destroy()
	end
	painel("vitoria", { win = true, result = "Victory", species = "gotinha", rank = "B", rewards = { eligible = true, xp = 90, gold = 25, seals = 1, rank = "B", level = 7, streak = 4, oilLeft = 2, prize = { gold = 300, seals = 3 }, materials = { element = "Water", n = 2 } } })
	painel("elite", { win = false, result = "Defeat", why = { { k = "elite", a = "Reflective" } }, rewards = { streakLost = 3, pouchRisk = 14, pouch = { Fire = 5, Water = 6, Earth = 3 } } })
	painel("nivel", { win = true, result = "Victory", species = "gotinha", rank = "A", rewards = { eligible = true, xp = 140, gold = 25, seals = 1, rank = "A", level = 8, levelUps = 1, streak = 4, oilLeft = 2, prize = { gold = 300, seals = 3 }, materials = { element = "Water", n = 2 }, pouchSafe = true } })
	painel("arma", { win = false, result = "Defeat", why = { { k = "arm", n = 280 } }, rewards = {} })
	painel("nivel_dele", { win = false, result = "Defeat", bossId = "boss2", retry = true, why = { { k = "level", n = 9, m = 8 } }, rewards = { grit = 2, pouchRisk = 5, pouch = { Wind = 5 } } }, true)
	painel("sequencia", { win = false, result = "Defeat", why = { { k = "streak", n = 7, m = 84 } }, rewards = { streakLost = 7 } })
	painel("elemento", { win = false, result = "Defeat", bossId = "boss3", retry = true, why = { { k = "weak", a = "Earth", b = "Wind", s = "brasinha" } }, rewards = { grit = 3, pouchRisk = 27, pouch = { Fire = 5, Water = 6, Lightning = 4, Wind = 2, Earth = 10 } } }, true)
end
print("fotos: " .. n .. ", erros: " .. bad)
