--!nocheck
-- Obra B2: criaturas do mapa com o servidor de verdade (WorldSpawns, StoryService, PartyService, DataService).
-- A luta vira um relogio: cada uma dura "fight" segundos e termina com o resultado pedido.
-- uso: lune run B2_criaturas
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
math.randomseed(11)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 end print((ok and "ok      " or "FALHOU  ") .. name .. (info and ("  |  " .. tostring(info)) or "")) end

local worlds = 0
local function world(name, o)
	o = o or {}
	local s = M.server(name, { studio = true, attrs = o.attrs })
	-- quem avisa que alguém subiu de nivel e o CombatService: o teste guarda a mesma funcao
	local Bus = s.req("ServerScriptService/Server/Core/EventBus")
	local claim = Bus.claim
	Bus.claim = function(n) local f = claim(n) if n == "LevelUp" then s.levelUp = f end return f end
	s.start()
	M.runFor(3)
	local R = s.Registry()
	s.R = R
	-- cada mundo com gente so dele: os servidores dividem o mesmo save, e o anterior ainda segura a trava
	worlds += 1
	local base, join = worlds * 100, s.join
	s.join = function(i, po) return join(base + i, po) end
	s.fights = {}
	s.fight = 30
	s.result = "Victory"
	-- luta de mentira: prende as pessoas, espera, solta
	R.CombatService.begin = function(players, spec)
		for _, pl in players do if pl:GetAttribute("InBattle") or not R.DataService.slot(pl) then return nil end end
		local crew = {} for i, p in players do crew[i] = { player = p, userId = p.UserId } end -- a mesma forma do CombatService
		local b = { id = "b" .. (#s.fights + 1), spec = spec, players = players, participants = crew }
		table.insert(s.fights, b)
		for _, pl in players do pl:SetAttribute("InBattle", b.id) end
		local result, secs = s.result, s.fight
		M.push(M.clock + secs, function() M.spawn(s, function()
			for _, pl in players do pl:SetAttribute("InBattle", nil) end
			if spec.onEnd then spec.onEnd(result, b) end
			b.over = true
		end) end)
		return b
	end
	return s
end
local function zoneOf(s, id) for _, z in s.req("ReplicatedStorage/Shared/Configs/World").Zones do if z.id == id then return z end end end
local function list(s, zid, f) local l = {} for _, c in s.R.WorldSpawns.creatures() do if c.zone == zid and not c.leaving and (not f or f(c)) then table.insert(l, c) end end return l end
local function loose(c) return not c.engaged end
local function press(c, pl) c.prompt.Triggered:Fire(pl) end
local function notices(s, pl) local t = {} for _, m in s.heard(pl, "WorldNotice") do table.insert(t, m.d.text.pt) end return t end

-- ===== 1. a volta leva 25 s, e a que luta nao ocupa vaga =====
do
	local s = world("volta")
	local p = s.join(1, { pos = V3.new(-60, 3, 90) })
	M.runFor(4)
	local z = zoneOf(s, "pond")
	check("area cheia no comeco", #list(s, "pond") == z.cap, #list(s, "pond"))
	local c = list(s, "pond", function(x) return not x.aggro end)[1] or list(s, "pond")[1]
	for _, x in list(s, "pond") do x.aggro = false end
	s.fight = 8
	press(c, p)
	check("comecou a luta", p:GetAttribute("InBattle") ~= nil)
	M.runFor(5)
	check("a criatura em luta nao ocupa vaga", #list(s, "pond", loose) == z.cap, #list(s, "pond", loose))
	-- tira a que entrou no lugar, para medir so a volta da vencida
	M.runFor(3.5)
	local low, t0, back = #list(s, "pond"), M.clock, nil
	for _, x in list(s, "pond") do x.aggro = false end
	check("venceu: sobra a area cheia", low == z.cap, low)
	s.R.WorldSpawns.remove(list(s, "pond")[1].id) -- uma a menos, sem vitoria: volta logo
	M.runFor(4)
	check("com 1 vaga ainda esperando, a area fica com cap - 1", #list(s, "pond") == z.cap - 1, #list(s, "pond"))
	while M.clock - t0 < 60 and not back do M.runFor(0.5) if #list(s, "pond") == z.cap then back = M.clock - t0 end end
	check("a vaga vencida volta depois de 25 s", back ~= nil and back > 23 and back < 29, back)
end

-- ===== 2. servidor cheio de iniciantes =====
do
	for _, case in { { 20, 60 }, { 20, 25 }, { 1, 40 } } do
		local n, secs = case[1], case[2]
		local s = world("cheio" .. n .. "_" .. secs)
		s.fight = secs
		local ps = {}
		for i = 1, n do ps[i] = s.join(100 + i, { pos = if i % 2 == 0 then V3.new(-60, 3, 80) else V3.new(30, 3, 110) }) end
		M.runFor(5)
		local looked, empty, busy, total, most = 0, 0, 0, 0, 0
		for _ = 1, 900 do
			M.runFor(1)
			local count = 0
			for _ in s.R.WorldSpawns.creatures() do count += 1 end
			most = math.max(most, count)
			for i, pl in ps do
				total += 1
				if pl:GetAttribute("InBattle") then busy += 1 continue end
				looked += 1
				-- anda ate a livre mais perto da sua area e luta quando chega
				local root = pl.Character:FindFirstChild("HumanoidRootPart")
				local best, bd = nil, math.huge
				for _, zid in { "pond", "meadow" } do for _, c in list(s, zid, loose) do
					local d = (c.part.Position - root.Position).Magnitude
					if d < bd then best, bd = c, d end
				end end
				if not best then empty += 1 continue end
				if bd < 9 then press(best, pl) else root.Position += (best.part.Position - root.Position).Unit * math.min(16, bd - 5) end
			end
		end
		print(("   %d pessoas, luta de %d s: lutando %.0f%% do tempo, sem criatura livre %.1f%% da procura, no maximo %d criaturas"):format(n, secs, busy / total * 100, empty / math.max(1, looked) * 100, most))
		check(("mapa nao esvazia (%d pessoas, luta de %d s)"):format(n, secs), empty / math.max(1, looked) < 0.05)
		if n == 20 then
			check("lutando a maior parte do tempo", busy / total > 0.7)
			for _, pl in ps do s.leave(pl) end
			M.runFor(180)
			local ok = true
			for _, z in s.req("ReplicatedStorage/Shared/Configs/World").Zones do if #list(s, z.id) > z.cap then ok = false end end
			check("todo mundo saiu: a area volta ao tamanho normal", ok, #list(s, "pond") .. " / " .. #list(s, "meadow"))
		end
	end
end

-- ===== 3. cacadas de pessoas diferentes no mesmo ponto =====
do
	local s = world("cacada")
	local at = V3.new(-48, 3, 56)
	local ana, bia, leo = s.join(11, { name = "Ana", pos = at }), s.join(12, { name = "Bia", pos = at + V3.new(2, 0, 0) }), s.join(13, { name = "Leo", pos = at })
	M.runFor(4)
	for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end
	for _, pl in { ana, bia } do s.R.DataService.slot(pl).contracts.lagoa = { state = "hunt", clues = { true, true, true }, choice = "fight" } s.R.StoryService.resume(pl) end
	M.runFor(1)
	local own = {}
	for _, c in s.R.WorldSpawns.creatures() do if c.ownerId then own[c.ownerId] = c end end
	check("cada uma tem a sua criatura", own[ana.UserId] and own[bia.UserId] and own[ana.UserId] ~= own[bia.UserId])
	check("o dono vai no atributo para a tela esconder", own[ana.UserId].part:GetAttribute("Owner") == ana.UserId and own[bia.UserId].part:GetAttribute("Owner") == bia.UserId)
	press(own[bia.UserId], ana)
	check("Ana aperta o botao da criatura da Bia e abre a dela", ana:GetAttribute("InBattle") ~= nil and own[ana.UserId].engaged and not own[bia.UserId].engaged)
	press(own[bia.UserId], leo)
	check("quem nao tem contrato nao abre a de ninguem", leo:GetAttribute("InBattle") == nil and #notices(s, leo) == 1, notices(s, leo)[1])
	press(own[bia.UserId], bia)
	check("a da Bia continua livre para ela", bia:GetAttribute("InBattle") ~= nil and own[bia.UserId].engaged)
	M.runFor(40)
	-- em grupo, a do amigo que esta junto abre para os dois
	s.R.DataService.slot(bia).contracts.lagoa = { state = "hunt", clues = { true, true, true }, choice = "fight" }
	s.R.StoryService.resume(bia)
	M.runFor(1)
	s.fire(bia, "PartyInvite", { userId = leo.UserId }) M.runFor(0.5) s.fire(leo, "PartyAccept", true) M.runFor(0.5)
	local mine
	for _, c in s.R.WorldSpawns.creatures() do if c.ownerId == bia.UserId then mine = c end end
	press(mine, leo)
	local b = s.fights[#s.fights]
	check("em grupo, o amigo abre a cacada e os dois entram", mine.engaged and #b.players == 2 and b.spec.contract == "lagoa", #b.players)
end

-- ===== 4. a que persegue puxa o grupo; a revanche avisa que e revanche =====
do
	local s = world("grupo")
	local at = V3.new(30, 3, 130)
	-- entram pela vila: no campo, uma criatura brava comecaria outra luta antes da hora
	local a, b, c0 = s.join(21), s.join(22), s.join(23)
	M.runFor(4)
	for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end
	s.go(a, at) s.go(b, at + V3.new(3, 0, 0)) s.go(c0, at + V3.new(0, 0, 4))
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.5) s.fire(b, "PartyAccept", true) M.runFor(0.5)
	local mob = list(s, "meadow")[1]
	mob.aggro, mob.part.Position = true, at + V3.new(10, -1.3, 0)
	M.runFor(4)
	local f = s.fights[#s.fights]
	check("a que persegue puxa o grupo perto", f and #f.players == 2 and f.spec.firstStrike == false, f and #f.players)
	check("quem nao e do grupo fica fora", c0:GetAttribute("InBattle") == nil)
	M.runFor(35)
	-- revanche
	s.result = "Defeat"
	local boss for _, c in s.R.WorldSpawns.creatures() do if c.boss == "boss1" then boss = c end end
	s.go(a, boss.part.Position) s.go(b, boss.part.Position + V3.new(3, 0, 0))
	press(boss, a)
	f = s.fights[#s.fights]
	check("Chefe do mapa aceita revanche", f.spec.kind == "boss" and f.spec.retry == true)
	M.runFor(35)
	s.fire(a, "BossRetry", true) M.runFor(0.2)
	local g = s.fights[#s.fights]
	check("Tentar de novo volta com o grupo e aceita outra revanche", g ~= f and #g.players == 2 and g.spec.retry == true)
	M.runFor(1)
	s.fire(a, "BossRetry", true) M.runFor(0.2)
	check("pedido repetido em luta nao abre outra", s.fights[#s.fights] == g)
end

-- ===== 4b. a cacada de contrato tambem tem revanche na hora =====
do
	local s = world("cacada")
	local p = s.join(1, { pos = V3.new(0, 3, 12) })
	M.runFor(4)
	for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end
	local function hunt() for _, c in s.R.WorldSpawns.creatures() do if c.ownerId == p.UserId then return c end end end
	local slot = s.R.DataService.slot(p)
	slot.contracts.lagoa = { state = "hunt", clues = {} }
	M.runFor(3)
	local c = hunt()
	check("a primeira cacada e comum, nivel 1", c and c.species == "maresia" and c.level == 1 and c.elite == nil)
	s.result, s.fight = "Defeat", 5
	s.go(p, c.part.Position + V3.new(2, 0, 0))
	press(c, p)
	local f = s.fights[#s.fights]
	check("cacada aceita revanche", f.spec.contract == "lagoa" and f.spec.retry == true)
	M.runFor(6)
	s.fire(p, "BossRetry", true) M.runFor(0.2)
	local g = s.fights[#s.fights]
	check("Tentar de novo abre a mesma cacada", g ~= f and g.spec.species == "maresia" and g.spec.retry == true)
	M.runFor(6)
	-- acabou o contrato por outro caminho: a revanche velha nao vale mais
	s.R.WorldSpawns.remove(c.id)
	slot.contracts.lagoa = { state = "done", clues = {}, ending = "fight", doneAt = 0 }
	s.fire(p, "BossRetry", true) M.runFor(0.2)
	check("cacada que acabou nao abre revanche", s.fights[#s.fights] == g)
	local mob = list(s, "meadow")[1]
	press(mob, p)
	check("criatura comum continua sem revanche", s.fights[#s.fights] ~= g and s.fights[#s.fights].spec.retry == false)
end

-- ===== 4c. Elites em escada: cada poder estreia num nivel =====
do
	local s = world("escada")
	local E = s.req("ReplicatedStorage/Shared/Configs/Enemies")
	local p = s.join(1, { pos = V3.new(0, 3, 12) })
	M.runFor(4)
	local WS, slot = s.R.WorldSpawns, s.R.DataService.slot(p)
	local real = s.req("ReplicatedStorage/Shared/Configs/BalanceConfig")
	local chance, max = real.Elite.SpawnChance, real.World.MaxElites
	real.Elite.SpawnChance, real.World.MaxElites = 1, 99
	s.go(p, zoneOf(s, "pond").center)
	local function kinds(lv)
		slot.trainer.level = lv
		local seen = {}
		for _ = 1, 25 do
			for _, c in list(s, "pond") do c.aggro = false WS.remove(c.id) end
			M.runFor(2.1)
			for _, c in list(s, "pond") do if c.elite then seen[c.elite] = true end end
		end
		local out = {} for _, id in E.EliteOrder do if seen[id] then table.insert(out, id) end end
		return table.concat(out, ",")
	end
	check("nivel 2: nenhuma Elite", kinds(2) == "", kinds(2))
	check("nivel 3: Veloz e Sedenta", kinds(3) == "Swift,Thirsty")
	check("nivel 7: entram Blindada e Furiosa", kinds(7) == "Swift,Thirsty,Armored,Furious")
	check("nivel 11: todas", #string.split(kinds(11), ",") == 6)
	-- sobrou uma Elite de gente mais forte: ela nao persegue o novato, e sai do mapa quando ninguem olha
	slot.trainer.level = 1
	for _, c in list(s, "pond") do WS.remove(c.id) end
	real.Elite.SpawnChance = 0
	M.runFor(12)
	local c = list(s, "pond")[1]
	c.elite, c.aggro = "Furious", true
	for _, x in list(s, "pond") do if x ~= c then x.aggro = false end end
	local n = #s.fights
	for _ = 1, 20 do c.part.Position = p.Character:FindFirstChild("HumanoidRootPart").Position + V3.new(8, -1.3, 0) M.runFor(0.25) end
	check("Elite acima do nivel nao persegue", #s.fights == n and c.state ~= "chase")
	s.go(p, zoneOf(s, "pond").center + V3.new(66, 3, 0))
	c.part.Position = zoneOf(s, "pond").center - V3.new(50, 0, 0)
	M.runFor(12)
	check("e sai do mapa longe dos olhos", c.part.Parent == nil)
	real.Elite.SpawnChance, real.World.MaxElites = chance, max
end

-- ===== 4d. a Elite anunciada estreia: a primeira a nascer depois do aviso, uma vez por area, sem passar das vagas =====
do
	local s = world("estreia")
	local real = s.req("ReplicatedStorage/Shared/Configs/BalanceConfig")
	local chance = real.Elite.SpawnChance
	real.Elite.SpawnChance = 0
	local p = s.join(1, { pos = V3.new(300, 3, 300) })
	M.runFor(4)
	local WS, slot = s.R.WorldSpawns, s.R.DataService.slot(p)
	local function wild(zid) local t = {} for _, c in WS.creatures() do if not c.boss and not c.forced and (not zid or c.zone == zid) then table.insert(t, c) end end return t end
	local function calm(secs) for _ = 1, secs * 2 do for _, c in WS.creatures() do c.aggro = false end M.runFor(0.5) end end
	local function up(lv) local was = slot.trainer.level slot.trainer.level = lv s.levelUp(p, lv, lv - was) end
	local function elites(zid) local t = {} for _, c in wild(zid) do if c.elite then table.insert(t, c.elite) end end return table.concat(t, ",") end
	local function clear(zid, keep) for _, c in wild(zid) do if not (keep and c.elite) then WS.remove(c.id) end end end
	clear() slot.trainer.level = 6 calm(30)
	check("nivel 6 sem aviso: nenhuma Elite por estreia", elites() == "", elites())
	up(7) calm(6)
	check("ninguem na area: a estreia espera", elites() == "", elites())
	s.go(p, zoneOf(s, "pond").center + V3.new(0, 3, 30))
	WS.remove(wild("pond")[1].id) calm(4)
	check("a primeira a nascer e a Furiosa", elites("pond") == "Furious", elites("pond"))
	check("so ela, so nesta area", elites() == "Furious", elites())
	for _ = 1, 8 do clear("pond") calm(2.5) end
	check("uma vez por area: as seguintes sao comuns", elites("pond") == "", elites("pond"))
	up(8) calm(6)
	check("nivel sem poder novo nao estreia nada", elites("pond") == "", elites("pond"))
	-- com as vagas cheias, uma de longe sai: nunca passam do limite
	s.go(p, V3.new(300, 3, 300)) calm(1)
	real.Elite.SpawnChance = 1
	for _ = 1, 10 do for _, z in { "ruins_fire", "forest" } do clear(z, true) end calm(2.5) end
	real.Elite.SpawnChance = 0
	local function n() local k = 0 for _, c in wild() do if c.elite then k += 1 end end return k end
	check("vagas cheias", n() == real.World.MaxElites, n())
	up(9) s.go(p, zoneOf(s, "meadow").center + V3.new(0, 3, 0)) clear("meadow")
	local most = 0
	for _ = 1, 16 do calm(0.5) most = math.max(most, n()) end
	check("vagas cheias: a Refletora estreia mesmo assim", elites("meadow") == "Reflective", elites("meadow"))
	check("e nunca ha Elite acima do limite", most <= real.World.MaxElites, most)
	-- um novato na area: ele nao conhece o poder, a estreia espera
	s.join(2, { pos = zoneOf(s, "hill").center + V3.new(0, 3, 0) })
	calm(4)
	up(11) s.go(p, zoneOf(s, "hill").center + V3.new(0, 3, 0))
	for _ = 1, 3 do clear("hill") calm(2.5) end
	check("com um novato junto a estreia espera", elites("hill") == "", elites("hill"))
	real.Elite.SpawnChance = chance
end

-- ===== 5. noite, tempestade e especie seguida =====
do
	local s = world("hora")
	local p = s.join(31, { pos = V3.new(-60, 3, 60) })
	M.runFor(4)
	local rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	local function geodos() return #list(s, "forest", function(c) return c.species == "geodo" end) end
	check("de dia nao ha Geodo", geodos() == 0)
	s.Lighting.ClockTime = 19.5
	M.runFor(6)
	check("anoiteceu: ha um Geodo", rs:GetAttribute("Night") == true and geodos() >= 1, geodos())
	M.runFor(60)
	local cap = zoneOf(s, "forest").cap
	check("a Mata nao passa do tamanho", #list(s, "forest") <= cap, #list(s, "forest"))
	for _, x in list(s, "forest", function(c) return c.species == "geodo" end) do x.part:SetAttribute("X", 1) end
	-- vence o Geodo: ele espera os mesmos 25 s
	for _, x in list(s, "forest", function(c) return c.species == "geodo" end) do x.aggro = false s.go(p, x.part.Position) s.fight = 5 press(x, p) M.runFor(5.2) p:SetAttribute("InBattle", nil) end
	s.go(p, V3.new(-60, 3, 60))
	-- o sorteio normal da noite pode ter trazido um segundo: ele nao conta aqui
	for _, x in list(s, "forest", function(c) return c.species == "geodo" end) do s.R.WorldSpawns.remove(x.id) end
	check("venceu: sem Geodo", geodos() == 0, geodos())
	M.runFor(10)
	local early = geodos()
	M.runFor(22)
	check("ele volta em 25 s, nao antes", geodos() >= 1 and early <= 1, early .. " -> " .. geodos())
	s.Lighting.ClockTime = 9
	M.runFor(5)
	check("amanheceu: o Geodo vai embora", geodos() == 0, geodos())
	for _ = 1, 10 do rs:SetAttribute("Weather", "Storm") M.runFor(0.5) end -- o clima do servidor tambem anda: segura a tempestade
	check("tempestade de dia tambem traz Geodo", geodos() >= 1)
	-- especie seguida
	local function share(tracked)
		s.R.DataService.slot(p).album.tracked = tracked
		local n, hit = 0, 0
		rs:SetAttribute("Weather", "Clear")
		for _ = 1, 400 do
			for _, c in list(s, "pond") do s.R.WorldSpawns.remove(c.id) end
			M.runFor(2.1)
			for _, c in list(s, "pond") do n += 1 if c.species == "bolha" then hit += 1 end end
			s.Lighting.ClockTime = 9
			rs:SetAttribute("Weather", "Clear")
		end
		return hit / n
	end
	local plain, hunt = share(nil), share("bolha")
	check("seguir a Bolha faz ela aparecer mais", plain < 0.3 and hunt > 0.42, ("%.2f -> %.2f"):format(plain, hunt))
end

-- ===== 6. chaves =====
do
	local s = world("chaves")
	-- chega longe e só vem para a área com todas mansas: senão, por sorteio, uma atacava antes do teste começar
	local p = s.join(41, { pos = V3.new(300, 3, 300) })
	M.runFor(4)
	for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end
	s.go(p, V3.new(30, 3, 120))
	M.runFor(0.5)
	local rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	local function count(f) local n = 0 for _, c in s.R.WorldSpawns.creatures() do if f(c) then n += 1 end end return n end
	local elite = s.R.WorldSpawns.spawnNow("pluma", V3.new(30, 0, 120), 1, "Swift")
	check("Elite pedida pelo contrato nasce Elite", elite.elite == "Swift")
	rs:SetAttribute("Flag_Elites", false)
	press(elite, p)
	check("sem a chave Elites a luta e comum", s.fights[#s.fights].spec.elite == nil)
	M.runFor(60)
	check("sem a chave Elites nao sobra Elite solta", count(function(c) return c.elite ~= nil end) == 0)
	rs:SetAttribute("Flag_Creatures", false)
	M.runFor(6)
	check("sem a chave Creatures so ficam os Chefes", count(function(c) return not c.boss and not c.engaged end) == 0 and count(function(c) return c.boss ~= nil end) == 3, count(function() return true end))
	rs:SetAttribute("Flag_Creatures", nil)
	M.runFor(20)
	check("ligou de novo: as criaturas voltam", count(function(c) return not c.boss end) >= 15, count(function(c) return not c.boss end))
	local t = world("desligado", { attrs = { Flag_Creatures = false } })
	local n = 0 for _, c in t.R.WorldSpawns.creatures() do n += 1 end
	check("servidor que abre com a chave desligada: 3 Chefes", n == 3, n)
end

if #M.log > 0 then fails += 1 print("erros em tarefas: " .. #M.log) end
-- ===== quem descansa na fogueira nao vira presa =====
do
	local s = world("descanso")
	local p = s.join(61, { pos = V3.new(300, 3, 300) })
	M.runFor(4)
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	-- uma brava ao lado de cada fogueira que fica no meio das criaturas; as outras do mapa, mansas
	for _, id in { "ruins", "deep" } do
		local fogo = W.Fires[id].pos
		for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end
		p:SetAttribute("Resting", id)
		s.go(p, fogo + V3.new(4, 3, 4))
		local antes = #s.fights
		local fera = s.R.WorldSpawns.spawnNow("brasinha", fogo + V3.new(10, 0, 4), 3)
		fera.aggro = true
		M.runFor(20)
		check(id .. ": 20 s sentado ao lado de uma criatura brava, nenhuma luta", #s.fights == antes and p:GetAttribute("InBattle") == nil and fera.state ~= "chase", #s.fights - antes)
		p:SetAttribute("Resting", nil)
		fera.part.Position = V3.new(fogo.X + 9, fera.part.Position.Y, fogo.Z + 4)
		M.runFor(4)
		check(id .. ": levantou, tem uma folga para sair", #s.fights == antes, #s.fights - antes)
		local veio = false
		for _ = 1, 40 do
			if #s.fights > antes then veio = true break end
			if not fera.engaged then fera.part.Position = V3.new(fogo.X + 9, fera.part.Position.Y, fogo.Z + 4) end
			M.runFor(1)
		end
		check(id .. ": passada a folga, a criatura volta a ser brava", veio)
		M.runFor(60)
		s.R.WorldSpawns.remove(fera.id)
	end
end

-- ===== 7. ninguem e atacado lendo o resultado =====
do
	local s = world("lendo")
	local p, amigo = s.join(1, { pos = V3.new(300, 3, 300) }), s.join(2, { pos = V3.new(300, 3, 300) })
	M.runFor(4)
	for _, x in s.R.WorldSpawns.creatures() do x.aggro = false end
	s.go(p, V3.new(-60, 3, 100))
	M.runFor(0.5)
	for _, x in list(s, "pond") do if #list(s, "pond") > 1 then s.R.WorldSpawns.remove(x.id) end end
	local c = list(s, "pond")[1]
	c.aggro = false
	s.fight, s.result = 3, "Defeat"
	press(c, p)
	M.runFor(5)
	check("a luta acabou em derrota", p:GetAttribute("InBattle") == nil and c.part.Parent ~= nil and not c.engaged)
	for _, x in list(s, "pond") do x.aggro = x == c end
	local fought = false
	-- a mesma criatura brava, a 9 passos, o tempo todo
	local function wait(secs, free)
		for i = 1, secs * 4 do
			for _, x in list(s, "pond") do x.aggro = x == c end
			if i == 1 or not free then c.part.Position = p.Character:FindFirstChild("HumanoidRootPart").Position + V3.new(9, -1.3, 0) end
			M.runFor(0.25)
			if p:GetAttribute("InBattle") then fought = true return end
		end
	end
	local quem = nil for _, x in list(s, "pond") do if x ~= c then quem = x end end
	local antes, andou = quem and quem.part.Position, 0
	for _ = 1, 16 do wait(5) if quem and quem.part.Parent then andou += (quem.part.Position - antes).Magnitude antes = quem.part.Position end end
	check("e as criaturas em volta seguem a vida", andou > 2, andou)
	check("80 s parado, lendo o resultado e escolhendo a Lembranca: ninguem ataca", not fought)
	s.go(p, p.Character:FindFirstChild("HumanoidRootPart").Position + V3.new(5, 0, 0))
	wait(5)
	check("comecou a andar: ainda tem 6 s de folga", not fought)
	wait(12, true)
	check("depois a criatura volta a perseguir", fought)
end

print(("B2_criaturas: %d conferidos, %d falhas"):format(checks, fails))
