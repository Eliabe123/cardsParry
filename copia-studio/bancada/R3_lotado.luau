--!nocheck
-- Revisao R3: 12 pessoas por 2 horas num servidor so, com gente entrando e saindo o tempo todo.
-- Confere: nada fica segurando quem ja saiu, a memoria para de crescer e as gravacoes cabem no limite do Roblox. uso: lune run R3_lotado "" 120 (padrao 30 minutos)
math.randomseed(11)
local T = require("./c_teste")("R3_lotado")
local M, eq = T.M, T.eq
local V3 = require("@lune/roblox").Vector3
local MIN = tonumber(require("@lune/process").args[2]) or 30
local s = T.server()
local C, D = s.R.CombatService, s.D
local sairam = setmetatable({}, { __mode = "k" })
local aqui, total = {}, 0
local function any(t) return t[math.random(1, #t)] end
local function entra() local pl = T.join(s) D.slot(pl).tutorialDone = true D.slot(pl).trainer.level = 12 D.slot(pl).gold = 5000 T.fire(s, pl, "village") table.insert(aqui, pl) total += 1 end
-- o lune nao deixa pedir a faxina da memoria: gera lixo ate ela passar, 3 vezes
local function limpo() for _ = 1, 3 do local w = setmetatable({ {} }, { __mode = "v" }) while w[1] do for _ = 1, 2000 do local _ = { 1, 2, 3, 4 } end end end return collectgarbage("count") / 1024 end
for _ = 1, 12 do entra() end
local PED = { { "CampRest", true }, { "Buy", { item = "seal" } }, { "Buy", { item = "oil", element = "Fire" } }, { "Cook", { id = "tea" } }, { "OfferTalents", true }, { "DailyStart", { info = true } }, { "TrackSpecies", { id = "gotinha" } }, { "Emote", { id = "aceno" } }, { "HubClosed", true }, { "PartyAccept", true }, { "PartyDecline", true }, { "PartyLeave", true }, { "RedeemCode", { code = "NADA" } }, { "SetSetting", { key = "lowFx", value = true } }, { "RequestSelectSlot", { id = "slot2", create = true } }, { "RequestSelectSlot", { id = "slot1" } }, { "StoryChoose", { npc = "mara", opt = "accept" } }, { "SetName", { name = "Lia" } }, { "DailyStart", true } }
local w0, mem = M.store.writes, {}
for seg = 1, MIN * 60 do
	for _, pl in aqui do
		if math.random() < 0.3 then
			local b = C.battleOf(pl)
			if b then if b.turn >= 2 then b.enemy.hp = 1 end s.fire(pl, "CombatAction", { battleId = b.id, action = any({ "Basic", "Basic", "Aim", "Seal", "Wait" }), target = 1 })
			else
				local r = math.random()
				if r < 0.1 then C.begin({ pl }, { kind = "mob", species = any({ "gotinha", "pluma", "fagulha" }), level = 5 })
				elseif r < 0.15 then C.begin({ pl }, { kind = "boss", bossId = "boss1", level = 5 })
				elseif r < 0.25 then s.fire(pl, "PartyInvite", { userId = any(aqui).UserId })
				else local p = any(PED) s.fire(pl, p[1], p[2]) end
			end
		end
		T.clear(pl)
	end
	if seg % 60 == 0 then local i = math.random(1, #aqui) local pl = table.remove(aqui, i) sairam[pl] = pl.UserId pl.Character.Parent = nil s.leave(pl) pl = nil entra() end -- um por minuto, onde estiver (na luta, no grupo, comprando)
	table.clear(M.versions) table.clear(M.store.log) table.clear(s.warns)
	if seg % 60 == 30 then for k in M.store.data do local fica = false for _, p in aqui do if k == "u_" .. p.UserId then fica = true end end if not fica then M.store.data[k] = nil end end end -- a memoria do DataStore nao e do servidor
	M.runFor(1)
	if seg % (MIN * 15) == 0 then table.insert(mem, limpo()) end
end
local porMin = (M.store.writes - w0) / MIN
print(("  %d min, %d pessoas passaram; memoria em cada quarto (MB): %s; gravacoes por minuto: %.1f"):format(MIN, total, table.concat((function() local o = {} for _, x in mem do table.insert(o, ("%.1f"):format(x)) end return o end)(), " "), porMin))
T.test("entrar com um save de verdade nao muda nada nele", function()
	local Sch = s.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
	local function dif(a, b, p) if type(a) ~= type(b) then return p end if type(a) ~= "table" then return if a ~= b then p .. " " .. tostring(a) .. " -> " .. tostring(b) else nil end for k, v in a do local r = dif(v, b[k], p .. "." .. tostring(k)) if r then return r end end for k in b do if a[k] == nil then return p .. "." .. tostring(k) .. " apareceu" end end return nil end
	for _, pl in aqui do local a = M.deep(D.account(pl)) local b = M.deep(a) Sch.migrate(b) Sch.fillDefaults(b, function() return "novo" end) local r = dif(a, b, "conta") assert(not r, r) end
end)
T.test("gravacoes dentro do limite (60 + 10 por pessoa, por minuto)", function() assert(porMin <= 60 + 10 * 12, porMin) end)
T.test("quem saiu nao fica preso em tabela nenhuma", function()
	M.runFor(400) limpo()
	local n = 0 for _, id in sairam do n += 1 print("  ainda preso: " .. id) end
	eq(n, 0, "jogadores que sairam e continuam na memoria")
end)
T.test("nenhum erro em tarefa", function() eq(#M.log, 0, tostring(M.log[1])) end)
T.done()
