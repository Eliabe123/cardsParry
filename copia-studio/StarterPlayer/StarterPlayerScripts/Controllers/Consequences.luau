--!strict
-- O mundo lembra do que você decidiu: cada contrato terminado deixa uma marca no mapa, diferente em cada final.
-- Tempo depois, longe dali, aparece a segunda marca (a consequência tardia), e ela também fica.
-- Só neste cliente: cada pessoa vê as consequências das próprias escolhas.
-- Contrato novo sem marca própria ganha a comum: lamparina e flores no lugar dele (ct.mark ou ct.site).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local Animator = require(Lib.SpriteAnimator)
local Flame = require(Lib.PixelFlame)
local Fx = require(Lib.PixelFx)
local Sfx = require(Lib.Sfx)
local W = require(RS.Shared.Configs.World)
local Story = require(RS.Shared.Configs.Story)
local Rules = require(RS.Shared.Logic.StoryRules)
local Data = require(script.Parent.DataController)
local C = {}
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB
local WOOD, DARK, STONE, GOLD = rgb(142, 96, 60), rgb(84, 52, 44), rgb(120, 118, 134), rgb(232, 182, 72)
type Mark = { sig: string, folder: Folder, tick: ((number, number, Vector3) -> ())?, loose: Vector3?, build: any }
local marks: { [string]: Mark } = {}
type Builder = (Folder, string) -> ((number, number, Vector3) -> ())?
local builders: { [string]: Builder } = {}
local later: { [string]: Builder } = {} -- a marca da consequência tardia de cada contrato

