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
