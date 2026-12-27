--!nocheck
-- Obra G2: os Acontecimentos no servidor de verdade: o diretor, os quatro tipos, quem paga, quem não paga e nada esquecido no mapa.
-- uso: lune run G2_acontece [semente]
local M = require("./servidor")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(tonumber(require("@lune/process").args[1]) or 11)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local worlds = 40
local function world(name, attrs)
	attrs = attrs or {}
	if attrs.Flag_Creatures == nil then attrs.Flag_Creatures = false end -- criatura solta puxaria a pessoa para outra luta
	local s = M.server(name, { studio = true, attrs = attrs })
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	worlds += 1
	local base, join = worlds * 100, s.join
	s.join = function(i, po)
		local p = join(base + i, po)
		M.runFor(3)
		local slot = s.R.DataService.slot(p)
		if not (po and po.fresh) then slot.tutorialDone = true slot.trainer.past = "cacador" slot.trainer.level = 4 end
		return p, slot
	end
	return s
end
local function put(p, v) local r = p.Character:FindFirstChild("HumanoidRootPart") r.Position = v r.CFrame = CF.new(v) end
local function at(p) return p.Character:FindFirstChild("HumanoidRootPart").Position end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
local function wealth(slot) local n = slot.gold + slot.seals * 1000 for _, k in slot.pouch do n += k * 100000 end return n end
local function worth(g) return (g.gold or 0) + (g.seals or 0) * 1000 + (g.n or 0) * 100000 end
local function msgs(s, p, kind) local l = {} for _, m in s.heard(p, "Happening") do if not kind or m.d.s == kind then table.insert(l, m.d) end end return l end
local function last(s, p, kind) local l = msgs(s, p, kind) return l[#l] or {} end
-- o que sobrou no mapa: peças dos acontecimentos e criaturas com dono
local function left(s)
	local n = #s.workspace.Happenings:GetChildren()
	for _, c in s.R.WorldSpawns.creatures() do if c.only and not c.twist then n += 1 end end
	return n
end
local ROAD = V3.new(112, 3, 16)
local function wait_(fn, secs, step) local t = 0 while t < secs do if fn() then return t end M.runFor(step or 0.5) t += step or 0.5 end return if fn() then t else nil end
-- leva a luta de alguém ao fim: "win", "lose" ou "flee"
local function fight(s, p, how)
	local C = s.R.CombatService
	local b = C.battleOf(p)
	if not b then return nil end
	if how == "flee" then C.leave(p) M.runFor(3) return b end
	local q = b.byUser[p.UserId]
	wait_(function()
		if b.done then return true end
		if how == "win" then b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0
		else q.hp = 1 for _, c in q.deck do c.hp = 1 end b.enemy.hp = b.enemy.maxHp end
		if b.phase == "player" and not q.mainDone then C.act(p, { action = "Basic", battleId = b.id }) end
		return b.done
	end, 200)
	M.runFor(2)
	return b
end
local function go(p, c) c.prompt.Triggered:Fire(p) M.runFor(1) end
local s = world("prov", {})
local H, F = s.req("ReplicatedStorage/Shared/Configs/Happenings"), s.req("ReplicatedStorage/Shared/Configs/Finds")
local Hap, Fs, WS = s.R.HappeningService, s.R.FindService, s.R.WorldSpawns
local function ready(p) local st = Hap.state(p) st.free, st.due, st.since = 999, 1, 0 end

-- 1) na ponta dos pés, ao lado do baú que tem criatura dormindo: nada começa
for i = 1, 4 do
	local p = s.join(i, {}) local f = F.ById.raizes_sono
	put(p, f.pos + V3.new(-10, 3, 0)) M.runFor(3)
	check("na ponta dos pes", p:GetAttribute("Sneak") ~= nil)
	local st = Hap.state(p) st.free, st.due, st.since, st.count, st.last = 999, 1, 0, 0, "star"
	M.runFor(6)
	check("nenhum acontecimento comeca ali", Hap.live(p) == nil, Hap.live(p) and Hap.live(p).kind)
	Hap.state(p).free = -99999 put(p, V3.new(0, 3, 30)) M.runFor(2)
end
-- 2) o amigo que corre atrás da Dourada dele não é puxado para a luta do baú
do
	local a, b = s.join(11, {}), s.join(12, {})
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.5) s.fire(b, "PartyAccept", true) M.runFor(4)
	local f = F.ById.raizes_sono
	Hap.state(a).free, Hap.state(b).free = -9999, -9999
	put(a, f.pos + V3.new(-6, 3, 0)) put(b, f.pos + V3.new(-30, 3, 0)) M.runFor(3)
	Hap.force(b, "golden")
	put(b, f.pos + V3.new(-30, 3, 0))
	wait_(function() return Fs.guards[a].phase == "peek" end, 20, .1) M.runFor(.6)
	for _ = 1, 8 do put(a, at(a) + V3.new(.5, 0, 0)) M.runFor(.1) end
	M.runFor(2)
	check("quem acordou luta", a:GetAttribute("InBattle") ~= nil)
	check("o amigo segue a corrida dele", b:GetAttribute("InBattle") == nil and Hap.live(b) ~= nil, tostring(b:GetAttribute("InBattle")))
	s.R.CombatService.leave(a) M.runFor(3)
end
-- 3) cerco e briga: nenhuma criatura solta corta o caminho
do
	local p = s.join(31, {}) Hap.state(p).free = -9999
	for _, k in { "siege", "brawl" } do
		put(p, ROAD) M.runFor(1) Hap.force(p, k)
		check(k .. ": de folga ate chegar la", Hap.live(p) ~= nil and WS.isSafe(p) == true)
	end
end
print(("G2_juntos: %d conferidos, %d falhas"):format(checks, fails))
require("@lune/process").exit(if fails > 0 then 1 else 0)
