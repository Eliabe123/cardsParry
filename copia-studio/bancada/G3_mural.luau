--!nocheck
-- Obra G3b: o mural de Procurados no servidor de verdade. Quem aparece para quem, o prêmio uma vez só, o que o servidor recusa, a volta depois de
-- fugir ou perder, o grupo, a noite, e os oito lugares no mapa montado de verdade.
-- uso: lune run G3_mural
local M = require("./servidor")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(5)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local worlds = 60
local WB, W, R
local function world(name, attrs)
	attrs = attrs or {}
	attrs.Flag_Creatures, attrs.Flag_Happenings, attrs.Flag_Road = false, false, false
	local s = M.server(name, { studio = true, attrs = attrs })
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	WB, W, R = s.req("ReplicatedStorage/Shared/Configs/WantedBoard"), s.req("ReplicatedStorage/Shared/Configs/Wanted"), s.req("ReplicatedStorage/Shared/Logic/WantedRules")
	worlds += 1
	local base, join = worlds * 100, s.join
	s.join = function(i, lit, po)
		local p = join(base + i, po)
		M.runFor(3)
		local slot = s.R.DataService.slot(p)
		if not (po and po.fresh) then
			slot.tutorialDone = true slot.trainer.past = "cacador" slot.trainer.level = 12
			slot.lume = lit or 0
			for b = 1, lit or 0 do slot.stats.bossWins["boss" .. b] = 1 end
		end
		return p, slot
	end
	return s
end
local function put(p, v) local r = p.Character:FindFirstChild("HumanoidRootPart") r.Position = v r.CFrame = CF.new(v) end
local function near(p, id, d) local w = W.Posters[id].pos put(p, V3.new(w.X + (d or 9), 3, w.Z)) end
local function msgs(s, p, kind) local l = {} for _, m in s.heard(p, "Wanted") do if not kind or m.d.s == kind then table.insert(l, m.d) end end return l end
local function wealth(slot) return slot.gold + slot.seals * 1000 end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return t end M.runFor(0.5) t += 0.5 end return if fn() then t else nil end
local function ids(s, p) local l = {} for id in s.R.WantedService.live(p) do table.insert(l, id) end table.sort(l) return table.concat(l, ",") end
local function mine(s) local n = 0 for _, c in s.R.WorldSpawns.creatures() do if c.twist then n += 1 end end return n end
local function go(p, c) c.prompt.Triggered:Fire(p) M.runFor(1) end
-- acaba a luta já, do jeito pedido, pela mesma porta das outras (o golpe de verdade está em G3_procurados)
local function fight(s, p, how)
	local C = s.R.CombatService
	local b = C.battleOf(p)
	if not b then return nil end
	if how == "flee" then C.leave(p) M.runFor(3) return b end
	wait_(function()
		if b.done then return true end
		for _, q in b.participants do
			if how == "win" then b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0 if b.tw and b.tw.id == "gemeas" and b.second then b.second.hp = 0 end
			elseif how == "lose" then q.hp = 1 for _, c in q.deck do c.hp = 1 end b.enemy.hp = b.enemy.maxHp
			else q.hp = 9999 q.maxHp = 9999 b.enemy.hp = b.enemy.maxHp end
			if b.phase == "player" and not q.mainDone and not q.downed then C.act(q.player, { action = "Basic", battleId = b.id }) end
		end
		return b.done
	end, 240)
	M.runFor(2)
	return b
end

