--!nocheck
-- Compara jeitos de jogar, baralhos, armas, talentos e relíquias com o mesmo jogador, nos três Chefes.
-- uso: lune run estrategias <lutas> <perfil> <planos|baralhos|armas|talentos|reliquias> [atual]
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
if process.args[4] ~= "atual" then require("./proposta")(G) end
-- DOM="Power=120,Lightning=2" troca números do Domínio só nesta conta
for k, v in string.gmatch(process.env.DOM or "", "(%a+)=([%d%.]+)") do G.B.Domain[k] = tonumber(v) end
L.CustoDominio = G.B.Domain.AP
math.randomseed(21)
local N = tonumber(process.args[1]) or 300
local pf = process.args[2] or "medio"
local parte = process.args[3] or "planos"
local dodge = table.clone(L.Perfis[pf]) dodge.style = "dodge"
local strong = {} for a, b in G.B.Elements.StrongAgainst do strong[b] = a end -- elemento -> quem vence ele
local function linha(nome, fn, plano, hab)
	local out = ("%-32s"):format(nome)
	for _, id in { "boss1", "boss2", "boss3" } do
		local boss = G.Enemies.Bosses[id]
		local r = T.mede(G, L, N, function() return { fn(boss) } end, { kind = "boss", bossId = id, level = boss.level }, hab or L.Perfis[pf], L.Planos[plano])
		out ..= ("  %3.0f%% %4.0f s %4.1f t"):format(r.win, if r.win > 0 then r.secsWin else r.secs, r.turns)
	end
	print(out)
end
print(("== %s, perfil %s, %d lutas por conta"):format(parte, pf, N))
if parte == "planos" then
	for _, pl in { "apertador", "basico", "tecnica", "quebra", "reacao", "esperto", "completo" } do
		linha(pl, function(b) return T.player(G, b.level, b.element, if pl == "reacao" then { oil = "Fire" } else nil) end, pl)
	end
	linha("completo, só Esquiva", function(b) return T.player(G, b.level, b.element) end, "completo", dodge)
elseif parte == "dominio" then
	-- o mesmo baralho com cada elemento na frente, sem e com Domínio
	for _, sp in { "brasinha", "maresia", "fagulha", "zunido", "pluma", "pedraio", "cascalho" } do
		local el = G.Cards.Species[sp].element
		for _, pl in { "completo", "dominio" } do
			linha(("%s (%s) %s"):format(sp, el, pl), function(b) local d = { sp } for _, o in { "gotinha", "brasinha", "pluma", "raiz" } do if o ~= sp then table.insert(d, o) end end return T.player(G, b.level, b.element, { deck = d, van = sp }) end, pl)
		end
	end
elseif parte == "baralhos" then
	local decks = {
		{ "vantagem de elemento", function(b) return ({ Fire = { "gotinha", "maresia", "bolha", "brasinha", "pluma" }, Earth = { "pluma", "gotinha", "maresia", "brasinha", "raiz" }, Wind = { "brasinha", "fagulha", "forjao", "gotinha", "raiz", "pluma" } })[b.element] end },
		{ "Duelistas", function() return { "raiz", "gotinha", "brasinha", "pluma", "forjao" } end },
		{ "Tanques", function() return { "forjao", "cascalho", "pedraio", "gotinha", "pluma" } end },
		{ "Magos", function() return { "maresia", "fagulha", "gotinha", "brasinha", "pluma" } end },
		{ "Magos, óleo de Fogo", function() return { "maresia", "fagulha", "gotinha", "brasinha", "pluma" } end, "reacao", "Fire" },
		{ "Suporte na frente", function() return { "bolha", "gotinha", "maresia", "pluma", "brasinha" } end },
		{ "Armadilheiro na frente", function() return { "zunido", "pedraio", "gotinha", "pluma", "brasinha" } end },
		{ "uma de cada", function() return { "raiz", "maresia", "forjao", "pilha", "pluma" } end },
		{ "só a inicial", function() return { "brasinha" } end },
	}
	for _, d in decks do linha(d[1], function(b) return T.player(G, b.level, b.element, { deck = d[2](b), oil = d[4] }) end, d[3] or "completo") end
elseif parte == "armas" then
	for _, w in { "crossbow", "sling", "bow" } do for _, pl in { "completo", "quebra" } do linha(w .. " + " .. pl, function(b) return T.player(G, b.level, b.element, { weapon = w }) end, pl) end end
elseif parte == "talentos" then
	local plano = { gatilho = "quebra", olho_clinico = "quebra", marcar_alvo = "reacao", faisca = "reacao", detonar = "reacao", corrente = "reacao" }
	for _, pl in { "completo", "quebra", "reacao" } do linha("(nenhum, " .. pl .. ")", function(b) return T.player(G, b.level, b.element, { talents = {}, relics = {}, oil = if pl == "reacao" then "Fire" else nil }) end, pl) end
	linha("(nenhum, só Esquiva)", function(b) return T.player(G, b.level, b.element, { talents = {}, relics = {} }) end, "completo", dodge)
	for _, id in G.Talents.Order do
		local esq = id == "passo_leve" or id == "calma"
		linha(id .. (if plano[id] then " (" .. plano[id] .. ")" elseif esq then " (Esquiva)" else ""), function(b) return T.player(G, b.level, b.element, { talents = { id }, relics = {}, meal = if id == "banquete" then "stew" else nil, oil = if plano[id] == "reacao" then "Fire" else nil }) end, plano[id] or "completo", if esq then dodge else nil)
	end
elseif parte == "reliquias" then
	linha("(nenhuma)", function(b) return T.player(G, b.level, b.element, { talents = {}, relics = {} }) end, "completo")
	for _, id in { "brasa", "perola", "apito", "selo", "lente" } do linha(id, function(b) return T.player(G, b.level, b.element, { talents = {}, relics = { id } }) end, "completo") end
end
