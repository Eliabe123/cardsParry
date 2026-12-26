--!strict
-- Save v3, prêmio raro, regra do dia, opções e visuais: as peças que todos os sistemas novos usam.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Schema = require(Shared.Logic.PlayerSchema)
local Drops = require(Shared.Logic.Drops)
local Daily = require(Shared.Logic.DailyRules)
local Focus = require(Shared.Logic.Focus)
local Rules = require(Shared.Logic.SettingsRules)
local B = require(Shared.Configs.BalanceConfig)
local Cards = require(Shared.Configs.Cards)
local Cosmetics = require(Shared.Configs.Cosmetics)
local Enemies = require(Shared.Configs.Enemies)
local Unlocks = require(Shared.Logic.Unlocks)
local Pattern = require(Shared.Logic.Pattern)
local function eq(a: any, b: any, m: string) if a ~= b then error(("%s (veio %s, esperado %s)"):format(m, tostring(a), tostring(b)), 2) end end
local function near(a: number, b: number, tol: number, m: string) if math.abs(a - b) > tol then error(("%s (veio %.5f, esperado %.5f ± %.5f)"):format(m, a, b, tol), 2) end end
local T = {}

function T.save_v2_vira_v3_sem_perder_nada()
	local old = { version = 2, createdAt = 50, slots = { slot1 = { id = "slot1", name = "Ana", createdAt = 60, gold = 777, seals = 4, flags = { own_bow = true, relic_perola = true, card_anzol = true }, stats = { wins = 9, bossWins = { boss1 = 2 }, parries = 5, playSeconds = 0 }, trainer = { level = 7, weapon = "bow", relics = { "perola" } }, cards = {}, album = { seen = {}, weakness = {}, captured = {} }, activeBattle = false } }, settings = { language = "en", reducedShake = true, musicVolume = 0.25 }, referrals = {} }
	local n = 0
	Schema.migrate(old, function() n += 1 return "u" .. n end)
	Schema.fillDefaults(old)
	eq(old.version, 3, "versão")
	local s = old.slots.slot1 :: any
	eq(s.gold, 777, "ouro") eq(s.trainer.level, 7, "nível") eq(s.stats.bossWins.boss1, 2, "vitórias")
	local seen = {}
	for uuid, g in s.gear do seen[g.kind .. ":" .. g.id] = uuid end
	assert(seen["weapon:crossbow"] and seen["weapon:bow"] and seen["relic:perola"], "toda arma e relíquia ganhou UUID")
	local c = 0 for _ in s.gear do c += 1 end
	eq(c, 3, "nenhuma peça a mais")
	eq((old.settings :: any).shake, 0.5, "menos tremor vira tremor fraco") eq((old.settings :: any).reducedShake, nil, "campo velho sai")
	eq(old.settings.musicVolume, 0.25, "volume fica") eq((old.settings :: any).textScale, 1, "opção nova com valor padrão")
	eq((old :: any).referrals.pending, 0, "indicação") eq(s.stats.streak, 0, "sequência") eq(s.activeBattle, nil, "sem luta pendurada")
	Schema.migrate(old) Schema.fillDefaults(old)
	c = 0 for _ in s.gear do c += 1 end
	eq(c, 3, "carregar de novo não cria peça repetida")
end

function T.premio_raro_um_milhao_de_sorteios()
	local rng = Random.new(20261224)
	local N = 1000000
	for _, tier in { "mob", "elite", "boss" } do
		for _, kind in Drops.Kinds do
			local base1, total1 = Drops.chance(tier, kind, 1, 1)
			local base2, total2 = Drops.chance(tier, kind, 1, 2)
			if base1 == 0 then eq(total2, 0, "sem prêmio, sem chance") continue end
			eq(base1, total1, "sem o dobro as duas chances são iguais") eq(base2, base1, "o dobro não mexe na parte grátis")
			near(total2, base1 * 2, 1e-9, "o dobro dobra a chance mostrada")
			local fell, paid, plain = 0, 0, 0
			for _ = 1, N do
				local r = rng:NextNumber()
				local a = Drops.roll(base1, total1, r, false)
				local b, p = Drops.roll(base2, total2, r, true)
				if a then plain += 1 end
				if b then fell += 1 end
				if p then paid += 1 assert(not a, "marca de pago só no que não cairia sem o passe") end
			end
			local tol = 4 * math.sqrt(base1 * 2 / N)
			near(plain / N, base1, tol, tier .. "/" .. kind .. ": chance da tela") near(fell / N, total2, tol, tier .. "/" .. kind .. ": com 2x") near(paid / N, total2 - base1, tol, tier .. "/" .. kind .. ": parte paga")
		end
	end
end

function T.premio_raro_tem_teto()
	for _, tier in { "mob", "elite", "boss" } do for _, kind in Drops.Kinds do for rank = 1, 6 do
		local base, total = Drops.chance(tier, kind, rank, 2)
		assert(total <= B.Drops.MaxChance + 1e-9, "nunca passa de 50%")
		local p = ((B.Drops :: any)[tier] or {})[kind] or 0
		assert(total <= p * B.Drops.MaxMult + 1e-9, "tudo junto nunca passa de 3x")
		assert(base <= total, "o passe nunca piora")
	end end end
	local fell, paid = Drops.roll(0.03, 0.06, 0.05, false)
	assert(fell and not paid, "Banquete é grátis: não marca como pago")
end

