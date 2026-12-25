--!strict
-- Memória do Dia: Chefe, nível e regra saem só do número do dia (os.time() // 86400), então são iguais em todos os servidores.
-- Cada campo da regra é lido pela luta: noFlask, enemyHit, playerHit, extraHits, shield (fração da vida), basicAP, parryAP (a mais), reaction, plain.
local Enemies = require(script.Parent.Parent.Configs.Enemies)
local R = {}
export type Rule = { id: string, name: { pt: string, en: string }, desc: { pt: string, en: string }, noFlask: boolean?, enemyHit: number?, playerHit: number?, extraHits: number?, shield: number?, basicAP: number?, parryAP: number?, reaction: number?, plain: number? }
R.Rules = {
	{ id = "semfrasco", name = { pt = "Sem Frasco", en = "No Flask" }, desc = { pt = "O Frasco fica na bolsa. Em troca, ele bate 20% mais fraco.", en = "The Flask stays in the bag. In return, its hits land 20% softer." }, noFlask = true, enemyHit = 0.80 },
	{ id = "furia", name = { pt = "Fúria Dupla", en = "Double Fury" }, desc = { pt = "Os golpes dele e os seus batem 25% mais forte.", en = "Its hits and yours land 25% harder." }, enemyHit = 1.25, playerHit = 1.25 },
	{ id = "compasso", name = { pt = "Compasso Rápido", en = "Fast Tempo" }, desc = { pt = "Todo combo tem um golpe a mais.", en = "Every combo has one more hit." }, extraHits = 1 },
	{ id = "casca", name = { pt = "Casca Dura", en = "Hard Shell" }, desc = { pt = "Ele começa com um escudo de 25% da vida.", en = "It starts with a shield worth 25% of its health." }, shield = 0.25 },
	{ id = "reflexo", name = { pt = "Só no Reflexo", en = "Reflex Only" }, desc = { pt = "Atacar não dá AP. Cada Parry dá 1 a mais.", en = "Attacking gives no AP. Each Parry gives 1 more." }, basicAP = 0, parryAP = 1 },
	{ id = "mare", name = { pt = "Maré Elemental", en = "Elemental Tide" }, desc = { pt = "Reações causam 30% a mais. Golpe sem elemento causa 15% a menos.", en = "Reactions deal 30% more. Hits without an element deal 15% less." }, reaction = 1.30, plain = 0.85 },
} :: { Rule }
-- em 18 dias seguidos, nenhum par de Chefe e regra se repete, e dois dias vizinhos nunca têm o mesmo Chefe nem a mesma regra
function R.today(day: number): { boss: string, level: number, rule: Rule, seed: number }
	local n = #Enemies.BossOrder
	local b = day % n
	return {
		boss = Enemies.BossOrder[b + 1],
		level = 8 + (day * 7 + day // 18) % 5,
		rule = R.Rules[(day // n + b * 2) % #R.Rules + 1],
		seed = day,
	}
end
function R.byId(id: string): Rule? for _, r in R.Rules do if r.id == id then return r end end return nil end
return R
