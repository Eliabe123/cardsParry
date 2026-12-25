--!nocheck
-- Revisão da luta com o servidor e o aparelho inteiros: revanche de quem entrou no meio, música depois de sair, lugar da carta na fila de trás.
local process = require("@lune/process")
local X = require("./telas")
local K, W = X.K, X.W
local V3 = require("@lune/roblox").Vector3
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local function novo(n, o)
	math.randomseed(6)
	local ps = {}
	for i = 1, n do ps[i] = { level = 9, deck = ({ { "brasinha", "zunido" }, { "gotinha" }, { "pluma", "bolha" }, { "forjao", "raiz" } })[i], tutorialDone = true } end
	o = o or {} o.players, o.noIntro, o.fps = ps, true, 30
	local d = X.new(o)
	wait(nil, 3)
	return d, d.all[1]
end
local function mode(d) return d.mod.CombatController.peek().mode end
local function erros(name) for _, e in K.errors do table.insert(bad, name .. " ERRO " .. tostring(e.err) .. "\n" .. tostring(e.tb)) end table.clear(K.errors) end

-- ===== entrou no meio de um Chefe, perdeu, e quer tentar de novo =====
do
	local d, me = novo(2)
	local WS, C = d.mods.WorldSpawns, d.G.C
	for i, c in table.clone(WS.creatures()) do if not c.engaged and not c.boss then WS.remove(i) end end
	local id for i, c in WS.creatures() do if c.boss == "boss1" then id = i end end
	d.all[2].hear = function() end
	check("o Chefe 1 está no mapa", id ~= nil)
	WS.startEncounter({ d.all[2] }, id, false)
	wait(nil, 1.5)
	local b = C.battleOf(d.all[2])
	check("entrei no meio", b ~= nil and C.join(me, b))
	wait(function() return mode(d) == "player" end, 20)
	for _, p in b.participants do p.hp = 1 end
	for _, pl in d.all do d.G.handlers.CombatAction(pl, { action = "Wait", battleId = b.id }) end
	wait(function() return b.done end, 40)
	wait(nil, 6)
	local again = d.findBtn("^Tentar de novo")
	check("quem entrou no meio também vê Tentar de novo", again ~= nil)
	if again then d.click(again) wait(nil, 2) end
	check("e o botão funciona: a revanche começa", C.battleOf(me) ~= nil and C.battleOf(me) ~= b)
	if C.battleOf(me) then C.leave(me) end
	erros("revanche")
end
-- ===== pular a aula, ou a luta assistida some: a música da luta não fica tocando no mapa =====
do
	local d, me = novo(2, { real = { "Controllers/Music" } })
	local Music = d.req(d.top.Controllers.Music)
	local C = d.G.C
	C.begin({ me }, { kind = "mob", species = "pluma", level = 1, lesson = true })
	wait(function() return mode(d) == "player" end, 20)
	check("na aula toca a música de luta", Music.get() == "battle", Music.get())
	C.quit(me) wait(nil, 2)
	check("pulou a aula: volta a música do mapa", Music.get() == "world" and not d.mod.CombatController.isActive(), Music.get())
	d.all[2].hear = function() end
	local b = C.begin({ d.all[2] }, { kind = "boss", bossId = "boss1", level = 5 })
	wait(nil, 2)
	C.watch(me, b) wait(nil, 2)
	check("assistindo toca a do Chefe", Music.get() == "boss", Music.get())
	d.all[2].Parent = nil C.leave(d.all[2]) wait(nil, 2)
	check("quem lutava saiu: quem assistia volta ao mapa, com a música dele", Music.get() == "world" and not d.mod.CombatController.isActive(), Music.get())
	erros("musica")
end
-- ===== grupo de 4: trocar a carta não tira ela do lugar =====
do
	local d, me = novo(4)
	local C = d.G.C
	for i = 2, 4 do d.all[i].hear = function() end end
	local cards, draw = {}, d.Animator.billboard -- onde cada carta foi posta
	d.Animator.billboard = function(part, spec, ...) if spec.species and not cards[spec.species] then cards[spec.species] = part.Position end return draw(part, spec, ...) end
	local b = C.begin(d.all, { kind = "boss", bossId = "boss1", level = 5 })
	wait(function() return mode(d) == "player" end, 20)
	-- a carta da pessoa 3 (fila de trás): lugar antes e depois da troca
	check("a carta da fila de trás está em cena", cards.pluma ~= nil)
	d.G.handlers.CombatAction(d.all[3], { action = "Swap", battleId = b.id, idx = 2 })
	wait(nil, 1.5)
	check("a carta trocada fica no mesmo lugar", cards.pluma and cards.bolha and (cards.pluma - cards.bolha).Magnitude < 0.05, tostring(cards.pluma) .. " / " .. tostring(cards.bolha))
	for _, pl in d.all do C.leave(pl) end
	erros("troca")
