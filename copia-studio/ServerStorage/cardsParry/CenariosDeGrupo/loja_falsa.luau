--!nocheck
-- Loja com PRODUTO FALSO (nenhum ID de verdade, nada comprado, flag Shop continua desligada). Confere as regras:
-- ganhos 2x so com o passe; saque 2x so com o passe E sem restricao; consulta de politica falhando = restrito; compra no meio de uma luta nao muda a luta em andamento.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local Shop = require(game.ServerScriptService.Server.Plugins.ShopService)
	local Compliance = require(game.ServerScriptService.Server.Plugins.ComplianceService)
	local Flags = require(game:GetService("ReplicatedStorage").Shared.Configs.Flags)
	local D, C = R.DataService, R.CombatService
	local p = js[1]
	if not D.waitFor(p, 30) then return false, "sem perfil" end
	local linhas = {}
	local function ok(cond, msg) if not cond then error(msg, 0) end table.insert(linhas, msg) end
	local pass, err = pcall(function()
		ok(not Flags.isOn("Shop"), "flag Shop continua desligada")
		ok(Shop.gainsMult(p) == 1 and Shop.lootMult(p) == 1, "sem passe: ganhos x1 e saque x1")
		Shop._setOwnedForTest(p, "gains2xPassId", true)
		ok(Shop.gainsMult(p) == 2, "com passe de Ganhos: x2")
		Shop._setOwnedForTest(p, "loot2xPassId", true)
		local restrito = Compliance.paidRandomRestricted(p)
		ok(type(restrito) == "boolean", "consulta de politica respondeu: restrito = "..tostring(restrito))
		ok(Shop.lootMult(p) == (if restrito then 1 else 2), "dono do passe de Saque 2x: saque "..(if restrito then "x1 (restrito)" else "x2 (liberado)"))
		ok(Shop.canSeePaidRandom(p) == (not restrito), "ver a sorte paga segue exatamente a politica")
		-- compra no meio de uma luta: a luta em andamento nao muda
		local b = C.begin({ p }, { kind = "wild", species = "brasinha", level = 1 })
		ok(b ~= nil, "luta aberta")
		local hp0, max0 = b.enemy.hp, b.enemy.maxHp
		Shop._setOwnedForTest(p, "gains2xPassId", false)
		ok(b.enemy.maxHp == max0 and b.enemy.hp == hp0, "perder/ganhar passe no meio da luta nao mexe no inimigo")
		Shop._setOwnedForTest(p, "gains2xPassId", true)
		ok(Shop.gainsMult(p) == 2, "passe de Ganhos volta a valer x2 depois")
		-- sem ID cadastrado nenhum produto aparece
		ok(#Shop.visibleProducts(p) == 0, "sem ID cadastrado, lista de produtos vazia")
	end)
	pcall(function() Shop._setOwnedForTest(p, "gains2xPassId", false) Shop._setOwnedForTest(p, "loot2xPassId", false) end)
	if not pass then return false, tostring(err).." | feito: "..table.concat(linhas, "; ") end
	return true, table.concat(linhas, "; ")
end
