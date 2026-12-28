--!strict
-- Lembranças: poderes que a pessoa escolhe entre as lutas, um de três, e que valem até o próximo Chefe cair.
-- Quem dá, tira e guarda é o servidor (Plugins/KeepsakeService). O que cada uma faz está na luta (CombatService), com os números daqui.
-- mem = de quem era: uma linha, engraçada ou terna. É o vale lembrando em voz alta.
local c = Color3.fromRGB
local K = {}
K.First, K.Every = 1, 3 -- vitórias no mapa até a 1ª escolha, e entre as outras
K.Falls = 5 -- quantas derrotas para o mesmo Chefe acendem uma escolha na hora: cada tentativa sai diferente da outra
K.Max = 5 -- quantas cabem. Cheia, a pessoa sabe o que fazer: ir atrás do Chefe
K.Choices = 3
K.BurnGold = 40 -- ouro por lembrança que vira luz quando um Chefe cai: acabar não pode parecer castigo
-- spark: força do estalo por Parry · rush: vezes · broth: parte da vida · glass/crack: dano causado e sofrido · relay: força do golpe de quem entra
-- gale: Reação · hunter e hush: vezes
K.Num = { spark = 25, rush = 3, broth = 0.15, glass = 1.35, crack = 1.20, relay = 90, gale = 1.30, hunter = 2, hush = 2 }
export type Item = { id: string, icon: string, color: Color3, name: { pt: string, en: string }, desc: { pt: string, en: string }, mem: { pt: string, en: string } }
local list: { Item } = {
	{ id = "spark", icon = "k_spark", color = c(255, 214, 92), name = { pt = "Estalo de Dedo", en = "Finger Snap" },
		desc = { pt = "Cada Parry solta uma faísca que machuca.", en = "Every Parry throws a spark that hurts." },
		mem = { pt = "Rufo acendia lampião assim. A avó se escondia.", en = "Rufo lit lamps like this. His grandma hid." } },
	{ id = "cat", icon = "k_cat", color = c(246, 142, 54), name = { pt = "Fôlego de Gato", en = "Cat's Breath" },
		desc = { pt = "Cada Esquiva dá 1 AP.", en = "Every Dodge gives 1 AP." },
		mem = { pt = "Do gato da Dona Cida. Nunca foi pego em nada.", en = "From Dona Cida's cat. Never caught doing anything." } },
	{ id = "rush", icon = "k_rush", color = c(232, 98, 92), name = { pt = "Pressa", en = "Hurry" },
		desc = { pt = "O primeiro golpe da luta vale por três.", en = "Your first hit of a fight counts three times." },
		mem = { pt = "Do carteiro que entregava antes de alguém escrever.", en = "From a postman who delivered before anyone wrote." } },
	{ id = "pebble", icon = "k_pebble", color = c(196, 160, 128), name = { pt = "Pedra no Sapato", en = "Pebble in the Shoe" },
		desc = { pt = "Postura quebrada dura um turno a mais.", en = "Broken Posture lasts one more turn." },
		mem = { pt = "O sapato, ninguém sabe de quem era. A pedra, sim.", en = "Nobody knows whose shoe it was. The pebble, yes." } },
	{ id = "broth", icon = "k_broth", color = c(255, 168, 84), name = { pt = "Barriga Cheia", en = "Full Belly" },
		desc = { pt = "Toda luta começa com um escudo de 15% da sua vida.", en = "Every fight starts with a shield worth 15% of your health." },
		mem = { pt = "Sopa da Dona Brasa. Duas conchas e uma bronca.", en = "Dona Brasa's soup. Two ladles and a scolding." } },
	{ id = "glass", icon = "k_glass", color = c(122, 212, 250), name = { pt = "Copo de Vidro", en = "Glass Cup" },
		desc = { pt = "Você causa 35% a mais. E leva 20% a mais.", en = "You deal 35% more. And take 20% more." },
		mem = { pt = "O copo bonito que era só para visita.", en = "The nice cup, for guests only." } },
	{ id = "echo", icon = "k_echo", color = c(206, 214, 232), name = { pt = "Eco", en = "Echo" },
		desc = { pt = "Repetir a mesma técnica no turno seguinte custa 1 AP a menos.", en = "Repeating a technique on the next turn costs 1 less AP." },
		mem = { pt = "Gritaram no poço há cem anos. Ainda responde.", en = "Yelled down a well a century ago. Still answering." } },
	{ id = "relay", icon = "k_relay", color = c(178, 128, 246), name = { pt = "Troca-Troca", en = "Tag Team" },
		desc = { pt = "A carta que entra em campo já chega batendo.", en = "The card that comes in arrives swinging." },
		mem = { pt = "Dois irmãos, um emprego. Ninguém nunca notou.", en = "Two brothers, one job. Nobody ever noticed." } },
	{ id = "stub", icon = "k_stub", color = c(112, 214, 128), name = { pt = "Teimosia", en = "Stubbornness" },
		desc = { pt = "Uma vez por luta, você fica de pé com 1 de vida.", en = "Once per fight, you stay standing with 1 health." },
		mem = { pt = "Da Mara, aos seis anos, diante de um prato de jiló.", en = "From Mara, age six, facing a plate of okra." } },
	{ id = "gale", icon = "k_gale", color = c(164, 240, 214), name = { pt = "Vento a Favor", en = "Tailwind" },
		desc = { pt = "Reação causa 30% a mais.", en = "Reactions deal 30% more." },
		mem = { pt = "O dia em que a pipa do Tito não caiu.", en = "The day Tito's kite didn't fall." } },
	{ id = "hunter", icon = "k_hunter", color = c(255, 208, 92), name = { pt = "Caçador de Aura", en = "Aura Hunter" },
		desc = { pt = "Criatura Elite paga em dobro.", en = "Elite creatures pay double." },
		mem = { pt = "Um cartaz de procurado. É um pato.", en = "A wanted poster. It's a duck." } },
	{ id = "hush", icon = "k_hush", color = c(248, 206, 168), name = { pt = "Silêncio", en = "Hush" },
		desc = { pt = "Turno sem técnica: o próximo Parry vale por dois.", en = "A turn without techniques: your next Parry counts twice." },
		mem = { pt = "Da biblioteca do vale. Psiu.", en = "From the vale's library. Shh." } },
}
K.Items, K.Order = {} :: { [string]: Item }, {} :: { string }
for _, e in list do K.Items[e.id] = e table.insert(K.Order, e.id) end
return K
