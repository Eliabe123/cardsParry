--!strict
-- Mapa vivo: quem nasce em cada hora, vagas, nível da área, rotina dos moradores, estrada e radar.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Rules = require(Shared.Logic.WorldRules)
local W = require(Shared.Configs.World)
local B = require(Shared.Configs.BalanceConfig)
local Cards = require(Shared.Configs.Cards)
local Road = require(Shared.Configs.Road)
local Enemies = require(Shared.Configs.Enemies)
local function eq(a: any, b: any, m: string) if a ~= b then error(("%s (veio %s, esperado %s)"):format(m, tostring(a), tostring(b)), 2) end end
local function condition(id: string): string? return Cards.Species[id].condition end
local function zone(id: string): any for _, z in W.Zones do if z.id == id then return z end end error("sem a área " .. id) end
local T = {}

function T.cada_area_tem_dia_noite_e_tempestade()
	local everywhere: { [string]: boolean } = {}
	for _, z in W.Zones do
		for _, name in { "species", "night", "storm" } do
			local t = (z :: any)[name]
			assert(type(t) == "table" and next(t), z.id .. " sem a tabela " .. name)
			for id, w in t do
				local sp = Cards.Species[id]
				assert(sp and sp.source == "map", z.id .. "/" .. name .. ": " .. id .. " não é espécie do mapa")
				assert(w > 0, z.id .. "/" .. name .. ": peso de " .. id)
				everywhere[id] = true
			end
		end
		-- a hora tem de mudar o mapa de verdade, não só no papel
		local day, dt = Rules.pool(z, "day", condition)
		for _, mom in { "night", "storm" } do
			local other, ot = Rules.pool(z, mom, condition)
			local share: { [string]: number } = {}
			for _, e in day do share[e.id] = e.w / dt end
			local moved = 0
			for _, e in other do moved += math.max(0, e.w / ot - (share[e.id] or 0)) end
			assert(moved >= 0.2, ("%s: %s quase igual ao dia (%.2f)"):format(z.id, mom, moved))
		end
	end
	for _, sp in Cards.mapCreatures() do assert(everywhere[sp.id], sp.id .. " não nasce em lugar nenhum") end
end

function T.geodo_so_fora_do_dia_e_entao_e_certo()
	local f = zone("forest")
	for _, e in Rules.pool(f, "day", condition) do assert(e.id ~= "geodo", "geodo de dia") end
	eq(Rules.promised(f, "day", condition), nil, "de dia ninguém é prometido")
	eq(Rules.promised(f, "night", condition), "geodo", "de noite")
	eq(Rules.promised(f, "storm", condition), "geodo", "na tempestade")
	eq(Rules.promised(zone("pond"), "night", condition), nil, "a Lagoa não promete Geodo")
	eq(Rules.moment(true, true), "storm", "tempestade de noite é tempestade")
	eq(Rules.moment(true, false), "night", "noite") eq(Rules.moment(false, false), "day", "dia")
end

function T.especie_seguida_pesa_mais()
	local z = zone("pond")
	local plain, t1 = Rules.pool(z, "day", condition)
	local hunt, t2 = Rules.pool(z, "day", condition, { bolha = true }, B.Capture.TrackedSpeciesWeight)
	local function w(list: any, id: string): number for _, e in list do if e.id == id then return e.w end end return 0 end
	eq(w(hunt, "bolha"), w(plain, "bolha") * B.Capture.TrackedSpeciesWeight, "peso da Bolha")
	eq(w(hunt, "gotinha"), w(plain, "gotinha"), "as outras não mudam")
	assert(w(hunt, "bolha") / t2 > w(plain, "bolha") / t1 * 2, "seguir mais que dobra a chance")
	-- seguir não faz nascer espécie fora do lugar nem fora de hora
	eq(w(Rules.pool(z, "day", condition, { geodo = true }, 5), "geodo"), 0, "Geodo na Lagoa")
	eq(w(Rules.pool(zone("forest"), "day", condition, { geodo = true }, 5), "geodo"), 0, "Geodo de dia")