-- ===== contas =====
do
	world("contas")
	check("oito cartazes, e cada um tem lugar, título e fala", (function()
		for _, id in W.Order do local w = W.Posters[id] if not w.pos or not WB.Say[id] or #WB.Say[id] < 2 then return false end end return #W.Order == 8 end)())
	local slot = { lume = 1, stats = { bossWins = { boss1 = 1 } }, wanted = { gemeas = true } }
	check("a chama decide", R.state(slot, "brasao") == "open" and R.state(slot, "gemeas") == "done" and R.state(slot, "escuro") == "locked" and R.state(slot, "nada") == "locked")
	check("escuro só de noite", not R.out({ lume = 2, stats = { bossWins = { boss1 = 1, boss2 = 1 } } }, "escuro", false) and R.out({ lume = 2, stats = { bossWins = { boss1 = 1, boss2 = 1 } } }, "escuro", true))
	check("conta e estraga", R.count(slot) == 1 and R.count({ wanted = 7 }) == 0 and R.count(nil) == 0 and R.count({ wanted = { gemeas = 3, xx = true } }) == 0)
	check("quantos chegam com cada chama", R.arrive(0) == 1 and R.arrive(1) == 3 and R.arrive(2) == 3 and R.arrive(3) == 1)
	check("quanto falta para a noite", R.tillNight(20, 600) == 0 and R.tillNight(3, 600) == 0 and R.tillNight(18.9, 600) == 1 and R.tillNight(7, 600) == 5)
end

-- ===== quem aparece para quem =====
do
	local s = world("aparece")
	local WS, D = s.R.WantedService, s.R.DataService
	local ana, sa = s.join(1, 0)
	local bia = s.join(2, 0)
	local novo = s.join(3, 0, { fresh = true })
	-- a Bia fica longe de todos os cartazes
	local function longe() put(bia, V3.new(-210, 3, 110)) end
	near(ana, "brasao") longe() near(novo, "brasao")
	M.runFor(2)
	check("perto dele, com a chama: nasce", ids(s, ana) == "brasao", ids(s, ana))
	check("quem ainda está na aula não vê", ids(s, novo) == "" and mine(s) == 1, mine(s))
	local c = WS.live(ana).brasao.c
	check("é só da Ana, e carrega a regra", c.only and c.twist == "brasao" and c.part:GetAttribute("Owner") == ana.UserId and c.part:GetAttribute("Wanted") == "brasao")
	check("no lugar do cartaz", (c.part.Position - W.Posters.brasao.pos).Magnitude < 4, tostring(c.part.Position))
	near(bia, "voce", 9) M.runFor(1)
	check("sem a chama não nasce", ids(s, bia):find("voce") == nil, ids(s, bia))
	longe() M.runFor(2)
	check("e longe de todos, nenhum", ids(s, bia) == "", ids(s, bia))
	-- não ataca sozinha: parada ao lado por um bom tempo
	near(ana, "brasao", 5) M.runFor(12)
	check("não ataca sozinha", ana:GetAttribute("InBattle") == nil)
	put(ana, V3.new(100, 3, 200)) M.runFor(2)
	check("longe: some do mapa", ids(s, ana) == "" and mine(s) == 0)
	-- de longe não começa
	near(ana, "brasao") M.runFor(1.5)
	c = WS.live(ana).brasao.c
	near(ana, "brasao", 40) c.prompt.Triggered:Fire(ana) M.runFor(1)
	check("botão de longe: nada", ana:GetAttribute("InBattle") == nil)
	c.prompt.Triggered:Fire(bia) M.runFor(1)
	check("quem não é dono: nada", bia:GetAttribute("InBattle") == nil and ana:GetAttribute("InBattle") == nil)
	-- encostou: começa
	near(ana, "brasao", 12) M.runFor(1) near(ana, "brasao", 2) M.runFor(2)
	local b = s.R.CombatService.battleOf(ana)
	check("encostar começa a luta com a regra dele", b ~= nil and b.spec.twist == "brasao" and b.tw ~= nil)
	check("o nível acompanha a pessoa", b and b.enemy.level == 11, b and b.enemy.level)
	local g0, s0 = sa.gold, sa.seals
	local gives, giveXP = {}, s.R.CombatService.giveXP
	s.R.CombatService.giveXP = function(p, n) table.insert(gives, n) return giveXP(p, n) end
	fight(s, ana, "win")
	local got = msgs(s, ana, "got")
	check("e o XP do cartaz, uma vez, no recado também", #gives == 1 and gives[1] == s.req("ReplicatedStorage/Shared/Configs/Wanted").Posters.brasao.prize.xp and got[1] and got[1].xp == gives[1], gives[1])
	check("venceu: um recado de prêmio", #got == 1 and got[1].id == "brasao" and got[1].gold == 80 and got[1].seals == 2 and got[1].title == "w_brasao" and got[1].n == 1)
	check("o prêmio entrou e ficou marcado", sa.wanted.brasao == true and sa.gold >= g0 + 80 and sa.seals >= s0 + 2, sa.gold - g0)
	check("o título é dela", D.account(ana).cosmetics.w_brasao == true)
	M.runFor(65)
	check("capturado não volta ao mapa", ids(s, ana) == "" and mine(s) == 0, ids(s, ana))
	local before = wealth(sa)
	check("pagar de novo: não", WS.award(ana, "brasao") == false and wealth(sa) == before and #msgs(s, ana, "got") == 1)
	check("cartaz que não existe, ou sem chama: não paga", WS.award(ana, "nada") == false and WS.award(ana, "voce") == false and wealth(sa) == before)
	-- De novo
	put(ana, V3.new(WB.Pos.X, 3, WB.Pos.Z + 5))
	s.fire(ana, "WantedAgain", { id = "brasao" }) M.runFor(1.5)
	b = s.R.CombatService.battleOf(ana)
	check("De novo: a luta dele, pelo mural", b ~= nil and b.spec.twist == "brasao")
	s.fire(ana, "WantedAgain", { id = "brasao" }) M.runFor(1.5)
	check("no meio da luta: recusa", s.R.CombatService.battleOf(ana) == b)
	fight(s, ana, "win")
	check("revanche: sem prêmio de captura", #msgs(s, ana, "got") == 1)
	check("revanche: sem o XP do cartaz", #gives == 1, #gives) s.R.CombatService.giveXP = giveXP
	before = wealth(sa)
	for _, bad in { 7, "brasao", {}, { id = 3 }, { id = "nada" }, { id = { "brasao" } }, true } do s.fire(ana, "WantedAgain", bad) M.runFor(1.2) end
	check("pedido estragado: nada", ana:GetAttribute("InBattle") == nil and wealth(sa) == before)
	s.fire(ana, "WantedAgain", { id = "voce" }) M.runFor(1.5)
	check("sem ter capturado, o mural não começa", ana:GetAttribute("InBattle") == nil and #msgs(s, ana, "no") >= 1)
	put(ana, V3.new(60, 3, 100)) s.fire(ana, "WantedAgain", { id = "brasao" }) M.runFor(1.5)
	local no = msgs(s, ana, "no")
	check("de longe: recusa e diz por quê", ana:GetAttribute("InBattle") == nil and no[#no].why == "far", no[#no] and no[#no].why)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== fugiu, perdeu, escapou =====
do
	local s = world("volta")
	local WS = s.R.WantedService
	local ana, sa = s.join(1, 1)
	sa.trainer.level = 8
	near(ana, "atrasado") M.runFor(1.5)
	check("o do Morro nasceu", WS.live(ana).atrasado ~= nil, ids(s, ana))
	local l = WS.live(ana).atrasado
	go(ana, l.c)
	local b = fight(s, ana, "wait")
	check("o atrasado foi embora", b and b.done and #msgs(s, ana, "rest") == 1 and msgs(s, ana, "rest")[1].how == "Escaped", msgs(s, ana, "rest")[1] and msgs(s, ana, "rest")[1].how)
	near(ana, "atrasado") M.runFor(2)
	check("e some por um minuto", l.c.away == true and l.c.part:GetAttribute("Away") == true and l.c.prompt.Enabled == false)
	go(ana, l.c)
	check("sumido, o botão não vale", ana:GetAttribute("InBattle") == nil)
	check("sem prêmio", #msgs(s, ana, "got") == 0 and sa.wanted.atrasado == nil)
	put(ana, V3.new(-60, 3, 200)) M.runFor(3)
	check("foi para longe: sai do mapa", WS.live(ana).atrasado == nil)
	near(ana, "atrasado") M.runFor(5)
	check("voltar antes da hora não adianta", WS.live(ana).atrasado == nil)
	local t = wait_(function() local x = WS.live(ana).atrasado return x ~= nil and not x.c.away end, 70)
	check("em um minuto ele volta", t ~= nil and t > 30, t)
	-- fugiu
	near(ana, "atrasado", 20) M.runFor(1)
	l = WS.live(ana).atrasado go(ana, l.c)
	near(ana, "atrasado") l = WS.live(ana).atrasado go(ana, l.c)
	check("começou outra vez", ana:GetAttribute("InBattle") ~= nil)
	fight(s, ana, "flee") near(ana, "atrasado") M.runFor(2)
	check("a pessoa fugiu: ele também sai por um minuto", ana:GetAttribute("InBattle") == nil and l.c.away == true and #msgs(s, ana, "got") == 0)
	M.runFor(62) check("e volta", l.c.away == nil and l.c.prompt.Enabled == true)
	-- perdeu: tentar de novo na hora, mesmo longe dali
	near(ana, "dorminhoco") M.runFor(1.5)
	l = WS.live(ana).dorminhoco go(ana, l.c)
	b = fight(s, ana, "lose")
	check("perdeu", b and b.done and sa.wanted.dorminhoco == nil and ana:GetAttribute("InBattle") == nil)
	put(ana, V3.new(0, 3, 30)) M.runFor(4)
	s.fire(ana, "BossRetry", true) M.runFor(1.5)
	local b2 = s.R.CombatService.battleOf(ana)
	check("tentar de novo, na hora e de longe", b2 ~= nil and b2 ~= b and b2.spec.twist == "dorminhoco")
	fight(s, ana, "win")
	check("e a revanche vencida paga", sa.wanted.dorminhoco == true and #msgs(s, ana, "got") == 1)
	-- perdeu e não tentou: a peça não fica esquecida
	near(ana, "gemeas") M.runFor(1.5) l = WS.live(ana).gemeas go(ana, l.c) fight(s, ana, "lose")
	put(ana, V3.new(100, 3, -30)) M.runFor(185)
	check("3 minutos depois nada ficou das gêmeas", WS.live(ana).gemeas == nil, ids(s, ana))
	s.leave(ana) M.runFor(3)
	check("a pessoa saiu: o mapa fica limpo", mine(s) == 0, mine(s))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== noite, chave e save =====
do
	local s = world("noite")
	local WS = s.R.WantedService
	local ana, sa = s.join(1, 2)
	s.rs:SetAttribute("Night", false) near(ana, "escuro") M.runFor(2)
	check("de dia o escuro não aparece", WS.live(ana).escuro == nil, ids(s, ana))
	-- a hora de verdade: a conta é feita com o atributo Night, que o WorldLife escreve
	local real = WS.tend
	s.rs:SetAttribute("Night", true) real(ana)
	check("de noite aparece", WS.live(ana).escuro ~= nil, ids(s, ana))
	s.rs:SetAttribute("Night", false) real(ana)
	check("amanheceu: vai embora", WS.live(ana).escuro == nil)
	M.runFor(2) check("e some do mapa", mine(s) == (WS.live(ana).brasao and 1 or 0), mine(s))
	s.rs:SetAttribute("Flag_WorldLife", false) real(ana)
	check("com o relógio do vale parado, não fica impossível", WS.live(ana).escuro ~= nil)
	s.rs:SetAttribute("Flag_WorldLife", true) s.rs:SetAttribute("Flag_Wanted", false) M.runFor(1.5)
	check("chave desligada: ninguém no mapa", ids(s, ana) == "" and mine(s) == 0)
	local w0 = wealth(sa)
	check("nem prêmio, nem revanche", WS.award(ana, "brasao") == false and wealth(sa) == w0 and WS.again(ana, "brasao") == false)
	s.rs:SetAttribute("Flag_Wanted", true) near(ana, "brasao") M.runFor(1.5)
	check("ligou: volta", ids(s, ana):find("brasao") ~= nil, ids(s, ana))
	-- save antigo sem o campo, e com o campo estragado
	local Schema = s.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
	local d = Schema.newAccount(5) d.slots.a = Schema.newSlot("a", "x", 5) d.slots.a.wanted = nil
	Schema.migrate(d) Schema.fillDefaults(d)
	check("save antigo ganha o campo", type(d.slots.a.wanted) == "table" and next(d.slots.a.wanted) == nil)
	d.slots.a.wanted = { brasao = true, gemeas = 1, [3] = true, voce = "sim" } Schema.fillDefaults(d)
	check("lixo sai, o certo fica", d.slots.a.wanted.brasao == true and d.slots.a.wanted.gemeas == nil and d.slots.a.wanted[3] == nil and d.slots.a.wanted.voce == nil)
	d.slots.a.wanted = "x" Schema.fillDefaults(d) check("campo de outro tipo vira tabela", type(d.slots.a.wanted) == "table")
	sa.wanted = nil check("sem o campo na memória, a captura ainda vale", WS.award(ana, "brasao") == true and sa.wanted.brasao == true)
	-- cenários
	local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
	rawset(ana.Character, "PivotTo", function(_, cf) put(ana, cf.Position) end)
	s.rs:SetAttribute("FxFlames", 2)
	local r = Sc.mural(s.R, ana) M.runFor(1)
	local at = ana.Character:FindFirstChild("HumanoidRootPart").CFrame.Position
	check("cenário mural", type(r) == "string" and (at - WB.Pos).Magnitude < 12 and sa.lume == 2, tostring(r) .. " " .. tostring(at))
	for _, id in W.Order do
		s.rs:SetAttribute("FxWanted", id)
		r = Sc.procurado_mapa(s.R, ana)
		local p = ana.Character:FindFirstChild("HumanoidRootPart") 
		local ok = false
		for _ = 1, 6 do if W.Posters[id].night then s.rs:SetAttribute("Night", true) end WS.tend(ana) M.runFor(0.4) ok = ok or WS.live(ana)[id] ~= nil end
		check("cenário procurado_mapa: " .. id, ok, tostring(r) .. " / " .. ids(s, ana))
		check("a uns 12 passos: " .. id, math.abs((p.Position - W.Posters[id].pos).Magnitude - 12) < 5, (p.Position - W.Posters[id].pos).Magnitude)
	end
	s.rs:SetAttribute("FxWanted", "nada") check("cenário com nome errado diz quais há", tostring(Sc.procurado_mapa(s.R, ana)):find("brasao") ~= nil)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== grupo =====
do
	local s = world("grupo")
	local WS, P = s.R.WantedService, s.R.PartyService
	local ana, sa = s.join(1, 1)
	local bia, sb = s.join(2, 1)
	local caio, sc = s.join(3, 0)
	P.invite(ana, bia) M.runFor(0.3) P.accept(bia) M.runFor(0.3) P.invite(ana, caio) M.runFor(0.3) P.accept(caio) M.runFor(0.5)
	check("os três estão juntos", #P.nearParty(ana, 9999) == 3, #P.nearParty(ana, 9999))
	near(ana, "gemeas") near(bia, "gemeas", 11) near(caio, "gemeas", 13) M.runFor(2)
	check("cada um com a chama tem a sua; quem não tem, não", WS.live(ana).gemeas ~= nil and WS.live(bia).gemeas ~= nil and WS.live(caio).gemeas == nil)
	go(ana, WS.live(ana).gemeas.c)
	local b = s.R.CombatService.battleOf(ana)
	check("o grupo entra junto", b ~= nil and #b.participants == 3, b and #b.participants)
	fight(s, ana, "win")
	check("venceram", b.done)
	check("cada um com a chama ganha o seu", sa.wanted.gemeas == true and sb.wanted.gemeas == true and #msgs(s, ana, "got") == 1 and #msgs(s, bia, "got") == 1)
	check("quem ainda não tem a chama ajuda, mas não captura", sc.wanted.gemeas == nil and #msgs(s, caio, "got") == 0 and s.R.DataService.account(caio).cosmetics.w_gemeas == nil)
	M.runFor(2) check("a cópia da amiga também sai do mapa", mine(s) == 0, mine(s))
	-- quem já tem ajuda quem não tem, pelo mural
	sb.wanted.gemeas = nil
	for i, p in { ana, bia } do put(p, V3.new(WB.Pos.X + i, 3, WB.Pos.Z + 6)) end put(caio, V3.new(300, 3, 100)) M.runFor(8)
	local g = #msgs(s, ana, "got")
	s.fire(ana, "WantedAgain", { id = "gemeas" }) M.runFor(1.5)
	fight(s, ana, "win")
	check("De novo com a amiga: ela captura, a Ana não ganha duas vezes", sb.wanted.gemeas == true and #msgs(s, bia, "got") == 2 and #msgs(s, ana, "got") == g)
	-- quem saiu no meio não ganha
	sb.wanted.gemeas = nil sa.wanted.gemeas = nil
	near(ana, "gemeas") near(bia, "gemeas", 11) M.runFor(64)
	local n = #msgs(s, bia, "got")
	if WS.live(ana).gemeas then
		go(ana, WS.live(ana).gemeas.c)
		s.R.CombatService.leave(bia) M.runFor(1)
		fight(s, ana, "win")
		check("saiu no meio: não ganha", sa.wanted.gemeas == true and sb.wanted.gemeas == nil and #msgs(s, bia, "got") == n)
	else check("gêmeas de volta para a Ana", false, ids(s, ana)) end
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== os oito lugares, no mapa de verdade =====
local A = require("./G2_apoio")
for round = 0, 2 do
	local o = A.new(round * 7)
	local s = o.s
	local W, WB = s.req("ReplicatedStorage/Shared/Configs/Wanted"), s.req("ReplicatedStorage/Shared/Configs/WantedBoard")
	local World, J, Road, F = s.req("ReplicatedStorage/Shared/Configs/World"), s.req("ReplicatedStorage/Shared/Configs/Journey"), s.req("ReplicatedStorage/Shared/Configs/Road"), s.req("ReplicatedStorage/Shared/Configs/Finds")
	local G = s.req("ServerScriptService/Server/Map/Ground")
	local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
	local list = {}
	for _, id in W.Order do table.insert(list, { id, W.Posters[id].pos }) end
	table.insert(list, { "gemea da outra beira", W.Twin })
	local function empty(name, x, z, r)
		for _, q in o.parts do
			if q.y1 > 1.7 and q.y0 < 5.5 and q.x1 - q.x0 < 300 then
				local dx, dz = math.max(q.x0 - x, 0, x - q.x1), math.max(q.z0 - z, 0, z - q.z1)
				if dx * dx + dz * dz < r * r then check(name .. " livre", false, q.name .. " em " .. tostring(q.p.CFrame.Position)) return end
			end
		end
		check(name .. " livre", true)
	end
	for i, e in list do
		local id, p = e[1], e[2]
		local tag = "sorteio " .. round .. " " .. id
		local h = o.stand(p.X, p.Z, 1)
		check(tag .. ": chão baixo", h ~= nil and h < 1.3, h)
		check(tag .. ": dá para chegar andando", o.reach(p.X, p.Z, 4) ~= nil)
		empty(tag, p.X, p.Z, if id == "voce" or id:find("beira") then 2 else 2.8)
		if round > 0 then continue end
		-- a mesma caixa que Map/Ground.free confere antes de pôr uma criatura
		local box = nil
		for _, q in o.parts do if q.y1 > h + 0.75 and q.y0 < h + 3.3 and q.x1 > p.X - 1.3 and q.x0 < p.X + 1.3 and q.z1 > p.Z - 1.3 and q.z0 < p.Z + 1.3 then box = q.name end end
		check(id .. ": cabe na caixa do servidor", box == nil, box)
		check(id .. ": fora da estrada", World.pathGap(p.X, p.Z) > 3.5, World.pathGap(p.X, p.Z))
		check(id .. ": fora da água", World.shore(p.X, p.Z) > 22 and not G.inPond(p.X, p.Z, 0), World.shore(p.X, p.Z))
		check(id .. ": fora da vila (menos quem mora perto do Lume)", G.inVillage(p.X, p.Z) == (id == "voce"))
		for _, b in World.Bosses do check(id .. ": longe do Chefe", flat(p, b.pos) > 60, flat(p, b.pos)) end
		for _, b in World.Fires do check(id .. ": longe da fogueira", flat(p, b.pos) > 18, flat(p, b.pos)) end
		for _, f in F.List do
			check(id .. ": longe do achado " .. f.id, flat(p, f.pos) > (if id == "voce" or id:find("beira") then 10 else 16), flat(p, f.pos))
			if f.guard then check(id .. ": longe da criatura do baú " .. f.id, flat(p, f.pos + f.guard.at) > 18, flat(p, f.pos + f.guard.at)) end
		end
		for n, x in World.Npcs do for _, k in { "pos", "seat", "home" } do check(id .. ": longe de " .. n, flat(p, x[k]) > 9, flat(p, x[k])) end end
		for n, x in J.Folk do check(id .. ": longe de " .. n, flat(p, x.pos) > 9, flat(p, x.pos)) end
		for _, x in Road.Spots do check(id .. ": longe do encontro da estrada", flat(p, x) > 13, flat(p, x)) end
		for _, m in World.Marks do check(id .. ": longe do marco", flat(p, m.pos) > m.r, flat(p, m.pos)) end
		for _, q in o.parts do if q.p:GetAttribute("ClueIndex") then check(id .. ": longe da pista", flat(p, q.p.Position) > 6, flat(p, q.p.Position)) end end
		for j = i + 1, #list do check(id .. " e " .. list[j][1] .. " separados", flat(p, list[j][2]) > 20, flat(p, list[j][2])) end
	end
	if round == 0 then
		local function reg(id) local p = W.Posters[id].pos return World.biome(p.X, p.Z) end
		check("cada um no lugar que o cartaz diz", reg("brasao") == "ruins" and reg("escuro") == "ruins" and reg("chumbo") == "meadow" and reg("espelho") == "forest", reg("brasao") .. reg("escuro") .. reg("chumbo") .. reg("espelho"))
		check("os dois do Morro, no Morro", flat(W.Posters.dorminhoco.pos, World.Zones[3].center) < 55 and flat(W.Posters.atrasado.pos, World.Zones[3].center) < 55)
		check("gêmeas nas duas beiras", World.shore(W.Posters.gemeas.pos.X, W.Posters.gemeas.pos.Z) < 29 and World.shore(W.Twin.X, W.Twin.Z) < 29, World.shore(W.Twin.X, W.Twin.Z))
		check("Você? perto do Lume", flat(W.Posters.voce.pos, J.Pos) < 14)
		-- acontecimento a menos de 14 dali não abre
		check("acontecimento não abre em cima", W.close(W.Posters.chumbo.pos.X + 13, W.Posters.chumbo.pos.Z, 14) and not W.close(W.Posters.chumbo.pos.X + 15, W.Posters.chumbo.pos.Z, 14))
		-- o mural
		local face, board
		for _, x in o.world:GetChildren() do if x.Name == "WantedBoard" then board = x face = x:FindFirstChild("WantedFace") end end
		check("o mural está na vila, com botão", face ~= nil and face:FindFirstChildOfClass("ProximityPrompt") ~= nil)
		check("dá para chegar na frente dele", o.reach(WB.Pos.X, WB.Pos.Z + 4, 2.5) ~= nil)
		local hit = {}
		for x = -5.2, 5.2, 0.8 do for z = -0.6, 4.4, 1 do
			for _, q in o.at(WB.Pos.X + x, WB.Pos.Z + z, 0.2) do if q.y1 > 1.2 and q.y0 < 8.6 and not q.q.name:find("^WantedBoard/") then hit[q.q.name .. " " .. tostring(q.q.p.CFrame.Position)] = x .. "," .. z end end
		end end
		for n, at in hit do check("nada dentro nem na frente do mural", false, n .. " em " .. at) end
		check("o Seu Bento cabe no lugar dele, e chega-se a ele", o.stand(J.Folk.bento.pos.X, J.Folk.bento.pos.Z, 0.7) ~= nil and o.reach(J.Folk.bento.pos.X, J.Folk.bento.pos.Z, 3) ~= nil)
		check("o mural não encosta no baú da praça", flat(WB.Pos, F.ById.praca.pos) > 7)
		check("o Seu Bento fica ao lado", flat(WB.Pos, J.Folk.bento.pos) > 5.5 and flat(WB.Pos, J.Folk.bento.pos) < 14, flat(WB.Pos, J.Folk.bento.pos))
	end
	if #A.M.log > 0 then fails += 1 print("erro em tarefa: " .. tostring(A.M.log[1])) break end
end
print(("G3_mural: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
