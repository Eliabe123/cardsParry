--!nocheck
-- Revisao R2: em filme, titulo, conversa e cena curta, o que fica entre a camera e o assunto some, so naquele aparelho, e volta.
local X = require("./telas")
local V3 = require("@lune/roblox").Vector3
local ok, bad = 0, 0
local function is(c, m, info) if c then ok += 1 else bad += 1 print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local function run(s, f) X.W.run(f or function() return false end, s) end
local function clean(d, w) is(#X.K.errors == 0, w .. ": sem erros", X.K.errors[1] and X.K.errors[1].err .. X.K.errors[1].tb) end
local function boot(o)
	local d = X.new(o)
	X.flags.set("Creatures", false)
	for _, n in { "DescendantAdded", "DescendantRemoving" } do rawset(d.ws:FindFirstChild("World"), n, X.K.signal()) end
	rawset(d.cam, "Focus", d.cam.CFrame)
	d.CS.HasTag = d.CS.HasTag or function() return false end
	for _, p in d.ws:FindFirstChild("World"):GetDescendants() do if p.ClassName == "Part" and not p.CFrame then p.CFrame = require("@lune/roblox").CFrame.new(p.Position) end end
	X.K.spawn(d.req(d.top.Controllers.Cutaway).start)
	d.Cam = d.req(d.top.Controllers.WorldCamera)
	-- uma criatura parada num ponto
	d.put = function(pos) local c = d.mods.WorldSpawns.spawnNow("brasinha", pos, 1) c.part:SetAttribute("Asleep", true) c.part.Position = pos run(0.6) return c end
	d.see = function(c) for _, a in d.Animator.all() do if a.part and a.part.Name == "CreatureView" and (a.part.Position - c.part.Position).Magnitude < 1 then local bb = a.holder.Parent return a.holder.Visible and bb.Enabled ~= false, bb end end return nil end
	return d
end
print("== filme de abertura")
do
	local d = boot({ players = { { level = 1, tutorialDone = false } } })
	d.go(d.all[1], V3.new(0, 3, 30))
	run(0.5)
	local at = V3.new(d.WorldCfg.Pond.center.X + 6, 3.4, d.WorldCfg.Pond.center.Z - 2)
	-- espera o quadro da lagoa
	run(40, function() return (d.cam.CFrame.Position - at).Magnitude < 22 end)
	is((d.cam.CFrame.Position - at).Magnitude < 22, "chegou ao quadro da lagoa", d.cam.CFrame.Position)
	local front = d.put(d.cam.CFrame.Position + d.cam.CFrame.LookVector * 5 + V3.new(1, -1, 0))
	local side = d.put(at + V3.new(-6, -2, -8))
	is(d.see(front) == false, "criatura colada na camera some")
	is(d.see(side) == true, "criatura atras do Eco continua")
	local echo = nil for _, a in d.Animator.all() do if a.part.Name == "IntroEcho" then echo = a end end
	is(echo and echo.holder.Visible, "o Eco continua na tela")
	run(60, function() return d.lp:GetAttribute("InBattle") ~= nil or d.lp:GetAttribute("Cinema") == nil end) run(3)
	is(d.Cam.shot == nil and d.see(front) == true, "acabou o filme: a criatura volta", tostring(d.see(front)))
	clean(d, "filme")
end
print("== cena curta com um morador")
do
	local d = boot({ noIntro = true, players = { { level = 3, past = "cacador" }, { level = 3 } } })
	local me = d.root(d.all[1])
	d.go(d.all[1], V3.new(-40, 3, 40)) run(0.5)
	d.cam.CFrame = d.Cam.home(me)
	local npc = d.WorldCfg.Npcs.mara.pos + V3.new(0, 3, 0)
	d.Cam.show(npc, 12) run(2)
	local c = d.put(d.cam.CFrame.Position + (npc - d.cam.CFrame.Position).Unit * 4)
	is(d.see(c) == false, "tapava a Mara: some")
	d.Cam.back() run(2)
	is(d.see(c) == true and d.cam.CameraType == X.K.Enum.CameraType.Custom, "a camera voltou para a pessoa e a criatura aparece")
	-- conversa: quem conversa nunca some, de qualquer lado
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		d.go(d.all[1], npc + V3.new(math.cos(a) * 8, 0, math.sin(a) * 8)) run(0.3)
		local spot = X.K.inst("Part") spot.Position = npc spot.CFrame = require("@lune/roblox").CFrame.new(npc) spot.Parent = d.ws
		local _, mine = d.Animator.billboard(me, { kind = "trainer" }, 6.2) local _, hers = d.Animator.billboard(spot, { kind = "trainer" }, 6.2)
		d.Cam.talk(me, spot, 0.6) run(1.5)
		is(mine.holder.Visible and hers.holder.Visible, "os dois da conversa a vista, lado " .. i)
		d.Cam.back() run(1) mine.part = nil hers.part = nil
	end
	clean(d, "cena")
end
print(("R2_cena: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
