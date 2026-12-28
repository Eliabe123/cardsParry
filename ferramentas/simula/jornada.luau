--!nocheck
-- Uma pessoa joga do nível 1 até vencer o último Chefe (e segue até o 20). Mede lutas, horas, derrotas, cartas e ouro.
-- uso: lune run jornada <pessoas> <perfil>
-- CAPITULOS=antes|agora: segue a Jornada (contratos, passos, 2 cartazes e 2 favores por capítulo) sem ou com os passos próprios (chave Steps), e no fim conta
-- as lutas entre um Chefe e o outro e o nível em que a pessoa chega a cada um. Precisa de uma cópia com a G4 em SIM. XPW=1,2,3,4 e XPP=x mudam o XP dos cartazes
-- (por chama) e multiplicam o dos passos, só nesta medida; CHEFES=n mede n lutas contra cada Chefe com o jogador típico no nível de chegada
-- NOVO=1: anota cada novidade (passo, cartaz, criatura nunca vista, Lembrança, talento, fase nova de Chefe...) e mostra os buracos maiores que 3 minutos na 1ª hora.
-- Acontecimentos do mapa ficam de fora: só tampariam buraco
-- POCO=0.6: com a 1ª chama acesa e nada mais na lista (falta nível, ou acabou de perder para o Chefe), 6 em 10 pessoas descem o Poço em vez de caçar criatura solta
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(tonumber(process.args[3]) or 3)
local N, pf = tonumber(process.args[1]) or 10, process.args[2] or "medio"
local hab, plano = L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto
local AJUDA, helped = tonumber(process.env.AJUDA or ""), 0
local ZONES = {
	{ lv = { 1, 3 }, cap = 10, sp = { gotinha = 5, maresia = 3, bolha = 2 } }, { lv = { 1, 3 }, cap = 10, sp = { pluma = 6 } },
	{ lv = { 2, 4 }, cap = 14, sp = { brasinha = 5, fagulha = 2, forjao = 3 } }, { lv = { 2, 4 }, cap = 14, sp = { zunido = 2, pedraio = 4, pilha = 2 } },
	{ lv = { 3, 6 }, cap = 20, sp = { cascalho = 4, raiz = 2, geodo = 2 } },
}
local SCALE = process.env.ESCALA ~= "0"
local WALK, FIRE, RESULT = 32, 25, 9 -- segundos andando até a próxima luta, na fogueira, e de entrada+resultado
local marks = {}
local function mark(k, h, f) marks[k] = marks[k] or { h = 0, f = 0, n = 0, all = {} } local m = marks[k] m.h += h m.f += f m.n += 1 table.insert(m.all, h) end
local tot = { cards = 0, gold = 0, losses = 0, mobLoss = 0 }
local function wpick(t) local s = 0 for _, w in t do s += w end local r = math.random(1, s) for k, w in t do r -= w if r <= 0 then return k end end end
-- monta o melhor deck que cabe: primeiro o Sync e a raridade, com sinergia de elemento/classe
local function build(slot, enemyEl)
	local lim = G.CM.deckCostLimit(slot.trainer.level)
	local best = {}
	for u, c in slot.cards do local b = best[c.species] if not b or c.sync > slot.cards[b].sync then best[c.species] = u end end
	local list = {}
	for s, u in best do table.insert(list, u) end
	local bs, bd = -1, nil
	for _ = 1, 40 do
		local d, cost = {}, 0
		local bag = table.clone(list)
		while #bag > 0 and #d < 6 do
			local u = table.remove(bag, math.random(1, #bag))
			local sp = G.Cards.Species[slot.cards[u].species]
			if cost + sp.cost <= lim then table.insert(d, u) cost += sp.cost end
		end
		local r = G.DV.validate(d, slot.cards, slot.trainer.level)
		local score = r.atkBonus * 100 + #d * 6
		local van, vs = d[1], -1
		for _, u in d do
			local sp = G.Cards.Species[slot.cards[u].species]
			local v = sp.atk * (if enemyEl then G.El.multiplier(sp.element, enemyEl) else 1) * (if sp.class == "Support" then 0.6 else 1)
			if v > vs then vs, van = v, u end
		end
		score += vs * 0.6
		if score > bs then bs, bd = score, { d, van } end
	end
	slot.deck, slot.vanguard = bd[1], bd[2]
end
local Trainer = G.Trainer
-- ===== novidades =====
local NOVO, news, seen, doing = process.env.NOVO ~= nil, {}, {}, {}
local people = {}
local function nov(at, what, once) if not NOVO or once and seen[what] then return end seen[what] = true table.insert(news, { t = at, what = what }) end
local function act(at, what) if NOVO then table.insert(doing, { t = at, what = what }) end end
-- ===== a Jornada por capítulos =====
local CAP = process.env.CAPITULOS
local POCO = tonumber(process.env.POCO)
local Well = POCO and require("./descida")(G, L)
local dives = { n = 0, floors = 0, secs = 0, gold = 0 }
local Steps, Rules, Wanted
local seg = { {}, {}, {} } -- por Chefe, um registro por pessoa
if CAP then
	local Sh = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared
	Steps, Rules, Wanted = G.W.req(Sh.Configs.Steps), G.W.req(Sh.Logic.StepRules), G.W.req(Sh.Configs.Wanted)
	if process.env.XPP then for _, d in Steps.ById do if d.chapter > 1 then d.give.xp = math.floor(d.give.xp * tonumber(process.env.XPP)) end end end
	if process.env.XPW then
		local v = string.split(process.env.XPW, ",")
		for _, w in Wanted.Posters do w.prize.xp = tonumber(v[w.flame + 1]) end
	end
end
-- o que há para fazer no capítulo. story = na ordem, obrigatório; side = na ordem que der. Cada um: { kind, lv = nível mínimo, spec(lv), give, n = lutas, seal = tem de prender }
local function chapter(c)
	local story, side = {}, {}
	local function wild(sp, base, top) return function(lv) return { kind = "mob", species = sp, level = G.Enemies.wildLevel(base, top, lv) } end end
	local function contract(lv, spec, secs) table.insert(story, { kind = "contrato", lv = lv, n = 1, secs = secs, give = { gold = 150 }, spec = function() return spec end }) end
	if c == 1 then contract(1, { kind = "mob", species = "maresia", level = 1 }, 260) end
	if c == 2 then
		contract(3, { kind = "mob", species = "zunido", level = 2, elite = "Swift" }, 300)
		contract(5, { kind = "mob", species = "forjao", level = 5, elite = "Armored" }, 340)
	end
	if CAP == "agora" then for _, id in Steps.Order do
		local d = Steps.ById[id]
		if d.chapter == c then table.insert(story, { kind = "passo", id = id, lv = 1, n = if d.foe then 1 else 0, secs = if d.foe then 30 else 90, give = d.give, gift = d.gift, tired = 0, spec = d.foe and function(lv, q)
			return { kind = "mob", species = d.foe.species, level = G.Enemies.wildLevel(d.foe.level, d.foe.top, lv), elite = d.foe.elite, twist = d.foe.twist, retry = true, foeHp = (d.foe.hp or 1) * Rules.mercy(q.tired) }
		end }) end
	end end
	local list = {}
	for _, id in Wanted.Order do if Wanted.Posters[id].flame == c - 1 then table.insert(list, id) end end
	for _ = 1, math.min(2, #list) do
		local w = Wanted.Posters[table.remove(list, math.random(1, #list))]
		table.insert(side, { kind = "cartaz", lv = w.level, n = 1, secs = 40, give = w.prize, spec = function(lv) return { kind = "mob", species = w.species, level = G.Enemies.wildLevel(w.level, w.top, lv), twist = w.id } end })
	end
	-- favores que pedem luta contra criatura comum: 3 de Fogo (Dona Brasa) e o Forjão dela; 2 Elites (Tito) e a Bolha da Mara
	if c == 2 then
		table.insert(side, { kind = "favor", lv = 1, n = 3, spec = wild("brasinha", 2, 14) })
		table.insert(side, { kind = "favor", lv = 3, n = 1, seal = true, spec = wild("forjao", 2, 14) })
	elseif c == 3 then
		table.insert(side, { kind = "favor", lv = 9, n = 2, spec = function(lv) return { kind = "mob", species = "cascalho", level = G.Enemies.wildLevel(3, 20, lv), elite = G.Enemies.EliteOrder[math.random(1, 6)] } end })
		table.insert(side, { kind = "favor", lv = 11, n = 1, seal = true, spec = wild("bolha", 1, 10) })
	end
	return { story = story, side = side, n = { contrato = 0, passo = 0, cartaz = 0, favor = 0, solta = 0 } }
end
local function nextQuest(ch, lv)
	-- a vez é da história; o que é de lado entra entre um passo e outro
	ch.turn = not ch.turn
	local a = ch.story[1] if a and a.lv > lv then a = nil end
	local b for _, q in ch.side do if q.lv <= lv then b = q break end end
	return if ch.turn then a or b else b or a
end
for person = 1, N do
	local pl = G.player({ level = 1, wins = 1 }) -- a vitória da aula já conta
	local slot = pl.slot
	slot.firstCaptureDone = false
	local secs, fights = 600, 0 -- 10 min de abertura, tutorial e conversas
	news, seen, doing = { { t = 600, what = "abertura" } }, {}, {}
	table.insert(people, { news = news, doing = doing })
	local contracts = { { 1, 260 }, { 3, 300 }, { 5, 340 } }
	local nextBoss, wait = 1, 0
	local lastLv = 1
	local bossTry = {}
	-- AJUDA=0.6: a cada 2 derrotas seguidas o painel oferece mais tempo, e 6 em 10 pessoas aceitam (vale daí em diante)
	local row = 0
	local function result(win)
		row = if win then 0 else row + 1
		if AJUDA and not win and row % 2 == 0 and not pl.account.settings.assisted and math.random() < AJUDA then pl.account.settings.assisted = true helped += 1 end
	end
	local ch = CAP and chapter(1)
	while (nextBoss <= 3 or not CAP and slot.trainer.level < 20) and fights < 900 do
		local lv = slot.trainer.level
		if CAP and #slot.keep.offer > 0 then nov(secs, "Lembrança") G.Keeps.pick(pl, slot.keep.offer[math.random(1, #slot.keep.offer)]) end
		-- fogueira: Frasco, talentos, compras, deck
		if slot.campfire.flask < 1 or lv ~= lastLv then
			secs += FIRE slot.campfire.flask = G.B.Combat.FlaskCharges lastLv = lv
			while #slot.trainer.talents < Trainer.allowedTalents(lv) do
				local r = G.Talents.roll({ NextInteger = function(_, a, b) return math.random(a, b) end }, slot.trainer.talents, nil, 3)
				if #r == 0 then break end
				table.insert(slot.trainer.talents, r[math.random(1, #r)]) nov(secs, "talento")
			end
			for _, u in slot.deck do local c = slot.cards[u] if not c.focus and slot.gold > 50 then c.focus = G.bestFocus(c.sync + c.affinity, if math.random() < 0.6 then "atk" else "hp") end end
			for _, r in { "selo", "perola", "lente" } do if #slot.trainer.relics < 2 and slot.gold >= 180 + 60 and not table.find(slot.trainer.relics, r) then slot.gold -= 180 table.insert(slot.trainer.relics, r) end end
			if slot.trainer.weapon == "crossbow" and slot.gold >= 320 then slot.gold -= 250 slot.trainer.weapon = "bow" end
			-- melhora a arma quando sobra ouro (guarda 150 para Selos e óleo)
			if process.env.ARMA ~= "0" and G.Gear.UpgradeCosts then while true do local n = G.Gear.weaponLevel(slot.trainer, slot.trainer.weapon) local c = G.Gear.UpgradeCosts[n + 1] if not c or slot.gold < c + 150 or slot.trainer.weapon == "crossbow" then break end slot.gold -= c slot.trainer.weaponLevels[slot.trainer.weapon] = n + 1 tot.arma = (tot.arma or 0) + c end end
			while slot.seals < 5 and slot.gold >= 80 do slot.gold -= 40 slot.seals += 1 end
			build(slot)
		end
		-- contratos: cerca de 4 a 6 minutos de história cada, com prêmio
		if not CAP and contracts[1] and lv >= contracts[1][1] then secs += contracts[1][2] slot.gold += 150 table.remove(contracts, 1) end
		local id = G.Enemies.BossOrder[nextBoss]
		local boss = id and G.Enemies.Bosses[id]
		local q = ch and nextQuest(ch, lv)
		if q then
			build(slot, if q.spec then G.Cards.Species[q.spec(lv, q).species].element else nil)
			act(secs, q.kind .. " " .. (q.id or ""))
			if q.kind == "contrato" and not q.told then q.told = true for i = 0, 3 do nov(secs + q.secs * i / 4, "contrato, parte " .. i) end end -- pistas e conversas no caminho
			if (q.kind == "passo" or q.kind == "cartaz") and not q.told then q.told = true nov(secs + (q.secs or 20) * 0.3, q.kind .. " " .. (q.id or "")) if not q.spec then nov(secs + q.secs, "passo feito") end end
			-- perdeu a luta da história: "Tentar de novo" é na hora, sem as conversas e o caminho de novo
			secs += if q.again then 12 else (q.secs or 20)
			q.again = q.kind == "contrato" or q.kind == "passo"
			if q.spec then local e = q.spec(lv, q) nov(secs, "criatura " .. e.species, true) if e.elite then nov(secs, "elite " .. e.elite, true) end end
			local ok = true
			if q.spec then
				local p3 = if q.seal then function(s, m) if s.enemy.broken and s.you.seals > 0 then return { action = "Seal" } end return plano(s, m) end else plano
				if q.seal then slot.seals = math.max(1, slot.seals) end
				local r = G.fight({ pl }, q.spec(lv, q), hab, p3)
				fights += 1 ch.n[q.kind] += 1
				secs += r.secs + RESULT
				ok = r.win
				result(ok)
				if not ok then ch.lost = (ch.lost or 0) + 1 if q.kind == "passo" then q.tired = math.min(Steps.TiredMax, q.tired + 1) end end
				if ok then q.n -= 1 end
			end
			local list = if ch.story[1] == q then ch.story else ch.side
			if ok and q.n <= 0 then
				table.remove(list, table.find(list, q))
				local g = q.give or {}
				if g.xp then G.C.giveXP(pl, g.xp) end
				slot.gold += g.gold or 0 slot.seals += g.seals or 0
				if q.gift then G.Keeps.gift(pl) end
			elseif not ok and list == ch.side then -- perdeu: tenta outra coisa antes; duas vezes seguidas, larga e volta um nível mais forte
				q.bad = (q.bad or 0) + 1
				if q.bad % 2 == 0 then q.lv = lv + 1 end
				table.insert(list, table.remove(list, table.find(list, q)))
			end
		elseif boss and lv >= math.max(boss.needLevel, boss.level - 1) and wait <= 0 then
			if ch and not ch.at then ch.at, ch.keeps = lv, #slot.keep.have end
			build(slot, boss.element)
			slot.campfire.flask = 2
			local r = G.fight({ pl }, { kind = "boss", bossId = id, level = boss.level }, hab, plano)
			act(secs, "Chefe " .. nextBoss .. " tentativa " .. (bossTry[id] or 0) + 1)
			if not bossTry[id] then nov(secs, "Chefe " .. nextBoss) end
			-- cada fase é novidade só na primeira vez que a pessoa chega nela
			local e = r.b.enemy
			for i, ph in e.def.phases do if i > 1 and (r.win or e.hp / e.maxHp <= ph.below) then nov(secs + 45 + r.secs * math.min(0.95, 1 - ph.below), "fase " .. i .. " do Chefe " .. nextBoss, true) end end
			if r.win then nov(secs + r.secs + 45, "chama acesa") end
			secs += r.secs + 45
			fights += 1
			bossTry[id] = (bossTry[id] or 0) + 1
			result(r.win)
			if r.win then
				mark(id, secs / 3600, fights)
				marks[id].tries = (marks[id].tries or 0) + bossTry[id]
				if bossTry[id] == 1 then marks[id].first = (marks[id].first or 0) + 1 end
				if ch then ch.first = bossTry[id] == 1 ch.tries = bossTry[id] table.insert(seg[nextBoss], ch) ch = chapter(nextBoss + 1) end
				nextBoss += 1
			else
				tot.losses += 1 wait = if bossTry[id] % 2 == 1 then 0 else 4
				if process.env.QUEDA then G.KeepRules.offer(slot.keep, function(n) return math.random(1, n) end) end -- QUEDA=1: cair diante do Chefe acende uma Lembrança
			end
			slot.campfire.flask = 0
		else
			wait -= 1
			-- o Poço: cada andar mais fundo que o seu melhor é lugar novo; Guardião, regra, acontecimento e Lembrança são sempre surpresa
			if POCO and nextBoss > 1 and math.random() < POCO then
				local best = slot.wellBest or 0
				build(slot)
				act(secs, "poço")
				if best == 0 then nov(secs, "o pulo no poço") end
				local r = Well.run({ pl }, pf, function(at, what, floor)
					if what == "andar" then if floor > best then nov(secs + at, "andar " .. floor .. " do poço") end
					elseif what:sub(1, 8) == "criatura" or what:sub(1, 5) == "elite" then nov(secs + at, what, true)
					else nov(secs + at, what) end
				end)
				slot.wellBest = math.max(best, r.n)
				slot.gold += math.floor(r.pot.gold * r.keep) slot.seals += math.floor(r.pot.seals * r.keep)
				secs += r.secs + 20 -- a volta para a borda e o painel
				if Well.W.PerWin then local beat = if r.how == "caiu" then r.n - 1 else r.n
					for _ = 1, beat // Well.W.PerWin do if #slot.keep.offer > 0 or G.KeepRules.win(slot.keep, function(n) return math.random(1, n) end) then break end end end
				dives.n += 1 dives.floors += r.n dives.secs += r.secs dives.gold += r.pot.gold * r.keep
				wait -= math.floor(r.n / 2)
				if ch then ch.n.poco = (ch.n.poco or 0) + 1 end
				if slot.trainer.level ~= lv then for l = lv + 1, slot.trainer.level do mark("nivel" .. l, secs / 3600, fights) end end
				continue
			end
			-- vai para a área que combina com o nível
			local z = ZONES[math.random(1, if lv < 2 then 2 elseif lv < 4 then 4 else 5)]
			local sp = wpick(z.sp)
			local ml = math.random(z.lv[1], z.lv[2])
			if SCALE then ml = math.clamp(lv - 1, ml, z.cap) end
			local elite = if math.random() < 1 / 8 then G.Enemies.EliteOrder[math.random(1, 6)] else nil
			local want = slot.seals > 0
			act(secs, "luta solta")
			nov(secs + WALK, "criatura " .. sp, true) if elite then nov(secs + WALK, "elite " .. elite, true) end
			if want then for _, c in slot.cards do if c.species == sp and c.sync >= 85 then want = false end end end
			local p2 = plano
			if want then p2 = function(s, m) if s.enemy.broken and s.you.seals > 0 then return { action = "Seal" } end return plano(s, m) end end
			local r = G.fight({ pl }, { kind = "mob", species = sp, level = ml, elite = elite, firstStrike = math.random() < 0.5 }, hab, p2)
			fights += 1
			if ch then ch.n.solta += 1 end
			secs += r.secs + WALK + RESULT
			result(r.win)
			if not r.win then tot.mobLoss += 1 secs += 15 end
		end
		if slot.trainer.level ~= lv then for l = lv + 1, slot.trainer.level do mark("nivel" .. l, secs / 3600, fights) end end
	end
	local nc = 0 local spc = {} for _, c in slot.cards do nc += 1 spc[c.species] = true end
	local ns = 0 for _ in spc do ns += 1 end
	tot.cards += ns tot.gold += slot.gold
end
print(("perfil %s, %d pessoas (criatura acompanha o nível: %s)"):format(pf, N, tostring(SCALE)))
local function show(k)
	local m = marks[k] if not m then return end
	print(("  %-8s %5.2f h  %4.0f lutas  (%d de %d chegaram)%s"):format(k, m.h / m.n, m.f / m.n, m.n, N, if m.tries then ("  tentativas %.1f, venceu de primeira %d%%"):format(m.tries / m.n, (m.first or 0) / N * 100) else ""))
end
for _, l in { 3, 5, 7, 9, 12, 14, 17, 20 } do show("nivel" .. l) end
for _, b in G.Enemies.BossOrder do show(b) end
print(("  espécies no fim %.0f, ouro sobrando %.0f (gasto na arma %.0f), derrotas para Chefe %.1f, para criatura %.1f"):format(tot.cards / N, tot.gold / N, (tot.arma or 0) / N, tot.losses / N, tot.mobLoss / N))

if AJUDA then print(("  aceitaram mais tempo no Parry: %d de %d"):format(helped, N)) end
if CAP then
	local function mean(list, f) local t = 0 for _, x in list do t += f(x) end return t / math.max(1, #list) end
	print(("capítulos, passos próprios %s, XP dos cartazes por chama %s, dos passos x%s"):format(if CAP == "agora" then "LIGADOS" else "desligados", process.env.XPW or "do Config", process.env.XPP or "1"))
	print("  comuns = soltas (só pelo nível) + favores; nível = com que chega ao Chefe (média, menor-maior)")
	for i, list in seg do
		if #list == 0 then continue end
		local lo, hi = 99, 0 for _, x in list do lo = math.min(lo, x.at) hi = math.max(hi, x.at) end
		local all = {} for _, x in list do table.insert(all, x.n.solta + x.n.favor) end table.sort(all)
		print(("  até o Chefe %d: comuns %4.1f (soltas %4.1f, favores %3.1f; mediana %d, 9 em 10 até %d) | passos %3.1f contratos %3.1f cartazes %3.1f, perdidas %3.1f | nível %4.1f (%d-%d), Lembranças %.1f, de primeira %3.0f%%, tentativas %.1f"):format(i,
			mean(list, function(x) return x.n.solta + x.n.favor end), mean(list, function(x) return x.n.solta end), mean(list, function(x) return x.n.favor end), all[math.ceil(#all / 2)], all[math.ceil(#all * 0.9)],
			mean(list, function(x) return x.n.passo end), mean(list, function(x) return x.n.contrato end), mean(list, function(x) return x.n.cartaz end), mean(list, function(x) return x.lost or 0 end), mean(list, function(x) return x.at end), lo, hi,
			mean(list, function(x) return x.keeps end), mean(list, function(x) return if x.first then 100 else 0 end), mean(list, function(x) return x.tries end)))
	end
	local M = tonumber(process.env.CHEFES)
	if M then
		print(("Chefes contra o jogador típico (tipico.luau) no nível de chegada medido acima, 1ª tentativa, %d lutas:"):format(M))
		for i, id in G.Enemies.BossOrder do
			local bs, line = G.Enemies.Bosses[id], {}
			for _, mode in { "comum", "chegada", "lembrancas" } do
				math.randomseed(77)
				local r = T.mede(G, L, M, function()
					local x = seg[i][math.random(1, #seg[i])]
					local p = T.player(G, if mode == "comum" then math.max(bs.needLevel, bs.level + math.random(-1, 1)) else x.at, bs.element)
					if mode == "lembrancas" then
						local all = table.clone(G.Keep.Order)
						for _ = 1, x.keeps do table.insert(p.slot.keep.have, table.remove(all, math.random(1, #all))) end
						p.slot.keep.picks = 1
					end
					return { p }
				end, { kind = "boss", bossId = id, level = bs.level }, hab, plano)
				table.insert(line, ("%s %3.0f%%"):format(if mode == "comum" then ("nível %d a %d"):format(bs.level - 1, bs.level + 1) elseif mode == "chegada" then "| nível de chegada" else "| e com as Lembranças que leva", r.win))
			end
			print("  Chefe " .. i .. ": " .. table.concat(line, " "))
		end
	end
end

if NOVO then
	for _, lim in { 3600, 1e9 } do
		local worst, over, cause, total = {}, 0, {}, 0
		for _, p in people do
			table.sort(p.news, function(a, b) return a.t < b.t end)
			local big = 0
			for i = 2, #p.news do
				local a, b = p.news[i - 1], p.news[i]
				if b.t > lim then break end
				local gap = b.t - a.t
				big = math.max(big, gap)
				total += 1
				if gap > 180 then
					over += 1
					local during = {} for _, d in p.doing do if d.t >= a.t - 1 and d.t < b.t then during[d.what] = true end end
					for k in during do cause[k] = (cause[k] or 0) + 1 end
				end
			end
			table.insert(worst, big)
		end
		table.sort(worst)
		local any = 0 for _, w in worst do if w > 180 then any += 1 end end
		print(("novidades %s: uma a cada %.0f s; maior buraco: mediana %.1f min, 9 em 10 até %.1f min; %d%% das pessoas passam de 3 min alguma vez; %.1f buracos por pessoa"):format(if lim == 3600 then "na 1ª hora" else "até o Chefe 3", (function() local s, n = 0, 0 for _, p in people do for i = 2, #p.news do if p.news[i].t <= lim then s += p.news[i].t - p.news[i - 1].t n += 1 end end end return s / math.max(1, n) end)(), worst[math.ceil(#worst / 2)] / 60, worst[math.ceil(#worst * 0.9)] / 60, any / #worst * 100, over / #people))
		local l = {} for k, n in cause do table.insert(l, { k, n }) end table.sort(l, function(a, b) return a[2] > b[2] end)
		local s = {} for i = 1, math.min(8, #l) do table.insert(s, ("%s %.2f"):format(l[i][1], l[i][2] / #people)) end
		print("  o que a pessoa fazia nos buracos (vezes por pessoa): " .. table.concat(s, " | "))
	end
end
-- LINHA=1: a 1ª hora da pessoa do meio (a do maior buraco mediano), minuto a minuto: "." = o que ela fez, "*" = novidade
if NOVO and process.env.LINHA then
	local function big(p) local b = 0 for i = 2, #p.news do if p.news[i].t > 3600 then break end b = math.max(b, p.news[i].t - p.news[i - 1].t) end return b end
	table.sort(people, function(a, b) return big(a) < big(b) end)
	local p = people[math.ceil(#people / 2)]
	local all = {}
	for _, e in p.news do table.insert(all, { t = e.t, s = "  * " .. e.what }) end
	for _, e in p.doing do table.insert(all, { t = e.t - 0.01, s = "." .. e.what }) end
	table.sort(all, function(a, b) return a.t < b.t end)
	for _, e in all do if e.t <= (tonumber(process.env.LINHA) or 1) * 3600 then print(("%3d:%02d %s"):format(e.t // 60, e.t % 60 // 1, e.s)) end end
end
