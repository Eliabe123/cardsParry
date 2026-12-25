--!strict
-- Armas (mudam a Mira Livre e o ataque básico) e Relíquias (até 2). Textos em pt/en.
local G = {}
G.Weapons = {
	crossbow = { id = "crossbow", name = { pt = "Besta de Ferro", en = "Iron Crossbow" }, aimPower = 100, aimPosture = 10, basicMult = 1.0, statusBonus = 0, desc = { pt = "Chuta o ombro. O alvo sofre mais.", en = "Kicks your shoulder. The target has it worse." } },
	sling = { id = "sling", name = { pt = "Funda Veloz", en = "Swift Sling" }, aimPower = 70, aimPosture = 14, basicMult = 0.9, statusBonus = 1, desc = { pt = "Pedrinha chata: gasta a Postura e estica os estados.", en = "Annoying pebbles: they wear down Posture and stretch statuses." } },
	bow = { id = "bow", name = { pt = "Arco Curto", en = "Short Bow" }, aimPower = 85, aimPosture = 12, basicMult = 1.1, statusBonus = 0, desc = { pt = "Bate melhor de perto. O arco, sim.", en = "Hits best up close. Yes, the bow." } },
}
-- Melhorar a arma com a Dona Brasa: é para onde vai o ouro de quem joga muito. Cada arma tem o seu nível.
G.UpgradeCosts = { 120, 280, 600, 1100, 1800 }
G.UpgradeStep = 0.05 -- por nível: dano do Treinador e Postura dos tiros
function G.weaponLevel(trainer: any, id: string): number
	local n = type(trainer.weaponLevels) == "table" and trainer.weaponLevels[id] or 0
	return math.clamp(n, 0, #G.UpgradeCosts)
end
function G.weaponMult(level: number): number return 1 + G.UpgradeStep * level end
G.WeaponOrder = { "crossbow", "sling", "bow" }
G.Relics = {
	brasa = { id = "brasa", name = { pt = "Brasa de Bolso", en = "Pocket Ember" }, desc = { pt = "+10% de dano de Fogo.", en = "+10% Fire damage." } },
	perola = { id = "perola", name = { pt = "Pérola da Maré", en = "Tide Pearl" }, desc = { pt = "O Frasco cura 30% a mais.", en = "Flask heals 30% more." } },
	apito = { id = "apito", name = { pt = "Apito do Vento", en = "Wind Whistle" }, desc = { pt = "O 1º Parry da luta dá +2 AP extras.", en = "The first Parry of a fight gives +2 extra AP." } },
	selo = { id = "selo", name = { pt = "Selo de Ferro", en = "Iron Seal" }, desc = { pt = "-10% de dano recebido.", en = "-10% damage taken." } },
	trevo = { id = "trevo", name = { pt = "Trevo Gasto", en = "Worn Clover" }, desc = { pt = "+10 pontos na chance de captura.", en = "+10 points capture chance." } },
	lente = { id = "lente", name = { pt = "Lente do Rastreador", en = "Tracker's Lens" }, desc = { pt = "+15% de Postura causada.", en = "+15% Posture dealt." } },
}
G.RelicOrder = { "brasa", "perola", "apito", "selo", "trevo", "lente" }
G.Oils = { Fire = { pt = "Brasa", en = "Ember" }, Water = { pt = "Maré", en = "Tide" }, Lightning = { pt = "Faísca", en = "Spark" }, Wind = { pt = "Vento", en = "Gale" }, Earth = { pt = "Terra", en = "Clay" } }
return G
