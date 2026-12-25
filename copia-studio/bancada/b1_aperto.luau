--!nocheck
-- Obra B1: quatro pessoas mexendo só na história, com pressa: votam, mudam de ideia, saem no meio do dado, trocam de grupo.
-- uso: lune run b1_aperto <semente>. Confere que cada contrato paga uma vez, que nada fica preso e que não sobra criatura.
local X = require("./b1_apoio")
local M, V3 = X.M, X.V3
local seed = tonumber(require("@lune/process").args[1]) or 1
math.randomseed(seed)
local A = X.server("A", { reverse = seed % 2 == 0 })
A.St.roll = function() return math.random(1, 20) end
local Vote = A.req("ServerScriptService/Server/Story/Vote")
local ids = { "lagoa", "vento", "ruina" }
local npcs = { "mara", "tito", "brasa" }
local at = {} for _, id in npcs do local p = X.npc(A, id).Position at[id] = V3.new(p.X + 4, 3, p.Z) end
local home = {} for cid, ct in A.Story.Contracts do home[cid] = ct.npc end
local paid, finished = {}, 0
local Bus = A.req("ServerScriptService/Server/Core/EventBus")
Bus.on("ContractFinished", function(pl, cid) local s = A.D.slot(pl) local k = pl.UserId .. "/" .. s.id .. "/" .. cid .. "/" .. (s.volta or 0) finished += 1 paid[k] = (paid[k] or 0) + 1 if paid[k] > 1 then X.is(false, "pagou duas vezes " .. k) end end)
local pls = {}
for i = 1, 4 do pls[i] = X.join(A, i, "P" .. i, at.mara) A.D.slot(pls[i]).trainer.level = 6 end
local function any(t) return t[math.random(1, #t)] end
local rolling = {}
local votes, late = 0, 0
for step = 1, 12000 do
	local pl = any(pls)
	local s = A.D.slot(pl)
	local cid = any(ids)
	local npc = home[cid]
	local r = math.random()
	if s and not pl:GetAttribute("InBattle") then
		if r < 0.18 then A.go(pl, at[npc])
		elseif r < 0.30 then
			-- atalho: o grupo chega perto da decisão
			for _, o in pls do local os_ = A.D.slot(o) if os_ and not Vote.of(o) and math.random() < 0.7 and (not os_.contracts[cid] or os_.contracts[cid].state == "active") then os_.contracts[cid] = { state = "ready", clues = { ["1"] = true, ["2"] = true, ["3"] = true } } A.go(o, at[npc]) end end
		elseif r < 0.52 then A.fire(pl, "StoryChoose", { npc = npc, opt = any({ "accept", "end_fight", "end_talk", "end_capture", "friend", "friend_yes", "talk_npc", "back" }) })
		elseif r < 0.74 then A.fire(pl, "StoryVote", { contract = cid, opt = any({ "fight", "talk", "capture" }) })
		elseif r < 0.80 then local o = any(pls) A.fire(pl, "PartyInvite", { userId = o.UserId }) A.fire(o, "PartyAccept", true)
		elseif r < 0.82 then A.fire(pl, "PartyLeave", true)
		elseif r < 0.86 then X.clue(A, pl, cid, math.random(1, 3))
		elseif r < 0.90 then
			local h = X.hunted(A, cid)
			if #h > 0 and not h[1].engaged then
				local owner = A.Players:GetPlayerByUserId(h[1].ownerId)
				if owner and not owner:GetAttribute("InBattle") then A.go(owner, h[1].part.Position + V3.new(4, 0, 0)) h[1].prompt.Triggered:Fire(owner) local b = A.Registry().CombatService.battleOf(owner) if b then b.enemy.hp = 1 end end
			end
		elseif r < 0.905 then
			if s.id == "slot1" and not A.D.account(pl).slots.slot2 then A.D.createSlot(pl, "slot2", "x") A.D.slot(pl).trainer.level = 6 else A.D.selectSlot(pl, any({ "slot1", "slot2" })) end
		elseif r < 0.915 then
			local id = pl.UserId A.leave(pl) M.runFor(math.random() * 2)
			local np = A.join(id, { name = "P" .. id, pos = at[npc] }) pls[table.find(pls, pl)] = np
			local t0 = M.clock while not A.D.slot(np) and M.clock - t0 < 60 do M.runFor(0.25) end
		elseif r < 0.93 then -- recomeça os contratos desta aventura para o teste continuar
			local all = true for _, c in ids do if not s.contracts[c] or s.contracts[c].state ~= "done" then all = false end end
			if all then s.contracts = {} s.volta = (s.volta or 0) + 1 end
		end
	elseif s then
		local b = A.Registry().CombatService.battleOf(pl)
		if b then A.fire(pl, "CombatAction", { battleId = b.id, action = any({ "Basic", "Basic", "Seal" }) }) if b.enemy.hp > 5 then b.enemy.hp = 5 end end
	end
	M.runFor(math.random() * 0.6)
	-- nada fica preso
	for _, o in pls do
		local os_ = A.D.slot(o)
		if not os_ then continue end
		for _, c in ids do
			local st, k = os_.contracts[c], o.UserId .. os_.id .. c
			if st and st.state == "rolling" then rolling[k] = rolling[k] or M.clock if M.clock - rolling[k] > 8 then X.is(false, "dado preso: " .. k) rolling[k] = M.clock end else rolling[k] = nil end
		end
		local v = Vote.of(o)
		if v then votes += 1 if v.ends + 12 < M.clock then X.is(false, "votação presa") end end
	end
end
for _, pl in pls do late += X.count(A, pl, "StoryLate") A.fire(pl, "PartyLeave", true) end
M.runFor(40)
-- no fim, cada pessoa livre tem no máximo uma criatura por contrato, e só se estiver caçando
for _, cid in ids do
	local per = {}
	for _, c in X.hunted(A, cid) do per[c.ownerId] = (per[c.ownerId] or 0) + 1 end
	for _, pl in pls do
		if pl:GetAttribute("InBattle") then continue end
		local st = A.D.slot(pl).contracts[cid]
		X.eq(per[pl.UserId] or 0, if st and st.state == "hunt" then 1 else 0, "criaturas de " .. cid .. " do " .. pl.Name)
	end
end
X.is(finished > 5, "o teste chegou a terminar contratos") X.is(votes > 0, "e a votar")
print(("semente %d: %d contratos terminados, %d olhadas com votação aberta, %d consequências tardias"):format(seed, finished, votes, late))
for i = #A.warns, 1, -1 do if A.warns[i]:find("relatório recusado", 1, true) then table.remove(A.warns, i) end end
X.done("b1_aperto", { A })
