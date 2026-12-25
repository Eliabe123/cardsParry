--!nocheck
-- Obra C: chaves com o jogo no ar, painel fora do ar e todos os Remotes de pe com tudo desligado. uso: lune run c_chaves [parte do nome]
math.randomseed(12)
local fs = require("@lune/fs")
local T = require("./c_teste")("c_chaves")
local M, test, eq = T.M, T.test, T.eq
local FLAGS = "ReplicatedStorage/Shared/Configs/Flags"

test("com todas as chaves desligadas, todo Remote que o cliente usa existe", function()
	local probe = M.server("P")
	local attrs = {}
	for k in probe.req(FLAGS).Defaults do attrs["Flag_" .. k] = false end
	local s = T.server({ attrs = attrs })
	local pl = T.join(s)
	eq(#s.warns, 0, "nenhum plugin falhou: " .. table.concat(s.warns, " | "))
	local rem, used, miss = s.game:GetService("ReplicatedStorage"):WaitForChild("Remotes"), 0, {}
	local function walk(dir)
		for _, n in fs.readDir(dir) do
			local p = dir .. "/" .. n
			if fs.isDir(p) then walk(p) elseif n:sub(-5) == ".luau" and n ~= "Z_Boot.luau" then -- Z_Boot e o painel de teste, so do Studio
				for name in fs.readFile(p):gmatch("Net%.%a+%(\"(%w+)\"") do used += 1 if not rem:FindFirstChild(name) then miss[name] = n end end
			end
		end
	end
	walk("../StarterPlayer")
	assert(used > 40, "achou os Remotes nas telas: " .. used)
	-- o que ainda nao tem dono neste ramo (as outras obras juntam depois) aparece aqui com o arquivo
	for name, file in miss do error("falta o Remote " .. name .. " usado em " .. file) end
	for _, n in { "RequestSelectSlot", "SlotResult", "SetName", "NameResult", "RedeemCode", "CodeResult", "TrackSpecies", "MarkSeen", "SetLook", "Emote", "MakeOil", "Cook", "SetRelicPassive", "HubClosed", "PartyInvite", "PartyRemove", "PartyState", "PartyNotice", "DailyInfo", "TutorialStart", "TrainerNotice" } do assert(rem:FindFirstChild(n), "contrato: falta " .. n) end
	for _, n in { "DevCommand", "NetworkTest" } do assert(not rem:FindFirstChild(n), "ferramenta de teste no jogo publicado: " .. n) end
	assert(s.D.slot(pl), "a pessoa entra")
	-- a aula desligada nao prende ninguem na abertura
	local d = T.ask(s, pl, "TutorialStart", true, "TutorialDone")
	assert(d and d.skipped == true, "a abertura recebe resposta") eq(s.D.slot(pl).tutorialDone, true, "e segue o jogo")
	-- cada pedido ouve "em manutencao" ou uma resposta propria; nenhum fica no vazio
	T.fire(s, pl)
	for name, data in { CardFuse = { uuid = "x", with = "y" }, FocusSet = { uuid = "x", focus = {} }, EquipWeapon = { id = "bow" }, Cook = { id = "stew" }, TrackSpecies = { id = "bolha" }, DailyStart = true, ShopOpen = true } do
		assert(T.ask(s, pl, name, data, "WorldNotice"), name .. " desligado responde")
		M.runFor(2)
	end
	eq(T.ask(s, pl, "RedeemCode", { code = "FAISCA50" }, "CodeResult").why, "off", "codigo")
	local other = T.join(s)
	eq(T.ask(s, pl, "PartyInvite", { userId = other.UserId }, "PartyNotice").key, "off", "convite")
	-- descansar e salvar continuam: sao a base do jogo
	eq(T.ask(s, pl, "CampRest", true, "TrainerNotice").key, "rested", "descansar")
	assert(T.ask(s, pl, "DailyStart", { info = true }, "DailyInfo"), "o placar continua para ler")
end)

test("desligar no painel vale em todos os servidores sem reiniciar, e tirar do painel volta ao de fabrica", function()
	local a, b = T.server(), T.server()
	local pa, pb = T.join(a), T.join(b)
	T.fire(a, pa) T.fire(b, pb)
	a.D.gold(pa, 500, "teste") b.D.gold(pb, 500, "teste")
	eq(T.ask(a, pa, "Cook", { id = "stew" }, "TrainerNotice").key, "locked", "chave ligada: a regra responde")
	M.setConfig("Flag_Fogueira", false)
	M.runFor(7)
	for _, x in { { a, pa }, { b, pb } } do
		T.clear(x[2])
		assert(T.ask(x[1], x[2], "Cook", { id = "stew" }, "WorldNotice"), "em manutencao")
		eq(#x[1].heard(x[2], "TrainerNotice"), 0, "a regra nem rodou")
	end
	M.setConfig("Flag_Fogueira", nil)
	M.runFor(7)
	eq(T.ask(a, pa, "Cook", { id = "stew" }, "TrainerNotice").key, "locked", "voltou")
end)

test("valor errado no painel nao liga nem desliga nada", function()
	local s = T.server()
	local F = s.req(FLAGS)
	M.setConfig("Flag_Party", "false") M.setConfig("Flag_Shop", 1) M.setConfig("Flag_Album", 0)
	M.runFor(7)
	eq(F.isOn("Party"), true, "grupo") eq(F.isOn("Shop"), false, "loja") eq(F.isOn("Album"), true, "album")
	M.setConfig("Flag_Party", nil) M.setConfig("Flag_Shop", nil) M.setConfig("Flag_Album", nil)
	M.runFor(7)
end)

test("painel fora do ar: o servidor abre na hora e le o painel quando ele volta", function()
	M.falha.config = 3
	M.config.values.Flag_Codes = false
	local s = T.server()
	local pl = T.join(s)
	assert(s.D.slot(pl), "entrou sem esperar o painel") eq(s.req(FLAGS).isOn("Codes"), true, "vale o de fabrica")
	M.runFor(80)
	eq(s.req(FLAGS).isOn("Codes"), false, "leu quando voltou")
	M.config.values.Flag_Codes = nil
end)

test("a loja nasce desligada e sem produto; ligar so a chave nao mostra nada", function()
	local s = T.server()
	local pl = T.join(s)
	assert(T.ask(s, pl, "ShopOpen", true, "WorldNotice"), "desligada")
	eq(#s.heard(pl, "ShopInfo"), 0, "nada de loja")
	local F = s.req(FLAGS)
	for _, k in { "Shop", "ShopLoot2x", "ShopGains2x", "ShopBackpack", "ShopVip" } do F.set(k, true) end
	M.runFor(3)
	local d = T.ask(s, pl, "ShopOpen", true, "ShopInfo")
	assert(d and #d.items == 0, "sem numero de passe nao ha item") eq(d.rates, nil, "nem chance")
	eq(s.R.ShopService.gainsMult(pl), 1, "sem efeito") eq(s.R.ShopService.lootMult(pl), 1, "sem efeito")
end)

T.done()
