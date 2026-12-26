--!strict
-- A Jornada: o que a pessoa quer em cada momento do jogo. Um capítulo por Chefe, uma chama por capítulo.
-- O Lume é o lampião no meio da vila. Apagou, e o vale começou a esquecer: as casas, os nomes, as vozes.
-- Passo novo é só dados. kind = "contract" (contrato de um morador) | "boss" | "lume" (levar a chama para casa).
-- As contas (onde a pessoa está, o que falta) ficam em Logic/JourneyRules. Desenho completo: docs/trabalho/graca/DESENHO.md
local J = {}
type T = { pt: string, en: string }
export type Flame = { id: string, boss: string, name: T, colors: { Color3 }, back: T, scene: { T } }
export type Step = { id: string, kind: string, contract: string?, boss: string? }
export type Chapter = { id: string, name: T, why: T, steps: { Step } }

J.Pos = Vector3.new(0, 0, -5) -- no meio da praça, atrás da fogueira
J.Near = 14 -- distância para acender um braço
J.StepXP = 0 -- os passos de contrato e de Chefe já pagam o deles

local rgb = Color3.fromRGB
-- na ordem dos Chefes. colors = de fora para dentro, para o fogo em pixel; back = o que voltou; scene = o narrador ao acender
J.Flames = {
	{ id = "martelo", boss = "boss1", name = { pt = "Chama do Martelo", en = "Hammer Flame" }, colors = { rgb(226, 74, 34), rgb(255, 154, 48), rgb(255, 236, 150) },
		back = { pt = "A casa vermelha tem cor de novo. Dona Cida e Seu Bento voltaram.", en = "The red house has its color back. Old Cida and Old Bento are home." },
		scene = {
			{ pt = "A chama pula da sua mão para o Lume. Ela conhecia o caminho.", en = "The flame leaps from your hand to the Lume. It knew the way." },
			{ pt = "Uma casa inteira se lembra de que é vermelha.", en = "A whole house remembers that it is red." },
		} },
	{ id = "nomes", boss = "boss2", name = { pt = "Chama dos Nomes", en = "Flame of Names" }, colors = { rgb(58, 132, 62), rgb(150, 196, 74), rgb(250, 238, 150) },
		back = { pt = "As placas têm todas as letras. Nilo, Íris e Rufo voltaram.", en = "The signs have all their letters. Nilo, Iris and Rufo are home." },
		scene = {
			{ pt = "As letras voltam para as placas, uma por uma, como quem chega atrasado.", en = "The letters return to the signs one by one, like latecomers." },
			{ pt = "Alguém na rua diz o próprio nome em voz alta, só para ouvir.", en = "Somebody in the street says their own name out loud, just to hear it." },
		} },
	{ id = "voz", boss = "boss3", name = { pt = "Chama da Voz", en = "Flame of the Voice" }, colors = { rgb(64, 128, 214), rgb(126, 206, 250), rgb(240, 252, 255) },
		back = { pt = "O Lume está aceso. Todo mundo voltou.", en = "The Lume is lit. Everyone is home." },
		scene = {
			{ pt = "O vento para. A voz que ele procurava sai de você.", en = "The wind stops. The voice it was looking for comes out of you." },
			{ pt = "O Lume acende, e a luz corre pela praça como criança atrasada para o jantar.", en = "The Lume lights up, and the light runs across the square like a child late for dinner." },
		} },
} :: { Flame }

J.Chapters = {
	{ id = "fogo", name = { pt = "O Fogo", en = "The Fire" }, why = { pt = "Sem fogo, a vila esquece as casas", en = "With no fire, the village forgets its houses" }, steps = {
		{ id = "lagoa", kind = "contract", contract = "lagoa" },
		{ id = "chefe1", kind = "boss", boss = "boss1" },
		{ id = "chama1", kind = "lume" },
	} },
	{ id = "nomes", name = { pt = "Os Nomes", en = "The Names" }, why = { pt = "Sem nomes, ninguém acha ninguém", en = "With no names, nobody finds anybody" }, steps = {
		{ id = "vento", kind = "contract", contract = "vento" },
		{ id = "ruina", kind = "contract", contract = "ruina" },
		{ id = "chefe2", kind = "boss", boss = "boss2" },
		{ id = "chama2", kind = "lume" },
	} },
	{ id = "voz", name = { pt = "A Voz", en = "The Voice" }, why = { pt = "O pico chama alguém. Falta saber quem", en = "The peak is calling someone. But whom?" }, steps = {
		{ id = "chefe3", kind = "boss", boss = "boss3" },
		{ id = "chama3", kind = "lume" },
	} },
} :: { Chapter }
J.End = { name = { pt = "O Lume aceso", en = "The Lit Lume" }, why = { pt = "Todo mundo voltou. Inclusive você", en = "Everyone is home. You too" } }

J.Carry = { title = { pt = "Leve a chama para casa", en = "Bring the flame home" }, task = { pt = "Acenda o Lume, na praça da vila", en = "Light the Lume, in the village square" } }
-- a casa cinza e os moradores que cada chama devolve; lugar = perto da casa. Quem são e o que dizem na estrada: Configs/Road
J.Houses = {
	{ flame = 1, pos = Vector3.new(-32, 0, -19) },
	{ flame = 2, pos = Vector3.new(0, 0, -36) },
	{ flame = 3, pos = Vector3.new(-14, 0, 56) },
}
J.Forgotten = { pt = "Casa esquecida. Ninguém lembra de quem é.", en = "Forgotten house. Nobody remembers whose it is." }
return J
