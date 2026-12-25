--!nocheck
-- Revisao R3: todas as chaves ligando e desligando ao acaso com gente lutando, em grupo, votando, conversando e comprando.
-- No fim, com tudo de fabrica: ninguem preso em luta, toda acao comum volta a funcionar, nenhum erro. uso: lune run R3_chaves "" [semente]
local args = require("@lune/process").args
local SEM = tonumber(args[2])
local T = require("./c_teste")("R3_chaves")
local M, eq = T.M, T.eq
local function any(t) return t[math.random(1, #t)] end
local PED = { { "CampRest", true }, { "Buy", { item = "oil", element = "Fire" } }, { "Cook", { id = "tea" } }, { "Cook", { id = "feast" } }, { "OfferTalents", true }, { "DailyStart", { info = true } }, { "DailyStart", true }, { "TrackSpecies", { id = "gotinha" } }, { "PartyAccept", true }, { "PartyLeave", true }, { "RedeemCode", { code = "FAISCA50" } }, { "StoryChoose", { npc = "mara", opt = "accept" } }, { "StoryChoose", { npc = "mara", opt = "end_fight" } }, { "StoryChoose", { npc = "mara", opt = "friend" } }, { "StoryVote", { contract = "lagoa", opt = "fight" } }, { "TutorialStart", { again = true } }, { "TutorialStart", { skip = true } }, { "ShopOpen", true }, { "BossRetry", true }, { "SpectateStop", true } }
local function rodada(sem)
	math.randomseed(sem)
	local s = T.server()
	local C, D, F, W = s.R.CombatService, s.D, s.req("ReplicatedStorage/Shared/Configs/Flags"), s.req("ReplicatedStorage/Shared/Configs/World")
	local nomes = {} for k in F.Defaults do table.insert(nomes, k) end table.sort(nomes)
	local aqui = {}
	for i = 1, 6 do local pl = T.join(s) aqui[i] = pl local sl = D.slot(pl) sl.tutorialDone = true sl.trainer.level = 10 sl.gold = 3000 T.fire(s, pl) end
	local npc = {} for _, p in s.tags.NpcSpot do table.insert(npc, p) end
	for _ = 1, 900 do
		if math.random() < 0.25 then local k = any(nomes) F.set(k, any({ true, false })) end
		for _, pl in aqui do
			if math.random() > 0.4 then continue end
			local b = C.battleOf(pl)
			if b then if math.random() < 0.2 then b.enemy.hp = 1 end s.fire(pl, "CombatAction", { battleId = b.id, action = any({ "Basic", "Aim", "Seal", "Wait", "Swap", "Flask" }), target = 1, idx = 1 })
			else
				local r = math.random()
				if r < 0.12 then for _, c in s.R.WorldSpawns.creatures() do if not c.engaged then s.go(pl, c.part.Position) c.prompt.Triggered:Fire(pl) break end end
				elseif r < 0.22 then local p = any(npc) s.go(pl, p.Position) local pp = p:FindFirstChildOfClass("ProximityPrompt") if pp then pp.Triggered:Fire(pl) end
				elseif r < 0.32 then T.fire(s, pl) elseif r < 0.4 then s.fire(pl, "PartyInvite", { userId = any(aqui).UserId })
				else local p = any(PED) s.fire(pl, p[1], p[2]) end
			end
			T.clear(pl)
		end
		M.runFor(1)
	end
	for _, k in nomes do F.set(k, nil) end
	for _ = 1, 400 do -- ninguem mexe: as lutas tem de acabar sozinhas ou esperar so quem esta la
		local lutando = false for _, pl in aqui do local b = C.battleOf(pl) if b then lutando = true b.enemy.hp = 1 s.fire(pl, "CombatAction", { battleId = b.id, action = "Basic", target = 1 }) end end
		if not lutando then for _, pl in aqui do T.fire(s, pl) end break end -- junto da fogueira nenhuma criatura persegue
		M.runFor(1)
	end
	M.runFor(5)
	for i, pl in aqui do
		assert(not pl.kicked, "expulso: " .. tostring(pl.kicked))
		eq(pl:GetAttribute("InBattle"), nil, "preso em luta " .. i) eq(C.battleOf(pl), nil, "luta fantasma " .. i)
		s.fire(pl, "PartyLeave", true) M.runFor(1.2) T.fire(s, pl) M.runFor(0.3)
		eq(T.ask(s, pl, "CampRest", true, "TrainerNotice") ~= nil, true, "descansa") D.slot(pl).campfire.feastDay = nil D.slot(pl).campfire.feastUntil = 0
		eq(T.keys(s, pl, "TrainerNotice"):find("rested") ~= nil or T.keys(s, pl, "TrainerNotice"):find("calmed") ~= nil, true, "descansou")
		T.clear(pl) s.fire(pl, "Cook", { id = "feast" }) M.runFor(0.5) eq(T.keys(s, pl, "TrainerNotice"), "feast", "banquete")
		eq(s.R.PartyService.sizeOf(pl), 1, "fora do grupo")
	end
	M.runFor(125) -- convites e recusas velhos vencem
	s.fire(aqui[1], "PartyInvite", { userId = aqui[2].UserId }) M.runFor(0.5) s.fire(aqui[2], "PartyAccept", true) M.runFor(0.5) eq(s.R.PartyService.sizeOf(aqui[1]), 2, "grupo de novo")
	assert(C.begin({ aqui[1], aqui[2] }, { kind = "mob", species = "gotinha", level = 3 }), "e lutam juntos")
	local w = {} for _, x in s.warns do local k = x:gsub("%d+", "N"):gsub("%x%x%x%x%-[%x%-]+", "*"):sub(1, 160) w[k] = (w[k] or 0) + 1 end
	for k, n in w do print("  aviso x" .. n .. ": " .. k) end
end
for sem = SEM or 1, SEM or 3 do T.test("chaves ao acaso, semente " .. sem, function() rodada(sem) end) end
T.done()
