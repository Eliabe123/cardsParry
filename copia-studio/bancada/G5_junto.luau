--!nocheck
-- Obra G5: as três metades juntas. A praça (WellWorld), a tela da descida (WellController) e o servidor (WellService, CombatService, Arena) de verdade.
-- uso: G5_junto - [semente] [pessoas]
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx", "Lib/ArenaScene" } do table.insert(A.Real, x) end
local X, W, K, Tela = A.X, A.W, A.K, A.Tela
local V3 = require("@lune/roblox").Vector3
local mundo = require("./G3_mundo3d")
local out = process.args[1] if out == "-" then out = nil end
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end return cond end
local function run(s) W.run(function() return false end, s) end
local function untilOk(fn, secs) if fn() then return true end W.run(fn, secs) return fn() and true or false end
math.randomseed(tonumber(process.args[2]) or 7)
local people = tonumber(process.args[3]) or 1
local ps = {}
for i = 1, people do ps[i] = { level = 9, deck = { "gotinha", "bolha", "brasinha" }, past = "cacador" } end
local svc
local d = A.new({ players = ps, w = 666, h = 374, touch = false, plugins = { "WellService" } })
svc = d.mods.WellService
if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
local me = d.me
X.flags.set("Happenings", false) X.flags.set("Creatures", false) X.flags.set("Well", true)
for _, p in d.all do p.slot.tutorialDone, p.slot.firstCaptureDone, p.slot.lume = true, true, 1 p.slot.stats.bossWins = { boss1 = 1 } p.slot.keep.picks = 1 d.G.Data.push(p) d.go(p, V3.new(9, 3, 9)) end
local Well, Combat, Scene = d.mod.WellController, d.mod.CombatController, d.req(d.top.Lib.ArenaScene)
local Net = d.req(d.RS.Shared.NetClient)
local heard, backs = {}, {}
for _, p in { me } do
	local plain = p.hear
	p.hear = function(n, m) if p == me and (n == "Well" or n == "CombatStarted" or n == "CombatEnded") then table.insert(heard, { n = n, m = m, at = W.clock }) end plain(n, m) end
end
if people > 1 then d.mods.PartyService.group = function() return d.all end end
Well.onBack(function(how, data) table.insert(backs, { how = how, data = data }) end)
run(3)
local Real, HD = d.req(d.top.Lib.SpriteAnimator), d.req(d.top.Controllers.HD2D)
HD.appearanceOf = function(p) return p.slot.trainer.appearance end
for _, p in d.all do local r = HD.rig(p) local bb, an = Real.billboard(r.root, { kind = "trainer", appearance = p.slot.trainer.appearance }, 6.2, 0.1) r.root.Parent = d.ws bb.Parent = r.root r.anim = an end
local function last(s) for i = #heard, 1, -1 do local h = heard[i] if h.n == s or h.n == "Well" and h.m.s == s then return h end end return nil end
local shots = 0
local function foto(name) if out then shots += 1 Tela.layout(d) A.save(d, ("%s/%02d_%s.html"):format(out, shots, name), mundo(Tela, d)) end end
local function P() return Combat.peek() end
local function b() return d.G.C.battleOf(me) end
-- a peça de mentira não tira Position do CFrame: sem isto o centro da arena seria a origem
for _, x in d.ws:GetDescendants() do if x.Name == "Floor" and x.CFrame then x.Position = x.CFrame.Position end end
local function errs(w) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. w .. " " .. e) end table.clear(K.errors) table.clear(d.warns) end
local function luta(how)
	local id = b() and b().id
	for _ = 1, 12 do
		local q = b()
		if not q or q.done or q.id ~= id then return end
		untilOk(function() return q.done or P().mode == "player" and P().state and not P().state.you.mainDone and q.phase == "player" end, 40)
		if q.done then return end
		run(0.3)
		if how == "win" then q.enemy.hp, q.enemy.shield = 1, 0 if q.tw and q.tw.pair then for _, e in q.tw.pair do e.hp = math.min(e.hp, 1) end end
		else for _, p in q.participants do p.hp, p.shield = 1, 0 end q.enemy.hit = 99999 end
		for i = 2, #d.all do d.G.handlers.CombatAction(d.all[i], { action = "Basic", battleId = q.id }) end
		d.press("Attack")
		local t = q.turn
		untilOk(function() return q.done or q.turn > t end, 40)
	end
