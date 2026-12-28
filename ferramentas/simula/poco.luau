--!nocheck
-- O Poço (Configs/Well, Logic/WellRules) com lutas de verdade: até onde cada perfil desce, quanto demora e quanto ouro paga, com o deck e o nível de quem acabou o Chefe 1.
-- As portas, o bolo e os prêmios são os do jogo (WellRules); só a condução (Plugins/WellService) é refeita aqui, com relógio virtual.
-- uso: SIM=C:/cardsParry/.obra/g5_regras lune run poco <descidas> <perfil|todos> [pessoas=3] [nivel=7] [ate=30] [corda=medo] [Foe.hit.base=0.9 ...]
-- corda=nunca (padrão): desce até cair, mede o fundo. corda=medo: sobe quando a vida está baixa, como uma pessoa. "campo=número" muda Configs/Well só nesta medida
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local Sh = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared
local W, R = G.W.req(Sh.Configs.Well), G.W.req(Sh.Logic.WellRules)
local N, who = tonumber(process.args[1]) or 100, process.args[2] or "todos"
local people, level, limit, rope = 1, nil, 30, "nunca"
for i = 3, #process.args do
	local k, v = process.args[i]:match("^([%w%.]+)=([%w%.%-]+)$")
	if k == "pessoas" then people = tonumber(v) elseif k == "nivel" then level = tonumber(v) elseif k == "ate" then limit = tonumber(v) elseif k == "corda" then rope = v
	else
		local at, path = W, string.split(k, ".")
		for j = 1, #path - 1 do at = at[path[j]] end
		assert(type(at[path[#path]]) == "number", "não existe W." .. k)
		at[path[#path]] = tonumber(v)
	end
end
local function rnd(n) return math.random(1, n) end
local FALL, NEXT = W.Fall + 0.4, W.Rest + W.Dive
-- segundos olhando as portas e a escolha de 1 de 3: quem conhece o jogo decide mais depressa
local THINK = { novato = 9, iniciante = 8, medio = 6, experiente = 4 }
local LV = { 5, 6, 7 } -- quem acabou de vencer o Chefe 1 (medido em jornada.luau CAPITULOS=agora: chega ao Chefe 1 entre 5 e 6 e ganha 220 de XP dele)

local function descend(pf, forced)
	local ps, crew = {}, {}
	for i = 1, people do ps[i] = T.player(G, forced or level or LV[math.random(1, #LV)], "Water") crew[i] = { pl = ps[i], uid = ps[i].UserId, carry = R.carry(), keeps = {}, pot = R.pot(), xp = 0 } end
	local low = 99 for _, p in ps do low = math.min(low, p.slot.trainer.level) end
	local mem, secs, n, rule, floors = R.memory(), FALL, 0, nil, {}
	local function ctx()
		local c = { level = low, low = 1, has = false, room = false }
		for _, m in crew do c.low = math.min(c.low, m.carry.hp) if #m.keeps > 0 then c.has = true end if #m.keeps < #G.Keep.Order then c.room = true end end
		local slot = ps[1].slot
		c.front = slot.cards[slot.vanguard].species
		return c
	end
	local function gift(m) local l = G.KeepRules.roll(m.keeps, rnd) if #l > 0 then table.insert(m.keeps, l[rnd(#l)]) end end
	local door, out = R.first(ctx(), rnd), nil
	while true do
		n += 1
		local t0 = secs
		local fights = {}
		if door.kind == "event" then
			secs += THINK[pf] + W.Told
			local ev = door.event
			if ev == "chest" then
				if ctx().low > 0.4 then
					if math.random() < W.Events.chest.options[1].luck then for _, m in crew do gift(m) end else table.insert(fights, R.snorer(n, ctx(), mem, rnd)) end
				else for _, m in crew do R.heal(m.carry, W.Events.chest.options[2].amount) end end
			elseif ev == "fisher" then if ctx().low < 0.7 then for _, m in crew do R.heal(m.carry, W.Events.fisher.options[1].amount) end else mem.extra = true end
			else for _, m in crew do if #m.keeps > 0 then table.remove(m.keeps, rnd(#m.keeps)) gift(m) gift(m) else R.spark(m.carry, W.Events.trade.options[2].ap, W.Events.trade.options[2].over) end end end
		else table.insert(fights, door) end
		for _, d in fights do
			if d.prize == "sip" and R.sip then for _, m in crew do R.sip(m.carry) end end -- o Gole é na entrada
			local spec = R.spec(d, n, people)
			spec.carry, spec.keeps, spec.rule = {}, {}, rule
			for _, m in crew do spec.carry[m.uid], spec.keeps[m.uid] = m.carry, m.keeps end
			local r = G.fight(ps, spec, L.Perfis[pf], L.Planos.misto)
			secs += r.secs + NEXT
			if not r.win then out = { how = r.result, door = d } break end
			for _, m in crew do
				m.carry = r.b.carry[m.uid] m.xp += m.carry.xp
				R.reward(m.carry, d)
				R.add(m.pot, R.pay(n, d, table.find(m.keeps, "hunter") ~= nil))
				if d.prize == "keep" then gift(m) end
				if d.kind == "guard" then R.land(m.carry) end
			end
			if d.prize == "keep" then secs += THINK[pf] end
			if d.kind == "guard" then rule = R.rule(mem, rnd) secs += 2 end
			mem.species = d.species
		end
		table.insert(floors, { n = n, secs = secs - t0, kind = door.kind, prize = door.prize, elite = door.elite, twist = door.twist or door.boss, fell = out ~= nil, hp = ctx().low, pot = crew[1].pot.gold, at = secs })
		if out or n >= limit then break end
		local c = ctx()
		if rope == "medo" and (c.low < 0.3 and crew[1].carry.flask == 0) then out = { how = "corda" } break end
		local doors = R.doors(n + 1, c, mem, rnd)
		secs += THINK[pf]
		-- escolhe como gente: com pouca vida, o Gole; senão a Lembrança; senão qualquer uma
		local best, bs = 1, -1
		for i, d in doors do
			local s = math.random() * 2
			if d.prize == "sip" then s += (1 - c.low) * 8 elseif d.prize == "keep" then s += 3 elseif d.prize == "spark" then s += 1 elseif d.prize == "pocket" then s += 1 elseif d.kind == "event" then s += 2 end
			if d.elite then s -= if c.low < 0.6 then 3 else 1 end
			if s > bs then best, bs = i, s end
		end
		door = doors[best]
	end
	return { n = n, secs = secs, pot = crew[1].pot, xp = crew[1].xp, how = out and out.how or "limite", door = out and out.door, floors = floors, keeps = #crew[1].keeps, level = low }
end

-- quanto o mapa paga por minuto ao mesmo nível: criatura comum (1 em 8 é Elite), andando de uma à outra, como em jornada.luau
local WALK, RESULT = 32, 9
local function map(pf)
	local gold, secs, sps = 0, 0, { "brasinha", "zunido", "pedraio", "cascalho", "raiz", "geodo", "gotinha" }
	for _ = 1, 150 do
		local lv = level or LV[math.random(1, #LV)]
		local ps = {}
		local sp = sps[math.random(1, #sps)]
		for i = 1, people do ps[i] = T.player(G, lv, G.Cards.Species[sp].element) end
		local elite = if math.random() < G.B.Elite.SpawnChance then G.Enemies.elitesFor(lv)[1] else nil
		local before = ps[1].slot.gold
		local r = G.fight(ps, { kind = "mob", species = sp, level = math.max(1, lv - 1), elite = elite, firstStrike = math.random() < 0.5 }, L.Perfis[pf], L.Planos.misto)
		gold += ps[1].slot.gold - before
		secs += r.secs + WALK + RESULT
	end
	return gold / (secs / 60)
end
local function at(t, p) if #t == 0 then return 0 end table.sort(t) return t[math.clamp(math.ceil(#t * p), 1, #t)] or 0 end
print(("poço, %d descidas por perfil, %d pessoa(s), nível %s, corda: %s, para no %d"):format(N, people, if level then tostring(level) else "5 a 7", rope, limit))
print(("%-11s %6s %7s %8s %9s %8s %8s %9s %9s %7s %8s %9s"):format("perfil", "média", "mediana", "1em10-", "9 em 10", "minutos", "até 5", "s/andar", "ouro/min", "x mapa", "corda%", "Lembr."))
for _, pf in L.Ordem do
	if who ~= "todos" and who ~= pf then continue end
	math.randomseed(77)
	local deep, mins, five, fsec, gold, time_, better, chances, keeps, falls, reach = {}, {}, {}, {}, 0, 0, 0, 0, 0, {}, {}
	local runs = {}
	for i = 1, N do
		local r = descend(pf)
		runs[i] = r
		table.insert(deep, r.n) table.insert(mins, r.secs / 60)
		keeps += r.keeps
		for _, f in r.floors do if f.n == 5 and not f.fell then table.insert(five, f.at / 60) end if f.kind == "fight" then table.insert(fsec, f.secs) end reach[f.n] = (reach[f.n] or 0) + 1 end
		falls[r.n] = (falls[r.n] or 0) + 1
		gold += r.pot.gold * (if r.how == "Defeat" then W.Keep else 1) time_ += r.secs / 60
	end
	-- a corda seria o certo? em cada andar n: descer mais um vale mais do que subir se (chance de vencer o próximo) * (bolo + próximo) + (chance de cair) * metade > bolo
	for _, r in runs do
		for i, f in r.floors do
			if f.fell then continue end
			local nx = f.n + 1
			local p = 1 - (falls[nx] or 0) / math.max(1, reach[nx] or 0)
			if (reach[nx] or 0) == 0 then continue end
			chances += 1
			if p * (f.pot + W.Gold.base + W.Gold.step * nx) + (1 - p) * f.pot * W.Keep < f.pot then better += 1 end
		end
	end
	local sum = 0 for _, d in deep do sum += d end
	local m = map(pf)
	local g = gold / time_
	print(("%-11s %6.1f %7d %8d %9d %8.1f %8.1f %9.0f %9.0f %7.2f %7.0f%% %9.1f"):format(pf, sum / N, at(deep, 0.5), at(deep, 0.1), at(deep, 0.9), at(mins, 0.5), at(five, 0.5), at(fsec, 0.5), g, g / m, better / math.max(1, chances) * 100, keeps / N))
	if process.env.ANDARES then
		local s = {}
		for n = 1, limit do if reach[n] then table.insert(s, ("%d:%d%%"):format(n, (falls[n] or 0) / reach[n] * 100)) end end
		print("    cai em cada andar, de quem chegou nele: " .. table.concat(s, " "))
		local tw = {}
		for _, r in runs do for _, f in r.floors do if f.kind == "guard" then local x = tw[f.twist] or { 0, 0 } tw[f.twist] = x x[1] += 1 if f.fell then x[2] += 1 end end end end
		local t2 = {} for k, x in tw do table.insert(t2, ("%s %d/%d"):format(k, x[2], x[1])) end table.sort(t2)
		print("    Guardiões (quedas/lutas): " .. table.concat(t2, "  "))
	end
end
if (G.V.warnings or 0) > 0 then print("AVISOS: " .. G.V.warnings .. "  " .. tostring(G.V.lastWarning)) end
