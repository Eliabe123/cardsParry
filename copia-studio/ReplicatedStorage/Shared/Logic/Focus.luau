--!strict
-- #09 Árvore de Focus. O Sync de nascença define quantos pontos e quais galhos abrem. Lógica pura.
local F = {}
-- Cada galho tem 2 especializações que se excluem. Raiz custa 2; Ramos A e B custam 3; Ápice custa 3 e pede A ou B.
-- node = efeito próprio na luta (CombatService liga "focus_<node>" quando a carta está em campo); desc é o texto da tela.
F.Branches = {
	root = { cost = 2, minSync = 50, requires = nil, picks = {
		a = { name = { pt = "Dorme na Pedra", en = "Sleeps on Rocks" }, hp = 0.08, desc = { pt = "+8% de vida.", en = "+8% health." } },
		b = { name = { pt = "Morde Primeiro", en = "Bites First" }, atk = 0.06, desc = { pt = "+6% de ataque.", en = "+6% attack." } } } },
	A = { cost = 3, minSync = 70, requires = "root", picks = {
		a = { name = { pt = "Fôlego Longo", en = "Long Breath" }, hp = 0.12, node = "folego", desc = { pt = "+12% de vida. Ao entrar em campo, cura 10% da sua vida (1 vez por luta).", en = "+12% health. On entering the field, heals 10% of your health (once per fight)." } },
		b = { name = { pt = "Mão Pesada", en = "Heavy Hand" }, atk = 0.10, node = "golpe", desc = { pt = "+10% de ataque. A 1ª técnica dela na luta custa 1 AP a menos e tira 10 a mais de Postura.", en = "+10% attack. Its first technique of the fight costs 1 AP less and deals 10 extra Posture." } } } },
	B = { cost = 3, minSync = 85, requires = "root", picks = {
		a = { name = { pt = "Coração Firme", en = "Steady Heart" }, hp = 0.10, atk = 0.04, node = "coracao", desc = { pt = "+10% de vida e +4% de ataque. 1 vez por luta, segura você com 1 de vida em vez de deixar cair.", en = "+10% health and +4% attack. Once per fight, keeps you standing with 1 health." } },
		b = { name = { pt = "Instinto", en = "Instinct" }, atk = 0.14, node = "instinto", desc = { pt = "+14% de ataque. Parry no combo inteiro? A próxima técnica dela causa 25% a mais.", en = "+14% attack. Parried a whole combo? Its next technique deals 25% more." } } } },
	apex = { cost = 3, minSync = 95, requires = "AorB", picks = {
		a = { name = { pt = "Último a Cair", en = "Last to Fall" }, hp = 0.20, node = "apice_muralha", desc = { pt = "+20% de vida. Overdrive próprio: além do golpe, um escudo de 25% da vida para todos.", en = "+20% health. Its own Overdrive: the strike plus a shield of 25% health for everyone." } },
		b = { name = { pt = "Sem Freio", en = "No Brakes" }, atk = 0.22, node = "apice_furia", desc = { pt = "+22% de ataque. Overdrive próprio: bate duas vezes, a segunda com metade da força.", en = "+22% attack. Its own Overdrive: strikes twice, the second at half strength." } } } },
}
-- nome do Overdrive de quem tem o Ápice, por classe
F.ApexNames = {
	Tank = { a = { pt = "Daqui Não Passa", en = "Not One Step More" }, b = { pt = "Bigorna que Cai", en = "Falling Anvil" } },
	Duelist = { a = { pt = "Nem um Arranhão", en = "Not a Scratch" }, b = { pt = "Até o Último Passo", en = "To the Last Step" } },
	Mage = { a = { pt = "Manto de Cinco Cores", en = "Five-Color Cloak" }, b = { pt = "Tudo de Uma Vez", en = "All at Once" } },
	Support = { a = { pt = "Abraço da Memória", en = "Memory's Embrace" }, b = { pt = "Canto de Fogueira", en = "Campfire Song" } },
	Trapper = { a = { pt = "Rede de Segurança", en = "Safety Net" }, b = { pt = "Último Nó", en = "Last Knot" } },
}
F.Order = { "root", "A", "B", "apex" }
function F.points(sync: number): number return 3 + math.floor((math.clamp(sync, 50, 100) - 50) / 7) end

-- focus: { [branch]: "a" | "b" }. Devolve ok, motivo.
function F.validate(focus: any, sync: number): (boolean, string?)
	if type(focus) ~= "table" then return false, "format" end
	local spent = 0
	for br, pick in focus do
		local def = F.Branches[br]
		if not def or (pick ~= "a" and pick ~= "b") then return false, "unknown" end
		if sync < def.minSync then return false, "sync" end
		spent += def.cost
		if def.requires == "root" and not focus.root then return false, "needs_root" end
		if def.requires == "AorB" and not (focus.A or focus.B) then return false, "needs_branch" end
	end
	if spent > F.points(sync) then return false, "points" end
	return true, nil
end
function F.spent(focus: any): number
	local n = 0
	for br in focus do n += F.Branches[br].cost end
	return n
end
function F.bonus(focus: any?): (number, number) -- atk, hp
	local atk, hp = 0, 0
	if type(focus) ~= "table" then return 0, 0 end
	for br, pick in focus do
		local d = F.Branches[br] and F.Branches[br].picks[pick]
		if d then atk += d.atk or 0 hp += d.hp or 0 end
	end
	return atk, hp
end
-- efeitos próprios que a carta tem: { folego = true, apice_furia = true, ... }
function F.nodes(focus: any?): { [string]: boolean }
	local out = {}
	if type(focus) ~= "table" then return out end
	for br, pick in focus do
		local d = F.Branches[br] and F.Branches[br].picks[pick]
		if d and d.node then out[d.node] = true end
	end
	return out
end
return F
