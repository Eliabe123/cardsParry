--!nocheck
-- A mesma luta comum, com a mesma semente, tem de sair igual em duas pastas de código: imprime um resumo de tudo o que a tela recebeu.
-- uso: SIM=<pasta A> lune run G3_iguais > a ; SIM=<pasta B> lune run G3_iguais > b ; diff a b
local L = require("./luta")
local W = require("./mundo")
local process = require("@lune/process")
local G = L.new(process.env.SIM or "..")
local C, H = G.C, G.handlers
local function dig(v, out)
	if type(v) ~= "table" then out[#out + 1] = if type(v) == "number" then ("%.6g"):format(v) else tostring(v) return end
	local ks = {}
	for k in v do if k ~= "id" and k ~= "battleId" and k ~= "nonce" and k ~= "uuid" and k ~= "twist" then ks[#ks + 1] = k end end -- twist: campo novo do retrato
	table.sort(ks, function(a, b) return tostring(a) < tostring(b) end)
	for _, k in ks do out[#out + 1] = tostring(k) dig(v[k], out) end
end
for k = 1, 120 do
	W.reset()
	W.clock = 0
	math.randomseed(k * 53)
	local sum, count, over = 7, 0, nil
	local pls = {}
	local kind = k % 6
	local n = if kind == 5 then 3 else 1
	for i = 1, n do
		local pl = G.player({ level = 3 + k % 12, deck = { G.Cards.Order[k % #G.Cards.Order + 1], "bolha", "brasinha" }, oil = if k % 4 == 0 then "Fire" else nil })
		pls[i] = pl
		if k % 3 == 0 then pl.slot.keep.have = table.clone(G.Keep.Order) end
		local acted = 0
		pl.hear = function(nm, d)
			local out = { nm } dig(d, out)
			for c in table.concat(out, "|"):gmatch(".") do sum = (sum * 131 + c:byte()) % 4294967291 end
			count += 1
			if nm == "CombatEnded" then if i == 1 then over = d end
			elseif nm == "CombatStateUpdated" and d.phase == "player" and not d.you.mainDone and not d.you.downed and acted ~= d.turn then
				acted = d.turn
				local m = math.random(1, 7)
				W.delay(0.5 + i * 0.05, function() if over then return end
					local l = if m == 1 then { { action = "Aim" }, { action = "Basic" } } elseif m == 2 then { { action = "Tech", idx = 1 }, { action = "Basic" } } elseif m == 3 then { { action = "Flask" }, { action = "Swap", idx = 2 }, { action = "Basic" } }
						elseif m == 4 and k % 5 == 0 then { { action = "Seal" }, { action = "Basic" } } elseif m == 5 then { { action = "Domain" }, { action = "Basic" } } elseif m == 6 then { { action = "Overdrive" }, { action = "Basic" } } else { { action = "Basic" } }
					for _, a in l do a.battleId = d.id H.CombatAction(pl, a) end end)
			elseif nm == "CombatQTESeed" then W.delay(d.targetMs / 1000 + 0.03, function() if not over then H.CombatQTEReport(pl, { nonce = d.nonce, atMs = d.targetMs }) end end)
			elseif nm == "CombatEnemyPatternSeed" and d.nonce ~= "" then
				local pr, last = {}, 0
				for _, h in d.hits do last = h.ImpactMs local a = ({ "Parry", "Dodge", "Parry", false })[math.random(1, 4)] if a then table.insert(pr, { AtMs = h.ImpactMs - 60, Action = a }) end end
				W.delay((last + 60) / 1000, function() if not over then H.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = pr }) end end)
			end
		end
	end
	local spec = if kind == 1 then { kind = "boss", bossId = G.Enemies.BossOrder[k % 3 + 1], level = 8, retry = true } elseif kind == 2 then { kind = "mob", species = "pluma", level = 1, tutorial = true }
		elseif kind == 3 then { kind = "mob", species = "zunido", level = 6, elite = G.Enemies.EliteOrder[k % 6 + 1], ambush = true } else { kind = "mob", species = G.Cards.Order[k * 7 % #G.Cards.Order + 1], level = 2 + k % 10, comboSeed = if k % 2 == 0 then k else nil }
	local b = C.begin(pls, spec)
	W.run(function() return over ~= nil end, 3000)
	print(k, over and over.result, "turnos " .. b.turn, "recados " .. count, "soma " .. sum)
	for _, pl in pls do if C.battleOf(pl) then C.leave(pl) end end
end
