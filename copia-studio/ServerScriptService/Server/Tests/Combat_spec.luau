--!strict
local Shared = game.ReplicatedStorage.Shared
local CM = require(Shared.Logic.CombatMath)
local Pat = require(Shared.Logic.Pattern)
local B = require(Shared.Configs.BalanceConfig)
local Enemies = require(Shared.Configs.Enemies)
local Reg = require(game.ServerScriptService.Server.Core.ModifierRegistry)
local function eq(a: any, b: any, msg: string?) if a ~= b then error((msg or "") .. " esperado " .. tostring(b) .. " veio " .. tostring(a), 2) end end
local T: { [string]: () -> () } = {}

T.dano_formula_base = function()
	-- 100 atk, potência 100, def 0 = 100
	eq(CM.damage(100, 100, 0), 100)
	-- defesa 100 corta pela metade
	eq(CM.damage(100, 100, 100), 50)
	-- elemento, qte e break multiplicam e só arredonda no fim
	eq(CM.damage(100, 100, 0, { element = 1.25, qte = true, broken = true }), math.floor(100 * 1.25 * 1.25 * 1.5 + 0.5))
	eq(CM.damage(1, 1, 500), 1, "mínimo 1")
end
T.captura_primeira_sempre_funciona = function()
	eq(CM.captureChance("Epic", false, true), 1)
	eq(CM.captureChance("Common", true, false), 0.8) eq(CM.captureChance("Rare", true, false), 0.5) eq(CM.captureChance("Epic", true, false), 0.3)
	if math.abs(CM.captureChance("Common", false, false) - 0.8 / 3) > 1e-9 then error("fora do break = um terço") end
end
T.reacao = function()
	eq(CM.reaction("Fire", "Water"), true) eq(CM.reaction("Water", "Lightning"), true) eq(CM.reaction("Fire", "Lightning"), false) eq(CM.reaction(nil, "Water"), false)
end
T.rank_de_estilo = function()
	eq(CM.rankOf(0), "D") eq(CM.rankOf(40), "C") eq(CM.rankOf(109), "C") eq(CM.rankOf(110), "B") eq(CM.rankOf(10000), "SS")
	eq(CM.rankFrac(0), 0) eq(CM.rankFrac(75), 0.5) eq(CM.rankFrac(10000), 1)
	eq(CM.styleAfterHit(10), 0) eq(CM.styleAfterHit(400) < 340, true, "um golpe tira do S")
end
T.custo_do_deck_por_nivel = function()
	eq(CM.deckCostLimit(1), 12) eq(CM.deckCostLimit(20), 24)
	local prev = 0 for l = 1, 20 do local c = CM.deckCostLimit(l) if c < prev then error("deck cost não pode cair") end prev = c end
end
T.xp_sobe_nivel_e_para_no_20 = function()
	local lv, x, ups = CM.addXP(1, 0, CM.xpForLevel(1) + 5)
	eq(lv, 2) eq(x, 5) eq(ups, 1)
	local l2 = CM.addXP(20, 0, 99999) eq(l2, 20)
end
T.padrao_respeita_espacamento_e_preparo = function()
	local rng = Random.new(5)
	for _ = 1, 300 do
		local combo = Pat.generateMob(rng, B.Enemies.Boss3, { swift = true, treacherous = true })
		local seed = Pat.build(combo)
		local prev = nil
		for i, h in seed.hits do
			if h.ImpactMs - h.CueMs < B.Defense.MinTelegraphMs then error("preparo curto no golpe " .. i) end
			if prev and h.ImpactMs - prev < B.Defense.MinHitSpacingMs then error("golpes colados: " .. (h.ImpactMs - prev)) end
			prev = h.ImpactMs
		end
	end
