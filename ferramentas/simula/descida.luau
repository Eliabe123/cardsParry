--!nocheck
-- Uma descida do Poço com pessoas que já existem (save, nível e cartas delas): a mesma condução de poco.luau, com as portas, o bolo e os prêmios de Logic/WellRules.
-- uso: local D = require("./descida")(G, L)   D.run(pessoas, perfil, aviso, até) -> { n, secs, pot, how, floors }
-- aviso(segundos desde o pulo, o quê, andar): cada coisa que acontece lá dentro, para jornada.luau contar as novidades. A corda é a de gente: sobe com pouca vida e sem Frasco
return function(G, L)
	local Sh = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared
	local W, R = G.W.req(Sh.Configs.Well), G.W.req(Sh.Logic.WellRules)
	local THINK = { novato = 9, iniciante = 8, medio = 6, experiente = 4 }
	local function rnd(n) return math.random(1, n) end
	local D = { W = W, R = R }
	function D.run(ps, pf, told, limit)
		told = told or function() end
		local crew, low = {}, 99
		for i, p in ps do crew[i] = { pl = p, uid = p.UserId, carry = R.carry(), keeps = {}, pot = R.pot() } low = math.min(low, p.slot.trainer.level) end
		local mem, secs, n, rule = R.memory(), W.Fall + 0.4, 0, nil
		local function ctx()
			local c = { level = low, low = 1, has = false, room = false }
			for _, m in crew do c.low = math.min(c.low, m.carry.hp) if #m.keeps > 0 then c.has = true end if #m.keeps < #G.Keep.Order then c.room = true end end
			local s = ps[1].slot
			c.front = s.cards[s.vanguard].species
			return c
		end
		local function gift(m) local l = G.KeepRules.roll(m.keeps, rnd) if #l > 0 then table.insert(m.keeps, l[rnd(#l)]) end end
		local door, how = R.first(ctx(), rnd), nil
		while true do
			n += 1
			local fights = {}
			told(secs, "andar", n)
			if door.kind == "event" then
				told(secs, "acontece " .. door.event, n)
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
				if d.kind == "guard" then told(secs, "guardião " .. tostring(d.twist or d.boss), n) elseif d.elite then told(secs, "elite " .. d.elite, n) end
				told(secs, "criatura " .. tostring(d.species), n)
				if d.prize == "sip" and R.sip then for _, m in crew do R.sip(m.carry) end end -- o Gole é na entrada
				local spec = R.spec(d, n, #ps)
				spec.carry, spec.keeps, spec.rule = {}, {}, rule
				for _, m in crew do spec.carry[m.uid], spec.keeps[m.uid] = m.carry, m.keeps end
				local r = G.fight(ps, spec, L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto)
				secs += r.secs + W.Rest + W.Dive
				if not r.win then how = "caiu" break end
				for _, m in crew do
					m.carry = r.b.carry[m.uid]
					R.reward(m.carry, d)
					R.add(m.pot, R.pay(n, d, table.find(m.keeps, "hunter") ~= nil))
					if d.prize == "keep" then gift(m) end
					if d.kind == "guard" then R.land(m.carry) end
				end
				if d.prize == "keep" then told(secs, "lembrança do poço", n) secs += THINK[pf] end
				if d.kind == "guard" then rule = R.rule(mem, rnd) told(secs, "regra dos próximos cinco", n) secs += 2 end
				mem.species = d.species
			end
			if how or n >= (limit or 30) then break end
			local c = ctx()
			if c.low < 0.3 and crew[1].carry.flask == 0 then how = "corda" break end
			local doors = R.doors(n + 1, c, mem, rnd)
			secs += THINK[pf]
			local best, bs = 1, -1
			for i, d in doors do
				local s = math.random() * 2
				if d.prize == "sip" then s += (1 - c.low) * 8 elseif d.prize == "keep" then s += 3 elseif d.prize == "spark" or d.prize == "pocket" then s += 1 elseif d.kind == "event" then s += 2 end
				if d.elite then s -= if c.low < 0.6 then 3 else 1 end
				if s > bs then best, bs = i, s end
			end
			door = doors[best]
		end
		return { n = n, secs = secs, pot = crew[1].pot, how = how or "limite", keep = if how == "caiu" then W.Keep else 1 }
	end
	return D
end
