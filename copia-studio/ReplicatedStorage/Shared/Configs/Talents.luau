--!strict
-- Os 20 Talentos: 5 atributos × 4. Os com ◆ ajudam o grupo e também funcionam sozinho. Nenhum aumenta a janela do Parry.
local T = {}
T.Attributes = {
	vit = { pt = "Vitalidade", en = "Vitality" }, arm = { pt = "Poder de Arma", en = "Weapon Power" }, mae = { pt = "Maestria", en = "Mastery" },
	esp = { pt = "Espírito", en = "Spirit" }, ref = { pt = "Reflexo", en = "Reflex" },
}
T.AttrOrder = { "vit", "arm", "mae", "esp", "ref" }
local list = {
	{ "casca_grossa", "vit", false, "Casca Grossa", "Thick Hide", "+15% de vida", "+15% health" },
	{ "segundo_folego", "vit", false, "Segundo Fôlego", "Second Wind", "O Frasco cura 40% a mais", "Flask heals 40% more" },
	{ "muralha", "vit", false, "Guarda Final", "Last Guard", "Se a carta da frente cai, -40% de dano recebido por 2 turnos", "If your front card falls, -40% damage taken for 2 turns" },
	{ "mao_amiga", "vit", true, "Mão Amiga", "Helping Hand", "Quem você levanta volta com 60% da vida. Sozinho: a carta que entra no lugar da caída traz +2 AP", "Revived allies return with 60% health. Solo: the replacing card brings +2 AP" },
	{ "gatilho", "arm", false, "Gatilho", "Hair Trigger", "O 1º tiro da Mira em cada turno causa 60% a mais", "Your first Aim shot each turn deals 60% more" },
	{ "olho_clinico", "arm", false, "Olho Clínico", "Keen Eye", "Seus tiros da Mira tiram 50% mais Postura", "Your Aim shots deal 50% more Posture" },
	{ "abertura", "arm", false, "Abertura", "Opening", "Toda luta começa com +2 AP", "Every fight starts with +2 AP" },
	{ "marcar_alvo", "arm", true, "Marcar Alvo", "Mark Target", "Depois da sua Mira, os golpes de todos causam 20% a mais até o próximo turno", "After your Aim, everyone's hits deal 20% more until the next turn" },
	{ "faisca", "mae", false, "Faísca", "Spark", "Estados duram 1 turno a mais, e alvo com estado leva 10% a mais de você", "Statuses last 1 more turn, and targets with one take 10% more from you" },
	{ "detonar", "mae", false, "Detonar", "Detonate", "Reação causa 25% a mais", "Reactions deal 25% more" },
	{ "economia", "mae", false, "Economia", "Thrift", "Técnica de 3 AP ou mais custa 1 AP a menos", "Techniques of 3 AP or more cost 1 less AP" },
	{ "corrente", "mae", true, "Corrente", "Chain", "Reação em Dupla dá +1 AP aos dois. Sozinho: toda reação dá +1 AP", "Paired reactions give both +1 AP. Solo: every reaction gives +1 AP" },
	{ "laco_forte", "esp", false, "Laço Forte", "Strong Bond", "Bônus de sinergia 50% maior", "Synergy bonus 50% larger" },
	{ "rodizio", "esp", false, "Rodízio", "Rotation", "1 vez por turno, trocar de carta não encerra o turno", "Once per turn, swapping cards doesn't end the turn" },
	{ "banquete", "esp", false, "Mesa Farta", "Full Table", "Comida da fogueira dura o dobro e rende mais", "Campfire meals last twice as long and do more" },
	{ "inspirar", "esp", true, "Inspirar", "Inspire", "Seu Overdrive enche 25 da barra dos aliados. Sozinho: enche 25 da sua", "Your Overdrive fills 25 of allies' gauge. Solo: fills 25 of yours" },
	{ "contragolpe", "ref", false, "Contragolpe", "Riposte", "Contra-Ataque 35% mais forte", "Counter-Attack 35% stronger" },
	{ "passo_leve", "ref", false, "Passo Leve", "Light Step", "Esquiva Perfeita tira o triplo de Postura", "Perfect Dodge deals triple Posture" },
	{ "calma", "ref", false, "Calma", "Composure", "Errar a Esquiva causa 35% do dano, não 60%", "A failed Dodge deals 35% damage, not 60%" },
	{ "sincronia", "ref", true, "Em Coro", "In Unison", "Contra-Ataque em Grupo +25%. Sozinho: o mesmo contra combos de 3 golpes ou mais", "Group Counter +25%. Solo: same vs combos of 3+ hits" },
}
T.Talents = {} :: { [string]: { id: string, attr: string, team: boolean, name: { pt: string, en: string }, desc: { pt: string, en: string } } }
T.Order = {}
for _, r in list do
	T.Talents[r[1]] = { id = r[1], attr = r[2], team = r[3], name = { pt = r[4], en = r[5] }, desc = { pt = r[6], en = r[7] } }
	table.insert(T.Order, r[1])
end
function T.byAttr(attr: string): { string } local o = {} for _, id in T.Order do if T.Talents[id].attr == attr then table.insert(o, id) end end return o end
-- Sorteia 3 opções para um nível. Pelo menos 1 de um atributo que o jogador já tem; na 1ª escolha vale o do passado.
function T.roll(rng: Random, owned: { string }, pastAttr: string?, count: number): { string }
	local have: { [string]: boolean } = {}
	local attrs: { [string]: boolean } = {}
	for _, id in owned do have[id] = true attrs[T.Talents[id].attr] = true end
	if #owned == 0 and pastAttr then attrs[pastAttr] = true end
	local pool = {}
	for _, id in T.Order do if not have[id] then table.insert(pool, id) end end
	local pref = {}
	for _, id in pool do if attrs[T.Talents[id].attr] then table.insert(pref, id) end end
	local out: { string } = {}
	local function take(from: { string })
		if #from == 0 then return end
		local i = rng:NextInteger(1, #from)
		local id = from[i]
		table.remove(from, i)
		table.insert(out, id)
		local pi = table.find(pool, id)
		if pi then table.remove(pool, pi) end
		local qi = table.find(pref, id)
		if qi then table.remove(pref, qi) end
	end
	take(pref)
	while #out < count and #pool > 0 do take(pool) end
	return out
end
-- Trocar um Talento: as mesmas opções de antes (menos o que ele já tem hoje), completando até "count" se faltar
function T.reoffer(rng: Random, owned: { string }, dropped: string, offered: { string }?, pastAttr: string?, count: number): { string }
	local out: { string } = {}
	for _, id in offered or {} do
		if T.Talents[id] and not table.find(owned, id) and not table.find(out, id) then table.insert(out, id) end
	end
	if not table.find(out, dropped) then table.insert(out, dropped) end
	if #out < count then
		local taken = table.clone(owned)
		for _, id in out do table.insert(taken, id) end
		for _, id in T.roll(rng, taken, pastAttr, count - #out) do table.insert(out, id) end
	end
	return out
end
return T
