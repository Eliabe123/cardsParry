--!strict
-- Regras puras que não tinham teste: coleção, opções, visual, talentos, grupo, mapa, textos e história.
local RS = game:GetService("ReplicatedStorage")
local Logic, Configs = RS.Shared.Logic, RS.Shared.Configs
local B = require(Configs.BalanceConfig)
local Cards = require(Configs.Cards)
local Ops = require(Logic.CardOps)
local Deck = require(Logic.DeckValidator)
local Rules = require(Logic.SettingsRules)
local Party = require(Logic.PartyModel)
local Looks = require(Configs.Looks)
local Talents = require(Configs.Talents)
local Text = require(Configs.Text)
local World = require(Configs.World)
local Story = require(Configs.Story)
local CM = require(Logic.CombatMath)
local J = require(Logic.DefenseJudge)
local T: { [string]: () -> () } = {}
local function eq(a: any, b: any, msg: string) if a ~= b then error(msg .. " (veio " .. tostring(a) .. ", esperado " .. tostring(b) .. ")", 2) end end
local function card(id: string, species: string, sync: number, o: any?): any
	local c: any = { uuid = id, species = species, sync = sync, affinity = 0, fusion = 0, shiny = false, origin = "teste" }
	for k, v in o or {} do c[k] = v end
	return c
end
local function slotOf(list: { any }, deck: { string }): any
	local s: any = { cards = {}, deck = deck }
	for _, c in list do s.cards[c.uuid] = c end
	return s
end

T.fusao_so_junta_repetida_fora_do_deck = function()
	local s = slotOf({ card("a", "brasinha", 80), card("b", "brasinha", 60), card("c", "gotinha", 60), card("d", "brasinha", 55) }, { "a", "d" })
	eq(Ops.canFuse(s, "a", "b"), true, "cópia livre funde")
	eq(select(2, Ops.canFuse(s, "a", "a")), "same", "ela mesma")
	eq(select(2, Ops.canFuse(s, "a", "c")), "species", "outra espécie")
	eq(select(2, Ops.canFuse(s, "a", "d")), "indeck", "cópia que está no deck")
	eq(select(2, Ops.canFuse(s, "a", "nada")), "missing", "carta que não existe")
	s.cards.a.fusion = B.SyncRate.MaxFusionBonus
	eq(select(2, Ops.canFuse(s, "a", "b")), "maxed", "já no máximo")
end
T.fusao_nunca_gasta_a_brilhante_nem_a_melhor = function()
	local s = slotOf({ card("a", "brasinha", 70), card("b", "brasinha", 52, { shiny = true }), card("c", "brasinha", 95), card("d", "brasinha", 66), card("e", "brasinha", 58) }, { "a" })
	eq(Ops.bestCopy(s, "a"), "e", "gasta a pior comum")
	s.cards.d, s.cards.e = nil, nil
	eq(Ops.bestCopy(s, "a"), nil, "só sobraram a brilhante e a melhor")
end
T.soltar_carta_protege_deck_e_unicas = function()
	local s = slotOf({ card("a", "brasinha", 70), card("b", "brasinha", 60), card("m", "ventania", 90) }, { "a" })
	eq(select(2, Ops.canRelease(s, "a")), "indeck", "carta do deck")
	eq(Ops.canRelease(s, "b"), true, "comum do mapa")
	eq(select(2, Ops.canRelease(s, "m")), "unique", "carta de Chefe")
	eq(select(2, Ops.canRelease(s, "x")), "missing", "carta que não existe")
