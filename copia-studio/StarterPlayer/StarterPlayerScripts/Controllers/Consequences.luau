--!strict
-- O mundo lembra do que você decidiu: cada contrato terminado deixa uma marca no mapa, diferente em cada final.
-- Só neste cliente: cada pessoa vê as consequências das próprias escolhas.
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
local Data = require(script.Parent.DataController)
local C = {}
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB
local WOOD, DARK, STONE, GOLD = rgb(142, 96, 60), rgb(84, 52, 44), rgb(120, 118, 134), rgb(232, 182, 72)
type Mark = { sig: string, folder: Folder, tick: ((number, number, Vector3) -> ())? }
local marks: { [string]: Mark } = {}
local builders: { [string]: (Folder, string) -> ((number, number, Vector3) -> ())? } = {}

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
-- altura do chão do mapa naquele ponto
local function ground(x: number, z: number): number
	local world = workspace:FindFirstChild("World")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = if world then { world } else {}
	local hit = workspace:Raycast(Vector3.new(x, 14, z), Vector3.new(0, -30, 0), rp)
	return if hit then hit.Position.Y else 0.5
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
	local function hideBroken(p: Instance) if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 p.CastShadow = false end end
	for _, p in CollectionService:GetTagged("TitoBell") do hideBroken(p) end
	local seen = CollectionService:GetInstanceAddedSignal("TitoBell"):Connect(hideBroken) -- o mapa chega aos poucos
	f.Destroying:Once(function() seen:Disconnect() end)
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

-- para onde a câmera olha quando o contrato acaba: x, y, z, distância
C.spots = { lagoa = { Vector3.new(-46, 2.5, 52), 25 }, vento = { Vector3.new(68, 3.6, 28), 18 }, ruina = { Vector3.new(-38.5, 4, -118), 21 } } :: { [string]: { any } }
local function refresh()
	local s = Data.slot()
	local world = workspace:FindFirstChild("World")
	if not s or not world or not world:GetAttribute("Built") then return end
	for cid, build in builders do
		local st = s.contracts[cid]
		local sig = if st and st.state == "done" then tostring(st.ending) else ""
		local old = marks[cid]
		if (old and old.sig or "") ~= sig then
			if old then old.folder:Destroy() marks[cid] = nil end
			if sig ~= "" then
				local f = Instance.new("Folder")
				f.Name = "Mark_" .. cid
				f.Parent = workspace
				marks[cid] = { sig = sig, folder = f, tick = build(f, sig) }
			end
		end
	end
end
function C.start()
	Data.onChange(function() task.defer(refresh) end)
	task.spawn(function() while not next(marks) do refresh() task.wait(2) end end) -- o mapa pode chegar depois do save
	RunService.Heartbeat:Connect(function(dt)
		if lp:GetAttribute("Arena") or not next(marks) then return end
		local cam = workspace.CurrentCamera
		local now = os.clock()
		for _, m in marks do if m.tick then m.tick(now, dt, cam.CFrame.Position) end end
	end)
end
return C