end

function T.sorteio_respeita_os_pesos()
	local z = zone("hill")
	local pool, total = Rules.pool(z, "storm", condition)
	local n: { [string]: number } = {}
	for i = 0, 9999 do local id = Rules.pick(pool, total, i / 10000) :: string n[id] = (n[id] or 0) + 1 end
	for _, e in pool do assert(math.abs((n[e.id] or 0) / 10000 - e.w / total) < 0.01, e.id) end
	eq(Rules.pick({}, 0, 0.5), nil, "lista vazia")
	assert(Rules.pick(pool, total, 1), "a ponta do sorteio também vale")
end

function T.vagas_so_contam_criatura_solta()
	local M = B.Map
	local function cap(heads: number): number return Rules.cap(4, heads, M.CrowdFrom, M.CrowdStep, M.CrowdMax) end
	eq(cap(0), 4, "vazia") eq(cap(2), 4, "dupla") eq(cap(12), 10, "doze pessoas") eq(cap(99), 4 + M.CrowdMax, "teto")
	assert(not Rules.wants(4, 0, 4, false), "cheia não repõe")
	assert(Rules.wants(3, 0, 4, false), "falta uma")
	assert(not Rules.wants(3, 1, 4, false), "a vencida espera os 25 s")
	assert(not Rules.wants(0, 4, 4, false), "sozinho, venceu as quatro: espera")
	assert(Rules.wants(0, 12, 12, true), "com muita gente nunca fica sem nenhuma")
end

function T.aviso_da_area_diz_o_nivel_de_verdade()
	local a, b = Rules.zoneLevel(zone("pond"), Enemies.wildLevel, 1)
	eq(a, 1, "Lagoa, nível 1") eq(b, 3, "Lagoa, nível 1")
	a, b = Rules.zoneLevel(zone("pond"), Enemies.wildLevel, 8)
	eq(a, 7, "acompanha quem chega") eq(b, 7, "todas acompanham")
	a, b = Rules.zoneLevel(zone("pond"), Enemies.wildLevel, 20)
	eq(a, 10, "para no teto da área") eq(b, 10, "teto")
	a, b = Rules.zoneLevel(zone("forest"), Enemies.wildLevel, 5)
	eq(a, 4, "Mata") eq(b, 6, "Mata")
end

function T.rotina_tem_tres_horarios()
	local seen: { [string]: number } = {}
	for c = 0, 23.9, 0.1 do local r = Rules.routine(c) seen[r] = (seen[r] or 0) + 1 end
	assert(seen.work and seen.fire and seen.home, "trabalho, fogueira e casa")
	assert(seen.work > seen.fire and seen.work > seen.home, "a maior parte do dia no trabalho")
	eq(Rules.routine(12), "work", "meio-dia") eq(Rules.routine(20), "fire", "começo da noite") eq(Rules.routine(2), "home", "madrugada")
	eq(Rules.habit(6), "drink", "cedo") eq(Rules.habit(23), "sleep", "tarde") eq(Rules.habit(14), "roam", "de tarde")
end

