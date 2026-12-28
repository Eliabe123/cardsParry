--!nocheck
-- O golpe dói na hora em que bate: número, pose e barra a cada golpe do combo, iguais à conta do servidor, sem repetir no fim.
-- Servidor e tela inteiros. Também: Esquiva errada, Escudo, resposta atrasada que vale, morte no meio, e o Enter que fecha o painel do fim.
local process = require("@lune/process")
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFx")
local W, K = A.W, A.K
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local function peek(d) return d.mod.CombatController.peek() end
local function novo(o)
	math.randomseed(o.seed or 4)
	local d = A.new({ players = { { level = 8, deck = { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true } }, w = 1334, h = 750 })
	d.G.Data.push(d.me)
	wait(nil, 2)
	return d
end
local function vez(d) wait(nil, 0.8) return wait(function() return peek(d).mode == "player" and peek(d).state and not peek(d).state.you.mainDone end, 40) end
local function luta(d, spec)
	local spotOf, walk, b = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin({ d.me }, spec)
	vez(d)
	return b
end
-- todos os números que apareceram no mundo, cada etiqueta uma vez, com a hora
local function numeros(d)
	local seen, list = {}, {}
	return list, function()
		for _, x in d.ws:GetDescendants() do
			if x.ClassName == "TextLabel" and not seen[x] and (x.Text:match("^%-%d+") or x.Text:match("^ESCUDO")) then seen[x] = true table.insert(list, { t = W.clock, text = x.Text }) end
		end
	end
end
local function textoDaBarra(d)
	-- a etiqueta "220 / 220" da vida da pessoa: a que tem o máximo dela
	local y = peek(d).state.you
	for _, x in d.pg:GetDescendants() do
		if x.ClassName == "TextLabel" and x.Text:match("^%d+ / " .. y.maxHp .. "$") then return tonumber(x.Text:match("^(%d+)")) end
	end
	return nil
end
-- um combo inteiro. press(h, i) = o que apertar em cada golpe: { quando em ms, tecla } ou nil
local function combo(d, b, press)
	local seed, t0 = nil, 0
	local c c = d.Net.on("CombatEnemyPatternSeed", function(s) if not seed and s.nonce ~= "" then seed, t0 = s, W.clock for i, h in s.hits do local p = press and press(h, i) if p then W.delay(p[1] / 1000, function() d.press(p[2]) end) end end end end)
	local list, scan = numeros(d)
	local y0 = b.byUser[d.me.UserId].hp
	d.press("Attack")
	wait(function() return seed ~= nil end, 8)
	local at = {} -- a barra 0,1 s depois de cada golpe
	for i, h in seed.hits do
		wait(function() scan() return W.clock >= t0 + (h.ImpactMs + 95) / 1000 end, 10)
		at[i] = textoDaBarra(d)
	end
	local antes = b.phase -- a conta do servidor ainda não saiu quando o último golpe já doeu
	wait(function() scan() return b.phase == "player" or b.done end, 12)
	for _ = 1, 16 do scan() wait(nil, 0.05) end
	return { seed = seed, at = at, hp0 = y0, hp = b.byUser[d.me.UserId].hp, nums = list, t0 = t0, antes = antes }
end
local function soma(nums) local n, q = 0, 0 for _, x in nums do local v = tonumber(x.text:match("^%-(%d+)")) if v then n += v q += 1 end end return n, q end

-- ===== sem responder nada =====
local viu = 0
for seed = 1, 6 do
	local d = novo({ seed = seed })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	b.byUser[d.me.UserId].maxHp = 9000 b.byUser[d.me.UserId].hp = 9000 b.enemy.hp = 90000 b.enemy.maxHp = 90000 vez(d)
	d.G.Data.push(d.me)
	local r = combo(d, b, nil)
	local total, quantos = soma(r.nums)
	local tag = "sem resposta, sorteio " .. seed .. " (" .. #r.seed.hits .. " golpes)"
	check(tag .. ": o servidor mandou a conta", (r.seed.hurt or 0) > 0 and (r.seed.graze or 0) > 0 and r.seed.graze < r.seed.hurt, r.seed.hurt)
	check(tag .. ": um número por golpe, sem repetir no fim", quantos == #r.seed.hits, quantos)
	check(tag .. ": os números somam o dano de verdade", total == r.hp0 - r.hp, total .. " / " .. (r.hp0 - r.hp))
	local cai = true
	for i = 1, #r.seed.hits do if r.at[i] ~= r.hp0 - r.seed.hurt * i then cai = false end end
	check(tag .. ": a barra desce golpe por golpe, na hora", cai, table.concat(r.at, " "))
	check(tag .. ": no fim a barra é a do servidor", textoDaBarra(d) == math.floor(r.hp), textoDaBarra(d))
	viu = math.max(viu, #r.seed.hits)
	for _, e in A.errors(d) do table.insert(bad, "ERRO " .. e) end table.clear(K.errors)
end
check("teve combo de 2 golpes ou mais", viu >= 2, viu)
-- ===== Esquiva cedo demais: dói menos, e a tela já sabe =====
do
	local d = novo({ seed = 2 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	b.byUser[d.me.UserId].maxHp = 9000 b.byUser[d.me.UserId].hp = 9000 b.enemy.hp = 90000 b.enemy.maxHp = 90000
	local r = combo(d, b, function(h, i) return if i == 1 then { h.ImpactMs - 420, "Dodge" } else nil end)
	local total, quantos = soma(r.nums)
	check("Esquiva errada: o 1º número é o menor", quantos == #r.seed.hits and tonumber(r.nums[1].text:match("%d+")) == r.seed.graze, r.nums[1] and r.nums[1].text)
	check("Esquiva errada: a soma bate com o servidor", total == r.hp0 - r.hp, total .. " / " .. (r.hp0 - r.hp))
end
-- ===== Escudo: some primeiro, e só o resto dói =====
for _, quanto in { 40, 5000 } do
	local d = novo({ seed = 3 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	local p = b.byUser[d.me.UserId]
	p.maxHp = 9000 p.hp = 9000 p.shield = quanto b.enemy.hp = 90000 b.enemy.maxHp = 90000
	d.press("Aim") wait(nil, 0.2) -- faz o estado novo chegar na tela
	local r = combo(d, b, nil)
	local total, quantos = soma(r.nums)
	local esc = 0 for _, x in r.nums do if x.text:match("^ESCUDO") then esc += 1 end end
	check("Escudo de " .. quanto .. ": a soma bate com o servidor", total == r.hp0 - r.hp, total .. " / " .. (r.hp0 - r.hp))
	check("Escudo de " .. quanto .. ": o aviso do Escudo sai uma vez por golpe segurado", esc == (if quanto == 40 then 1 else #r.seed.hits), esc)
	if quanto == 5000 then check("Escudo grande: nenhum número de dano", quantos == 0, quantos) end
end
-- ===== resposta atrasada que ainda vale (folga de 30 ms): não pode doer =====
do
	local d = novo({ seed = 2 })
	local b = luta(d, { kind = "mob", species = "brasinha", level = 8 })
	b.byUser[d.me.UserId].maxHp = 9000 b.byUser[d.me.UserId].hp = 9000 b.enemy.hp = 90000 b.enemy.maxHp = 90000
	local r = combo(d, b, function(h) return { h.ImpactMs + 15, "Dodge" } end)
	local total, quantos = soma(r.nums)
	check("resposta atrasada que vale: nenhum número de dano", quantos == 0 and r.hp == r.hp0, quantos .. " / " .. (r.hp0 - r.hp))
end
-- ===== Coração Firme e Teimosia: seguram com 1 de vida, e a tela não derruba =====
do
	local d = novo({ seed = 3 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	local p = b.byUser[d.me.UserId]
	p.hp = 20 p.sources.k_stub = true b.enemy.hp = 90000 b.enemy.maxHp = 90000
	d.press("Aim") wait(nil, 0.2)
	local r = combo(d, b, nil)
	local segue = true for i = 1, #r.seed.hits do if r.at[i] ~= 1 then segue = false end end
	check("Teimosia: a barra para em 1 em todos os golpes", r.seed.hold == true and segue, table.concat(r.at, " "))
	check("Teimosia: a luta continua, e a pessoa está de pé", not b.done and not p.downed and peek(d).view.fell == nil)
	p.hp = 20 d.G.Data.push(d.me)
end
-- ===== caiu no 1º golpe de um combo comprido: cai ali, a tela para de pedir defesa, e a luta acaba antes do fim do combo =====
for seed = 1, 4 do
	local d = novo({ seed = seed })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	b.byUser[d.me.UserId].hp = 20 b.enemy.hp = 90000 b.enemy.maxHp = 90000 b.rule = { extraHits = seed - 1 } -- combos de 1 golpe até uns 6
	d.press("Aim") wait(nil, 0.3)
	local s, t0 = nil, 0
	d.Net.on("CombatEnemyPatternSeed", function(x) if not s and x.nonce ~= "" then s, t0 = x, W.clock end end)
	d.press("Attack")
	wait(function() return s ~= nil end, 8)
	local fim = t0 + s.hits[#s.hits].ImpactMs / 1000
	wait(function() return peek(d).view.fell or b.done end, 12)
	local quando = W.clock - (t0 + s.hits[1].ImpactMs / 1000)
	local tag = "caiu no 1º de " .. #s.hits .. " golpes, sorteio " .. seed
	check(tag .. ": cai até 0,4 s depois do golpe", quando > 0 and quando < 0.4, quando)
	check(tag .. ": a barra está em zero", textoDaBarra(d) == 0, textoDaBarra(d))
	if #s.hits > 1 then
		check(tag .. ": sem botão de defesa depois da queda", peek(d).els.defense.Visible == false and peek(d).mode ~= "defense", peek(d).mode)
		wait(function() return b.done end, 3)
		check(tag .. ": o servidor concorda e encerra antes do fim do combo", b.done == true and W.clock < fim, W.clock - fim)
	else wait(function() return b.done end, 3) check(tag .. ": a luta acaba", b.done == true) end
	check(tag .. ": nenhuma resposta recusada", (b.byUser[d.me.UserId].rejected or 0) == 0, b.byUser[d.me.UserId].rejected)
	wait(nil, 3)
	for _, e in A.errors(d) do table.insert(bad, "ERRO " .. e) end table.clear(K.errors)
end
-- ===== quem mente "caí" com a vida cheia não ganha nada: a resposta inteira continua valendo =====
do
	local d = novo({ seed = 2 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	local p = b.byUser[d.me.UserId]
	p.maxHp = 9000 p.hp = 9000 b.enemy.hp = 90000 b.enemy.maxHp = 90000 b.rule = { extraHits = 2 }
	local s
	d.Net.on("CombatEnemyPatternSeed", function(x)
		if s or x.nonce == "" then return end
		s = x
		W.delay((x.hits[1].ImpactMs + 60) / 1000, function() d.G.handlers.CombatDefenseReport(d.me, { battleId = b.id, nonce = x.nonce, turn = x.turn, presses = {}, fell = true }) end)
	end)
	d.press("Attack")
	wait(function() return s ~= nil end, 8)
	wait(nil, (s.hits[1].ImpactMs + 120) / 1000)
	check("mentira: a luta não resolveu antes da hora", b.phase == "enemy" and b.reports[d.me.UserId] == nil, b.phase)
	wait(function() return b.phase == "player" end, 12)
	check("mentira: levou todos os golpes", p.hp == 9000 - s.hurt * #s.hits and (p.rejected or 0) == 0, 9000 - p.hp)
end
-- ===== em grupo: um cai no meio, o outro segue defendendo, e a rodada só fecha com a resposta dele =====
do
	math.randomseed(3)
	local d = A.new({ players = { { level = 8, deck = { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true }, { level = 8, deck = { "gotinha" }, past = "cacador", tutorialDone = true } }, w = 1334, h = 750 })
	for _, pl in d.all do d.G.Data.push(pl) end
	wait(nil, 2)
	local amigo = d.all[2]
	local spotOf, walk, b = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin({ d.me, amigo }, { kind = "mob", species = "forjao", level = 8 })
	vez(d)
	local eu, ele = b.byUser[d.me.UserId], b.byUser[amigo.UserId]
	b.enemy.hp = 90000 b.enemy.maxHp = 90000 eu.hp = 20 ele.maxHp = 9000 ele.hp = 9000 b.rule = { extraHits = 2 }
	d.press("Aim") wait(nil, 0.3)
	local s, t0
	d.Net.on("CombatEnemyPatternSeed", function(x) if not s and x.nonce ~= "" then s, t0 = x, W.clock end end)
	d.press("Attack")
	d.G.handlers.CombatAction(amigo, { action = "Basic", battleId = b.id })
	wait(function() return s ~= nil end, 10)
	if s then
		wait(function() return peek(d).view.fell or b.phase ~= "enemy" end, 12)
		local meio = #s.hits > 1
		check("grupo: caiu na tela no 1º golpe", peek(d).view.fell == true and W.clock < t0 + s.hits[1].ImpactMs / 1000 + 0.45, W.clock - t0)
		if meio then
			wait(nil, 0.2)
			check("grupo: a rodada não fecha sem o amigo", b.phase == "enemy" and b.reports[d.me.UserId] ~= nil and b.reports[d.me.UserId].fell == true, b.phase)
			check("grupo: quem caiu assiste ao resto do combo", peek(d).mode == "defense" and peek(d).defense and peek(d).defense.view == true, peek(d).mode)
			check("grupo: a barra não volta a encher", textoDaBarra(d) == 0, textoDaBarra(d))
		end
		wait(function() return W.clock >= t0 + s.durationMs / 1000 end, 12)
		d.G.handlers.CombatDefenseReport(amigo, { battleId = b.id, nonce = b.nonce, turn = b.turn, presses = {} })
		wait(nil, 0.4)
		check("grupo: a conta fecha com a pessoa no chão e o amigo de pé", eu.downed == true and ele.hp < 9000 and not b.done, tostring(eu.downed) .. " " .. ele.hp)
		check("grupo: nenhuma resposta recusada", (eu.rejected or 0) == 0 and (ele.rejected or 0) == 0, tostring(eu.rejected))
	else table.insert(bad, "grupo: o combo não veio") end
	for _, e in A.errors(d) do table.insert(bad, "ERRO " .. e) end table.clear(K.errors)
end
-- ===== saiu no meio do combo, e outra luta logo em seguida: ela não herda os golpes da primeira =====
do
	local d = novo({ seed = 4 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	b.byUser[d.me.UserId].maxHp = 9000 b.byUser[d.me.UserId].hp = 9000 b.enemy.hp = 90000 b.enemy.maxHp = 90000 b.rule = { extraHits = 3 }
	local s d.Net.on("CombatEnemyPatternSeed", function(x) if not s and x.nonce ~= "" then s = x end end)
	d.press("Attack")
	wait(function() return s ~= nil end, 8) wait(nil, (s.hits[1].ImpactMs + 90) / 1000)
	check("sair no meio: a pessoa já tinha sentido um golpe", peek(d).view.felt and peek(d).view.felt[1] == s.hurt)
	d.G.C.leave(d.me) wait(nil, 1)
	b = d.G.C.begin({ d.me }, { kind = "mob", species = "forjao", level = 8 })
	wait(nil, 0.4)
	check("luta seguinte: sem golpe velho", b ~= nil and peek(d).defense == nil, peek(d).mode)
	vez(d)
	local hp = b.byUser[d.me.UserId].hp
	check("luta seguinte: barra cheia, com a conta dela", textoDaBarra(d) == hp, textoDaBarra(d))
	s = nil d.press("Attack")
	wait(function() return s ~= nil end, 8)
	check("luta seguinte: o combo dela vem inteiro", s ~= nil and peek(d).defense ~= nil and #peek(d).defense.hits == #s.hits)
	for _, e in A.errors(d) do table.insert(bad, "ERRO sair no meio " .. e) end table.clear(K.errors)
end
-- ===== quem assiste a uma luta volta a andar depois =====
do
	math.randomseed(3)
	local d = A.new({ players = { { level = 8, deck = { "brasinha" }, past = "cacador", tutorialDone = true }, { level = 8, deck = { "gotinha" }, past = "cacador", tutorialDone = true } }, w = 1334, h = 750 })
	for _, pl in d.all do d.G.Data.push(pl) end
	wait(nil, 2)
	local amigo, spotOf, walk = d.all[2], K.arena(d.G), d.spotOf
	local b = d.G.C.begin({ amigo }, { kind = "mob", species = "forjao", level = 8 })
	d.spotOf = function(id) return spotOf(b)(id) or walk(id) end
	b.enemy.hp = 90000 b.enemy.maxHp = 90000 b.byUser[amigo.UserId].maxHp = 9000 b.byUser[amigo.UserId].hp = 9000
	local root = d.me.Character:FindFirstChild("HumanoidRootPart")
	check("assistir abre", d.G.C.watch(d.me, b) == true) wait(nil, 1)
	check("quem assiste fica parado no mapa", root.Anchored == true)
	wait(function() return b.phase == "player" end, 10) wait(nil, 0.5)
	d.G.handlers.CombatAction(amigo, { action = "Basic", battleId = b.id })
	check("quem assiste vê o golpe vindo", wait(function() return peek(d).mode == "defense" end, 10) ~= false and peek(d).mode == "defense")
	wait(function() return b.phase == "player" end, 15) wait(nil, 0.5)
	A.tap(d, "^Sair$") wait(nil, 1)
	check("saiu de assistir: volta a andar", peek(d).active == false and root.Anchored == false, tostring(root.Anchored))
	for _, e in A.errors(d) do table.insert(bad, "ERRO assistir " .. e) end table.clear(K.errors)
end
-- ===== caiu: a barra chega a zero antes do painel, e o Enter fecha o painel =====
do
	local d = novo({ seed = 5 })
	local b = luta(d, { kind = "mob", species = "forjao", level = 8 })
	b.byUser[d.me.UserId].hp = 20 b.enemy.hp = 90000 b.enemy.maxHp = 90000
	d.press("Attack")
	wait(function() return b.done end, 15)
	check("caiu: a luta acabou", b.done == true)
	wait(function() return d.pg:FindFirstChild("ResultPanel", true) ~= nil end, 5) wait(nil, 1.5)
	d.press("Confirm") wait(nil, 3)
	check("Enter no painel do fim: volta ao mapa", peek(d).active == false, peek(d).mode)
	for _, e in A.errors(d) do table.insert(bad, "ERRO " .. e) end
end
print(("golpe na hora: %d ok, %d falhas"):format(ok, #bad))
for _, x in bad do print("  FALHOU " .. x) end
if #bad > 0 then process.exit(1) end
