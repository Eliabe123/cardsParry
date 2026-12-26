--!nocheck
-- Revisao R2: o painel do objetivo. Todo texto que ele pode mostrar, em toda etapa da aventura, cabe com a fonte de verdade nas duas linguas,
-- aponta para um lugar (menos quando so falta nivel e ninguem tem pedido) e nunca fica vazio.
local X = require("./telas")
local F = require("./fonte")
local V3 = require("@lune/roblox").Vector3
local MED, BOLD = F.load("Montserrat-Medium.ttf"), F.load("Montserrat-Bold.ttf")
local LINHAS = 3 -- linhas que o painel mostra
local d = X.new({ noIntro = true, players = { { level = 1, past = "cacador" } } })
X.W.run(function() return false end, 2)
local H = d.mod.WorldHud
local Story, Text = d.req(d.RS.Shared.Configs.Story), d.req(d.RS.Shared.Configs.Text)
local me = d.all[1]
local s = me.slot
local bad, n, seen, longest = 0, 0, {}, 0
local function lines(font, text, size, width)
	local x, l = 0, 1
	for i, word in text:split(" ") do
		local w, sp = F.em(font, word) * size, if i > 1 then F.em(font, " ") * size else 0
		if x > 0 and x + sp + w > width then l += 1 x = w else x += sp + w end
	end
	return l
end
local function look(where, mayWait)
	for _, lang in { "pt", "en" } do
		Text.lang = lang
		local a, b, g = H.goal(s, V3.new(0, 3, 30))
		n += 1
		local k = tostring(a) .. "|" .. tostring(b)
		if not a or a == "" or not b or b == "" then bad += 1 print("  FALHOU: objetivo vazio em " .. where) continue end
		if not g and not mayWait and not seen[k] then print("  sem seta: " .. a .. " / " .. b) end
		if seen[k] then continue end
		seen[k] = true
		local l = lines(MED, b .. (if g then "  ·  999 m" else ""), 12, 152)
		longest = math.max(longest, l)
		if l > LINHAS then bad += 1 print(("  FALHOU: %d linhas: %s"):format(l, b)) end
		if F.em(BOLD, a) * 11 > 150 then -- a letra desce de 13 até 11 antes de cortar
			 bad += 1 print("  FALHOU: titulo cortado: " .. a) end
	end
	Text.lang = "pt"
end
for level = 1, 26 do
	s.trainer.level = level
	for boss = 0, 3 do
		s.stats.bossWins = {} for i = 1, boss do s.stats.bossWins["boss" .. i] = 1 end s.lume = boss -- as chamas já estão no Lume
		for done = 0, 3 do
			s.contracts = {} s.friendship = {}
			for i = 1, done do s.contracts[Story.Order[i]] = { state = "done", clues = {}, ending = "talk" } end
			look("nivel " .. level)
			for npc in Story.Npcs do s.friendship[npc] = { points = 9, claimed = 3, lastTalk = 0 } end look("todos amigos, nivel " .. level) s.friendship = {}
			local cid = Story.Order[done + 1]
			if cid then for _, st in { "active", "ready", "rolling", "hunt" } do s.contracts[cid] = { state = st, clues = {} } look(st) end s.contracts[cid] = nil end
			for npc, c in Story.Npcs do for q = 1, #c.quests do
				s.friendship = { [npc] = { points = 0, claimed = q - 1, lastTalk = 0, quest = { n = 0 } } }
				look("pedido de " .. npc)
				s.friendship[npc].quest = { n = 99, at = os.time() } look("pedido cumprido de " .. npc)
			end end
		end
	end
end
-- a seta de cada pedido leva a um lugar onde ele se cumpre
do
	local W = d.WorldCfg
	local function is(c, m, info) n += 1 if not c then bad += 1 print("  FALHOU: " .. m .. "  |  " .. tostring(info)) end end
	local function ask(npc, q, from)
		s.contracts = { lagoa = { state = "done", clues = {}, ending = "talk" }, vento = { state = "done", clues = {}, ending = "talk" }, ruina = { state = "done", clues = {}, ending = "talk" } }
		s.friendship = { [npc] = { points = 0, claimed = q - 1, lastTalk = 0, quest = { n = 0, base = s.stats.parries or 0 } } }
		local _, _, g = H.goal(s, from or V3.new(0, 3, 30)) return g
	end
	local zone = {} for _, z in W.Zones do zone[z.id] = z.center end
	is(ask("mara", 3) == zone.pond, "Bolha: a Lagoa", ask("mara", 3))
	is(ask("mara", 3, zone.pond + V3.new(20, 3, 0)) == nil, "ja na Lagoa: sem seta")
	is(ask("brasa", 1) == zone.ruins_fire, "criaturas de Fogo: as Ruinas", ask("brasa", 1))
	is(ask("mara", 2) == W.Fires.village.pos, "Cha: a fogueira", ask("mara", 2))
	is(ask("brasa", 2) == zone.ruins_fire, "Forjao: as Ruinas", ask("brasa", 2))
	s.cards.zz = { species = "forjao" }
	is(ask("brasa", 2) == W.Fires.village.pos, "ja tem o Forjao: a fogueira, para por no deck", ask("brasa", 2))
	s.cards.zz = nil
	is(ask("tito", 3) ~= nil and ask("tito", 2) ~= nil, "Elites e o morro de noite tem seta")
end
print(("R2_objetivo: %d conferidos, %d textos, no maximo %d linhas, %d falhas"):format(n, 0 + (function() local c = 0 for _ in seen do c += 1 end return c end)(), longest, bad))
if bad > 0 then require("@lune/process").exit(1) end
