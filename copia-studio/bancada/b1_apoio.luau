--!nocheck
-- Obra B1: peças que as conferências da história usam (servidor de verdade, relógio virtual)
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local X = { M = M, V3 = V3, ok = 0, bad = {} }

function X.is(cond, msg)
	if cond then X.ok += 1 else table.insert(X.bad, msg) print("  FALHOU: " .. msg) end
	return cond
end
function X.eq(a, b, msg) return X.is(a == b, ("%s (veio %s, esperado %s)"):format(msg, tostring(a), tostring(b))) end
function X.done(name, servers)
	for _, s in servers do for _, w in s.warns do if not w:find("desligado") then table.insert(X.bad, "aviso do servidor: " .. w) print("  AVISO: " .. w) end end end
	print(("%s: %d conferidos, %d falhas, %d erros em tarefas"):format(name, X.ok, #X.bad, #M.log))
	if #X.bad + #M.log > 0 then require("@lune/process").exit(1) end
end

-- servidor pronto, com mapa e criaturas
function X.server(name, o)
	local A = M.server(name, o)
	A.start()
	M.runFor(3)
	A.St = A.req("ServerScriptService/Server/Plugins/StoryService")
	A.Story = A.req("ReplicatedStorage/Shared/Configs/Story")
	A.D = A.Registry().DataService
	-- nada ataca sozinho: aqui só interessa a história
	local function calm() if not A.alive then return end for _, c in A.Registry().WorldSpawns.creatures() do c.aggro = false if c.state == "chase" then c.state = "wander" end end M.push(M.clock + 0.05, calm) end
	calm()
	-- o dado sai na ordem pedida: A.dice = { 7, 20 }; vazio, sai 11
	A.dice = {}
	A.St.roll = function() return if #A.dice > 0 then table.remove(A.dice, 1) else 11 end
	return A
end
function X.join(A, uid, name, pos, locale)
	local p = A.join(uid, { name = name, pos = pos, locale = locale })
	M.runFor(3)
	return p
end
-- junta todos no grupo do primeiro, pelo mesmo caminho do jogador
function X.party(A, list)
	local lead = list[1]
	for i = 2, #list do
		local p = list[i]
		local back = p.Character:FindFirstChild("HumanoidRootPart").Position
		A.go(p, lead.Character:FindFirstChild("HumanoidRootPart").Position + V3.new(2, 0, 0))
		A.fire(lead, "PartyInvite", { userId = p.UserId })
		M.runFor(0.5)
		A.fire(p, "PartyAccept", true)
		M.runFor(0.5)
		A.go(p, back)
	end
end
function X.count(A, pl, name) return #A.heard(pl, name) end
function X.last(A, pl, name) local l = A.heard(pl, name) return l[#l] and l[#l].d end
function X.npc(A, id) for _, p in A.tags.NpcSpot do if p:GetAttribute("NpcId") == id then return p end end end
function X.talkTo(A, pl, id) X.npc(A, id):FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(pl) M.runFor(0.2) end
function X.choose(A, pl, npc, opt) A.fire(pl, "StoryChoose", { npc = npc, opt = opt }) M.runFor(0.3) end
function X.clue(A, pl, cid, i, far)
	for _, p in A.tags.Clue do
		if p:GetAttribute("ContractId") == cid and p:GetAttribute("ClueIndex") == i then
			-- vai até a pista, investiga e volta para onde estava; de longe o servidor não aceita
			local r = pl.Character:FindFirstChild("HumanoidRootPart")
			local from = r.Position
			local press = p:FindFirstChildOfClass("ProximityPrompt").Triggered
			if far then A.go(pl, p.Position + require("@lune/roblox").Vector3.new(30, 2, 0)) press:Fire(pl) M.runFor(0.1) A.go(pl, from) return true end
			A.go(pl, p.Position + require("@lune/roblox").Vector3.new(4, 2, 0)) press:Fire(pl) M.runFor(0.1)
			A.go(pl, from)
			return true
		end
	end
	return false
end
function X.opt(view, id) for _, o in view.options do if o.id == id then return o.label end end return nil end
-- criaturas deste contrato no mapa
function X.hunted(A, cid)
	local out = {}
	for _, c in A.Registry().WorldSpawns.creatures() do if c.part:GetAttribute("ContractId") == cid then table.insert(out, c) end end
	return out
end
-- luta de verdade contra a criatura, com a vida dela já no fim: quem abriu ataca até acabar
function X.fight(A, players, c, how)
	local CS = A.Registry().CombatService
	c.prompt.Triggered:Fire(players[1])
	M.runFor(1)
	local b = CS.battleOf(players[1])
	if not b then return nil end
	b.enemy.hp = 1
	b.cheat = true
	local t0 = M.clock
	while CS.battleOf(players[1]) and M.clock - t0 < 200 do
		for _, pl in players do
			if CS.battleOf(pl) == b then
				A.fire(pl, "CombatAction", { battleId = b.id, action = if how == "seal" and pl == players[1] then "Seal" else "Basic", idx = 1, target = 1 })
				local q = b.byUser[pl.UserId] and b.byUser[pl.UserId].qte
				if q then A.fire(pl, "CombatQTEReport", { nonce = q.nonce, atMs = q.perfectMs or 700 }) end
				A.fire(pl, "CombatDefenseReport", { battleId = b.id, nonce = b.nonce, turn = b.turn, presses = {} })
			end
		end
		M.runFor(0.5)
	end
	M.runFor(1)
	return b
end
return X
