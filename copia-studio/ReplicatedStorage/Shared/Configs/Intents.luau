--!strict
-- O que o inimigo comum avisa que vai fazer no turno dele (flag Intents). Logic/IntentRules sorteia, Plugins/CombatService cumpre,
-- Controllers/CombatController mostra a etiqueta. need = parte da Postura máxima que, tirada no mesmo turno, interrompe.
type T = { pt: string, en: string }
export type Intent = { icon: string, color: Color3, name: T, text: T, tip: T, weight: number?, need: number?, strong: boolean?,
	power: number?, parryAP: number?, hp: number?, posture: number?, heal: number?, below: number?, bonus: number?, ap: number? }
local c = Color3.fromRGB
local I = {}
I.Order = { "heavy", "guard", "heal", "riposte", "thief" } -- as manhas (ATACAR é o normal)
I.List = {
	attack = { icon = "attack", color = c(236, 140, 130), name = { pt = "ATACAR", en = "ATTACK" },
		text = { pt = "Vai bater %dx", en = "Hits %dx" }, tip = { pt = "Só isso. Por enquanto.", en = "That's all. For now." } },
	heavy = { icon = "rockhand", color = c(255, 130, 60), weight = 3, need = 0.22, power = 3, parryAP = 2,
		name = { pt = "GOLPE PESADO", en = "HEAVY BLOW" }, text = { pt = "Tomando fôlego!", en = "Winding up!" },
		tip = { pt = "Tire a Postura, ou apare: o Parry dá 2 AP.", en = "Drain Posture, or parry it for 2 AP." } },
	guard = { icon = "lock", color = c(150, 190, 255), weight = 2, hp = 0.4, posture = 1.5,
		name = { pt = "GUARDA", en = "GUARD" }, text = { pt = "Fechando a guarda", en = "Guarding up" },
		tip = { pt = "Seus golpes doem pouco. A Mira fura.", en = "Your hits barely sting. Aim pierces." } },
	heal = { icon = "heart", color = c(110, 220, 140), weight = 2, need = 0.18, strong = true, heal = 0.15, below = 0.85,
		name = { pt = "CURAR", en = "HEAL" }, text = { pt = "Vai se curar", en = "About to heal" },
		tip = { pt = "Um golpe FORTE também interrompe.", en = "A STRONG hit interrupts it too." } },
	riposte = { icon = "eye", color = c(190, 140, 255), weight = 2, bonus = 1.3,
		name = { pt = "REVIDE", en = "RIPOSTE" }, text = { pt = "Esperando sua técnica", en = "Waiting for your skill" },
		tip = { pt = "Errou o verde, ele revida. Acertou, você fura.", en = "Miss the green, it hits back. Nail it, you pierce." } },
	thief = { icon = "sack", color = c(240, 190, 90), weight = 2, ap = 2,
		name = { pt = "ROUBO", en = "THIEF" }, text = { pt = "De olho no seu AP", en = "Eyeing your AP" },
		tip = { pt = "Cada golpe que entrar leva 2 AP.", en = "Each hit that lands takes 2 AP." } },
} :: { [string]: Intent }
I.First = { 1, 2 } -- a 1ª manha vem no turno 2 ou 3 (o 1º turno é sempre ATACAR)
I.Every = { 2, 3 } -- depois, uma a cada 2 ou 3 turnos
I.FromWins = 1 -- a partir da 2ª luta: a aula não tem
I.HeavyFirst = 3 -- até esta quantidade de vitórias, a 1ª manha da luta é o GOLPE PESADO (é ele que ensina a interromper)
I.Reward = { ap = 1, surge = 25, style = 20 } -- o que ganha quem interrompe
return I