end
local Praca = d.mod.WellWorld
local function filme() return Praca.peek().film end
-- pelo botão da praça: some o botão, a queda segura a tela, e a cortina da luta solta tudo
local function pula(vez)
	check(vez .. ": o botão do poço", untilOk(function() local v = Praca.peek().view return v ~= nil and v.open == true and v.post ~= nil end, 25))
	local v = Praca.peek().view
	if not v or not v.post then return false end
	v.post:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(d.lp)
	if not check(vez .. ": pulou", untilOk(function() return last("jump") ~= nil end, 9)) then return false end
	check(vez .. ": o filme da queda", untilOk(function() return filme() ~= nil end, 0.6)) foto("queda_a") run(1.2) foto("queda_b")
	check(vez .. ": sem buraco entre a queda e a luta", (function()
		local hole = 0
		untilOk(function() if P().active then return true end if filme() == nil and d.lp:GetAttribute("Arena") == nil then hole += 1 end return false end, 6)
		return hole == 0
	end)())
	check(vez .. ": a luta abriu e a queda soltou a tela", P().active and filme() == nil and d.pg:FindFirstChild("WellFall") == nil and d.lp:GetAttribute("Cinema") == nil)
	return true
end
-- a descida conta para a próxima Lembrança do mapa: quando ela acende, a escolha abre na borda, depois do filme da volta
local mesas = 0
local function mesa()
	if #me.slot.keep.offer == 0 then return end
	if not check("a Lembrança acesa lá embaixo abre a escolha na borda", untilOk(function() return d.pg:FindFirstChild("Keepsakes") ~= nil end, 8)) then return end
	mesas += 1 foto("lembranca") run(0.6) d.press("Slot1")
	check("e a escolha fecha", untilOk(function() return d.pg:FindFirstChild("Keepsakes") == nil and #me.slot.keep.offer == 0 end, 4)) run(0.5)
end
local function descida(ate, fim, botao)
	table.clear(heard)
	for _, p in d.all do d.go(p, V3.new(9, 3, 9)) end run(0.5)
	if botao then
		if not pula(botao) then return end
	else
		Net.fire("WellAct", { what = "jump" })
		if not check("pulou", untilOk(function() return last("jump") ~= nil end, 9)) then return end
		check("a 1ª luta abre", untilOk(function() return P().active end, 5))
	end
	while true do
		local n = me:GetAttribute("InWell")
		if P().active and b() and not b().done then
			run(1.5) check("a luta do andar " .. n .. " na tela", P().active and not Combat.wellHolding() and d.pg:FindFirstChild("WellDive") == nil) foto("andar_" .. n)
			if n >= ate and fim == "cai" then
				luta("lose") check("o painel da queda", untilOk(function() return Well.peek().over ~= nil end, 6)) run(4) foto("caiu") break
			end
			luta("win")
			local e = last("CombatEnded") check("fim com well", e and e.m.well == true) 
		end
		local tEnd = W.clock
		-- até a próxima luta, respondendo ao que aparecer
		local chose, went, seen = 0, nil, nil -- went = a porta foi escolhida; seen = a luta nova apareceu na tela (o turno vem depois da entrada dela)
		local done = untilOk(function()
			local s = Well.peek().now
			if Well.peek().over then return true end
			if s and s.s == "pick" and d.pg:FindFirstChild("Keepsakes") and W.clock - chose > 1.2 then chose = W.clock d.press("Slot1") for i = 2, #d.all do local run_ = svc.live(d.all[i]) for _, m in run_.crew do if m.pl == d.all[i] and m.offer then d.G.handlers.WellAct(d.all[i], { what = "pick", id = m.offer[1] }) end end end end
			if s and s.s == "event" and W.clock - chose > 1.2 then foto("acontece_" .. n) chose = W.clock d.press("Slot" .. math.random(2)) end
			if s and s.s == "doors" and W.clock - chose > 1.5 and s.gui then
				local k = me:GetAttribute("InWell")
				if #last("doors").m.doors > 0 then
					local chefe = tonumber(last("doors").m.leader)
					if chefe and chefe ~= me.UserId then
						chose = W.clock
						for _, o in d.all do if o.UserId == chefe then d.G.handlers.WellAct(o, if k >= ate and fim == "corda" then { what = "rope" } else { what = "door", i = 1 }) end end
						run(0.02) if last("go") and last("go").at > tEnd then went = last("go").at end
					elseif k >= ate and fim == "corda" then chose = W.clock foto("corda") d.press("Aim") run(0.3) d.press("Aim")
					else chose = W.clock d.press("Slot1") run(0.02) if last("go") and last("go").at > tEnd then went = last("go").at end end
				end
			end
			if not went and last("go") and last("go").at > tEnd then went = last("go").at end
			local up = b() ~= nil and not b().done and P().active and not Combat.wellHolding() and b().id == P().battleId
			if up and not seen then seen = W.clock end
			return up and P().state ~= nil
		end, 90)
		if not check("a descida segue depois do andar " .. n, done, Well.peek().now and Well.peek().now.s) then break end
		if Well.peek().over then break end
		-- o baú que solta uma Elite abre a luta depois da conversa: não é da porta à luta
		if went then for _, h in heard do if h.n == "Well" and h.m.s == "event" and h.at >= went then went = nil break end end end
		if went and seen then check("da porta à luta em menos de 1,6 s", seen - went < 1.6 or me:GetAttribute("InWell") ~= n + 1, seen - went) end
		if me:GetAttribute("InWell") > ate + 3 then break end
	end
	if fim == "corda" then check("o painel da corda", untilOk(function() return Well.peek().over ~= nil end, 4)) run(4) foto("corda_fim") end
	local o = last("over") check("over chegou", o ~= nil) if o then local t = "" for k, v in o.m do t ..= k .. "=" .. (if type(v) == "table" then "{}" else tostring(v)) .. " " end print("  " .. t) end
	check("o corpo voltou à borda, solto", (function() local r = me.Character.HumanoidRootPart return (r.Position - V3.new(9, 3, 3)).Magnitude < 14 and r.Anchored == false end)())
	d.press("Cancel")
	if botao then
		check(botao .. ": o painel fechou e a volta entra na praça", untilOk(function() return filme() ~= nil and filme().kind == "back" end, 3)) foto("volta")
		check(botao .. ": a volta acaba e solta", untilOk(function() return filme() == nil and #Praca.peek().shows == 0 and next(Praca.peek().hidden) == nil and d.lp:GetAttribute("Cinema") == nil end, 12))
	end
	run(1.4)
	check("tudo limpo", P().active == false and Scene.well() == false and me:GetAttribute("InWell") == nil and me:GetAttribute("InBattle") == nil and me:GetAttribute("Arena") == nil and Well.peek().over == nil and Well.peek().now == nil)
	for _, n in { "WellRoom", "WellClear", "WellLand", "WellEvent", "WellPick", "WellOver", "WellFloor", "WellShout", "WellDive" } do check("nada de " .. n, d.pg:FindFirstChild(n) == nil) end
end
xpcall(function()
	descida(7, "corda", "corda") mesa() errs("corda")
	check("sete andares acenderam uma Lembrança do mapa", mesas == 1 and #me.slot.keep.have == 1, #me.slot.keep.have)
	descida(2, "cai", "queda") mesa() errs("cai")
	-- a pessoa sai da aventura no meio da escolha
	table.clear(heard) d.go(me, V3.new(9, 3, 9)) run(0.5) for _, p in d.all do d.go(p, V3.new(9, 3, 9)) end Net.fire("WellAct", { what = "jump" }) untilOk(function() return P().active and b() ~= nil end, 14) run(1) luta("win")
	untilOk(function() return Well.peek().now ~= nil and (Well.peek().now.s == "pick" or Well.peek().now.s == "doors") end, 10) run(1)
	X.flags.set("Well", false) check("chave desligada: painel", untilOk(function() return Well.peek().over ~= nil end, 3)) run(3) d.press("Cancel") run(1.5) mesa()
	check("chave desligada: solto", P().active == false and me:GetAttribute("InWell") == nil and me:GetAttribute("Dialog") == nil) errs("chave")
	check("a Vila ouviu as três voltas", #backs == 3, #backs)
end, function(e) bad += 1 print("PAROU " .. tostring(e) .. "\n" .. debug.traceback()) end)
errs("fim")
print(("G5_junto: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