end
T.bosses_tem_ritmos_diferentes = function()
	local function sig(b: any) local n = {} for i, c in b.combos do local k = {} for _, h in c do table.insert(k, h.kind .. (h.fake and "F" or "")) end n[i] = table.concat(k, ",") end return table.concat(n, "|") end
	local s1, s2, s3 = sig(Enemies.Bosses.boss1), sig(Enemies.Bosses.boss2), sig(Enemies.Bosses.boss3)
	if s1 == s2 or s2 == s3 or s1 == s3 then error("ritmos iguais") end
	if s1:find("F") then error("boss 1 não tem finta") end
	if not s2:find("F") or not s3:find("F") then error("boss 2 e 3 têm fintas") end
	if not s2:find("Delayed") then error("boss 2 tem golpe atrasado") end
	-- tamanho dos combos: boss1 2 a 4, boss2 3 a 5, boss3 4 a 6
	local function range(b: any) local lo, hi = 99, 0 for _, c in b.combos do lo = math.min(lo, #c) hi = math.max(hi, #c) end return lo, hi end
	local a, b2 = range(Enemies.Bosses.boss1) eq(a, 2) eq(b2, 4)
	local c, d = range(Enemies.Bosses.boss2) eq(c, 3) eq(d, 5)
	local e, f = range(Enemies.Bosses.boss3) eq(e, 4) eq(f, 6)
end
T.chefes_tem_tres_fases_e_usam_todos_os_combos = function()
	for id, b in Enemies.Bosses do
		eq(#b.phases, 3, id)
		local used = {}
		local last = 2
		for i, ph in b.phases do
			eq(ph.below < last, true, id .. " fases em ordem") last = ph.below
			-- a mostra da novidade é mais curta que os combos da fase, e a fase nova sempre tem uma
			if i > 1 then eq(ph.first ~= nil, true, id .. " mostra da fase") end
			if ph.first then for _, c in ph.combos do eq(#ph.first < #b.combos[c], true, id .. " mostra mais curta") end end
			for _, c in ph.combos do eq(b.combos[c] ~= nil, true, id .. " combo existe") used[c] = true end
			if i > 1 then eq(ph.line ~= nil and #ph.line.pt > 0 and #ph.line.en > 0, true, id .. " fala da fase") end
		end
		for i in b.combos do eq(used[i], true, id .. " combo sem uso") end
	end
end
T.criatura_acompanha_o_nivel_ate_o_teto = function()
	eq(Enemies.wildLevel(3, 10, 1), 3, "nunca abaixo do nível dela")
	eq(Enemies.wildLevel(2, 10, 7), 6, "um abaixo do jogador")
	eq(Enemies.wildLevel(2, 10, 20), 10, "para no teto da área")
	eq(Enemies.wildLevel(4, nil, 20), 4, "contrato tem nível fixo")
	eq(Enemies.isWeak(10, 20), true) eq(Enemies.isWeak(10, 14), false)
end
T.relatorio_valido_e_ataques_recusados = function()
	local seed = Pat.build({ { gap = 800, kind = "Normal" }, { gap = 800, kind = "Normal" } })
	local last = seed.hits[2].ImpactMs
	local good = { nonce = "n1", turn = 3, presses = { { AtMs = seed.hits[1].ImpactMs - 50, Action = "Parry" }, { AtMs = last - 60, Action = "Parry" } } }
	local ok = Pat.validateReport(seed, "n1", 3, good, last + 100, false, false) eq(ok, true)
	eq((Pat.validateReport(seed, "n1", 3, good, last + 100, true, false)), false, "repetido")
	local bad1 = table.clone(good) bad1.turn = 2 eq((Pat.validateReport(seed, "n1", 3, bad1, last + 100, false, false)), false, "outro turno")
	local bad2 = table.clone(good) bad2.nonce = "x" eq((Pat.validateReport(seed, "n1", 3, bad2, last + 100, false, false)), false, "nonce")
	eq((Pat.validateReport(seed, "n1", 3, good, last - 500, false, false)), false, "do futuro (cedo demais)")
	eq((Pat.validateReport(seed, "n1", 3, good, seed.durationMs + 2000, false, false)), false, "atrasado")
	local bad3 = { nonce = "n1", turn = 3, presses = { { AtMs = 99999, Action = "Parry" } } } eq((Pat.validateReport(seed, "n1", 3, bad3, last + 100, false, false)), false, "toque no futuro")
	local bad4 = { nonce = "n1", turn = 3, presses = { { AtMs = 100, Action = "Heal" } } } eq((Pat.validateReport(seed, "n1", 3, bad4, last + 100, false, false)), false, "ação proibida")
	local bad5 = { nonce = "n1", turn = 3, presses = { { AtMs = 100, Action = "TrapTrigger" } } } eq((Pat.validateReport(seed, "n1", 3, bad5, last + 100, false, false)), false, "armadilha sem armar")
end
T.modificadores_aplicam_so_quem_tem = function()
	Reg.clear()
	Reg.register("Gatilho", "t", function(_, v) return v * 1.3 end)
	Reg.register("Outro", "t", function(_, v) return v + 5 end)
	eq(Reg.apply("t", { Gatilho = true }, {}, 100), 130)
	eq(Reg.apply("t", {}, {}, 100), 100)
	eq(Reg.apply("t", { Gatilho = true, Outro = true }, {}, 100), 135) -- ordem estável por nome: Gatilho antes de Outro
	Reg.clear()
end
return T
