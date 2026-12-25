--!nocheck
-- Revisao R3: cliente trapaceiro. Longe de tudo e sem lutar, manda de tudo em todo Remote, 200 por segundo, inclusive pedidos com cara de certos,
-- e no meio de uma luta manda relatorios forjados. Nada pode dar ouro, XP, Selo, material, carta ou visual, nem mexer em outra pessoa.
local T = require("./c_teste")("R3_ganancia")
local M, test, eq = T.M, T.test, T.eq
local V3 = require("@lune/roblox").Vector3
math.randomseed(3)
local s = T.server()
local D, C = s.D, s.R.CombatService
local function any(t) return t[math.random(1, #t)] end
local fundo = {} do local t = fundo for _ = 1, 60 do t.x = {} t = t.x end end
local texto = string.rep("é", 5000)
local lista = table.create(3000, "x")
local campos = { "id", "uuid", "key", "item", "npc", "opt", "contract", "code", "name", "element", "relic", "action", "battleId", "nonce", "userId", "idx", "target", "deck", "vanguard", "focus", "value", "title", "frame", "i", "ok", "turn", "presses", "atMs", "create", "skip", "again", "info", "hair", "outfit", "cmd", "n" }
local remotes = {}
for _, r in s.game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):GetChildren() do if #r.OnServerEvent.list > 0 then table.insert(remotes, r.Name) end end
local function foto(pl) -- tudo o que vale alguma coisa
	local a, x = D.account(pl), D.slot(pl)
	local out = { "ouro " .. x.gold, "selos " .. x.seals, "nivel " .. x.trainer.level .. "." .. x.trainer.xp, "talentos " .. #x.trainer.talents, "vitorias " .. x.stats.wins }
	for n, t in { cartas = x.cards, pecas = x.gear, visuais = a.cosmetics, indicados = a.referrals.given } do local k = 0 for _ in t do k += 1 end table.insert(out, n .. " " .. k) end
	for _, t in { x.materials, x.pouch, x.trainer.weaponLevels, x.campfire.oils } do for k, v in t do table.insert(out, k .. " " .. v) end end
	for k, c in x.contracts do table.insert(out, k .. " " .. c.state) end
	for k, f in x.friendship do table.insert(out, k .. " " .. f.points .. "/" .. f.claimed) end
	table.sort(out) return table.concat(out, ", ")
end
local function valor(pl, outro)
	local eu, dele = next(D.slot(pl).cards), next(D.slot(outro).cards)
	return any({ 0, 1, 2, -1, 1.5, 0 / 0, math.huge, 1e308, "", "x", texto, fundo, lista, true, false, eu, dele, outro.UserId, pl.UserId, "seal", "oil", "upgrade", "perola", "bow", "mara", "tito", "accept", "end_talk", "end_fight", "friend", "friend_yes", "lagoa", "vento", "talk", "feast", "tea", "Fire", "slot1", "boss1", "patrono", "manto", "loot2x", "gold", "give", "level", { eu }, { dele }, { root = "a" } })
end
local function lixo(pl, outro, segs, menos)
	for _ = 1, segs * 4 do
		for _ = 1, 50 do
			local nome = any(remotes)
			if menos and menos[nome] then continue end
			local d = {} for _ = 1, math.random(0, 4) do d[any(campos)] = valor(pl, outro) end
			s.fire(pl, nome, any({ d, d, d, d, true, valor(pl, outro), nil }))
		end
		M.runFor(0.25)
	end
end
test("sem lutar e longe de tudo, 200 pedidos por segundo nao rendem nada nem mexem no outro", function()
	local mau, bom = T.join(s, nil, { name = "Mau" }), T.join(s, nil, { name = "Bom" })
	for _, p in { mau, bom } do D.slot(p).tutorialDone = true D.slot(p).trainer.level = 14 s.go(p, V3.new(900, 3, 900)) end
	M.runFor(1)
	local a, b = foto(mau), foto(bom)
	local nomeBom, opcoes = D.slot(bom).name, M.deep(D.account(bom).settings)
	-- trocar de aventura e a aula criam coisas de proposito: ficam para o outro teste
	lixo(mau, bom, 60, { RequestSelectSlot = true, TutorialStart = true, DevCommand = true })
	eq(foto(mau), a, "o trapaceiro") eq(foto(bom), b, "a outra pessoa") eq(D.slot(bom).name, nomeBom, "nome") eq(bom:GetAttribute("InBattle"), nil, "nao foi puxada")
	for k, v in opcoes do eq(D.account(bom).settings[k], v, "opcao " .. k) end
	assert(#s.heard(bom, "PartyInvited") <= 1, "convites na tela: " .. #s.heard(bom, "PartyInvited"))
end)
test("no meio da luta: lixo nao vence, nao captura e nao trava a luta", function()
	local mau, bom = T.join(s, nil, { name = "Mau2" }), T.join(s, nil, { name = "Bom2" })
	for _, p in { mau, bom } do D.slot(p).tutorialDone = true D.slot(p).trainer.level = 14 s.go(p, V3.new(900, 3, 900)) end
	local a = foto(mau)
	local b = C.begin({ mau }, { kind = "boss", bossId = "boss1", level = 14 })
	M.runFor(2)
	-- relatorio perfeito antes da hora, repetido, de outra luta, com toque no futuro
	local v0 = #s.warns
	for t = 1, 1500 do
		if t % 20 == 0 then s.fire(mau, "CombatAction", { battleId = b.id, action = "Wait" }) end
		local last = b.seed and b.seed.hits
		for _ = 1, 10 do s.fire(mau, "CombatDefenseReport", { battleId = any({ b.id, "x" }), nonce = any({ b.nonce or "x", "x" }), turn = any({ b.turn, 99 }), presses = any({ {}, lista, { { AtMs = 1e9, Action = "Parry" } }, { { AtMs = -5, Action = "Parry" } }, last and (function() local p = {} for _, h in last do table.insert(p, { AtMs = h.ImpactMs, Action = "Parry" }) end return p end)() or {} }) })
			s.fire(mau, "CombatQTEReport", { nonce = "x", atMs = any({ 0 / 0, 1, -1 }) }) end
		M.runFor(0.1)
		if b.done then break end
	end
	eq(D.slot(mau).stats.wins, 0, "vitorias") assert(foto(mau) == a or b.done, "ganhou sem vencer: " .. foto(mau))
	print("  recusados: " .. #s.warns - v0 .. ", luta " .. (if b.done then "acabou" else "segue no turno " .. b.turn))
end)
test("nada disso deu erro no servidor", function() eq(#M.log, 0, tostring(M.log[1])) for _, w in s.warns do assert(not w:find("NetworkRouter", 1, true), w) end end)
T.done()
