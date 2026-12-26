--!nocheck
-- Revisao R2: a historia na tela de verdade (conversa, votacao, dado, cena, epilogo, consequencia tardia, encontro da estrada) interrompida
-- de todo jeito: morrer, renascer, luta puxada pelo amigo, amigo saindo do jogo, trocar de aventura, andar para longe, morador que sai do
-- aparelho, menu. No fim: camera da pessoa, avisos ligados, Menu a vista, e a conversa com o morador abre de novo.
-- uso: lune run R2_historia [primeira semente] [ultima]
local X = require("./telas")
local K, W, L = X.K, X.W, X.L
local V3 = require("@lune/roblox").Vector3
local args = require("@lune/process").args
local dev = K.device
K.device = function(G, pl, all, o) o.over["Controllers/Consequences"] = nil return dev(G, pl, all, o) end
local ok, bad, seen = 0, 0, {}
local function run(s) W.run(function() return false end, s) end
local function pick(t) return t[math.random(1, #t)] end
local C, N = { "lagoa", "vento", "ruina" }, { "mara", "tito", "brasa" }
for seed = tonumber(args[1]) or 1, tonumber(args[2]) or 24 do
	math.randomseed(seed * 911)
	local n = (seed - 1) % 4 + 1
	local ps = {} for i = 1, n do ps[i] = { level = 8, deck = { "brasinha", "bolha" }, past = "cacador", locale = pick({ "pt-br", "en-us" }) } end
	local d = X.new({ noIntro = true, players = ps, touch = seed % 2 == 0 })
	local me = d.all[1]
	local trail = {}
	local function log(s) table.insert(trail, ("%.0f %s"):format(W.clock, s)) if #trail > 26 then table.remove(trail, 1) end end
	local function is(c, m, info) if c then ok += 1 else bad += 1 print(("  FALHOU semente %d: %s%s"):format(seed, m, info and ("  |  " .. tostring(info)) or "")) if bad < 6 then print("      " .. table.concat(trail, " > ")) end end end
	K.spawn(d.req(d.top.Controllers.Consequences).start)
	local function calm() for _, c in d.mods.WorldSpawns.creatures() do c.aggro = false if c.state == "chase" then c.state = "wander" end end W.delay(0.05, calm) end
	calm()
	run(2)
	local spots = {} for _, p in d.CS:GetTagged("NpcSpot") do spots[p:GetAttribute("NpcId")] = p end
	local function near(pl, id) local p = spots[id].Position d.go(pl, V3.new(p.X + 4, 3, p.Z)) end
	-- os amigos votam e aceitam convite
	for i = 2, n do d.all[i].hear = function(m, x)
		if m == "PartyInvited" then W.delay(0.5, function() d.G.handlers.PartyAccept(d.all[i], true) end) end
		if m == "StoryVote" or m == "StoryVoteOpen" then W.delay(math.random() * 5, function() d.G.handlers.StoryVote(d.all[i], { contract = x.contract, opt = pick({ "fight", "talk", "capture" }) }) end) end
	end end
	for i = 2, n do d.G.handlers.PartyInvite(me, { userId = d.all[i].UserId }) run(1) end
	local function gui(b) while b and b.ClassName ~= "ScreenGui" do b = b.Parent end return b and b.Name end
	for _ = 1, 170 do
		local r = math.random()
		local fight = me.attrs.InBattle ~= nil
		if fight and math.random() < 0.6 then local b = d.G.C.battleOf(me) if b then b.enemy.hp = 1 d.G.handlers.CombatAction(me, { action = "Basic", battleId = b.id }) end end
		if r < 0.14 then
			local i = math.random(1, 3) local cid = C[i] local st = me.slot.contracts[cid]
			if not fight and me.Character then
				for _, p in d.all do if p.Parent and p.Character and not p.attrs.InBattle and p.slot and (not p.slot.contracts[cid] or p.slot.contracts[cid].state == "active") and (p == me or math.random() < 0.8) then p.slot.contracts[cid] = { state = "ready", clues = { ["1"] = true, ["2"] = true, ["3"] = true } } near(p, N[i]) d.G.Data.push(p) end end
				log("pronto " .. cid)
			end
		elseif r < 0.32 then
			if me.Character and not fight and me.attrs.Dialog == nil then if math.random() < 0.6 then near(me, pick(N)) end run(0.5) end
			local x = nil for p in d.shown do if p.Parent and p.Parent:GetAttribute("NpcId") then x = p end end
			if x and d.trigger(x) then log("fala " .. x.Parent:GetAttribute("NpcId")) end
		elseif r < 0.66 then
			local bs = d.buttons(function(b) local g = gui(b) return g == "Story" or g == "Cutscene" or g == "Vote" end)
			if #bs > 0 then local b = pick(bs) log("toca " .. d.textOf(b):gsub("\n", " "):sub(1, 24)) seen[gui(b)] = (seen[gui(b)] or 0) + 1 d.click(b) end
		elseif r < 0.72 and me.Character and not fight then
			log("morre") local old = me.Character me.Character = nil old:Destroy() run(math.random() * 1.5)
			me.Character = X.body(V3.new(-4, 3, 12)) me.CharacterAdded:Fire(me.Character)
		elseif r < 0.76 and me.Character and not fight then log("vai para longe") d.go(me, V3.new(math.random(-60, 60), 3, math.random(-60, 60)))
		elseif r < 0.80 and n > 1 and d.all[2].Parent and not d.all[2].attrs.InBattle then
			local g = d.mods.PartyService.group(d.all[2]) local ids = {} for id, cr in d.mods.WorldSpawns.creatures() do if not cr.engaged then table.insert(ids, id) end end
			if #ids > 0 then d.mods.WorldSpawns.startEncounter(g, pick(ids), false) log("amigo puxa luta de " .. #g) end
		elseif r < 0.84 then
			local id = pick(N) local p, home = spots[id], spots[id].Parent
			if home then log("sai do aparelho: " .. id) p.Parent = nil d.CS:GetInstanceRemovedSignal("NpcSpot"):Fire(p) W.delay(1 + math.random() * 5, function() p.Parent = home d.CS:GetInstanceAddedSignal("NpcSpot"):Fire(p) end) end
		elseif r < 0.88 then log("tecla Menu") d.press("Menu") W.delay(0.5 + math.random() * 3, function() if me.attrs.MenuOpen then d.press("Menu") end end)
		elseif r < 0.92 then
			local done = {} for _, cid in C do local st = me.slot.contracts[cid] if st and st.state == "done" and not st.lateShown then table.insert(done, st) end end
			if #done > 0 then pick(done).doneAt = os.time() - 1e6 log("consequencia vence") end
		elseif r < 0.94 then log("recomeca contratos") for _, cid in C do local st = me.slot.contracts[cid] if st and st.state == "done" then me.slot.contracts[cid] = nil end end d.G.Data.push(me)
		elseif r < 0.955 and n > 2 and d.all[n].Parent and not d.all[n].attrs.InBattle then
			log("amigo sai do jogo") local p = d.all[n] if d.G.Leave then d.G.Leave(p) end p.Parent = nil
		elseif r < 0.97 then d.RS:SetAttribute("Clock", pick({ 2, 10, 20 })) end
		run(0.1 + math.random() ^ 2 * 3)
	end
	if args[3] then print(table.concat(trail, " > ")) end
	log("== agora so quer sair")
	local function state()
		local t = {}
		for _, a in { "InBattle", "Arena", "Dialog", "MenuOpen", "Cinema", "Telling" } do if me.attrs[a] ~= nil then table.insert(t, a) end end
		if d.cam.CameraType.Name ~= "Custom" then table.insert(t, "camera " .. d.cam.CameraType.Name) end
		if not d.PPS.Enabled then table.insert(t, "avisos desligados") end
		return t
	end
	local clear = 0
	for _ = 1, 110 do
		local b = d.G.C.battleOf(me)
		if b then b.enemy.hp = 1 d.G.handlers.CombatAction(me, { action = "Basic", battleId = b.id }) end
		local x = d.choice() or d.findBtn("^Escolher$") or d.findBtn("^Choose$") or d.findBtn("^Continuar") or d.findBtn("^Continue") or d.findBtn("^Voltar$") or d.findBtn("^Back$") or d.findBtn("^Sair") or d.findBtn("^Leave") or d.findBtn("^Pular") or d.findBtn("^Skip") or d.findBtn("^X$")
		if x then d.click(x) end
		run(1)
		clear = if #state() == 0 then clear + 1 else 0
		if clear >= 4 then break end
	end
	is(clear >= 4, "volta ao mapa sozinho", table.concat(state(), " + "))
	-- e a conversa abre outra vez com cada morador
	if clear >= 4 then for _, id in N do
		if d.G.C.battleOf(me) then break end
		if not spots[id].Parent then run(7) end
		near(me, id) run(1.5)
		-- a consequência tardia pode começar a ser contada bem agora: a conversa espera por ela, e o teste também
		for _ = 1, 40 do if #state() == 0 then break end run(1) end
		local got = d.trigger(spots[id]:FindFirstChildOfClass("ProximityPrompt")) run(1.5)
		is(got and me.attrs.Dialog ~= nil, "falar com " .. id .. " abre a conversa", ("aviso %s, morador no mapa %s, avisos %s, a %.0f passos"):format(tostring(got), tostring(spots[id].Parent ~= nil), tostring(d.PPS.Enabled), me.Character and (d.root(me).Position - spots[id].Position).Magnitude or -1))
		local x = d.findBtn("^Sair") or d.findBtn("^Leave") if x then d.click(x) end run(2)
		-- voto ou dado pode ter comecado: espera
		W.run(function() return #state() == 0 end, 90)
		is(#state() == 0, "e depois de " .. id .. " volta ao mapa", table.concat(state(), " + "))
	end end
	is(#K.errors == 0, "sem erro", K.errors[1] and (tostring(K.errors[1].err) .. "\n" .. K.errors[1].tb))
end
for k, v in seen do print("   toques em " .. k, v) end
print(("R2_historia: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
