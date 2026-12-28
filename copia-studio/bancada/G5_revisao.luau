--!nocheck
-- Obra G5, revisão das telas e da praça: o que G5_junto não faz. Tempo morto por prêmio, dez descidas seguidas sem sobra, a chave que cai em cada cena,
-- quem espera o grupo escolher, controle no painel do fim, "Menos clarão" na praça, corpo novo no meio e gente que chega com alguém lá embaixo.
-- uso: G5_revisao <caso ou "tudo"> [semente]     casos: tempo sobra chave espera controle calmo corpo chega fundo
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx", "Lib/ArenaScene" } do table.insert(A.Real, x) end
local d
local X, W, K, Tela = A.X, A.W, A.K, A.Tela
K.onNew(function(o) local under = o.IsDescendantOf rawset(o, "IsDescendantOf", function(q, a) if type(a) == "table" and rawget(a, "GetService") then return d == nil or under(q, d.ws) or under(q, d.pg) end return under(q, a) end) end)
local V3 = require("@lune/roblox").Vector3
local only = process.args[1] if only == "tudo" then only = nil end
local ok, bad = 0, 0
local caso = ""
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. caso .. ": " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end return cond end
local function run(s) W.run(function() return false end, s) end
local function untilOk(fn, secs) if fn() then return true end W.run(fn, secs) return fn() and true or false end
local me, svc, Well, Combat, Scene, Praca, Net, heard, backs
local seed = tonumber(process.args[2]) or 7
local function novo(o)
	math.randomseed(seed)
	local ps = {}
	for i = 1, o.people or 1 do ps[i] = { level = 9, deck = { "gotinha", "bolha", "brasinha" }, past = "cacador" } end
	d = A.new({ players = ps, w = 666, h = 374, touch = o.touch or false, plugins = { "WellService" } })
	svc, me = d.mods.WellService, d.me
	if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
	X.flags.set("Happenings", false) X.flags.set("Creatures", false) X.flags.set("Well", true)
	for i, p in d.all do
		p.slot.tutorialDone, p.slot.firstCaptureDone, p.slot.lume = true, true, 1 p.slot.stats.bossWins = { boss1 = 1 } p.slot.keep.picks = 1
		for k, v in o.set or {} do p.account.settings[k] = v end
		d.G.Data.push(p) d.go(p, V3.new(7 + i * 2, 3, 9))
	end
	Well, Combat, Praca, Scene = d.mod.WellController, d.mod.CombatController, d.mod.WellWorld, d.req(d.top.Lib.ArenaScene)
	Net = d.req(d.RS.Shared.NetClient)
	heard, backs = {}, {}
	local plain = me.hear
	me.hear = function(n, m) if n == "Well" or n == "CombatStarted" or n == "CombatEnded" then table.insert(heard, { n = n, m = m, at = W.clock }) end plain(n, m) end
	if #d.all > 1 then d.mods.PartyService.group = function() return d.all end end
	Well.onBack(function(how, data) table.insert(backs, { how = how, data = data }) end)
	run(3)
	local Real, HD = d.req(d.top.Lib.SpriteAnimator), d.req(d.top.Controllers.HD2D)
	HD.appearanceOf = function(p) return p.slot.trainer.appearance end
	for _, p in d.all do local r = HD.rig(p) local bb, an = Real.billboard(r.root, { kind = "trainer", appearance = p.slot.trainer.appearance }, 6.2, 0.1) r.root.Parent = d.ws bb.Parent = r.root r.anim, r.bb = an, bb end
	for _, x in d.ws:GetDescendants() do if x.Name == "Floor" and x.CFrame then x.Position = x.CFrame.Position end end
