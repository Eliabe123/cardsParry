--!strict
-- Textos de interface em português e inglês. Nomes de cartas e de talentos ficam nos próprios Configs.
local T = {}
T.lang = "pt"
-- idioma de quem entra pela 1ª vez, pelo idioma do Roblox da pessoa. Depois vale a escolha dela no Menu.
function T.of(locale: string?): string return if (locale or ""):sub(1, 2):lower() == "pt" then "pt" else "en" end
local d: { [string]: { pt: string, en: string } } = {
	attack = { pt = "Atacar", en = "Attack" }, cards = { pt = "Cartas", en = "Cards" }, aim = { pt = "Mirar", en = "Aim" }, tactic = { pt = "Tática", en = "Tactics" },
	flask = { pt = "Frasco", en = "Flask" }, seal = { pt = "Selo", en = "Seal" }, overdrive = { pt = "Overdrive", en = "Overdrive" },
	parry = { pt = "PARRY", en = "PARRY" }, dodge = { pt = "ESQUIVA", en = "DODGE" }, trap = { pt = "ARMADILHA", en = "TRAP" },
	defend = { pt = "DEFENDA!", en = "DEFEND!" }, yourTurn = { pt = "Seu turno", en = "Your turn" }, waiting = { pt = "Aguardando os outros...", en = "Waiting for others..." },
	lv = { pt = "Nv", en = "Lv" }, shieldN = { pt = "Escudo %d", en = "Shield %d" }, trapTag = { pt = "  [armadilha]", en = "  [trap]" },
	turn = { pt = "Turno", en = "Turn" }, hp = { pt = "Vida", en = "HP" }, ap = { pt = "AP", en = "AP" }, posture = { pt = "Postura", en = "Posture" },
	broken = { pt = "QUEBRADO!", en = "BROKEN!" }, victory = { pt = "Vitória!", en = "Victory!" }, defeat = { pt = "Derrota", en = "Defeat" },
	continue = { pt = "Continuar", en = "Continue" }, captured = { pt = "Capturada!", en = "Captured!" }, xp = { pt = "XP", en = "XP" }, gold = { pt = "Ouro", en = "Gold" },
	rank = { pt = "Estilo", en = "Style" }, levelUp = { pt = "Subiu de nível!", en = "Level up!" }, perfect = { pt = "ESQUIVA PERFEITA", en = "PERFECT DODGE" },
	counter = { pt = "CONTRA-ATAQUE!", en = "COUNTER-ATTACK!" }, groupCounter = { pt = "CONTRA-ATAQUE EM GRUPO!", en = "GROUP COUNTER!" }, reaction = { pt = "REAÇÃO!", en = "REACTION!" },
	hitTaken = { pt = "Levou o golpe", en = "Took the hit" }, swap = { pt = "Trocar para", en = "Swap to" }, armTrap = { pt = "Armar armadilha", en = "Arm trap" },
	revive = { pt = "Levantar", en = "Revive" }, wait = { pt = "Esperar", en = "Wait" }, back = { pt = "Voltar", en = "Back" }, nowQTE = { pt = "AGORA!", en = "NOW!" },
	chance = { pt = "Chance", en = "Chance" }, sync = { pt = "SYNC", en = "SYNC" }, shiny = { pt = "BRILHANTE!", en = "SHINY!" }, down = { pt = "Caiu", en = "Down" },
	weak = { pt = "Fraqueza", en = "Weak to" }, unknown = { pt = "???", en = "???" }, elite = { pt = "ELITE", en = "ELITE" }, boss = { pt = "CHEFE", en = "BOSS" },
	lastBreath = { pt = "Último Fôlego!", en = "Last Breath!" }, stunned = { pt = "O inimigo perdeu o turno!", en = "The enemy lost its turn!" },
	blocked = { pt = "BLOQUEADO", en = "BLOCKED" }, shieldBroken = { pt = "Escudo quebrado!", en = "Shield broken!" }, noSeals = { pt = "Sem Selos", en = "No Seals" },
	Fire = { pt = "Fogo", en = "Fire" }, Water = { pt = "Água", en = "Water" }, Lightning = { pt = "Raio", en = "Lightning" }, Wind = { pt = "Vento", en = "Wind" }, Earth = { pt = "Terra", en = "Earth" },
	Mark = { pt = "Marcado", en = "Marked" },
	Tank = { pt = "Tanque", en = "Tank" }, Duelist = { pt = "Duelista", en = "Duelist" }, Mage = { pt = "Mago", en = "Mage" }, Support = { pt = "Suporte", en = "Support" }, Trapper = { pt = "Armadilheiro", en = "Trapper" },
	Common = { pt = "Comum", en = "Common" }, Rare = { pt = "Rara", en = "Rare" }, Epic = { pt = "Épica", en = "Epic" }, Mythic = { pt = "Mítica", en = "Mythic" },
	Armored = { pt = "Blindada", en = "Armored" }, Swift = { pt = "Veloz", en = "Swift" }, Thirsty = { pt = "Sedenta", en = "Thirsty" }, Reflective = { pt = "Refletora", en = "Reflective" }, Furious = { pt = "Furiosa", en = "Furious" }, Treacherous = { pt = "Traiçoeira", en = "Treacherous" },
}
function T.add(entries: { [string]: { pt: string, en: string } }) for k, v in entries do d[k] = v end end
function T.get(key: string): string
	local e = d[key]
	if not e then return key end
	return (e :: any)[T.lang] or e.pt
end
function T.pick(t: { pt: string, en: string }): string return (t :: any)[T.lang] or t.pt end
-- número grande com separador ("12.640" ou "12,640"): dá para ler de relance
function T.num(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1" .. (if T.lang == "en" then "," else ".")):reverse()
	return (s:gsub("^[.,]", ""))
end
-- maiúsculas com acento ("Bênção" vira "BÊNÇÃO"): o upper do Luau só conhece letra sem acento
function T.upper(s: string): string
	return (s:upper():gsub("\195([\160-\182\184-\190])", function(c: string) return "\195" .. string.char(c:byte() - 32) end))
end
setmetatable(T, { __call = function(_, k: string) return T.get(k) end })
return T