local function box(parent: Instance, cf: CFrame, x: number, y: number, z: number, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = color p.Size = Vector3.new(x, y, z) p.CFrame = cf p.Parent = parent
	return p
end
local function light(part: BasePart, color: Color3, range: number, power: number)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = power l.Shadows = false l.Parent = part
end
-- altura do chão do mapa naquele ponto. Longe daqui o chão ainda não chegou ao aparelho: a marca fica anotada e se ajeita depois
local loose: Vector3? = nil
local function floorAt(x: number, z: number): number?
	local world = workspace:FindFirstChild("World")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = if world then { world } else {}
	local hit = workspace:Raycast(Vector3.new(x, 14, z), Vector3.new(0, -30, 0), rp)
	return if hit then hit.Position.Y else nil
end
local function ground(x: number, z: number): number
	local y = floorAt(x, z)
	if not y then loose = Vector3.new(x, 0, z) end
	return y or 0.5
end
local function flowers(f: Instance, at: Vector3, r: number, n: number, colors: { Color3 })
	for i = 1, n do
		local a = i / n * math.pi * 2
		local p = at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		box(f, CFrame.new(p + Vector3.new(0, 0.3, 0)), 0.16, 0.6, 0.16, rgb(74, 140, 84))
		box(f, CFrame.new(p + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, a, 0), 0.5, 0.3, 0.5, colors[i % #colors + 1])
	end
end

-- Lagoa: uma lamparina flutuando na ponta do cais. Quem libertou o Eco vê ele nadando; quem lutou vê flores.
builders.lagoa = function(f, ending)
	local y = 0.75
	local at = Vector3.new(-42, y, 49)
	local raft = Instance.new("Model") raft.Parent = f
	local base = box(raft, CFrame.new(at), 2.6, 0.35, 1.8, WOOD)
	box(raft, CFrame.new(at + Vector3.new(0, 0.3, 0)), 1.2, 0.3, 1, DARK)
	box(raft, CFrame.new(at + Vector3.new(0, 0.9, 0)), 0.8, 0.9, 0.8, rgb(255, 214, 140), true)
	box(raft, CFrame.new(at + Vector3.new(0, 1.5, 0)), 1.1, 0.3, 1.1, DARK)
	light(base, rgb(255, 170, 80), 16, 1.6)
	raft.PrimaryPart = base
	if ending == "fight" then for i = 1, 6 do local a = i / 6 * math.pi * 2 box(raft, CFrame.new(at + Vector3.new(math.cos(a) * 2.4, 0.1, math.sin(a) * 2)), 0.6, 0.2, 0.6, if i % 2 == 0 then rgb(240, 150, 180) else rgb(250, 240, 220)) end end
	local echo: Part?, an: any = nil, nil
	if ending == "talk" then
		local p = box(f, CFrame.new(at), 1, 1, 1, WOOD) p.Transparency = 1
		local bb, a = Animator.billboard(p, { kind = "creature", species = "maresia" }, 3.6, 0)
		bb.Parent = p
		echo, an = p, a
	end
	local c = W.Pond.center
	local nextDrop = 0
	return function(now, _, eye)
		raft:PivotTo(CFrame.new(at + Vector3.new(math.sin(now * 0.4) * 0.5, math.sin(now * 1.4) * 0.12, 0)) * CFrame.Angles(math.sin(now * 1.1) * 0.05, math.sin(now * 0.3) * 0.4, 0))
		if echo then
			local a = now * 0.35
			echo.Position = Vector3.new(c.X - 4 + math.cos(a) * 9, 2.1 + math.sin(now * 2) * 0.25, c.Z + 4 + math.sin(a) * 5)
			an:setMirror(math.sin(a) > 0)
			if now > nextDrop and (echo.Position - eye).Magnitude < 90 then nextDrop = now + 1.1 Fx.burst(echo.Position - Vector3.new(0, 1.4, 0), rgb(190, 236, 255), 4, 5, { up = true, life = 0.5 }) end
		end
	end
end

-- Morro: o sino no lugar. Tocado, ele balança e o vento responde; capturado, fica uma pena azul; calado, ele está no chão.
builders.vento = function(f, ending)
	-- a trave já existe no mapa (Map/Village), com o sino quebrado no chão
	local at = CFrame.new(68, 0.4, 28) * CFrame.Angles(0, math.rad(-20), 0)
	if ending == "fight" then
		flowers(f, at.Position + Vector3.new(0.6, 0, 1.6), 2.4, 6, { rgb(250, 240, 220), rgb(190, 170, 240) })
		return nil
	end
	local shadow: { [BasePart]: boolean } = {}
	local function hideBroken(p: Instance)
		if not p:IsA("BasePart") then return end
		if shadow[p] == nil then shadow[p] = p.CastShadow end
		p.LocalTransparencyModifier = 1 p.CastShadow = false
	end
	for _, p in CollectionService:GetTagged("TitoBell") do hideBroken(p) end
	local seen = CollectionService:GetInstanceAddedSignal("TitoBell"):Connect(hideBroken) -- o mapa chega aos poucos
	f.Destroying:Once(function() -- outra aventura: o sino quebrado volta para o chão
		seen:Disconnect()
		for p, was in shadow do p.LocalTransparencyModifier = 0 p.CastShadow = was end
	end)
	local bell = Instance.new("Model") bell.Parent = f
	local top = box(bell, at * CFrame.new(0, 4.1, 0), 0.4, 0.5, 0.4, DARK)
	box(bell, at * CFrame.new(0, 3.5, 0), 1.1, 0.8, 1.1, GOLD) box(bell, at * CFrame.new(0, 2.9, 0), 1.5, 0.6, 1.5, GOLD) box(bell, at * CFrame.new(0, 2.5, 0), 1.9, 0.3, 1.9, rgb(196, 140, 52)) box(bell, at * CFrame.new(0, 2.2, 0), 0.4, 0.4, 0.4, DARK)
	bell.PrimaryPart = top
	if ending == "capture" then
		box(f, at * CFrame.new(1.6, 3.4, 0.4) * CFrame.Angles(0, 0, 0.3), 0.3, 1.5, 0.15, rgb(120, 220, 255), true)
		return nil
	end
	local ring, pivot, rang = 0, top.CFrame, 0
	return function(now, _, eye)
		if now > ring then ring = now + 14 rang = now end
		local t = now - rang
		local k = math.max(0, 1 - t / 4)
		bell:PivotTo(pivot * CFrame.Angles(math.sin(t * 5) * 0.5 * k, 0, 0))
		if t < 0.05 or (t > 1.24 and t < 1.29) or (t > 2.5 and t < 2.55) then
			local d = (at.Position - eye).Magnitude
			if d < 80 then Sfx.play("perfect", 0.02, 0.5 * (1 - d / 90) * math.max(0.3, k), 0.45) Fx.burst(at.Position + Vector3.new(0, 3, 0), rgb(190, 240, 200), 5, 8, { up = true, life = 0.9 }) end
		end
	end
end

-- Ruínas: a fogueira que alguém mantém acesa. Com o Guardião capturado, a forja continua fria: só uma vela e flores.
builders.ruina = function(f, ending)
	local x, z = -39, -118
	local y = ground(x, z)
	local at = CFrame.new(x, y, z)
	-- bigorna
	box(f, at * CFrame.new(3.4, 0.6, 0), 1, 1.2, 0.9, rgb(70, 66, 86)) box(f, at * CFrame.new(3.4, 1.4, 0), 2.4, 0.6, 1.1, rgb(98, 94, 116)) box(f, at * CFrame.new(4.8, 1.45, 0), 0.7, 0.35, 0.6, rgb(98, 94, 116))
	if ending == "capture" then
		local c = box(f, at * CFrame.new(0, 0.5, 0), 0.5, 1, 0.5, rgb(240, 230, 210))
		light(c, rgb(255, 170, 80), 8, 1)
		Flame.attach(c, 0.5, 0.9, 0.5, Flame.WARM)
		flowers(f, at.Position, 1.8, 6, { rgb(240, 150, 120), rgb(250, 240, 220) })
		return nil
	end
	for i = 1, 8 do local a = i / 8 * math.pi * 2 box(f, at * CFrame.new(math.cos(a) * 1.9, 0.35, math.sin(a) * 1.9) * CFrame.Angles(0, -a, 0), 0.9, 0.7, 1, if i % 2 == 0 then STONE else rgb(98, 94, 116)) end
	for i = 0, 2 do box(f, at * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, i * 1.05, 0.25), 2.6, 0.5, 0.5, if i == 1 then WOOD else DARK) end
	local core = box(f, at * CFrame.new(0, 0.6, 0), 1, 0.4, 1, rgb(255, 120, 30), true)
	light(core, rgb(255, 140, 60), 26, 2)
	Flame.attach(core, if ending == "talk" then 4.4 else 3.2, if ending == "talk" then 6 else 4, 0.1, Flame.WARM)
	-- lenha que alguém deixou
	for i = 0, 2 do box(f, at * CFrame.new(-3.6, 0.35 + math.floor(i / 2) * 0.6, -0.5 + (i % 2) * 0.7 + math.floor(i / 2) * 0.35), 2.4, 0.6, 0.6, if i == 1 then DARK else WOOD) end
	return nil
end

-- marca comum: uma lamparina no chão e flores em volta
local function lamp(f: Folder, pos: Vector3, n: number)
	local at = Vector3.new(pos.X, ground(pos.X, pos.Z), pos.Z)
	box(f, CFrame.new(at + Vector3.new(0, 0.2, 0)), 1.2, 0.4, 1.2, DARK)
	local glow = box(f, CFrame.new(at + Vector3.new(0, 0.9, 0)), 0.8, 1, 0.8, rgb(255, 214, 140), true)
	box(f, CFrame.new(at + Vector3.new(0, 1.55, 0)), 1.2, 0.3, 1.2, DARK)
	light(glow, rgb(255, 170, 80), 12, 1.2)
	flowers(f, at, 1.8, n, { rgb(250, 240, 220), rgb(240, 150, 180) })
end

-- ===== tempo depois =====
-- Poço da vila. Eco solto: o balde sobe cheio e alguém ri lá no fundo. Eco vencido: crosta de sal. Eco capturado: um copo na beira.
later.lagoa = function(f, ending)
	local B = CFrame.new(9, 0, 3) * CFrame.Angles(0, math.rad(20), 0) -- mesmo lugar e giro do poço em Map/Village
	if ending == "fight" then
		for i = 0, 3 do
			local side = B * CFrame.Angles(0, i * math.pi / 2, 0)
			for k = -2, 2 do if (k + i) % 2 == 0 then box(f, side * CFrame.new(k * 1.05, 3.22, 2.1 + (k % 2) * 0.2), 0.8, 0.18, 0.7, rgb(240, 240, 250)) end end
			box(f, side * CFrame.new(1.2 - i * 0.6, 2, 2.62), 0.3, 1.6, 0.12, rgb(226, 230, 244))
		end
		return nil
	end
	if ending == "capture" then
		local cup = B * CFrame.new(-1.3, 3.15, 2.2)
		box(f, cup * CFrame.new(0, 0.35, 0), 0.6, 0.7, 0.6, rgb(222, 214, 200)) box(f, cup * CFrame.new(0, 0.72, 0), 0.44, 0.06, 0.44, rgb(120, 200, 240), true) box(f, cup * CFrame.new(0.42, 0.38, 0), 0.24, 0.3, 0.16, rgb(222, 214, 200))
		return nil
	end
	local pail = Instance.new("Model") pail.Parent = f
	local base = box(pail, B * CFrame.new(-0.9, 2.2, 0), 1, 0.9, 1, rgb(164, 116, 76))
	box(pail, B * CFrame.new(-0.9, 2.68, 0), 0.82, 0.1, 0.82, rgb(120, 200, 240), true) box(pail, B * CFrame.new(-0.9, 4.2, 0), 0.1, 3, 0.1, rgb(246, 236, 212))
	pail.PrimaryPart = base
	local home, laugh = base.CFrame, 0
	return function(now, _, eye)
		local k = math.clamp(math.sin(now * 0.5) * 1.6, -1, 1) -- sobe, espera lá em cima, desce
		pail:PivotTo(home * CFrame.new(0, (k + 1) * 1.1, 0))
		if k >= 1 and now > laugh then
			laugh = now + 12.5
			local d = (home.Position - eye).Magnitude
			if d < 60 then Sfx.play("talk", 0.1, 1.2, 1.9) task.delay(0.13, Sfx.play, "talk", 0.1, 1, 2.2) Fx.burst(home.Position + Vector3.new(0, 2.6, 0), rgb(190, 236, 255), 6, 6, { up = true, life = 0.7 }) end
		end
	end
end
-- Balanço da Campina. Sino de volta: balança sozinho. Vento calado: folhas em linha reta. Zunido capturado: penas azuis no chão.
later.vento = function(f, ending)
	local seat = Vector3.new(5.2, 1.6, 122)
	if ending == "capture" then
		for i, p in { { -1.6, 0.3, 20 }, { 0.4, 1.4, -35 }, { 1.7, -0.6, 80 }, { -0.5, -1.3, 140 } } do
			local at = CFrame.new(seat.X + p[1], ground(seat.X, seat.Z) + 0.12, seat.Z + p[2]) * CFrame.Angles(0, math.rad(p[3]), 0)
			box(f, at, 0.35, 0.08, 1.5, if i % 2 == 0 then rgb(120, 220, 255) else rgb(90, 170, 240), true) box(f, at * CFrame.new(0, 0.02, 0.8), 0.12, 0.08, 0.5, rgb(240, 246, 255))
		end
		return nil
	end
	if ending == "fight" then
		local leaves = {}
		for i = 1, 7 do table.insert(leaves, box(f, CFrame.new(seat), 0.55, 0.12, 0.4, if i % 2 == 0 then rgb(250, 170, 190) else rgb(246, 186, 120))) end
		return function(now, _, eye)
			if (seat - eye).Magnitude > 110 then return end
			for i, p in leaves do
				local t = (now * 0.16 + i / #leaves) % 1
				p.CFrame = CFrame.new(seat.X - 6 + i * 1.7, 10 - t * 9.6, seat.Z - 2 + (i % 3) * 1.8) -- sem um desvio: não há vento
			end
		end
	end
	-- o balanço de verdade é do mapa: acha as três peças pelo lugar e mexe nelas só nesta tela
	local parts: { { part: BasePart, cf: CFrame } } = {}
	local have: { [BasePart]: boolean } = {}
	local function find()
		local world = workspace:FindFirstChild("World")
		for _, p in if world then world:GetDescendants() else {} do
			if p:IsA("BasePart") and not have[p] then
				local d = p.Position - seat
				if math.abs(d.X) < 1.4 and math.abs(d.Z) < 0.3 and d.Y > -0.4 and d.Y < 6 and p.Size.Y < 11.5 and (p.Size.X < 0.3 or p.Size.Y < 0.5) then have[p] = true table.insert(parts, { part = p, cf = p.CFrame }) end
			end
		end
	end
	f.Destroying:Once(function() for _, e in parts do e.part.CFrame = e.cf end end)
	local pivot = CFrame.new(seat.X, 12.4, seat.Z)
	local look, gust = 0, 0
	return function(now, _, eye)
		if (seat - eye).Magnitude > 90 then return end
		if #parts < 3 and now > look then look = now + 5 find() end -- o mapa chega aos poucos, uma peça de cada vez
		if #parts == 0 then return end
		local a = CFrame.Angles(math.sin(now * 1.5) * 0.28, 0, 0)
		for _, e in parts do if e.part.Parent then e.part.CFrame = pivot * a * pivot:ToObjectSpace(e.cf) end end
		if now > gust then gust = now + 4.2 Fx.burst(seat + Vector3.new(0, 0.6, 0), rgb(220, 246, 226), 4, 7, { up = true, life = 0.8 }) end
	end
end
-- Forja da vila. Fogo com nome: a chama se inclina para quem passa. Guardião vencido: uma peça da armadura na parede. Capturado: um banco a mais.
later.ruina = function(f, ending)
	local at = Vector3.new(16, 0, -20)
	local B = CFrame.new(at) * CFrame.Angles(0, math.atan2(-at.X, 14 - at.Z), 0) -- mesmo lugar e giro da forja em Map/Village
	if ending == "fight" then
		local p = B * CFrame.new(-4.6, 6.1, -2.1)
		box(f, p, 1.9, 1.5, 0.3, rgb(150, 156, 178)) box(f, p * CFrame.new(0, -0.95, 0), 1.3, 0.5, 0.28, rgb(120, 126, 148)) box(f, p * CFrame.new(0, 0.1, 0.18), 0.3, 1.1, 0.1, GOLD)
		for _, x in { -1.05, 1.05 } do box(f, p * CFrame.new(x, 0.55, 0), 0.5, 0.6, 0.4, rgb(176, 182, 204)) end
		return nil
	end
	if ending == "capture" then
		local s = B * CFrame.new(-1.9, ground(at.X, at.Z + 4) , 4.4)
		box(f, s * CFrame.new(0, 1.35, 0), 1.7, 0.3, 1.7, WOOD) box(f, s * CFrame.new(0, 1.56, 0), 1.4, 0.16, 1.4, rgb(206, 78, 70))
		for _, x in { -0.6, 0.6 } do for _, z in { -0.6, 0.6 } do box(f, s * CFrame.new(x, 0.6, z), 0.28, 1.2, 0.28, DARK) end end
		return nil
	end
	local core = box(f, B * CFrame.new(0, 1.7, 0.8), 1, 0.3, 0.4, rgb(255, 120, 30), true)
	light(core, rgb(255, 140, 60), 18, 1.4)
	local fire = Flame.attach(core, 2.6, 3.6, 0, Flame.WARM)
	local rest = fire.StudsOffsetWorldSpace
	local lean = Vector3.zero
	return function(_, dt, _)
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local to = if root then root.Position - core.Position else Vector3.zero
		local flat = Vector3.new(to.X, 0, to.Z)
		local want = if flat.Magnitude > 1 and flat.Magnitude < 16 then flat.Unit * 0.9 - Vector3.new(0, 0.35, 0) else Vector3.zero
		if (want - lean).Magnitude < 0.01 then return end
		lean = lean:Lerp(want, 1 - math.exp(-4 * dt))
		fire.StudsOffsetWorldSpace = rest + lean
	end
end

-- para onde a câmera olha quando o contrato acaba: x, y, z, distância
C.spots = { lagoa = { Vector3.new(-46, 2.5, 52), 25 }, vento = { Vector3.new(68, 3.6, 28), 18 }, ruina = { Vector3.new(-38.5, 4, -118), 21 } } :: { [string]: { any } }
for cid, ct in Story.Contracts :: any do
	local pos: Vector3 = ct.mark or ct.site
	if not C.spots[cid] then C.spots[cid] = { Vector3.new(pos.X, 2.5, pos.Z), 18 } end
end
local function put(key: string, sig: string, build: Builder)
	local old = marks[key]
	if (old and old.sig or "") == sig then return end
	if old then old.folder:Destroy() marks[key] = nil end
	if sig == "" then return end
	local f = Instance.new("Folder")
	f.Name = "Mark_" .. key
	f.Parent = workspace
	loose = nil
	local tick = build(f, sig)
	marks[key] = { sig = sig, folder = f, tick = tick, loose = loose, build = build }
end
local function built(): boolean
	local world = workspace:FindFirstChild("World")
	return world ~= nil and world:GetAttribute("Built") == true
end
local function refresh()
	local s = Data.slot()
	if not s or not built() then return end
	for cid, ct in Story.Contracts :: any do
		local st = s.contracts[cid]
		local ending = if st and st.state == "done" then tostring(st.ending) else ""
		put(cid, ending, builders[cid] or function(f) lamp(f, ct.mark or ct.site, 6) return nil end)
		put("late_" .. cid, if st and st.lateShown then ending else "", later[cid] or function(f) lamp(f, Rules.latePlace(cid).pos + Vector3.new(5, 0, 0), 4) return nil end)
	end
end
function C.start()
	Data.onChange(function() task.defer(refresh) end)
	-- o mapa pode chegar depois do save
	task.spawn(function()
		while not built() or not Data.slot() do task.wait(1) end
		refresh()
		-- marca feita antes de o chão chegar: refaz no chão certo
		while true do
			task.wait(2)
			for key, m in table.clone(marks) do
				if m.loose and floorAt(m.loose.X, m.loose.Z) then
					m.folder:Destroy()
					marks[key] = nil
					put(key, m.sig, m.build)
				end
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		if lp:GetAttribute("Arena") or not next(marks) then return end
		local cam = workspace.CurrentCamera
		local now = os.clock()
		for _, m in marks do if m.tick then m.tick(now, dt, cam.CFrame.Position) end end
	end)
end
return C