end
local function last(s) for i = #heard, 1, -1 do local h = heard[i] if h.n == s or h.n == "Well" and h.m.s == s then return h end end return nil end
local function P() return Combat.peek() end
local function b() return d.G.C.battleOf(me) end
local function G(n) return d.pg:FindFirstChild(n) end
local function now() return Well.peek().now and Well.peek().now.s end
local function errs() for _, e in A.errors(d) do bad += 1 print("ERRO  " .. caso .. "  " .. e) end table.clear(K.errors) table.clear(d.warns) end
local function vence()
	local id = b() and b().id
	for _ = 1, 12 do
		local q = b()
		if not q or q.done or q.id ~= id then return end
		untilOk(function() return q.done or P().mode == "player" and P().state and not P().state.you.mainDone and q.phase == "player" end, 40)
		if q.done then return end
		run(0.2)
		q.enemy.hp, q.enemy.shield = 1, 0 if q.tw and q.tw.pair then for _, e in q.tw.pair do e.hp = math.min(e.hp, 1) end end
		for _, p in q.participants do p.hp = p.maxHp end
		for i = 2, #d.all do d.G.handlers.CombatAction(d.all[i], { action = "Basic", battleId = q.id }) end
		d.press("Attack")
		local t = q.turn
		untilOk(function() return q.done or q.turn > t end, 40)
	end
end
local function outros() for i = 2, #d.all do local r = svc.live(d.all[i]) for _, m in r and r.crew or {} do if m.pl == d.all[i] and m.offer then d.G.handlers.WellAct(d.all[i], { what = "pick", id = m.offer[1] }) end end end end
local function acha(g, name) for _, x in g and g:GetDescendants() or {} do if x.Name == name then return x end end return nil end
local function pronta() local s = Well.peek().now local p = s and s.s == "doors" and acha(s.gui, "Porta") return p ~= nil and p ~= false and p:GetAttribute("Pronta") == true end
local function pula(opts)
	table.clear(heard)
	for i, p in d.all do d.go(p, V3.new(7 + i * 2, 3, 9)) end run(0.4)
	if opts then local s = svc.force(me, opts) check("a descida abriu do cenário", s) else Net.fire("WellAct", { what = "jump" }) end
	return check("pulou", untilOk(function() return last("jump") ~= nil end, 9))