end
-- ===== no máximo 3 clarões de tela por segundo, até na rodada mais cheia do Chefe 3 =====
do
	local d, me = novo(1)
	local worst, all = 0, {}
	local b = d.G.C.begin({ me }, { kind = "boss", bossId = "boss3", level = 14 })
	wait(function() return mode(d) == "player" end, 20)
	local flash, old = d.mod.CombatController.peek().els.flash, 1
	flash:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		local v = flash.BackgroundTransparency
		if v < old - 0.15 then -- menos que isso é a bancada misturando dois sumiços
			table.insert(all, W.clock)
			local n = 0
			for _, t in all do if W.clock - t < 1 then n += 1 end end
			worst = math.max(worst, n)
		end
		old = v
	end)
	d.Net.on("CombatEnemyPatternSeed", function(s) if s.nonce == "" then return end for _, h in s.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press("Parry") end) end end)
	for _ = 1, 40 do
		if b.done then break end
		b.enemy.hp, b.byUser[me.UserId].hp = math.max(b.enemy.hp, 9000), 9999
		b.enemy.posture = math.min(b.enemy.posture, 40) b.byUser[me.UserId].ap = 6
		wait(function() return b.done or mode(d) == "player" and not d.mod.CombatController.peek().state.you.mainDone end, 30)
		if b.done then break end
		wait(nil, 0.7) d.press("Cards") wait(nil, 0.2) d.press("Slot2") wait(nil, 0.6)
		if mode(d) == "qte" then d.press("Confirm") end
		wait(function() return b.phase ~= "player" end, 8) wait(function() return b.done or b.phase == "player" end, 30)
	end
	check("no máximo 3 clarões por segundo", worst <= 3 and #all > 20, worst .. " num segundo, " .. #all .. " no total")
	-- o corpo do Chefe também não pisca mais que isso, e fica branco uma parte pequena do tempo: branco quer dizer "já!"
	local by, white, top = {}, {}, 0
	for _, e in d.log do
		if e.kind == "flashSprite" then
			local tag = tostring(e[1])
			by[tag] = by[tag] or {} white[tag] = (white[tag] or 0) + e[2]
			table.insert(by[tag], e.t)
			local n = 0 for _, t in by[tag] do if e.t - t < 1 then n += 1 end end
			top = math.max(top, n)
		end
	end
	local share, who = 0, "" for tag, s in white do if s > share then share, who = s, tag end end
	local total = W.clock - d.log[1].t
	check("ninguém pisca de branco mais de 3 vezes por segundo", top <= 3, top .. " num segundo")
	-- a rajada do Chefe 3 dá o mesmo número de golpes em menos tempo, e cada golpe tem o seu "já!": 5,5% (era 4,8% com o compasso antigo). O limite de 3 por segundo, acima, é o que protege a vista
	check("quem mais pisca fica branco menos de 6% da luta", share / total < 0.06, ("%s: %.1f s de %.0f s"):format(who, share, total))
	if d.G.C.battleOf(me) then d.G.C.leave(me) end
	erros("clarões")
end
-- ===== internet ruim: defesa certa na tela vale no servidor, e a luta não trava =====
for _, lat in { 0.03, 0.15, 0.3, 0.6 } do
	local d, me = novo(1, { lat = lat })
	local b = d.G.C.begin({ me }, { kind = "boss", bossId = "boss2", level = 9 })
	local hits = 0
	d.Net.on("CombatEnemyPatternSeed", function(s) if s.nonce == "" then return end for _, h in s.hits do local sp = h.Telegraph == "SpecialTrap" hits += if sp then 0 else 1 W.delay((h.ImpactMs - 70) / 1000, function() d.press(if sp then "Dodge" else "Parry") end) end end)
	local p, t0 = b.byUser[me.UserId], W.clock
	for t = 1, 6 do
		p.hp = p.maxHp b.enemy.hp = 9000
		wait(function() return b.done or mode(d) == "player" and b.phase == "player" and not d.mod.CombatController.peek().state.you.mainDone end, 40)
		if b.done then break end
		wait(nil, 0.5) d.press("Attack")
		wait(function() return b.done or b.turn > t end, 40)
	end
	check(("ida %d ms: a luta anda"):format(lat * 1000), b.turn >= 6, b.turn)
	check(("ida %d ms: o Parry certo vale"):format(lat * 1000), lat > 0.3 or p.stats.parries == hits, p.stats.parries .. " de " .. hits .. (", %d s"):format(W.clock - t0))
	if d.G.C.battleOf(me) then d.G.C.leave(me) end
	erros("internet")
end
for _, m in bad do print("FALHOU  " .. m) end
print(("R1 tela: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
