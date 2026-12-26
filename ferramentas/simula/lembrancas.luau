--!nocheck
-- Quanto vale cada Lembrança, sozinha e juntas: o mesmo jogador típico contra cada Chefe (e a criatura comum), com e sem.
-- uso: SIM=C:/cardsParry/.obra/graca lune run lembrancas <lutas> <perfil> <boss1|boss2|boss3|comum> [uma|quantas]
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local N, pf, foe, modo = tonumber(process.args[1]) or 300, process.args[2] or "medio", process.args[3] or "boss2", process.args[4] or "uma"
local boss = G.Enemies.Bosses[foe]
local map = G.Cards.mapCreatures()
local LV = { boss1 = 5, boss2 = 9, boss3 = 14, comum = 8 }
local function mede(keeps)
	math.randomseed(77)
	local cur
	return T.mede(G, L, N, function()
		cur = map[math.random(1, #map)]
		local lv = if boss then math.max(boss.needLevel, LV[foe] + math.random(-1, 1)) else LV[foe]
		local p = T.player(G, lv, if boss then boss.element else cur.element)
		p.slot.keep.have = if type(keeps) == "function" then keeps() else table.clone(keeps)
		p.slot.keep.picks = 1
		return { p }
	end, function() return if boss then { kind = "boss", bossId = foe, level = boss.level } else { kind = "mob", species = cur.id, level = LV[foe] } end, L.Perfis[pf], L.Planos.misto)
end
local function linha(nome, r, z) print(("%-22s vence %3.0f%%  (%+3.0f)   turnos %4.1f (%+.1f)   por pouco %3.0f%%   vida que faltou %3.0f%%"):format(nome, r.win, r.win - z.win, r.turnsWin, r.turnsWin - z.turnsWin, r.low, r.left)) end
local z = mede({})
print(("%s, perfil %s, %d lutas por linha"):format(foe, pf, N))
linha("nenhuma", z, z)
if modo == "uma" then for _, id in G.Keep.Order do linha(G.Keep.Items[id].name.pt, mede({ id }), z) end
else for n = 1, 5 do linha(n .. " sorteadas", mede(function() local pool, out = table.clone(G.Keep.Order), {} for _ = 1, n do table.insert(out, table.remove(pool, math.random(1, #pool))) end return out end), z) end end
