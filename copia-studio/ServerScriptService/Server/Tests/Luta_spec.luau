--!strict
-- Obra da luta: ritmo por classe, bolsa, Elites só com dados, textos iguais aos números, avisos rápidos.
local Shared = game.ReplicatedStorage.Shared
local B = require(Shared.Configs.BalanceConfig)
local Pat = require(Shared.Logic.Pattern)
local Pouch = require(Shared.Logic.Pouch)
local Focus = require(Shared.Logic.Focus)
local Enemies = require(Shared.Configs.Enemies)
local Rules = require(Shared.Logic.DailyRules)
local Cards = require(Shared.Configs.Cards)
local Talk = require(Shared.Configs.QuickTalk)
local Judge = require(Shared.Logic.DefenseJudge)
local function eq(a: any, b: any, msg: string?) if a ~= b then error((msg or "") .. " esperado " .. tostring(b) .. " veio " .. tostring(a), 2) end end
local T: { [string]: () -> () } = {}

-- junta muitos combos de uma classe e mede
local function sample(mods: any): { gap: number, delayed: number, fake: number, hits: number, combos: number, uneven: number }
	local rng = Random.new(11)
	local out = { gap = 0, delayed = 0, fake = 0, hits = 0, combos = 0, uneven = 0 }
	local n = 0
	for _ = 1, 600 do
		local c = Pat.generateMob(rng, B.Enemies.CommonMob, mods)
		out.combos += 1
		for i, h in c do
			out.hits += 1
			if i > 1 then n += 1 out.gap += h.gap if h.gap ~= c[i - 1].gap then out.uneven += 1 end end
			if h.kind == "Delayed" then out.delayed += 1 end
			if h.fake then out.fake += 1 end
		end
	end
	out.gap /= math.max(1, n)
	return out
end
T.cada_classe_bate_de_um_jeito = function()
	local tank, duel, mage, sup, trap = sample({ class = "Tank" }), sample({ class = "Duelist" }), sample({ class = "Mage" }), sample({ class = "Support" }), sample({ class = "Trapper" })
	eq(tank.gap > duel.gap * 1.4, true, "Tanque é bem mais lento que o Duelista")
	eq(mage.fake > 0, true, "Mago finge") eq(duel.fake + tank.fake + sup.fake, 0, "os outros não fingem")
	eq(sup.uneven, 0, "Suporte não muda a pausa") eq(sup.delayed, 0, "Suporte não atrasa")
	eq(tank.delayed > duel.delayed * 2, true, "o Tanque atrasa mais")
	eq(trap.uneven > 0, true, "Armadilheiro muda o compasso")
end
T.ritmo_nunca_fura_os_limites = function()
	local rng = Random.new(3)
	for class in Pat.Rhythms do
		for _ = 1, 150 do
			local seed = Pat.build(Pat.generateMob(rng, B.Enemies.CommonMob, { class = class, extraHits = 1, tricky = true }))
			local prev = nil
			for _, h in seed.hits do
				if h.ImpactMs - h.CueMs < B.Defense.MinTelegraphMs then error(class .. ": preparo curto") end
				if prev and h.ImpactMs - prev < B.Defense.MinHitSpacingMs then error(class .. ": golpes colados") end
				prev = h.ImpactMs
			end
		end
	end
end
T.primeiras_criaturas_nao_fingem = function()
	local c = sample({ class = "Mage", calm = true })
	eq(c.fake + c.delayed, 0)
	eq(sample({ class = "Mage", calm = true, tricky = true }).fake > 0, true, "a Traiçoeira finge em qualquer nível")
end
T.elite_muda_o_combo_pelos_dados = function()
	local more, base = sample({ class = "Tank", extraHits = 1 }), sample({ class = "Tank" })
	eq(math.abs((more.hits - base.hits) / 600 - 1) < 0.15, true, "um golpe a mais em cada combo")
	eq(sample({ class = "Tank", tricky = true }).fake > 60, true, "tricky finge")
