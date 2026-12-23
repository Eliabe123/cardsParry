--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local equal = require("./apoio").igual

return function()
	local storage = {
		Shared = {
			Configs = { BalanceConfig = require("../src/shared/Configs/BalanceConfig") },
			Logic = { DefenseJudge = require("../src/shared/Logic/DefenseJudge") },
		},
	}
	local prototype = luau.load(fs.readFile("src/client/Controllers/ParryPrototype.luau"), {
		injectGlobals = true,
		environment = {
			game = {
				GetService = function()
					return storage
				end,
			},
			require = function(module)
				return module
			end,
		},
	})()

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
end
