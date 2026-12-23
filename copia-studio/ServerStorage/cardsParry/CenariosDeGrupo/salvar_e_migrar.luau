--!nocheck
-- Save (modo de teste local, o Studio nao deixa usar o DataStore real): muda, salva, recarrega, sai no meio de uma luta, migra save antigo.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local Schema = require(RS.Shared.Logic.PlayerSchema)
	local D, C = R.DataService, R.CombatService
	local p = js[1]
	if not D.waitFor(p, 30) then return false, "sem perfil" end
	local linhas = {}
	local function ok(cond, msg) if not cond then error(msg, 0) end table.insert(linhas, msg) end
	local pass, err = pcall(function()
		ok(D.backendName() == "mock" or D.backendName():find("mock") ~= nil or D.backendName():find("teste") ~= nil, "backend de teste ativo: "..D.backendName())
		local s = D.slot(p)
		s.gold = 777 s.trainer.level = 6
		D.touch(p)
		ok(D.save(p, false), "salvou (gold 777, nivel 6)")
		ok(D.reload(p), "saiu e entrou de novo (reload salva ao sair)")
		local s2 = D.slot(p)
		ok(s2.gold == 777 and s2.trainer.level == 6, ("dados voltaram: ouro %d nivel %d"):format(s2.gold, s2.trainer.level))
		-- queda no meio da luta: salva com a luta aberta, recarrega, nada pela metade
		local b = C.begin({ p }, { kind = "wild", species = "brasinha", level = 1 })
		ok(b ~= nil, "luta aberta")
		D.save(p, false)
		D.reload(p)
		local s3 = D.slot(p)
		ok(s3.gold == 777, "ouro intacto depois de recarregar no meio da luta")
		-- migrar save antigo: versao menor, campos faltando
		local velho = Schema.newSlot("s1", "Velho", os.time())
		velho.version = 0 velho.campfire = nil velho.stats = nil
		local d = Schema.migrate({ account = Schema.newAccount(os.time()), slots = { s1 = velho } })
		Schema.fillDefaults(d)
		ok(d ~= nil, "save antigo migrou sem erro")
		local sl = d.slots and d.slots.s1
		ok(sl and sl.campfire and sl.campfire.flask ~= nil and sl.stats ~= nil, "campos que faltavam foram preenchidos (fogueira e estatisticas)")
		-- dados estranhos nao derrubam
		local bad, e2 = pcall(function() local x = Schema.migrate({}) Schema.fillDefaults(x) return x end)
		ok(bad, "save vazio nao derruba a migracao")
	end)
	if not pass then return false, tostring(err).." | feito: "..table.concat(linhas, "; ") end
	return true, table.concat(linhas, "; ")
end
