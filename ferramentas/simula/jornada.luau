--!nocheck
-- Uma pessoa joga do nível 1 até vencer o último Chefe (e segue até o 20). Mede lutas, horas, derrotas, cartas e ouro.
-- uso: lune run jornada <pessoas> <perfil>
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(tonumber(process.args[3]) or 3)
local N, pf = tonumber(process.args[1]) or 10, process.args[2] or "medio"
local hab, plano = L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto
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
for person = 1, N do
	local pl = G.player({ level = 1 })
	local slot = pl.slot
	slot.firstCaptureDone = false
	local secs, fights = 600, 0 -- 10 min de abertura, tutorial e conversas
	local contracts = { { 1, 260 }, { 3, 300 }, { 5, 340 } }
	local nextBoss, wait = 1, 0
	local lastLv = 1
	local bossTry = {}
	while (nextBoss <= 3 or slot.trainer.level < 20) and fights < 900 do
		local lv = slot.trainer.level
		-- fogueira: Frasco, talentos, compras, deck
		if slot.campfire.flask < 1 or lv ~= lastLv then
			secs += FIRE slot.campfire.flask = G.B.Combat.FlaskCharges lastLv = lv
			while #slot.trainer.talents < Trainer.allowedTalents(lv) do
				local r = G.Talents.roll({ NextInteger = function(_, a, b) return math.random(a, b) end }, slot.trainer.talents, nil, 3)
				if #r == 0 then break end
				table.insert(slot.trainer.talents, r[math.random(1, #r)])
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
		if contracts[1] and lv >= contracts[1][1] then secs += contracts[1][2] slot.gold += 150 table.remove(contracts, 1) end
		local id = G.Enemies.BossOrder[nextBoss]
		local boss = id and G.Enemies.Bosses[id]
		if boss and lv >= math.max(boss.needLevel, boss.level - 1) and wait <= 0 then
			build(slot, boss.element)
			slot.campfire.flask = 2
			local r = G.fight({ pl }, { kind = "boss", bossId = id, level = boss.level }, hab, plano)
			secs += r.secs + 45
			fights += 1
			bossTry[id] = (bossTry[id] or 0) + 1
			if r.win then
				mark(id, secs / 3600, fights)
				marks[id].tries = (marks[id].tries or 0) + bossTry[id]
				if bossTry[id] == 1 then marks[id].first = (marks[id].first or 0) + 1 end
				nextBoss += 1
			else tot.losses += 1 wait = if bossTry[id] % 2 == 1 then 0 else 4 end
			slot.campfire.flask = 0
		else
			wait -= 1
			-- vai para a área que combina com o nível
			local z = ZONES[math.random(1, if lv < 2 then 2 elseif lv < 4 then 4 else 5)]
			local sp = wpick(z.sp)
			local ml = math.random(z.lv[1], z.lv[2])
			if SCALE then ml = math.clamp(lv - 1, ml, z.cap) end
			local elite = if math.random() < 1 / 8 then G.Enemies.EliteOrder[math.random(1, 6)] else nil
			local want = slot.seals > 0
			if want then for _, c in slot.cards do if c.species == sp and c.sync >= 85 then want = false end end end
			local p2 = plano
			if want then p2 = function(s, m) if s.enemy.broken and s.you.seals > 0 then return { action = "Seal" } end return plano(s, m) end end
			local r = G.fight({ pl }, { kind = "mob", species = sp, level = ml, elite = elite, firstStrike = math.random() < 0.5 }, hab, p2)
			fights += 1
			secs += r.secs + WALK + RESULT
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
