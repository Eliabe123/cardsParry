--!nocheck
-- Obra N3 (telas-9): levantar da fogueira é andar de volta. Nada de sumir do banco e aparecer longe: o desenho sentado só vai embora
-- quando chega onde o corpo está, em 0,2 s, com passo ouvido. Em luta, é na hora.
local X = require("./telas")
local V3 = require("@lune/roblox").Vector3
local ok, bad = 0, 0
local function is(c, m, info) if c then ok += 1 else bad += 1 print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local function run(s) X.W.run(function() return false end, s) end
for _, case in { "levanta", "levanta andando", "luta" } do
	local d = X.new({ noIntro = true, fps = 60, w = 667, h = 375, real = { "Controllers/HD2D" }, players = { { level = 3, deck = { "brasinha" }, past = "cacador" } } })
	X.flags.set("Creatures", false) for _, c in d.mods.WorldSpawns.creatures() do c.part.Parent = nil end
	local me, lp = d.all[1], d.lp
	if not me.GetAttributeChangedSignal then function me:GetAttributeChangedSignal(a) me.sigs[a] = me.sigs[a] or X.K.signal() return me.sigs[a] end end
	me.DisplayName = me.Name or "p" d.root(me).AssemblyLinearVelocity = V3.zero rawset(me.Character, "DescendantAdded", X.K.signal())
	me.Character:FindFirstChild("Humanoid").MoveDirection = V3.zero
	rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, 0.5, from.Z) } end)
	local HD, Camp = d.req(d.top.Controllers.HD2D), d.req(d.top.Controllers.CampCircle)
	X.K.spawn(HD.start) X.K.spawn(Camp.start)
	local fire = d.WorldCfg.Fires.village.pos
	d.go(me, fire + V3.new(2, 3, 8)) run(1)
	d.cam.CFrame = d.req(d.top.Controllers.WorldCamera).home(d.root(me))
	local before = {} for _, o in d.ws:GetDescendants() do before[o] = true end
	lp:SetAttribute("Resting", "village") run(2)
	local rig = HD.rig(lp)
	is(rig.bb.Enabled == false and rig.seat ~= nil, case .. ": sentou")
	-- a peça que carrega o desenho sentado
	local part, seatHolder = nil, rig.seat and rig.seat.holder
	local x = seatHolder while x do if x.ClassName == "Part" then part = x break end x = x.Parent end
	is(part ~= nil, case .. ": achei o desenho sentado")
	local from = part and part.Position
	local steps = 0 for _, e in d.log do if e.kind == "sfx" and e[1] == "step" then steps += 1 end end
	if case == "luta" then lp:SetAttribute("InBattle", "b") end
	lp:SetAttribute("Resting", nil)
	local t, last, jump, t0 = 0, from, 0, X.W.clock
	while rig.bb.Enabled == false and t < 1.5 do
		run(1 / 60) t = X.W.clock - t0
		if case == "levanta andando" then d.go(me, d.root(me).Position + V3.new(0.25, 0, 0)) end
		if part.Parent and last then jump = math.max(jump, (part.Position - last).Magnitude) last = part.Position end
	end
	if case == "luta" then is(t < 0.05, "luta: na hora", t) continue end
	local total = (from - d.root(me).Position).Magnitude
	is(t >= 0.15 and t <= 0.35, case .. ": entre 0,15 e 0,35 s", t)
	is((last - d.root(me).Position).Magnitude < 1.5, case .. ": troca de desenho no lugar do corpo", (last - d.root(me).Position).Magnitude)
	is(jump < total * 0.4, case .. ": sem pulo no caminho", jump .. " de " .. total)
	local after = 0 for _, e in d.log do if e.kind == "sfx" and e[1] == "step" then after += 1 end end
	is(after > steps, case .. ": com passo")
	is(rig.seat == nil and part.Parent == nil, case .. ": nada sobra")
	is(#X.K.errors == 0, "sem erros", X.K.errors[1] and X.K.errors[1].err)
end
print(("N3_levanta: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