end
T.formato_do_deck_vindo_do_cliente = function()
	eq(Deck.clean(nil), nil, "nada")
	eq(Deck.clean("abc"), nil, "texto")
	eq(Deck.clean({ 1, 2 }), nil, "números")
	eq(Deck.clean({ a = "b" }), nil, "chave que não é posição")
	eq(Deck.clean({ [1] = "a", [3] = "b" }), nil, "lista com buraco")
	local ok = Deck.clean({ "a", "b" })
	eq(ok ~= nil and #ok, 2, "lista boa")
end
T.opcoes_so_aceitam_tipo_e_faixa = function()
	eq((Rules.clean("musicVolume", 0 / 0)), false, "volume que não é número de verdade")
	eq((Rules.clean("musicVolume", "1")), false, "volume em texto")
	eq(select(2, Rules.clean("sfxVolume", 9)), 1, "volume acima do máximo")
	eq((Rules.clean("assisted", 1)), false, "sim ou não com número")
	eq((Rules.clean("language", "fr")), false, "idioma que o jogo não tem")
	eq((Rules.clean("gold", 999)), false, "chave que não é opção")
end
T.visual_so_aceita_o_que_existe = function()
	for key, max in Looks.Max do
		eq(Looks.clean(key, 1), 1, key .. " 1")
		eq(Looks.clean(key, max), max, key .. " no máximo")
		for _, bad in { 0, max + 1, 1.5, 0 / 0, math.huge, "1", {} } :: { any } do eq(Looks.clean(key, bad), nil, key .. " com " .. tostring(bad)) end
	end
	eq(Looks.clean("prop", 1), nil, "chave que não existe")
end
T.visual_de_nascenca_varia_e_se_repete = function()
	local seen: { [string]: boolean } = {}
	local kinds = 0
	for id = 1, 60 do
		local a, b = Looks.first(id), Looks.first(id)
		local k = a.hair .. "/" .. a.hairColor .. "/" .. a.outfit
		eq(b.hair .. "/" .. b.hairColor .. "/" .. b.outfit, k, "mesma conta, mesmo visual")
		for _, key in Looks.Order do if Looks.clean(key, a[key]) == nil then error("visual fora da faixa: " .. key) end end
		if not seen[k] then seen[k] = true kinds += 1 end
	end
	if kinds < 30 then error("só " .. kinds .. " visuais em 60 contas") end
	for i, t in Looks.Tones do eq(Looks.skinFor(t), i, "tom " .. i) end
	eq(Looks.skinFor(Color3.fromRGB(0, 255, 0)), 1, "avatar verde")
end
T.melhorar_arma_sobe_ate_o_teto = function()
	local Gear = require(Configs.Gear)
	eq(Gear.weaponLevel({}, "bow"), 0, "save antigo, sem níveis")
	eq(Gear.weaponLevel({ weaponLevels = { bow = 99 } }, "bow"), #Gear.UpgradeCosts, "nunca passa do teto")
	eq(Gear.weaponMult(0), 1, "sem melhoria não muda nada")
	local last = 0
	for _, c in Gear.UpgradeCosts do if c <= last then error("o preço tem de subir") end last = c end
end
T.trocar_talento_devolve_as_mesmas_opcoes = function()
	local o = Talents.Order
	local got = Talents.reoffer(Random.new(3), { o[4], o[5] }, o[1], { o[1], o[2], o[3] }, nil, 3)
	eq(table.concat(got, ","), table.concat({ o[1], o[2], o[3] }, ","), "mesmas 3")
	for seed = 1, 40 do
		local r = Talents.reoffer(Random.new(seed), { o[2], o[5] }, o[1], { o[1], o[2], o[3] }, nil, 3)
		eq(#r, 3, "completa até 3")
		local seen: { [string]: boolean } = {}
		for _, id in r do
			if seen[id] then error("repetido " .. id) end
			seen[id] = true
			if id == o[2] or id == o[5] then error("ofereceu um que já tem") end
		end
		if not seen[o[1]] then error("não devolveu o que saiu") end
	end
end
T.recusar_e_sair_limpam_convites = function()
	local A, C, D = { n = "A" }, { n = "C" }, { n = "D" }
	local m = Party.new()
	eq(Party.invite(m, A, C, 0), true, "convida")
	eq(Party.invite(m, D, C, 1), false, "um convite por vez")
	Party.decline(m, C)
	eq(Party.invite(m, D, C, 2), true, "recusou, pode receber outro")
	Party.forget(m, D)
	eq((Party.accept(m, C, 3)), false, "quem convidou saiu do jogo")
end
T.estilo_cai_com_golpe_e_nunca_fica_negativo = function()
	for _, pts in { 0, 10, 40, 210, 500, 900 } do
		local after = CM.styleAfterHit(pts)
		if after < 0 or after > pts then error("de " .. pts .. " foi para " .. after) end
	end
	if 500 - CM.styleAfterHit(500) <= 110 - CM.styleAfterHit(110) then error("no alto tem de doer mais") end
	local last = 0
	for pts = 0, 700, 5 do
		local i = CM.rankIndex(pts)
		if i < last then error("degrau desceu") end
		last = i
		local f = CM.rankFrac(pts)
		if f < 0 or f > 1 then error("barra fora da faixa em " .. pts) end
	end
	eq(CM.rankOf(0), "D", "começo") eq(CM.rankOf(700), "SS", "topo")
end
T.toque_com_numero_estranho_nunca_acerta = function()
	local w = { ParryWindowMs = 150, DodgeWindowMs = 220, LateGraceMs = 0, TriesPerHit = 1 }
	for _, at in { 0 / 0, math.huge, -math.huge } do
		local r = J.judgeCombo({ { ImpactMs = 1000, Telegraph = "Standard" } }, { { AtMs = at, Action = "Parry" } }, w :: any, true)
		eq(r[1], "Hit", "toque em " .. tostring(at))
	end
end
T.mapa_regioes_e_trilhas = function()
	eq(World.biome(0, 8), "village", "centro") eq(World.biome(-48, 52), "pond", "lagoa") eq(World.biome(60, 50), "hill", "morro")
	eq(World.biome(-290, -270), "peak", "pico") eq(World.biome(-200, -242), "peak", "subida do pico") eq(World.biome(-118, -214), "grass", "trecho verde antes da subida") eq(World.biome(335, 115), "burrow", "toca") eq(World.biome(900, 900), "grass", "longe de tudo")
	for _, p in World.Paths do
		for _, pt in p.pts do if World.pathGap(pt[1], pt[2]) > 0 then error("ponto da trilha fora dela") end end
	end
end
T.partituras_em_compasso_e_no_tom = function()
	local Songs = require(game:GetService("StarterPlayer").StarterPlayerScripts.Lib.Songs)
	eq(Songs.midi("A4"), 69, "lá central")
	for _, name in Songs.All do
		local song = Songs[name]
		eq(#song.chords, song.bars, name) eq(#song.bass, song.bars, name)
		local notes = 0
		for at, n in song.melody do
			notes += 1
			if n.midi < 60 or n.midi > 84 then error(name .. " nota fora da voz: " .. n.midi) end
			if at % 8 + n.len > 8 then error(name .. " nota passa do compasso") end
			-- na cabeça do compasso a melodia toca nota do acorde ou a um passo dela
			if at % 8 == 0 then
				local near = 12
				for _, c in song.chords[math.floor(at / 8) + 1] do local d = math.abs(n.midi - c) % 12 near = math.min(near, d, 12 - d) end
				if near > 2 then error(name .. " nota solta no compasso " .. math.floor(at / 8) + 1) end
			end
		end
		if notes < song.bars * 2 then error(name .. " quase sem melodia") end
	end
end
T.idioma_pela_conta = function()
	eq(Text.of("pt-br"), "pt", "Brasil") eq(Text.of("PT-pt"), "pt", "Portugal") eq(Text.of("en-us"), "en", "EUA") eq(Text.of("es-es"), "en", "Espanha") eq(Text.of(nil), "en", "sem idioma")
end
-- toda frase com português tem inglês, e o contrário, em todas as configurações
T.todo_texto_tem_os_dois_idiomas = function()
	local n = 0
	local seen: { [any]: boolean } = {}
	local function walk(v: any, path: string)
		if type(v) ~= "table" or seen[v] then return end
		seen[v] = true
		if type(v.pt) == "string" or type(v.en) == "string" then
			n += 1
			if type(v.pt) ~= "string" or type(v.en) ~= "string" or v.pt == "" or v.en == "" then error("falta um idioma em " .. path) end
		end
		for k, x in v do walk(x, path .. "." .. tostring(k)) end
	end
	for _, m in Configs:GetChildren() do if m:IsA("ModuleScript") then walk(require(m) :: any, m.Name) end end
	if n < 150 then error("só achei " .. n .. " textos: o teste não está olhando o lugar certo") end
end
T.contratos_completos = function()
	eq(#Story.Order, 3, "três contratos")
	for _, id in Story.Order do
		local c = (Story.Contracts :: any)[id]
		local ends = 0
		if not (Story.Npcs :: any)[c.npc] then error(id .. ": morador que não existe") end
		if not Cards.Species[c.card] or not Cards.Species[c.target.species] then error(id .. ": carta que não existe") end
		if #c.clues < 3 then error(id .. ": faltam pistas") end
		local flags: { [string]: boolean } = {}
		for name, e in c.endings do
			ends += 1
			for _, f in { "label", "cost", "done", "rewards", "friend", "flag" } do if e[f] == nil then error(id .. "/" .. name .. ": falta " .. f) end end
			if flags[e.flag] then error(id .. ": dois finais com a mesma consequência") end
			flags[e.flag] = true
		end
		if not c.later then error(id .. ": sem consequência tardia") end
		if ends < 2 then error(id .. " tem só " .. ends .. " final") end
	end
	for _, id in Story.PastOrder do
		local p = (Story.Past :: any)[id]
		if #Talents.byAttr(p.attr) == 0 then error("passado " .. id .. " aponta para atributo sem talento") end
		for cid in p.bonus do if not (Story.Contracts :: any)[cid] then error("passado " .. id .. " dá bônus em contrato que não existe") end end
	end
end
T["dica da derrota fala do que a pessoa fez"] = function()
	local Tip = require(Logic.DefeatTip)
	local function f(o: any) local b: any = { flask = 0, ap = 0, parries = 0, parryTries = 0, purple = 0, fakes = 0 } for k, v in o do b[k] = v end return b end
	local function keys(o: any): string local l = {} for _, w in Tip.reasons(f(o)) do table.insert(l, w.k) end return table.concat(l, " ") end
	if keys({}) ~= "" then error("sem erro, sem motivo") end
	if keys({ flask = 2 }) ~= "flask" then error("frasco cheio") end
	if keys({ parries = 1, parryTries = 6 }) ~= "parry" then error("errou quase todos os Parries") end
	if keys({ parries = 3, parryTries = 6 }) ~= "" then error("metade certa não é erro") end
	if keys({ parries = 0, parryTries = 3 }) ~= "" then error("três tentativas é pouco para julgar") end
	if keys({ purple = 2, fakes = 3 }) ~= "special fake" then error("roxo e finta") end
	-- só manda usar carta que a pessoa tem
	local windy = Tip.reasons(f({ mine = "Wind", foe = "Fire", owned = { Wind = true, Water = true } }))[1]
	if windy == nil or windy.k ~= "weak" or windy.c ~= "Water" then error("Vento apanha de Fogo, e quem vence Fogo é Água, que está na coleção") end
	if keys({ mine = "Wind", foe = "Fire", owned = { Wind = true } }) ~= "" then error("sem carta melhor não há o que mandar") end
	local team = { { species = "brasinha", element = "Fire" }, { species = "gotinha", element = "Water" } }
	if Tip.reasons(f({ mine = "Wind", foe = "Fire", team = team, owned = { Water = true } }))[1].s ~= "gotinha" then error("a carta certa já está no baralho: diz o nome dela") end
	if Tip.reasons(f({ mine = "Wind", foe = "Fire", team = { team[1] } }))[1].s ~= "brasinha" then error("sem quem vença, troca por quem não apanha") end
	if keys({ mine = "Water", foe = "Fire" }) ~= "" then error("com vantagem não há o que dizer") end
	-- o poder da Elite e a Sequência derrubam gente: a tela diz qual foi e quanto pesou
	if keys({ elite = "Thirsty", purple = 3 }) ~= "elite special" then error("Elite vem antes do golpe errado") end
	if keys({ streak = 3 }) ~= "" or Tip.reasons(f({ streak = 7 }))[1].m ~= 84 then error("Sequência de 7 bate 84% mais forte; até 3 não pesa") end
	if keys({ dodges = 1, dodgeTries = 5 }) ~= "dodge" or keys({ dodges = 3, dodgeTries = 5 }) ~= "" then error("quem só esquiva também recebe dica") end
	if keys({ held = 3 }) ~= "held" or keys({ held = 2 }) ~= "" then error("golpe segurado") end
	if keys({ flask = 1, ap = 9, parries = 0, parryTries = 9 }) ~= "flask parry ap" then error("ordem de importância") end
	-- no fim vem o que dá para fazer agora, e só quando é verdade
	if keys({ held = 3, talent = true, gold = 300, armCost = 280, level = 8, foeLevel = 9 }) ~= "held talent arm level" then error("ações depois do motivo da luta") end
	if keys({ gold = 100, armCost = 280, level = 9, foeLevel = 9 }) ~= "save" or Tip.reasons(f({ gold = 100, armCost = 280 }))[1].n ~= 180 then error("sem ouro, diz quanto falta") end
	if keys({ gold = 9999, level = 9, foeLevel = 5 }) ~= "" then error("arma no máximo e inimigo mais fraco: nada a mandar") end
end
return T
