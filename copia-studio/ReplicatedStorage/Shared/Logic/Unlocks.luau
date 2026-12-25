--!strict
-- O que cada aventura já descobriu (docs/jogo/8-lancamento.md, "Ordem de descoberta"). O menu, a fogueira, a banca e o servidor leem daqui.
-- Quem já tem uma coisa nunca a perde: por isso cada regra também olha o que a pessoa já possui.
local U = {}
export type Item = { name: { pt: string, en: string }, tip: { pt: string, en: string } }
U.Order = { "trainer", "album", "meals", "elites", "domain", "fusion", "focus", "relics", "daily", "learn" }
U.Items = {
	trainer = { name = { pt = "Treinador", en = "Trainer" }, tip = { pt = "Seu 1º Talento espera por você no Menu.", en = "Your 1st Talent is waiting in the Menu." } },
	album = { name = { pt = "Álbum", en = "Album" }, tip = { pt = "Fraquezas, ritmos e metas de cada espécie.", en = "Weaknesses, rhythms and goals for every species." } },
	meals = { name = { pt = "Cozinha da fogueira", en = "Campfire kitchen" }, tip = { pt = "Refeições, óleos e o Banquete do Caçador.", en = "Meals, oils and the Hunter's Feast." } },
	elites = { name = { pt = "Elites", en = "Elites" }, tip = { pt = "Criaturas com um poder a mais. A cor da aura conta qual.", en = "Creatures with an extra power. The aura color tells which." } },
	domain = { name = { pt = "Domínio", en = "Domain" }, tip = { pt = "Na Tática: a carta da frente muda a arena por 3 turnos.", en = "In Tactics: your front card changes the arena for 3 turns." } },
	fusion = { name = { pt = "Fusão", en = "Fusion" }, tip = { pt = "Junte cartas repetidas para subir o Sync.", en = "Merge duplicate cards to raise Sync." } },
	focus = { name = { pt = "Árvore de Focus", en = "Focus Tree" }, tip = { pt = "Escolha como cada carta luta.", en = "Choose how each card fights." } },
	relics = { name = { pt = "Relíquias", en = "Relics" }, tip = { pt = "Até 2 no corpo. A Dona Brasa vende algumas.", en = "Wear up to 2. Dona Brasa sells some." } },
	daily = { name = { pt = "Memória do Dia", en = "Daily Memory" }, tip = { pt = "Um Chefe com regra diferente por dia, na fogueira.", en = "One Boss with a new rule each day, at the campfire." } },
	learn = { name = { pt = "Passiva aprendida", en = "Learned passive" }, tip = { pt = "Uma relíquia já pode viver dentro de uma carta.", en = "A relic can now live inside a card." } },
} :: { [string]: Item }
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local function count(t: any): number local n = 0 for _ in t or {} do n += 1 end return n end
local rules: { [string]: (any, number) -> boolean } = {
	trainer = function(_, lv) return lv >= 2 end,
	album = function(s, lv) return lv >= 2 or count(s.album.captured) >= 3 end, -- 3 e não 2: a aula termina com 2, e o 1º olhar para o mapa é da seta
	meals = function(_, lv) return lv >= 3 end,
	elites = function(_, lv) return lv >= 3 end,
	domain = function(_, lv) return lv >= 4 end,
	fusion = function(s, lv)
		if lv >= 5 then return true end
		local seen: { [string]: boolean } = {}
		for _, c in s.cards do if seen[c.species] or (c.fusion or 0) > 0 then return true end seen[c.species] = true end
		return false
	end,
	focus = function(s, lv)
		if lv >= 5 then return true end
		for _, c in s.cards do if (c.focusPoints or 0) >= 2 or c.focus and next(c.focus) ~= nil then return true end end
		return false
	end,
	relics = function(s, lv)
		if lv >= 6 then return true end
		for k, on in s.flags do if on and k:sub(1, 6) == "relic_" then return true end end
		return false
	end,
	daily = function(s, lv) return lv >= 6 or (s.stats.bossWins.boss1 or 0) >= 1 end,
	learn = function(s, _) for _, n in s.trainer.relicUse or {} do if n >= B.Relics.LearnWins then return true end end return false end,
}
-- Cada poder de Elite que chega depois do guia do Álbum abrir é uma descoberta: "NOVO: Elite Furiosa. Fica mais forte a cada turno."
local Enemies = require(script.Parent.Parent.Configs.Enemies)
for _, id in Enemies.EliteOrder do
	local e = Enemies.Elites[id]
	if e.from <= 3 then continue end -- estas estreiam junto com o guia
	local key = "elite_" .. id
	U.Items[key] = { name = { pt = "Elite " .. e.pt, en = e.en .. " Elite" }, tip = e.tip }
	table.insert(U.Order, key)
	rules[key] = function(_, lv) return lv >= e.from end
end
-- slot = a aventura (SlotData). Chave desconhecida conta como liberada.
function U.has(slot: any, key: string): boolean
	local r = rules[key]
	if not r then return true end
	if not slot then return false end
	return r(slot, slot.trainer.level)
end
-- liberado e ainda não visto no menu (slot.novelty[key] vira true quando a pessoa abre; o pedido é MarkSeen)
function U.isNew(slot: any, key: string): boolean return U.has(slot, key) and U.Items[key] ~= nil and not (slot.novelty and slot.novelty[key]) end
return U
