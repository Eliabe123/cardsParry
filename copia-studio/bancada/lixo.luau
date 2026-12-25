--!nocheck
-- Joga lixo e pedidos validos em TODOS os remotes do servidor de verdade e confere se o save continua sao.
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local seed = tonumber(({ ... })[1]) or tonumber(require("@lune/process").args[1]) or 1
math.randomseed(seed)
local A = M.server("A", { reverse = seed % 2 == 0 })
A.start()
M.runFor(2)
local pls = {}
for i = 1, 4 do pls[i] = A.join(i, { name = "P" .. i }) end
M.runFor(4)
local R = A.Registry()
local D = R.DataService
local Cards = A.req("ReplicatedStorage/Shared/Configs/Cards")
local Gear = A.req("ReplicatedStorage/Shared/Configs/Gear")
local Tal = A.req("ReplicatedStorage/Shared/Configs/Talents")
local Story = A.req("ReplicatedStorage/Shared/Configs/Story")
local W = A.req("ReplicatedStorage/Shared/Configs/World")
local game = A.game
local rem = {}
for _, r in game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):GetChildren() do if #r.OnServerEvent.list > 0 then table.insert(rem, r.Name) end end
table.sort(rem)
print(#rem .. " remotes que o cliente pode chamar: " .. table.concat(rem, ", "))
local function any(t) return t[math.random(1, #t)] end
local junk = { true, false, 0, -1, 1, 2, 3, 1.5, 1e308, -1e308, 0 / 0, math.huge, -math.huge, "", "x", string.rep("a", 300), {}, { 1, 2, 3 }, { id = "x" }, { uuid = "x" } }
local spots = { V3.new(0, 3, 26), V3.new(24, 3, -10), V3.new(-40, 3, 36), V3.new(52, 3, 46), V3.new(-48, 3, 55), V3.new(70, 3, 22), V3.new(-30, 3, -115), V3.new(-30, 3, -150), V3.new(200, 3, 20), V3.new(-35, 3, -212), V3.new(335, 3, 112) }
local C = require("./c_lixo")(A, D, R) -- obra C
local function good(pl, name)
	local s = D.slot(pl)
	if not s then return true end
	local mine = C.pedido(name, pl, s) if mine ~= nil then return mine end -- obra C
	local cards = {} for u in s.cards do table.insert(cards, u) end
	if name == "Buy" then return { item = any({ "seal", "oil", "sling", "bow", "upgrade", "brasa", "perola", "apito", "selo", "trevo", "lente" }), element = any({ "Fire", "Water", "x" }) }
	elseif name == "Cook" then return { id = any({ "stew", "roast", "tea", "x" }) }
	elseif name == "EquipWeapon" then return { id = any({ "sling", "bow", "crossbow", "x" }) }
	elseif name == "EquipRelic" then return { id = any({ "", "brasa", "perola", "apito", "selo", "trevo", "lente" }), idx = any({ 1, 2, 3, 0 }) }
	elseif name == "SetDeck" then local d = {} for _ = 1, math.random(0, 7) do table.insert(d, any(cards)) end return { deck = d, vanguard = any(cards) }
	elseif name == "CardFuse" or name == "CardRelease" then return { uuid = any(cards) }
	elseif name == "FocusSet" then return { uuid = any(cards), focus = { root = any({ "a", "b" }), A = any({ "a", "b", nil }), B = any({ "a", nil }), apex = any({ "a", nil }) } }
	elseif name == "ChooseTalent" then return { id = any(if #s.trainer.talentRolls > 0 then s.trainer.talentRolls else Tal.Order) }
	elseif name == "SwapTalent" then return { id = any(if #s.trainer.talents > 0 then s.trainer.talents else Tal.Order) }
	elseif name == "SetAppearance" then return { hair = math.random(0, 7), skin = math.random(0, 7), outfit = math.random(0, 7), hairColor = math.random(0, 7) }
	elseif name == "SetSetting" then return { key = any({ "musicVolume", "sfxVolume", "reducedShake", "reducedFlash", "assisted", "language", "x" }), value = any({ true, false, 0.5, -3, 9, 0 / 0, "en", "pt", "fr" }) }
	elseif name == "StoryChoose" then return { npc = any({ "mara", "tito", "brasa", "x" }), opt = any({ "accept", "talk_npc", "friend", "friend_yes", "back", "end_fight", "end_capture", "end_talk", "close", "end_", "x" }) }
	elseif name == "StoryVote" then return { contract = any({ "lagoa", "vento", "ruina", "x" }), opt = any({ "fight", "capture", "talk", "x" }) }

	elseif name == "SetPast" then return { id = any({ "cacador", "pescador", "ferreiro", "x" }) }
	elseif name == "CutsceneSeen" then return { id = any({ "boss1", "turn", "x" }) }
	elseif name == "PartyInvite" then return { userId = math.random(1, 5) }
	elseif name == "RoadAnswer" then return A.lixoEstrada(pl) -- B2: encontros na estrada
	elseif name == "DailyStart" then return any({ true, { info = true } })
	elseif name == "TutorialStart" then return any({ true, { skip = true } })
	elseif name == "RequestSelectSlot" then return any({ "slot1", "slot2" })
	elseif name == "CombatAction" then local b = R.CombatService.battleOf(pl) return { battleId = b and b.id or "x", action = any({ "Basic", "Tech", "Aim", "Seal", "Flask", "Swap", "Overdrive", "Trap", "Revive", "Wait", "Back" }), idx = any({ 1, 2, 3, 0, -1, 1.5 }), target = math.random(1, 4) }
	elseif name == "CombatDefenseReport" then local b = R.CombatService.battleOf(pl) return { battleId = b and b.id or "x", nonce = b and b.nonce or "x", turn = b and b.turn or 0, presses = any({ {}, { { AtMs = 700, Action = "Parry" } }, { { AtMs = 0 / 0, Action = "Dodge" } } }) }
	elseif name == "CombatQTEReport" then local b = R.CombatService.battleOf(pl) local q = b and b.byUser[pl.UserId] and b.byUser[pl.UserId].qte return { nonce = q and q.nonce or "x", atMs = math.random(0, 1600) } end
	return true
end
-- B2: resposta certa e resposta forjada para o encontro da vez
function A.lixoEstrada(pl) local Road = A.req("ReplicatedStorage/Shared/Configs/Road") local m = R.RoadService and R.RoadService.live(pl) local id = if m and math.random() < 0.8 then m.id else any(Road.Order) return { npc = id, opt = any({ Road.Meets[id].choices[1].id, Road.Meets[id].choices[2].id, "close", "x" }) } end
local bad = {}
local diferenca, conferidos = {}, 0
local pior = 0
local function sane(v, path, seen)
	local t = type(v)
	if t == "number" then if v ~= v or v == math.huge or v == -math.huge then bad[path .. " numero invalido"] = true end
	elseif t == "table" then
		local n, arr = 0, #v
		for k, x in v do
			n += 1
			if type(k) ~= "string" and type(k) ~= "number" then bad[path .. " chave " .. type(k)] = true end
			if type(k) == "number" and (k < 1 or k > arr or k ~= math.floor(k)) then bad[path .. " chave numerica fora de lista (o JSON troca por texto): " .. tostring(k)] = true end
			sane(x, path .. "." .. (if #tostring(k) > 14 then "*" else tostring(k)), seen)
		end
		if arr > 0 and arr ~= n then bad[path .. " lista misturada"] = true end
	elseif t ~= "string" and t ~= "boolean" then bad[path .. " tipo " .. t] = true end
end
local function check()
	for _, pl in pls do
		local s = D.slot(pl)
		if not s then continue end
		if s.gold < 0 or s.gold ~= math.floor(s.gold) then bad["ouro " .. s.gold] = true end
		if s.seals < 0 then bad["selos " .. s.seals] = true end
		if #s.deck > 6 or #s.deck < 1 then bad["deck com " .. #s.deck] = true end
		if #s.trainer.relics > 2 then bad["reliquias demais"] = true end
		if #s.trainer.relics == 2 and s.trainer.relics[1] == s.trainer.relics[2] then bad["reliquia repetida"] = true end
		if s.trainer.level < 1 or s.trainer.level > 20 then bad["nivel"] = true end
		if #s.trainer.talents > math.floor(s.trainer.level / 2) then bad["talentos demais: " .. #s.trainer.talents .. " no nivel " .. s.trainer.level] = true end
		if s.vanguard and not s.cards[s.vanguard] then bad["vanguarda que nao existe"] = true end
		if s.vanguard and not table.find(s.deck, s.vanguard) then bad["vanguarda fora do deck"] = true end
		for _, u in s.deck do if not s.cards[u] then bad["deck com carta que nao existe"] = true end end
		if (s.campfire.flask or 0) < 0 or s.campfire.flask > 2 then bad["frasco " .. tostring(s.campfire.flask)] = true end
		sane(D.account(pl), "conta")
		C.confere(pl, s, bad) -- obra C
	end
end
local N = 40000
for i = 1, N do
	local pl = any(pls)
	if math.random() < 0.02 and not pl:GetAttribute("InBattle") then A.go(pl, any(spots)) end
	if math.random() < 0.004 and D.slot(pl) then local s = D.slot(pl) s.gold += 300 s.trainer.level = math.min(20, s.trainer.level + 1) s.seals += 2 end
	if math.random() < 0.01 and D.slot(pl) then C.mundo(pl, D.slot(pl)) end -- obra C
	if math.random() < 0.01 and not pl:GetAttribute("InBattle") then
		local r = pl.Character:FindFirstChild("HumanoidRootPart").Position
		for _, c in R.WorldSpawns.creatures() do if (c.part.Position - r).Magnitude < 60 then c.prompt.Triggered:Fire(pl) break end end
	end
	if math.random() < 0.01 then for _, p in A.tags.NpcSpot do if (p.Position - pl.Character:FindFirstChild("HumanoidRootPart").Position).Magnitude < 14 then p:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(pl) end end end
	if math.random() < 0.01 then for _, p in A.tags.Clue do if (p.Position - pl.Character:FindFirstChild("HumanoidRootPart").Position).Magnitude < 40 then p:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(pl) end end end
	if math.random() < 0.003 then local b = R.CombatService.battleOf(pl) if b then b.enemy.hp = math.min(b.enemy.hp, 40) end end
	if math.random() < 0.0012 then -- sai e volta
		local id = pl.UserId local antes = D.slot(pl) and M.deep(D.slot(pl)) A.leave(pl) M.runFor(1.5)
		local g = M.store.data["u_" .. id] local depois = g and g.data and g.data.slots[g.data.lastSlot] -- a aventura em que estava
		if antes and depois then
			local function dif(a, b, p) if type(a) ~= type(b) then return p end if type(a) ~= "table" then return if a ~= b then p else nil end for k, v in a do local r = dif(v, b[k], p .. "." .. tostring(k)) if r then return r end end for k in b do if a[k] == nil then return p .. "." .. tostring(k) end end return nil end
			local r = dif(antes, depois, "slot") if r and not r:find("playSeconds") then diferenca[r:gsub("%x%x%x%x+", "*")] = true end
			conferidos += 1
		end local np = A.join(id, { name = "P" .. id }) local t0 = M.clock while not D.slot(np) and not np.kicked and M.clock - t0 < 60 do M.runFor(0.25) end
		pior = math.max(pior or 0, M.clock - t0) if np.kicked then bad["expulso ao voltar: " .. tostring(np.kicked)] = true end pls[table.find(pls, pl)] = np
	end
	local name = any(rem)
	A.fire(pl, name, if math.random() < 0.35 then any(junk) else good(pl, name))
	M.runFor(math.random() * 0.4)
	if i % 50 == 0 then check() end
end
check()
print(("semente %d: %d pedidos em %.0f min de jogo"):format(seed, N, M.clock / 60))
for _, pl in pls do local s = D.slot(pl) if s then local nc = 0 for _ in s.cards do nc += 1 end print(("  %s: nivel %d, ouro %d, selos %d, cartas %d, talentos %d, vitorias %d, contratos %s/%s/%s"):format(pl.Name, s.trainer.level, s.gold, s.seals, nc, #s.trainer.talents, s.stats.wins, s.contracts.lagoa and s.contracts.lagoa.state or "-", s.contracts.vento and s.contracts.vento.state or "-", s.contracts.ruina and s.contracts.ruina.state or "-")) end end
local nb = 0 for k in bad do nb += 1 print("  INVARIANTE QUEBRADA: " .. k) end
local w = {} for _, x in A.warns do local k = x:gsub("%d+", "N"):sub(1, 220) w[k] = (w[k] or 0) + 1 end
for k, v in w do print(("  aviso x%d: %s"):format(v, k)) end
print(("  maior espera para carregar o save ao voltar: %.1f s"):format(pior))
local nd = 0 for k in diferenca do nd += 1 if nd <= 8 then print("  mudou entre sair e gravar: " .. k) end end
print(("  saidas conferidas campo a campo: %d, com diferenca: %d"):format(conferidos, nd))
print("  erros em tarefas:", #M.log, "| invariantes quebradas:", nb)