end
T.toda_elite_tem_cor_dica_e_um_efeito = function()
	for _, id in Enemies.EliteOrder do
		local e = Enemies.Elites[id]
		eq(typeof(e.color), "Color3", id) eq(#e.tip.pt > 0 and #e.tip.en > 0, true, id)
		eq(e.shield ~= nil or e.extraHits ~= nil or e.thirst ~= nil or e.reflect ~= nil or e.fury ~= nil or e.tricky ~= nil, true, id .. " muda alguma coisa")
	end
end
T.bolsa_perde_metade_so_quando_desiste = function()
	local s: any = { pouch = { Fire = 5, Water = 1 }, materials = { Fire = 98 }, pouchRisk = true }
	eq(Pouch.count(s.pouch), 6)
	eq(Pouch.lose(s), 4, "3 de Fogo e 1 de Água")
	eq(s.pouch.Fire, 2) eq(s.pouch.Water, nil) eq(s.pouchRisk, false)
	local kept = Pouch.keep(s)
	eq(kept.Fire, 1, "só o que cabe") eq(s.materials.Fire, B.Inventory.MaxMaterials) eq(Pouch.count(s.pouch), 0)
end
-- o texto do cartão repete os números que a luta usa
T.textos_do_focus_dizem_o_numero_certo = function()
	local function says(node: string, n: number)
		for _, br in Focus.Branches do
			for _, pick in br.picks :: any do
				if pick.node == node then
					local s = tostring(math.floor(n * 100 + 0.5))
					eq(pick.desc.pt:find(s .. "%%") ~= nil and pick.desc.en:find(s .. "%%") ~= nil, true, node .. " fala em " .. s .. "%")
				end
			end
		end
	end
	says("folego", B.Focus.EnterHeal) says("instinto", B.Focus.InstinctDamage - 1) says("apice_muralha", B.Focus.WallShield)
	eq(B.Focus.FirstTechPosture, 10) eq(B.Focus.FurySecondHit, 0.5)
	for class in Pat.Rhythms do for _, k in { "a", "b" } do eq(#(Focus.ApexNames :: any)[class][k].pt > 0, true, class .. k) end end
end
T.regras_do_dia_so_usam_campos_que_a_luta_le = function()
	local known = { id = true, name = true, desc = true, noFlask = true, enemyHit = true, playerHit = true, extraHits = true, shield = true, basicAP = true, parryAP = true, reaction = true, plain = true }
	for _, r in Rules.Rules :: any do for k in r do eq(known[k], true, r.id .. "." .. k) end end
end
T.seis_avisos_rapidos_curtos = function()
	eq(#Talk, 6)
	for _, l in Talk do eq(utf8.len(l.pt) :: number <= 16 and utf8.len(l.en) :: number <= 18, true, l.pt) end
end
T.toda_especie_tem_ritmo = function()
	for id, sp in Cards.Species do eq(Pat.Rhythms[sp.class] ~= nil, true, id) end
end
-- de olhos fechados: a pessoa só ouve. No "já!" do golpe comum aperta Parry, no do especial aperta Esquiva, na finta não faz nada
T.da_para_defender_so_pelo_som = function()
	local function blind(combo: any, reaction: number, name: string)
		local seed = Pat.build(combo)
		local presses, last = {}, 0
		for _, c in Pat.cues(seed.hits) do
			if c.name == "go" or c.name == "dodge" then table.insert(presses, { AtMs = c.at + reaction, Action = if c.name == "go" then "Parry" else "Dodge" }) end
			if c.name == "fake" then eq(c.at > last, true, name .. ": a finta não encosta no golpe anterior") end
			last = c.at
		end
		local hits = {}
		for _, h in seed.hits do table.insert(hits, { ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }) end
		local std = (B.Defense :: any).Presets.Standard
		local w = { ParryWindowMs = std.ParryWindowMs, DodgeWindowMs = std.DodgeWindowMs, LateGraceMs = B.Defense.LateGraceMs, TriesPerHit = std.TriesPerHit }
		for i, r in Judge.judgeCombo(hits :: any, presses :: any, w :: any, true) do
			eq(r == "Parry" or r == "Dodge" or r == "PerfectDodge", true, ("%s, golpe %d, reação %d ms: %s"):format(name, i, reaction, tostring(r)))
		end
	end
	-- reação de gente: 0,20 a 0,30 s
	for _, reaction in { 200, 250, 300 } do
		for id, def in Enemies.Bosses do for n, combo in def.combos do blind(combo, reaction, id .. " " .. tostring(n)) end for n, ph in def.phases do if ph.first then blind(ph.first, reaction, id .. " mostra da fase " .. n) end end end
		local rng = Random.new(5)
		for class in Pat.Rhythms do for _ = 1, 40 do blind(Pat.generateMob(rng, B.Enemies.CommonMob, { class = class, tricky = true }), reaction, class) end end
	end
end
T.cada_tipo_de_golpe_tem_o_seu_aviso = function()
	local seed = Pat.build({ { gap = 700, kind = "Normal" }, { gap = 700, kind = "Delayed", delay = 500 }, { gap = 900, kind = "Special" }, { gap = 900, kind = "Normal", fake = 300 } } :: any)
	local names = {}
	for _, c in Pat.cues(seed.hits) do table.insert(names, c.name) end
	eq(table.concat(names, " "), "cue go hold go special dodge fake unfake cue go")
end
return T
