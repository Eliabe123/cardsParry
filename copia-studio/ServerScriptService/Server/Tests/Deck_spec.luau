--!strict
local Shared = game.ReplicatedStorage.Shared
local V = require(Shared.Logic.DeckValidator)
local Tal = require(Shared.Configs.Talents)
local Cards = require(Shared.Configs.Cards)
local function eq(a: any, b: any, msg: string?) if a ~= b then error((msg or "") .. " esperado " .. tostring(b) .. " veio " .. tostring(a), 2) end end
local T: { [string]: () -> () } = {}
local function mk(ids: { string }): ({ string }, { [string]: { species: string } })
	local deck, by = {}, {}
	for i, id in ids do local u = "u" .. i table.insert(deck, u) by[u] = { species = id } end
	return deck, by
end
T.deck_acima_do_custo_recusado = function()
	local d, by = mk({ "ventania", "tocaia", "lume" }) -- 6+6+4 = 16 > 12
	local r = V.validate(d, by, 1) eq(r.ok, false) eq(r.cost, 16)
	eq(V.validate(d, by, 20).ok, true, "no nível 20 o limite é 24")
end
T.deck_especie_repetida_e_carta_alheia = function()
	local d, by = mk({ "brasinha", "gotinha" }) by["u2"].species = "brasinha"
	eq(V.validate(d, by, 1).ok, false)
	eq(V.validate({ "zzz" }, {}, 1).ok, false)
end
T.deck_tamanho_maximo_6 = function()
	local d, by = mk({ "brasinha", "gotinha", "pluma", "cascalho", "maresia", "pedraio", "anzol" })
	eq(V.validate(d, by, 20).ok, false)
end
T.sinergia_deterministica = function()
	local d, by = mk({ "brasinha", "fagulha", "forjao" }) -- 3 de Fogo; classes todas diferentes
	local r1 = V.validate(d, by, 20) local r2 = V.validate(d, by, 20)
	eq(r1.atkBonus, r2.atkBonus)
	if math.abs(r1.atkBonus - 0.14) > 1e-9 then error("3 do mesmo elemento = 14%, veio " .. r1.atkBonus) end
	local r3 = V.validate(d, by, 20, 1.2)
	if math.abs(r3.atkBonus - 0.168) > 1e-9 then error("Laço Forte +20%: " .. r3.atkBonus) end
end
T.sinergia_de_classe = function()
	local d, by = mk({ "brasinha", "gotinha" }) -- 2 Duelistas, elementos diferentes
	local r = V.validate(d, by, 20)
	eq(#r.synergies, 1) eq(r.synergies[1].kind, "class")
end
T.vinte_talentos_cinco_atributos = function()
	eq(#Tal.Order, 20)
	for _, a in Tal.AttrOrder do eq(#Tal.byAttr(a), 4, a) end
	local team = 0 for _, id in Tal.Order do if Tal.Talents[id].team then team += 1 end end eq(team, 5)
end
T.sorteio_de_talento_tem_3_e_um_do_atributo_dono = function()
	local rng = Random.new(3)
	for _ = 1, 200 do
		local owned = { "gatilho", "olho_clinico" }
		local r = Tal.roll(rng, owned, nil, 3) eq(#r, 3)
		local has = false for _, id in r do if Tal.Talents[id].attr == "arm" then has = true end if table.find(owned, id) then error("repetiu talento") end end
		if not has then error("sem opção do atributo que já tem") end
	end
	local r1 = Tal.roll(rng, {}, "ref", 3) local hasRef = false for _, id in r1 do if Tal.Talents[id].attr == "ref" then hasRef = true end end
	eq(hasRef, true, "1ª escolha: passado")
end
T.sorteio_deterministico_com_a_mesma_semente = function()
	local a = Tal.roll(Random.new(11), {}, "vit", 3) local b = Tal.roll(Random.new(11), {}, "vit", 3)
	eq(table.concat(a, ","), table.concat(b, ","))
end
T.vinte_cartas_dez_escolhas = function()
	eq(#Cards.Order, 20)
end
return T