end
local function lutando() return b() ~= nil and not b().done and P().active and not Combat.wellHolding() and P().state ~= nil and b().id == P().battleId end
-- tudo de volta ao lugar
local PECAS = { "WellRoom", "WellClear", "WellLand", "WellEvent", "WellPick", "WellOver", "WellFloor", "WellShout", "WellDive", "WellFall", "WellBack", "WellAsk", "Keepsakes", "Combat" }
local function limpo(onde)
	-- a descida conta para a próxima Lembrança do mapa: se acendeu, a escolha abre na borda
	for _ = 1, 2 do if me.slot.keep and #me.slot.keep.offer > 0 and untilOk(function() return G("Keepsakes") ~= nil end, 8) then run(0.6) d.press("Slot1") untilOk(function() return G("Keepsakes") == nil end, 6) run(0.5) end end
	local t = {}
	for _, n in PECAS do if G(n) then table.insert(t, n) end end
	check(onde .. ": nada na tela", #t == 0, table.concat(t, ","))
	local a = {}
	for _, n in { "InWell", "InBattle", "Arena", "Dialog", "Cinema" } do if me:GetAttribute(n) ~= nil then table.insert(a, n .. "=" .. tostring(me:GetAttribute(n))) end end
	check(onde .. ": a pessoa está livre", #a == 0 and P().active == false and Scene.well() == false, table.concat(a, ","))
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	check(onde .. ": solta na borda", r and r.Anchored ~= true and (r.CFrame.Position - V3.new(9, 3, 3)).Magnitude < 14, r and tostring(r.CFrame.Position))
	check(onde .. ": visível e com a câmera dela", next(Praca.peek().hidden) == nil and Praca.peek().film == nil and d.cam.CameraType ~= K.Enum.CameraType.Scriptable, tostring(d.cam.CameraType))
end
local function fecha() -- o painel do fim, e a volta inteira
	if not check("o painel do fim", untilOk(function() return Well.peek().over ~= nil end, 9)) then return end
	run(3) d.press("Cancel") run(1) untilOk(function() return Praca.peek().film == nil and #Praca.peek().shows == 0 end, 14) run(2.5)
end
local function sobe() if check("chegou à escolha", untilOk(function() if now() == "pick" and G("Keepsakes") then d.press("Slot1") outros() end return pronta() end, 30)) then run(0.6) d.press("Aim") run(0.3) d.press("Aim") run(0.2) end end

local C = {}
-- ===== do último golpe ao próximo inimigo, fora o tempo de escolher =====
function C.tempo()
	novo({})
	pula({ from = 1, gold = 10 })
	local by = {}
	for _ = 1, 17 do
		if not untilOk(lutando, 12) then check("a luta abriu", false, now()) return end
		run(1) vence()
		local e = last("CombatEnded")
		local t0, n = if e then e.at else W.clock, me:GetAttribute("InWell")
		local prize = nil
		local wait, kind, parts = 0, "", {}
		local think = 0 -- as cartas chegando já são o tempo de escolher
		local seen, mark = nil, W.clock
		local limit = W.clock + 60
		while W.clock < limit do
			local s = now()
			if s ~= seen then table.insert(parts, ("%s %.2f"):format(tostring(seen), W.clock - mark)) mark = W.clock seen = s end
			if s == "clear" then prize = prize or Well.peek().now.data.prize or "-" end
			if s == "pick" and G("Keepsakes") then local bt = d.choice() if bt and W.clock - mark > 0.75 then d.press("Slot1") think = 0.75 end end -- as três cartas já pousaram
			if s == "land" then kind = "+patamar" end
			if s == "event" and W.clock - mark > 0.4 then kind = "+acontece" d.press("Slot2") end
			if s == "doors" and pronta() then
				-- foge dos acontecimentos: mede-se luta com luta
				local list, k = last("doors").m.doors, 1
				for i, x in list do if x.kind ~= "event" then k = i break end end
				d.press("Slot" .. k)
			end
			if lutando() and b().id ~= (e and e.m.battleId) then break end
			run(1 / 30)
		end
		local st = last("CombatStarted")
		local total = st.at + 0.5 - t0 - think -- ele pousa 0,5 s depois
		local key = (prize or "-") .. kind
		by[key] = by[key] or {} table.insert(by[key], total)
		print(("  andar %d  %-16s %.2f s   %s"):format(n, key, total, table.concat(parts, "  ")))
		errs()
	end
	for k, l in by do local m = 0 for _, v in l do m = math.max(m, v) end print(("  TEMPO %-18s pior %.2f s em %d"):format(k, m, #l)) if not k:find("+", 1, true) then check("tempo morto de " .. k, m - 0.5 <= 4.01, m) end end
end
-- ===== dez descidas seguidas =====
function C.sobra()
	novo({})
	local function conta()
		local n, w, t = 0, 0, {}
		for _, g in d.pg:GetChildren() do t[g.Name] = (t[g.Name] or 0) + 1 end
		for _ in d.pg:GetDescendants() do n += 1 end
		local top = {}
		for _, x in d.ws:GetChildren() do top[x.Name] = (top[x.Name] or 0) + 1 end
		for _, x in d.ws:GetChildren() do if x.Name == "PixelFx" then top.PixelFx = nil continue end local c = 0 for _ in x:GetDescendants() do c += 1 end top["dentro de " .. x.Name] = (top["dentro de " .. x.Name] or 0) + c w += 1 + c end
		return { pg = n, ws = w, names = t, top = top, conns = K.conns and K.conns() }
	end
	local base
	for i = 1, 10 do
		pula() untilOk(lutando, 12) run(0.6) vence() sobe() fecha() limpo("volta " .. i)
		if i == 2 then base = conta() end
	end
	local z = conta()
	print(("  PlayerGui %d -> %d   workspace %d -> %d"):format(base.pg, z.pg, base.ws, z.ws))
	for k, v in z.names do if v > (base.names[k] or 0) then check("tela que se acumula", false, k .. " " .. v) end end
	for k, v in z.top do if v > (base.top[k] or 0) then check("peça que se acumula", false, k .. " " .. v .. " antes " .. (base.top[k] or 0)) end end
	check("PlayerGui do mesmo tamanho", z.pg <= base.pg + 12, z.pg - base.pg) check("workspace do mesmo tamanho", z.ws <= base.ws + 20, z.ws - base.ws)
	errs()
end
-- ===== a chave cai em cada cena =====
function C.chave()
	local ate = {
		queda = { nil, function() run(0.5) end },
		["bolo voando"] = { nil, function() untilOk(lutando, 12) vence() untilOk(function() return now() == "clear" end, 5) run(0.3) end },
		lembranca = { nil, function() untilOk(lutando, 12) vence() untilOk(function() return G("Keepsakes") ~= nil end, 5) run(0.3) end },
		["carta voando"] = { nil, function() untilOk(lutando, 12) vence() untilOk(function() return G("Keepsakes") ~= nil end, 5) run(0.8) d.press("Slot1") run(0.2) end },
		patamar = { { from = 5, door = "seal" }, function() untilOk(lutando, 12) vence() untilOk(function() return now() == "land" end, 9) run(0.5) end },
		mergulho = { { from = 2, door = "seal" }, function() untilOk(lutando, 12) vence() untilOk(pronta, 9) d.press("Slot1") run(0.5) end },
		acontece = { { from = 3, event = "chest" }, function() untilOk(function() return now() == "event" end, 9) run(0.3) end },
		luta = { nil, function() untilOk(lutando, 12) run(1) end },
		["depois do acontecido"] = { { from = 3, event = "fisher" }, function() untilOk(function() return now() == "event" end, 9) run(0.3) d.press("Slot1") run(0.6) end },
	}
	for name, e in ate do
		caso = "chave, " .. name
		novo({}) pula(e[1]) e[2]() errs()
		X.flags.set("Well", false)
		if name == "queda" then run(3) check("acabou na queda: sem painel de andar 0", G("WellOver") == nil) limpo(caso) errs() continue end
		check("o painel", untilOk(function() return Well.peek().over ~= nil end, 4)) run(1.5)
		local g = G("WellOver")
		check("só o painel", G("WellRoom") == nil and G("WellPick") == nil and G("Keepsakes") == nil and G("WellDive") == nil and G("WellFall") == nil)
		run(1.5) d.press("Cancel") run(1.4) limpo(caso) errs()
	end
end
-- ===== em grupo: quem já escolheu a Lembrança espera os outros =====
function C.espera()
	novo({ people = 3 })
	pula() untilOk(lutando, 14) run(0.6) vence()
	untilOk(function() return now() == "pick" and G("Keepsakes") ~= nil end, 8) run(0.9)
	d.press("Slot1") run(2.2)
	check("a carta já voou e a tela espera", now() == "pick" and G("Keepsakes") == nil)
	local g = G("WellPick")
	local r = acha(g, "Relogio")
	local function lido() for _, l in r and r:GetChildren() or {} do if l.ClassName == "TextLabel" then return l.Text end end return nil end
	local t1 = lido() run(3) local t2 = lido()
	check("o relógio continua andando", t1 ~= t2, tostring(t1) .. " " .. tostring(t2))
	local dito = false for _, l in g and g:GetDescendants() or {} do if l.ClassName == "TextLabel" and l.Visible and l.Text:lower():find("esper") then dito = true end end
	check("a tela diz o que se espera", dito)
	outros() run(1.2) check("e as portas vêm", untilOk(pronta, 4))
	errs()
end
-- ===== controle: o painel do fim obedece ao botão em que o foco está =====
function C.controle()
	novo({})
	d.GS.SelectedObject = nil
	pula({ from = 5, door = "seal" }) untilOk(lutando, 12) vence() untilOk(function() return now() == "land" end, 9) run(0.2)
	local p = acha(G("WellLand"), "Passar") check("a moldura do controle não abraça a tela inteira", p and p.Selectable == false)
	sobe() untilOk(function() return Well.peek().over ~= nil end, 9) run(3)
	local v = acha(G("WellOver"), "Voltar")
	d.GS.SelectedObject = v d.press("Confirm") d.click(v) d.GS.SelectedObject = nil run(1)
	check("Voltar é voltar", #backs == 1 and not backs[1].data.again, backs[1] and tostring(backs[1].data.again))
	errs()
end
-- ===== "Menos clarão" e "Menos efeitos" na praça =====
function C.calmo()
	novo({ set = { reducedFlash = true, lowFx = true }, people = 2 })
	d.mods.PartyService.group = function(pl) return { pl } end -- a outra pessoa desce sozinha
	run(2)
	local v = Praca.peek().view check("o poço aceso", v and v.open)
	d.all[2]:SetAttribute("InWell", 3) run(1)
	local lo, hi, flips, was, dir = math.huge, 0, 0, nil, 0
	for _ = 1, 120 do run(1 / 30) local x = v.light.Brightness lo, hi = math.min(lo, x), math.max(hi, x) if was then local s = math.sign(x - was) if s ~= 0 and s ~= dir then flips += 1 dir = s end end was = x end
	check("a luz não pisca", flips <= 6 and hi - lo < 0.7, ("%d viradas, %.2f a %.2f"):format(flips, lo, hi))
	d.all[2]:SetAttribute("InWell", nil)
	pula() untilOk(lutando, 12) run(1) vence() sobe() fecha() limpo("calmo") errs()
end
-- ===== o corpo novo em cada hora =====
function C.corpo()
	local function troca()
		local old = me.Character
		if old then old:Destroy() end
		me.Character = nil run(0.4)
		me.Character = X.body(V3.new(0, 3, 20)) me.CharacterAdded:Fire(me.Character) run(0.4)
	end
	for _, e in { { "na queda", nil, function() run(0.5) troca() untilOk(lutando, 14) end }, { "na luta", nil, function() untilOk(lutando, 12) run(0.5) troca() end }, { "nas portas", { from = 2, door = "seal" }, function() untilOk(lutando, 12) vence() untilOk(pronta, 9) troca() d.press("Slot1") run(3) untilOk(lutando, 12) end } } do
		caso = "corpo, " .. e[1]
		novo({}) pula(e[2]) e[3]()
		check("a luta segue", lutando())
		local r = me.Character:FindFirstChild("HumanoidRootPart")
		check("o corpo está na arena", (r.CFrame.Position - P().view.center).Magnitude < 40, tostring(r.CFrame.Position))
		vence() sobe() fecha() limpo(caso) errs()
	end
end
-- ===== chega com gente lá embaixo; quatro descem ao mesmo tempo; o Pavio de cada um na borda =====
function C.chega()
	novo({ people = 5 })
	d.mods.PartyService.group = function(pl) return { pl } end
	for i = 2, 5 do d.G.handlers.WellAct(d.all[i], { what = "jump" }) end
	run(0.5) local n = 0 for _ in Praca.peek().hidden do n += 1 end check("os quatro pulam à vista", n >= 1, n)
	run(6)
	local k = 0 for _ in Praca.peek().waiters do k += 1 end check("um Pavio para cada", k == 4, k)
	check("ninguém ficou invisível", next(Praca.peek().hidden) == nil)
	check("a placa conta quem está lá", Praca.peek().score.live ~= nil)
	X.flags.set("Well", false) run(5) k = 0 for _ in Praca.peek().waiters do k += 1 end check("todos voltaram", k == 0, k) errs()
end
-- ===== os lugares fundos, com o servidor de verdade: Guardião de 10, 15, 20 e o eco de Chefe =====
function C.fundo()
	for _, n in { 9, 14, 19, 24 } do
		caso = "fundo " .. n
		novo({}) pula({ from = n + 1 }) if not check("a luta abriu", untilOk(lutando, 14)) then errs() continue end
		run(4) check("a tela está limpa na luta", G("WellFloor") == nil and G("WellDive") == nil and now() == nil)
		vence() errs() check("o patamar", untilOk(function() return now() == "land" end, 12), now())
		sobe() fecha() limpo(caso) errs()
	end
end
for _, n in { "tempo", "sobra", "chave", "espera", "controle", "calmo", "corpo", "chega", "fundo" } do
	if only and only ~= n then continue end
	caso = n
	local antes = bad
	xpcall(C[n], function(e) bad += 1 print("PAROU  " .. caso .. "  " .. tostring(e) .. "\n" .. debug.traceback()) end)
	print(("  [%s] %d falhas"):format(n, bad - antes))
end
print(("G5_revisao: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
