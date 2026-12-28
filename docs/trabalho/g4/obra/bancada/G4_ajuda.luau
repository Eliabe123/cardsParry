--!nocheck
-- Quem perde ganha ajuda de verdade: a Garra soma vida e dano contra aquele Chefe, e o painel da derrota oferece o tempo assistido na 2ª seguida.
local A = require("./D_apoio")
local L, SW = require("../../../ferramentas/simula/luta"), require("../../../ferramentas/simula/mundo") -- o simulador tem o relógio dele
local W, K = A.W, A.K
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local function peek(d) return d.mod.CombatController.peek() end
local function texts(d) local t = {} for _, x in d.pg:GetDescendants() do if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and x.Text ~= "" and K.shown(x) then table.insert(t, x.Text) end end return table.concat(t, " | ") end
if not K.shown then function K.shown(x) local p = x while p and p ~= game do if p.Visible == false or p.Enabled == false then return false end p = p.Parent end return true end end
local function novo(o)
	math.randomseed(5)
	local d = A.new({ players = { { level = o.level or 8, deck = { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true } }, w = o.w or 666, h = o.h or 374, touch = true })
	if o.en then d.me.account.settings.language = "en" end
	d.G.Data.push(d.me)
	wait(nil, 2)
	return d
end
-- luta que a pessoa perde já no primeiro combo
local function perde(d, spec)
	local spotOf, walk, b = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin({ d.me }, spec)
	wait(function() return peek(d).mode == "player" and peek(d).state and not peek(d).state.you.mainDone end, 40)
	for _ = 1, 12 do
		if b.done then break end
		b.byUser[d.me.UserId].hp = 1
		d.G.handlers.CombatAction(d.me, { action = "Basic", battleId = b.id })
		wait(function() return b.done or (b.phase == "player" and not b.byUser[d.me.UserId].mainDone) end, 30)
	end
	wait(nil, 6)
	return b
end
local function volta(d) local x = d.findBtn("^Voltar") or d.findBtn("^Leave") or d.findBtn("^Continuar") or d.findBtn("^Continue") if x then d.click(x) end wait(nil, 3) end

-- ===== o painel oferece na 2ª, liga de verdade e não oferece mais =====
for _, o in { { w = 666, h = 374 }, { w = 1334, h = 750 }, { w = 666, h = 374, en = true } } do
	local tag = ("%dx%d %s"):format(o.w, o.h, if o.en then "en" else "pt")
	local d = novo(o)
	local yes = if o.en then "^Yes" else "^Quero"
	local mob = { kind = "mob", species = "pedraio", level = 14 }
	mob.species = "forjao"
	local b = perde(d, mob)
	check(tag .. ": perdeu a 1ª", b.done, b.phase)
	check(tag .. ": 1ª derrota não oferece", d.findBtn(yes) == nil)
	volta(d)
	perde(d, mob)
	local btn = d.findBtn(yes)
	check(tag .. ": 2ª derrota oferece", btn ~= nil, texts(d))
	if btn then
		check(tag .. ": botão de 44", btn.AbsoluteSize.Y >= 43.5 or btn.Size.Y.Offset >= 44, btn.AbsoluteSize.Y)
		check(tag .. ": o Pavio fala", texts(d):find(if o.en then "hold back time" else "segure o tempo", 1, true) ~= nil)
		d.click(btn) wait(nil, 0.4)
		check(tag .. ": o servidor ligou", d.me.account.settings.assisted == true)
		check(tag .. ": diz que ligou", texts(d):find(if o.en then "Holding" else "Segurei", 1, true) ~= nil, texts(d))
		check(tag .. ": o botão sai", d.findBtn(yes) == nil)
	end
	volta(d)
	perde(d, mob) volta(d) local b4 = perde(d, mob)
	check(tag .. ": já ligado, não oferece na 4ª", d.findBtn(yes) == nil)
	check(tag .. ": a luta usa a janela maior", b4.byUser[d.me.UserId].timing == d.G.B.Defense.Presets.Assisted)
	local errs = A.errors(d)
	check(tag .. ": sem erro", #errs == 0, errs[1])
end
-- ===== vencer zera a conta =====
do
	local d = novo({})
	local mob = { kind = "mob", species = "forjao", level = 14 }
	perde(d, mob) volta(d)
	local b = d.G.C.begin({ d.me }, { kind = "mob", species = "gotinha", level = 1 })
	wait(function() return b.phase == "player" end, 40)
	b.enemy.hp = 1
	d.G.handlers.CombatAction(d.me, { action = "Basic", battleId = b.id })
	wait(function() return b.done end, 20) wait(nil, 6) volta(d)
	perde(d, mob)
	check("vencer no meio zera: não oferece", d.findBtn("^Quero") == nil)
end
-- ===== Garra: vida e dano na conta do servidor, só contra aquele Chefe =====
do
	local G = L.new("C:/cardsParry/.obra/" .. (require("@lune/process").cwd:gsub("\\", "/"):match("%.obra/([^/]+)/") or "g4"))
	local C = G.B.Combat
	local function golpe(boss, grit)
		math.randomseed(9)
		local p = G.player({ level = 8, deck = { "brasinha" } })
		p.hear = function() end
		p.slot.stats.bossLosses.boss2 = grit
		local b = G.C.begin({ p }, { kind = "boss", bossId = boss, level = 9 })
		SW.run(function() return b.phase == "player" end, 40)
		b.enemy.shield = 0 -- o escudo segura o golpe comum
		local me, before = b.byUser[p.UserId], b.enemy.hp + b.enemy.shield
		G.handlers.CombatAction(p, { action = "Basic", battleId = b.id })
		SW.run(function() return b.enemy.hp + b.enemy.shield < before end, 12)
		local dealt = before - (b.enemy.hp + b.enemy.shield)
		local hp = me.maxHp
		G.C.leave(p)
		return dealt, hp
	end
	local d0, h0 = golpe("boss2", 0)
	local d2, h2 = golpe("boss2", 2)
	local d9, h9 = golpe("boss2", 999)
	local o0, oh0 = golpe("boss1", 0)
	local o2, oh2 = golpe("boss1", 2)
	check("Garra 2: vida", math.abs(h2 / h0 - (1 + 2 * C.GritHP)) < 0.01, h2 / h0)
	check("Garra 2: dano", d0 > 0 and math.abs(d2 / d0 - (1 + 2 * C.GritATK)) < 0.04, d0 .. " " .. d2)
	check("Garra tem teto", math.abs(h9 / h0 - (1 + C.GritMax * C.GritHP)) < 0.01 and math.abs(d9 / d0 - (1 + C.GritMax * C.GritATK)) < 0.05, h9 / h0 .. " " .. d9 / d0)
	check("Garra não vale contra outro Chefe", oh0 == oh2 and o0 == o2, o0 .. " " .. o2)
end
print(("G4_ajuda: %d ok, %d falhas"):format(ok, #bad))
for _, x in bad do print("FALHOU  " .. x) end
if #bad > 0 then error("falhou") end
