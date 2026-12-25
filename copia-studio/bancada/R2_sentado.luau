--!nocheck
-- Revisao R2: sentado na fogueira acontece de tudo (conversa, cena, luta, filme, morrer, ser levado para longe, menu abrindo e fechando).
-- No fim, sempre: camera da pessoa, boneco de pe visivel, menu no meio, ninguem escondido.
local X = require("./telas")
local rb = require("@lune/roblox")
local V3 = rb.Vector3
local ok, bad = 0, 0
local function is(c, m, info) if c then ok += 1 else bad += 1 if bad < 12 then print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end end
local function run(s) X.W.run(function() return false end, s) end
for seed = 1, 60 do
	math.randomseed(seed * 77)
	local wide = seed % 2 == 0
	local d = X.new({ noIntro = true, w = wide and 1920 or 844, h = wide and 1080 or 390, real = { "Controllers/HD2D" }, players = { { level = 3, deck = { "brasinha" }, past = "cacador" }, { level = 3, deck = { "bolha" }, past = "cacador" } } })
	X.flags.set("Creatures", false) for _, c in d.mods.WorldSpawns.creatures() do c.part.Parent = nil end
	for _, p in d.all do
		if not p.GetAttributeChangedSignal then function p:GetAttributeChangedSignal(a) p.sigs[a] = p.sigs[a] or X.K.signal() return p.sigs[a] end end
		p.DisplayName = p.Name or "p" d.root(p).AssemblyLinearVelocity = V3.zero rawset(p.Character, "DescendantAdded", X.K.signal())
	end
	rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, 0.5, from.Z) } end)
	local Cam, HD, Camp, Hub = d.req(d.top.Controllers.WorldCamera), d.req(d.top.Controllers.HD2D), d.req(d.top.Controllers.CampCircle), d.req(d.top.Controllers.HubController)
	d.G.handlers.HubClosed = function(pl) pl:SetAttribute("Resting", nil) end
	local function still(c) c:FindFirstChild("Humanoid").MoveDirection = V3.zero end
	for _, p in d.all do still(p.Character) end
	X.K.spawn(HD.start) X.K.spawn(Camp.start)
	local lp, me, fire = d.lp, d.all[1], d.WorldCfg.Fires.village.pos
	local free = X.K.Enum.CameraType.Custom
	d.go(me, fire + V3.new(2, 3, 8)) run(1)
	d.cam.CFrame = Cam.home(d.root(me)) lp:SetAttribute("Dialog", nil)
	local trail = {}
	local function act(n, f) table.insert(trail, n) f() end
	local spot = X.K.inst("Part") spot.Position = fire + V3.new(9.6, 3, -1) spot.CFrame = rb.CFrame.new(spot.Position) spot.Parent = d.ws
	for _ = 1, math.random(3, 9) do
		local r = math.random(1, 12)
		local w = math.random() * 1.5
		if r <= 3 then act("senta", function() if lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Cinema") == nil and me.Character then lp:SetAttribute("Resting", "village") Hub.toggle(true) end end)
		elseif r == 4 then act("fecha", function() Hub.toggle(false) end)
		elseif r == 5 then act("abre", function() if not (lp:GetAttribute("InBattle") or lp:GetAttribute("Cinema") or lp:GetAttribute("Dialog")) then Hub.toggle(true) end end)
		elseif r == 6 then act("conversa", function() if me.Character then lp:SetAttribute("Dialog", true) Cam.talk(d.root(me), spot, 0.6) run(w) Cam.back() lp:SetAttribute("Dialog", nil) end end)
		elseif r == 7 then act("mostra lugar", function() Cam.show(fire + V3.new(20, 2, 0), 14) run(w) Cam.back() end)
		elseif r == 8 then act("luta", function() lp:SetAttribute("InBattle", "b") me:SetAttribute("Resting", nil) d.cam.CameraType = X.K.Enum.CameraType.Scriptable run(w) lp:SetAttribute("InBattle", nil) d.cam.CameraType = free d.cam.CFrame = Cam.home(d.root(me) or spot) end)
		elseif r == 9 then act("titulo", function() Hub.toggle(false) lp:SetAttribute("Cinema", true) d.cam.CameraType = X.K.Enum.CameraType.Scriptable run(w) lp:SetAttribute("Cinema", nil) d.cam.CameraType = free end)
		elseif r == 10 then act("morre", function()
			me.Character = nil run(w)
			me.Character = X.body(V3.new(-4, 3, 12)) d.root(me).AssemblyLinearVelocity = V3.zero rawset(me.Character, "DescendantAdded", X.K.signal())
			still(me.Character) me.CharacterAdded:Fire(me.Character) end)
		elseif r == 11 then act("amigo", function() d.all[2]:SetAttribute("Resting", if d.all[2]:GetAttribute("Resting") then nil else "village") d.go(d.all[2], fire + V3.new(-4, 3, 6)) end)
		else act("anda", function() local g = HD.rig(lp) if g then g.humanoid.MoveDirection = V3.new(1, 0, 0) run(0.7) g.humanoid.MoveDirection = V3.zero end end) end
		run(w)
	end
	-- agora a pessoa so quer andar
	Hub.toggle(false) run(1)
	for _ = 1, 3 do local g = HD.rig(lp) if g then g.humanoid.MoveDirection = V3.new(1, 0, 0) end run(1) if g then g.humanoid.MoveDirection = V3.zero end end
	run(8)
	local t = "semente " .. seed .. ": " .. table.concat(trail, " > ")
	is(lp:GetAttribute("Resting") == nil, "levantou", t)
	is(d.cam.CameraType == free, "camera da pessoa", t)
	is(HD.rig(lp) and HD.rig(lp).bb.Enabled ~= false, "boneco de pe a vista", t)
	is(Cam.free == nil, "tela inteira livre", t)
	Hub.toggle(true) run(0.5)
	is(Cam.free == nil, "longe do descanso o menu abre no meio", t) Hub.toggle(false)
	is(#X.K.errors == 0, "sem erros", X.K.errors[1] and X.K.errors[1].err .. t)
end
print(("R2_sentado: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
