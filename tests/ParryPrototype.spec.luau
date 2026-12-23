--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local equal = require("./apoio").igual
local balance = require("../src/shared/Configs/BalanceConfig")
local judge = require("../src/shared/Logic/DefenseJudge")

local function loadPrototype(config: typeof(balance))
	return luau.load(fs.readFile("src/shared/Logic/ParryPrototype.luau"), {
		injectGlobals = true,
		environment = {
			script = {
				Parent = {
					Parent = { Configs = { BalanceConfig = config } },
					DefenseJudge = judge,
				},
			},
			require = function(module)
				return module
			end,
		},
	})()
end

return function()
	local prototype = loadPrototype(balance)
	local start = 2000
	for _, case in
		{
			{ 550, "Parry", "Parry" },
			{ 730, "Parry", "Parry" },
			{ 731, "Parry", "Hit" },
			{ 480, "Dodge", "Dodge" },
			{ 550, "Dodge", "PerfectDodge" },
		}
	do
		local hit = prototype.begin(start)
		prototype.press(hit, start + case[1], case[2])
		equal(hit.result, case[3], `Toque aos {case[1]} ms sem quadro no impacto ({case[2]})`)
	end

	for _, case in { { 549, "Parry" }, { 479, "Dodge" } } do
		local early = prototype.begin(start)
		prototype.press(early, start + case[1], case[2])
		prototype.press(early, start + 700, "Parry")
		equal(early.result, nil, "Toque cedo bloqueia a segunda tentativa")
		equal(
			prototype.advance(early, start + 730),
			false,
			"Último ms de folga deixa o golpe aberto"
		)
		equal(prototype.advance(early, start + 731), true, "Golpe fecha depois da folga")
		equal(early.result, "Hit", "Toque cedo termina em erro")
	end

	local quiet = prototype.begin(start)
	prototype.advance(quiet, start + 731)
	equal(quiet.result, "Hit", "Silêncio termina em erro")
	equal(quiet.health, 80, "Sem toque perde todo o dano")
	for _, case in
		{
			{ 479, "Dodge", 88 },
			{ 549, "Parry", 80 },
			{ 480, "Dodge", 100 },
			{ 550, "Dodge", 100 },
			{ 550, "Parry", 100 },
		}
	do
		local hit = prototype.begin(start)
		prototype.press(hit, start + case[1], case[2])
		prototype.press(hit, start + 700, "Dodge")
		equal(hit.health, 100, "Vida só é atualizada no fechamento")
		prototype.advance(hit, start + 731)
		prototype.advance(hit, start + 900)
		equal(hit.health, case[3], "Um golpe aplica o dano uma vez")
	end

	local lateParry = prototype.begin(start)
	prototype.press(lateParry, start + 730, "Parry")
	equal(lateParry.parryAtMs, start + 730, "A pausa começa no toque")
	equal(prototype.advance(lateParry, start + 730), false, "Folga inclusiva")
	equal(prototype.advance(lateParry, start + 731), true, "A pausa não estende a folga")
	equal(prototype.canStartNext(lateParry, start + 794), false, "Parry ainda congela a cena")
	equal(prototype.canStartNext(lateParry, start + 795), true, "Pausa acaba aos 65 ms")

	local earlyParry = prototype.begin(start)
	prototype.press(earlyParry, start + 550, "Parry")
	equal(prototype.canStartNext(earlyParry, start + 615), false, "Golpe ainda está aberto")
	prototype.advance(earlyParry, start + 731)
	equal(prototype.canStartNext(earlyParry, start + 731), true, "Golpe e pausa acabaram")
	local nextHit = prototype.begin(start + 1000)
	prototype.press(nextHit, start + 1700, "Parry")
	prototype.press(nextHit, start + 1710, "Dodge")
	prototype.advance(nextHit, start + 1800)
	equal(nextHit.result, "Parry", "Novo golpe aceita toque e preserva a primeira resposta")

	local firstClient = prototype.begin(start)
	local secondClient = prototype.begin(start)
	prototype.advance(firstClient, start + 700)
	prototype.press(firstClient, start + 730, "Parry")
	equal(firstClient.result, "Parry", "O quadro no impacto não altera o julgamento")
	equal(secondClient.result, nil, "O toque só resolve o golpe da própria sessão")

	for _, defense in { "Parry", "Dodge" } do
		local combo = prototype.beginCombo(start)
		prototype.press(combo.hit, start + 730, "Parry")
		equal(prototype.advanceCombo(combo, start + 794), false, "Atrasado espera o Hitstop")
		equal(
			prototype.advanceCombo(combo, start + 795),
			true,
			"Atrasado ganha seu próprio preparo"
		)
		equal(combo.hit.hit.ImpactMs, start + 1895, "Atrasado dura 1100 ms")

		prototype.press(combo.hit, start + 1895, defense)
		prototype.advanceCombo(combo, start + 1960)
		equal(combo.hit.hit.ImpactMs, start + 3160, "Finta dura 1200 ms")
		equal(combo.hit.feintAtMs, start + 2460, "Falso movimento aos 500 ms do preparo")
		prototype.press(combo.hit, start + 3160, "Parry")
		prototype.advanceCombo(combo, start + 3191)
		equal(combo.finished, false, "Contra-ataque espera o último Hitstop")
		prototype.advanceCombo(combo, start + 3225)
		prototype.advanceCombo(combo, start + 3500)
		equal(combo.finished, true, "Combo encerra após três golpes")
		equal(#combo.results, 3, "Quadros seguintes não registram o último golpe novamente")
		equal(combo.counter, defense == "Parry", "Esquiva Perfeita também cancela o contra-ataque")
	end

	local combo = prototype.beginCombo(start)
	prototype.advanceCombo(combo, start + 731)
	equal(combo.hit.health, 80, "Segundo golpe carrega a vida restante")
	prototype.advanceCombo(combo, start + 1862)
	equal(combo.hit.health, 60, "Terceiro golpe carrega o dano acumulado")
	prototype.advanceCombo(combo, start + 2362)
	equal(combo.hit.health, 60, "Movimento falso não causa dano")
	prototype.press(combo.hit, start + 2362, "Parry")
	prototype.press(combo.hit, start + 3062, "Parry")
	prototype.advanceCombo(combo, start + 3093)
	equal(combo.hit.result, "Hit", "Toque na finta gasta a única tentativa")
	equal(combo.hit.health, 40, "Finta cobra dano apenas no fechamento do golpe real")

	local adjustedBalance = table.clone(balance)
	adjustedBalance.Defense = table.clone(adjustedBalance.Defense)
	adjustedBalance.Defense.MinTelegraphMs = 900
	adjustedBalance.Defense.MinHitSpacingMs = 1400
	local adjustedPrototype = loadPrototype(adjustedBalance)
	local adjustedCombo = adjustedPrototype.beginCombo(start)
	equal(adjustedCombo.hit.hit.ImpactMs, start + 900, "Preparo mínimo prevalece sobre o normal")
	adjustedPrototype.advanceCombo(adjustedCombo, start + 931)
	equal(adjustedCombo.hit.startMs, start + 931, "Próximo preparo começa depois do fechamento")
	equal(adjustedCombo.hit.hit.ImpactMs, start + 2300, "Espaçamento mínimo vale entre impactos")

	local session = prototype.beginSession(start)
	equal(session.deadlineMs, start + 180000, "Sessão dura três minutos a partir de Começar")
	prototype.pressSession(session, start + 730, "Parry")
	prototype.advanceSession(session, start + 731)
	equal(session.score.Normal.judged, 1, "Golpe fechado conta durante Hitstop")
	prototype.advanceSession(session, start + 794)
	prototype.advanceSession(session, start + 795)
	equal(session.score.Normal.judged, 1, "Fim do Hitstop não conta o golpe novamente")
	equal(session.score.Normal.parries, 1, "Parry no placar do ritmo normal")
	equal(session.score.Normal.parryAttempts, 1, "Tentativa de Parry no placar")
	prototype.pressSession(session, start + 1895, "Dodge")
	prototype.advanceSession(session, start + 1926)
	equal(session.score.Delayed.dodges, 1, "Esquiva Perfeita também é Esquiva")
	equal(session.score.Delayed.perfectDodges, 1, "Esquiva Perfeita identificada no atrasado")
	equal(session.score.Delayed.dodgeAttempts, 1, "Tentativa de Esquiva no atrasado")
	prototype.pressSession(session, start + 2426, "Dodge")
	prototype.pressSession(session, start + 3126, "Parry")
	prototype.advanceSession(session, start + 3157)
	equal(session.score.Feint.errors, 1, "Esquiva cedo na finta conta como erro")
	equal(session.score.Feint.dodgeAttempts, 1, "Tentativa gasta no movimento falso")
	equal(session.score.Feint.parryAttempts, 0, "Segundo toque na finta é descartado")
	equal(session.combo.hit.rhythm, "Normal", "Combo reinicia pelo ritmo normal")
	equal(session.combo.hit.health, 100, "Vida cheia no começo do novo combo")
	prototype.advanceSession(session, start + 179999)
	equal(session.expired, false, "Sessão ativa até o último milissegundo")
	equal(session.score.Normal.errors, 1, "Golpe sem toque conta como erro")
	equal(session.score.Normal.parryAttempts, 1, "Golpe sem toque não conta tentativa")
	prototype.pressSession(session, start + 180000, "Dodge")
	prototype.advanceSession(session, start + 182000)
	equal(session.expired, true, "Toque no limite encerra a sessão")
	equal(session.score.Delayed.judged, 1, "Golpe em aberto é descartado ao expirar")
	equal(session.score.Delayed.dodgeAttempts, 1, "Toque após a expiração não conta")

	local retry = prototype.beginSession(start + 182001)
	equal(retry.score.Normal.judged, 0, "De novo abre um placar limpo")
	equal(session.score.Normal.judged, 2, "Novo placar não modifica o placar anterior")

	local counterSession = prototype.beginSession(start)
	for _, impact in { 700, 1865, 3130 } do
		prototype.pressSession(counterSession, start + impact, "Parry")
		prototype.advanceSession(counterSession, start + impact + 65)
	end
	equal(counterSession.combo.counter, true, "Combo completo exibe o contra-ataque")
	prototype.advanceSession(counterSession, start + 3514)
	equal(counterSession.combo.counter, true, "Repetição espera a animação do contra-ataque")
	prototype.advanceSession(counterSession, start + 3515)
	equal(counterSession.combo.hit.rhythm, "Normal", "Combo volta após o contra-ataque")
	equal(counterSession.combo.counter, false, "Combo novo limpa o contra-ataque")
end
