--!nocheck
-- Entrar e assistir de verdade, com o servidor inteiro: a marca no mapa, o botão, o pedido, a resposta e o fim.
local process = require("@lune/process")
local X = require("./telas")
local K, W, L = X.K, X.W, X.L
local V3 = require("@lune/roblox").Vector3
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
math.randomseed(5)
local d = X.new({ players = { { level = 5, deck = { "brasinha" }, locale = "pt-br", tutorialDone = true }, { level = 5, deck = { "gotinha" }, locale = "pt-br", tutorialDone = true }, { level = 5, deck = { "pluma" }, locale = "pt-br", tutorialDone = true } }, fps = 30, lat = 0.05 })
local me, ana, bia = d.all[1], d.all[2], d.all[3]
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local heard = { [ana] = {}, [bia] = {} }
for pl, log in heard do pl.hear = function(n, x) table.insert(log, { n = n, d = x }) if n == "CombatStateUpdated" then pl.st = x end end end
local function last(pl, n) for i = #heard[pl], 1, -1 do if heard[pl][i].n == n then return heard[pl][i].d end end return nil end
wait(nil, 6)
local social = d.mods.BattleSocial
check("o servidor carregou as lutas à vista", social ~= nil and social.spots ~= nil)
-- Ana começa uma luta; eu chego perto e peço para entrar
local id, cr = next(d.mods.WorldSpawns.creatures())
for i, c in d.mods.WorldSpawns.creatures() do if not c.engaged and not c.boss then id, cr = i, c break end end
local at = cr.part and cr.part.Position or cr.pos
d.go(ana, at + V3.new(3, 2, 0)) wait(nil, 0.5)
d.mods.WorldSpawns.startEncounter({ ana }, id, false)
wait(function() return ana.attrs.InBattle ~= nil end, 5)
local spot
for _, s in social.spots() do spot = s end
check("a luta deixa uma marca no mapa", spot ~= nil)
if spot then
	check("a marca diz quem luta e contra quem", spot.part:GetAttribute("Users") == tostring(ana.UserId) and spot.prompt:GetAttribute("Pt") == "Pedir para entrar", spot.prompt:GetAttribute("Pt"))
	d.go(me, spot.part.Position + V3.new(4, 0, 0)) wait(nil, 0.6)
	spot.prompt.Triggered:Fire(me) wait(nil, 0.5)
	local ask = last(ana, "JoinAsk")
	check("quem começou recebe o pedido", ask ~= nil and ask.userId == me.UserId)
	d.G.handlers.JoinAnswer(ana, { userId = me.UserId, ok = true }) wait(nil, 1)
	check("aceitou: entrei na luta dela", me.attrs.InBattle ~= nil and me.attrs.InBattle == ana.attrs.InBattle, me.attrs.InBattle)
	-- a primeira rodada passa
	for _ = 1, 40 do
		local b = d.G.C.battleOf(ana)
		if not b or b.turn >= 2 then break end
		for _, pl in { ana, me } do local p = b.byUser[pl.UserId] if b.phase == "player" and p and not p.mainDone then d.G.handlers.CombatAction(pl, { action = "Wait", battleId = b.id }) end end
		wait(nil, 0.7)
	end
	local b = d.G.C.battleOf(ana)
	check("passou da 1ª rodada", b ~= nil and b.turn >= 2, b and b.turn)
	wait(nil, 0.5)
	check("depois disso o botão vira Assistir", spot.prompt:GetAttribute("Pt") == "Assistir" and spot.prompt.Enabled == true, spot.prompt:GetAttribute("Pt"))
	-- sem outra criatura por perto para puxar a Bia
	for i, c in table.clone(d.mods.WorldSpawns.creatures()) do if not c.engaged then d.mods.WorldSpawns.remove(i) end end
	d.go(bia, spot.part.Position + V3.new(-4, 0, 0)) wait(nil, 0.6)
	spot.prompt.Triggered:Fire(bia) wait(nil, 0.6)
	local st = last(bia, "CombatStarted")
	check("Bia assiste", st ~= nil and st.watch == true and bia.attrs.InBattle == nil)
	d.G.handlers.QuickMessage(ana, { i = 6 }) wait(nil, 0.3)
	local said for _, e in heard[bia] do if e.n == "CombatJuiceFeedback" and e.d.type == "say" then said = e.d end end
	check("aviso rápido chega em quem assiste", said ~= nil and said.i == 6)
	d.G.handlers.QuickMessage(ana, { i = 1 }) wait(nil, 0.2)
	local n = 0 for _, e in heard[bia] do if e.n == "CombatJuiceFeedback" and e.d.type == "say" then n += 1 end end
	check("um aviso a cada 2 s", n == 1, n)
	b.enemy.hp = 1
	for _ = 1, 30 do
		if not d.G.C.battleOf(ana) then break end
		for _, pl in { ana, me } do local p = b.byUser[pl.UserId] if b.phase == "player" and p and not p.mainDone and not p.downed then d.G.handlers.CombatAction(pl, { action = "Basic", battleId = b.id }) end end
		wait(nil, 0.7)
	end
	wait(nil, 1)
	check("acabou: a marca some", next(social.spots()) == nil)
	local e = last(bia, "CombatEnded")
	check("quem assistiu fica sabendo do fim", e ~= nil and e.watch == true and e.rewards == nil)
end
for _, e in K.errors do table.insert(bad, "ERRO " .. e.err .. "\n" .. tostring(e.tb)) end
for _, m in bad do print("FALHOU  " .. m) end
print(("entrar e assistir: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