function T.regra_do_dia_igual_para_todos_e_sem_repetir()
	for start = 20000, 20200, 37 do
		local seen: { [string]: boolean } = {}
		local last: any = nil
		for d = start, start + 17 do
			local t, again = Daily.today(d), Daily.today(d)
			eq(t.boss, again.boss, "mesmo dia, mesmo Chefe") eq(t.rule.id, again.rule.id, "mesmo dia, mesma regra") eq(t.level, again.level, "mesmo dia, mesmo nível")
			assert(Enemies.Bosses[t.boss], "Chefe existe") assert(t.level >= 8 and t.level <= 12, "nível entre 8 e 12")
			if last then assert(last.boss ~= t.boss and last.rule.id ~= t.rule.id, "dois dias seguidos são diferentes") end
			last = t
		end
		-- o ciclo de 18 dias começa em múltiplo de 18
		local first = start - start % 18
		for d = first, first + 17 do
			local t = Daily.today(d)
			local k = t.boss .. t.rule.id
			assert(not seen[k], "par repetido em 18 dias: " .. k) seen[k] = true
		end
	end
end

function T.galhos_de_focus_mudam_a_luta()
	local a, b = Focus.nodes({ root = "a", A = "b" }), Focus.nodes({ root = "a", A = "a", apex = "b" })
	assert(a.golpe and not a.folego and b.folego and b.apice_furia, "cada escolha liga o seu efeito")
	eq(next(Focus.nodes(nil)), nil, "carta sem Focus não tem efeito")
	for _, br in Focus.Order do for _, k in { "a", "b" } do
		local p = (Focus.Branches :: any)[br].picks[k]
		assert(p.desc and p.desc.pt ~= "" and p.desc.en ~= "", br .. k .. " tem texto")
		if br ~= "root" then assert(p.node, br .. k .. " tem efeito próprio") end
	end end
	for _, id in Cards.Order do assert(Focus.ApexNames[Cards.Species[id].class], "Overdrive do Ápice com nome para " .. id) end
end

function T.opcoes_novas_so_aceitam_o_que_existe()
	for k, ok in { shake = { 0, 0.5, 1 }, textScale = { 1, 1.15, 1.3 }, swapSides = { true, false }, lowFx = { true, false }, quietGuide = { true, false } } :: any do
		for _, v in ok do assert(Rules.clean(k, v), k .. " aceita " .. tostring(v)) end
	end
	for _, bad in { { "shake", 0.3 }, { "shake", "1" }, { "shake", 0 / 0 }, { "textScale", 9 }, { "swapSides", 1 }, { "lowFx", nil }, { "reducedShake", true } } :: any do assert(not Rules.clean(bad[1], bad[2]), "recusa " .. tostring(bad[1])) end
end

function T.dados_novos_completos()
	local n = 0
	for _, id in Cards.Order do local f = Cards.Species[id].field if f then n += 1 assert(Cards.FieldText[f], id) end end
	assert(n >= 6, "há cartas que ajudam no mapa")
	for _, id in Enemies.EliteOrder do local e = Enemies.Elites[id] assert(e and e.color and e.tip.pt ~= "" and e.tip.en ~= "", id) end
	for _, id in Cosmetics.Order do local c = Cosmetics.Items[id] assert(c and c.id == id and c.name.pt ~= "" and c.how.en ~= "", id) end
	eq(#B.Album.Goals, 4, "4 metas do Álbum")
	for _, g in B.Album.Goals :: any do local id = g.title or g.cosmetic or g.frame if id then assert(Cosmetics.Items[id], "a meta dá um visual que existe: " .. id) end end
end

function T.descobertas_na_ordem_e_sem_perder()
	local slot: any = Schema.newSlot("slot1", "Ana", 0)
	for _, k in Unlocks.Order do assert(not Unlocks.has(slot, k), "nível 1 não vê " .. k) assert(Unlocks.Items[k].tip.en ~= "", k) end
	assert(Unlocks.has(slot, "deck"), "o que não está na lista fica sempre à vista")
	slot.album.captured = { brasinha = 1, pluma = 1 } assert(not Unlocks.has(slot, "album"), "as duas espécies da aula ainda não abrem o Álbum")
	slot.album.captured.bolha = 1 assert(Unlocks.has(slot, "album"), "a terceira abre") slot.album.captured = {}
	slot.trainer.level = 2 assert(Unlocks.has(slot, "trainer") and Unlocks.has(slot, "album") and not Unlocks.has(slot, "relics"), "nível 2")
	slot.flags.relic_perola = true assert(Unlocks.has(slot, "relics"), "quem já tem relíquia vê a aba")
	slot.stats.bossWins.boss1 = 1 assert(Unlocks.has(slot, "daily"), "venceu o 1º Chefe: Memória do Dia")
	slot.cards.a = { species = "bolha" } slot.cards.b = { species = "bolha" } assert(Unlocks.has(slot, "fusion"), "repetida libera a fusão")
	assert(Unlocks.isNew(slot, "daily"), "novo") slot.novelty.daily = true assert(not Unlocks.isNew(slot, "daily"), "visto uma vez só")
	slot.trainer.level = 6
	for _, k in { "trainer", "album", "meals", "elites", "fusion", "focus", "relics", "daily" } do assert(Unlocks.has(slot, k), "nível 6 vê " .. k) end
	slot.trainer.relicUse.perola = B.Relics.LearnWins assert(Unlocks.has(slot, "learn"), "passiva aprendida")
end

function T.toda_classe_tem_ritmo_com_texto()
	for _, id in Cards.Order do local r = Pattern.Rhythms[Cards.Species[id].class] assert(r and r.text.pt ~= "" and r.text.en ~= "", id) end
end
return T
