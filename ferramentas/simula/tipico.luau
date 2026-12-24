--!nocheck
-- Jogador típico de cada nível: cartas do mapa, talentos, arma e relíquias que alguém daquele nível costuma ter.
local T = {}
local function pick(t) return t[math.random(1, #t)] end
function T.deck(G, level, enemyEl)
	local pool = {}
	for _, sp in G.Cards.mapCreatures() do
		-- a Mata Funda (Terra) só se explora depois do nível 3
		if level >= 3 or sp.element ~= "Earth" then table.insert(pool, sp) end
	end
	local want = math.min(6, 2 + level // 2)
	local limit = G.CM.deckCostLimit(level)
	-- quem vai na frente: uma carta que bate; em 6 de cada 10 vezes, com vantagem de elemento
	local front = {}
	for _, sp in pool do if sp.class ~= "Support" then table.insert(front, sp) end end
	local adv = {}
	for _, sp in front do if G.El.multiplier(sp.element, enemyEl) > 1 then table.insert(adv, sp) end end
	local van = if #adv > 0 and math.random() < 0.6 then pick(adv) else pick(front)
	local deck, cost, has = { van.id }, van.cost, { [van.id] = true }
	for _ = 1, 60 do
		if #deck >= want then break end
		local sp = pick(pool)
		-- metade das escolhas busca sinergia com quem já está no deck
		if math.random() < 0.5 then
			local f = G.Cards.Species[pick(deck)]
			local same = {}
			for _, o in pool do if not has[o.id] and (o.element == f.element or o.class == f.class) then table.insert(same, o) end end
			if #same > 0 then sp = pick(same) end
		end
		if not has[sp.id] and cost + sp.cost <= limit then has[sp.id] = true cost += sp.cost table.insert(deck, sp.id) end
	end
	return deck, van.id
end
function T.player(G, level, enemyEl, o)
	o = o or {}
	local deck, van = T.deck(G, level, enemyEl)
	if o.deck then deck, van = o.deck, o.van or o.deck[1] end
	local talents = o.talents
	if not talents then
		talents = {}
		local all = table.clone(G.Talents.Order)
		for _ = 1, math.min(#all, level // 2) do table.insert(talents, table.remove(all, math.random(1, #all))) end
	end
	local relics = o.relics
	if not relics then
		relics = {}
		local all = { "brasa", "perola", "apito", "selo", "trevo", "lente" }
		for _ = 1, (if level >= 9 then 2 elseif level >= 5 then 1 else 0) do table.insert(relics, table.remove(all, math.random(1, #all))) end
	end
	local p = G.player({
		level = level, deck = deck, van = van, talents = talents, relics = relics, assisted = o.assisted,
		weapon = o.weapon or (if level >= 6 then pick({ "crossbow", "sling", "bow" }) else "crossbow"),
		focus = o.focus or (if level >= 4 then pick({ "atk", "hp" }) else nil),
		oil = o.oil, meal = o.meal or (if level >= 5 and math.random() < 0.4 then pick({ "stew", "roast", "tea" }) else nil),
	})
	for _, c in p.slot.cards do c.sync = G.Sync.roll({ NextInteger = function(_, a, b) return math.random(a, b) end }) if c.focus then c.focus = G.bestFocus(c.sync, if c.focus.root == "b" then "atk" else "hp") end end
	return p
end
-- mede N lutas. mk() devolve jogadores; devolve tabela de médias
function T.mede(G, L, N, mk, spec, hab, plan, limit)
	local m = { win = 0, turns = 0, secs = 0, low = 0, brk = 0, left = 0, secsWin = 0, turnsWin = 0, times = {} }
	for _ = 1, N do
		local ps = mk()
		local sp = if type(spec) == "function" then spec() else spec
		local r = G.fight(ps, sp, hab, plan, limit)
		m.turns += r.turns m.secs += r.secs
		if r.broke then m.brk += 1 end
		if r.win then m.win += 1 m.secsWin += r.secs m.turnsWin += r.turns if r.minFrac < 0.25 then m.low += 1 end table.insert(m.times, r.secs) else m.left += r.enemyLeft end
	end
	local w = math.max(1, m.win)
	table.sort(m.times)
	return { win = m.win / N * 100, turns = m.turns / N, secs = m.secs / N, low = m.low / w * 100, brk = m.brk / N * 100, left = m.left / math.max(1, N - m.win) * 100, secsWin = m.secsWin / w, turnsWin = m.turnsWin / w, p10 = m.times[math.max(1, #m.times // 10)] or 0, p90 = m.times[math.max(1, #m.times * 9 // 10)] or 0 }
end
return T