function T.lama_perto_da_lagoa_e_nas_trilhas_molhadas()
	local c = W.Pond.center
	assert(not W.muddy(c.X, c.Z, true), "dentro d'água não fica pegada")
	assert(W.muddy(c.X - 27, c.Z, false), "beira da Lagoa, mesmo no seco")
	assert(not W.muddy(72, 21, false) and W.muddy(72, 21, true), "trilha do Morro só vira lama molhada")
	assert(not W.muddy(0, -300, true), "longe de tudo não")
	assert(#W.Puddles >= 6, "poças")
	for _, q in W.Puddles do assert(q.size >= 2 and q.size <= 4, "tamanho da poça") end
end

function T.encontro_na_estrada_nao_repete_ate_a_lista_acabar()
	local rng = Random.new(5)
	local seen: { [string]: boolean } = {}
	local last: string? = nil
	local first: { [string]: number } = {}
	for i = 1, #Road.Order do
		local id = Rules.nextRoad(Road.Order, seen, rng:NextNumber()) :: string
		assert(not first[id], "repetiu antes de a lista acabar: " .. id)
		first[id] = i
		last = id
		Rules.sawRoad(Road.Order, seen, id)
	end
	for _ = 1, 200 do
		local id = Rules.nextRoad(Road.Order, seen, rng:NextNumber()) :: string
		assert(id ~= last, "a mesma pessoa duas vezes seguidas")
		last = id
		Rules.sawRoad(Road.Order, seen, id)
	end
	eq(Rules.nextRoad({ "a" }, { a = true }, 0.5), "a", "lista que encolheu não trava")
	eq(Rules.nextRoad({}, {}, 0.5), nil, "lista vazia")
end

function T.encontros_completos_nas_duas_linguas_e_com_premio_pequeno()
	assert(#Road.Order >= 6 and #Road.Order <= 8, "de 6 a 8 encontros")
	local looks: { [string]: string } = {}
	local function text(t: any, max: number, who: string)
		assert(type(t) == "table" and #t.pt > 0 and #t.en > 0, who .. ": falta uma língua")
		assert(utf8.len(t.pt) :: number <= max and utf8.len(t.en) :: number <= max, who .. ": texto comprido demais")
	end
	for id in Road.Meets do assert(table.find(Road.Order, id), "fora da lista: " .. id) end
	for _, id in Road.Order do
		local m = Road.Meets[id]
		text(m.name, 14, id) text(m.trade, 20, id) text(m.ask, 115, id)
		local a = m.app
		local look = table.concat({ a.body, a.hair, a.outfit, a.skin, a.hairColor, a.prop or "" }, ",")
		assert(not looks[look], id .. " é gêmeo de " .. tostring(looks[look]))
		looks[look] = id
		eq(#m.choices, 2, id .. ": uma decisão, duas respostas")
		assert(m.choices[1].id ~= m.choices[2].id, id .. ": respostas com o mesmo id")
		for _, c in m.choices do
			text(c.label, 28, id) text(c.reply, 115, id)
			assert(c.id ~= "close", id .. ": close é de sair")
			local g = c.give
			-- em ouro: 1 Selo custa o preço da loja; 3 materiais fazem 1 óleo
			local worth = (g.gold or 0) + (g.seals or 0) * B.Economy.Prices.seal + (if g.mat then (g.n or 1) * B.Economy.Prices.oil / B.Materials.OilCost else 0)
			assert(worth >= 15 and worth <= 45, id .. "/" .. c.id .. ": prêmio fora da faixa pequena: " .. worth)
			assert(g.mat == nil or Road.Elements[g.mat] ~= nil and Cards.Elements[g.mat] ~= nil, id .. ": elemento que não existe")
		end
	end
	assert(Road.Forget > Road.Far and Road.Near < Road.Far, "distâncias")
	for i, s in Road.Spots do
		local gap = W.pathGap(s.X, s.Z)
		assert(gap > 0 and gap < 6, ("lugar %d fora da beira da trilha: %.1f"):format(i, gap))
	end
end

function T.radar_mostra_o_mais_perto()
	local function best(list: any): any local p = Rules.radar(list, B.Map.RadarRange) return p and p.id end
	eq(best({}), nil, "nada por perto")
	eq(best({ { kind = "elite", dist = 999, id = "longe" } }), nil, "fora do alcance")
	eq(best({ { kind = "elite", dist = 40, id = "e" }, { kind = "clue", dist = 90, id = "c" } }), "e", "o mais perto")
	eq(best({ { kind = "elite", dist = 40, id = "e" }, { kind = "clue", dist = 45, id = "c" } }), "c", "empate: pista primeiro")
	eq(best({ { kind = "clue", dist = 45, id = "c" }, { kind = "elite", dist = 40, id = "e" } }), "c", "a ordem da lista não muda nada")
	eq(best({ { kind = "elite", dist = 50, id = "a" }, { kind = "elite", dist = 47, id = "b" } }), "b", "duas Elites: a mais perto")
end
return T
