--!strict
-- Régua: "em qualquer print, 5 coisas se mexem". Aqui: fumaça nas chaminés, folhas ao vento, poeira de luz e brilho na lagoa
-- (os bichos e NPCs já andam; a fogueira já tem fogo). Tudo só no cliente e barato.
-- E o ar de cada região: vaga-lume no campo e na mata de noite, fagulha nas ruínas, pó na toca, neve que sobe no pico.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Sense = require(script.Parent.Parent.Lib.WorldSense)
local WorldCamera = require(script.Parent.WorldCamera)
local Cutaway = require(script.Parent.Cutaway)
local M = {}
local smokes: { ParticleEmitter } = {}

local function anchoredPart(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.Parent = workspace
	return p
end

local function smokeFor(house: Model)
	if house:GetAttribute("AmbientSmoke") then return end
	house:SetAttribute("AmbientSmoke", true) -- só no cliente (atributo local)
	-- a casa chega aos poucos (streaming): espera a chaminé, que pode demorar o quanto a pessoa ficar longe
	local chimney = house:FindFirstChild("Chimney") :: BasePart?
	while not chimney do task.wait(3) chimney = house:FindFirstChild("Chimney") :: BasePart? end
	if not chimney then return end
	local top = anchoredPart("ChimneySmoke", Vector3.new(1, 1, 1))
	top.Position = chimney.Position + Vector3.new(0, 1, 0)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(215, 215, 220))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.6, 0.88), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.8) })
	e.Lifetime = NumberRange.new(4, 6)
	e.Rate = if Sense.less() then 1.5 else 3
	e.Speed = NumberRange.new(2, 3)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Acceleration = Vector3.new(1.5, 0.5, 0.6) -- o vento empurra a fumaça
	e.LightInfluence = 0.6
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Parent = top
	table.insert(smokes, e)
	-- casa que ninguém lembra não tem fogo aceso (LumeController)
	local function hearth() e.Enabled = house:GetAttribute("Gone") ~= true end
	hearth()
	house:GetAttributeChangedSignal("Gone"):Connect(hearth)
end

-- Pássaro: dois traços escuros que batem as asas, cruzando o céu devagar (só de dia, só na vila)
local function spawnBird(cam: Camera)
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then return end
	flat = flat.Unit
	local right = flat:Cross(Vector3.yAxis)
	local from = cam.CFrame.Position + flat * 70 - right * 60 + Vector3.new(0, math.random(22, 34), 0)
	local to = cam.CFrame.Position + flat * 90 + right * 60 + Vector3.new(0, math.random(24, 40), 0)
	local p = anchoredPart("Bird", Vector3.one)
	p.Position = from
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(34, 16)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = p
	local wings = {}
	for i = 1, 2 do
		local w = Instance.new("Frame")
		w.BorderSizePixel = 0
		w.BackgroundColor3 = Color3.fromRGB(40, 36, 52)
		w.Size = UDim2.fromOffset(15, 3)
		w.AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 0.5)
		w.Position = UDim2.fromScale(0.5, 0.5)
		w.Parent = bb
		wings[i] = w
	end
	local dur = math.random(16, 22)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = (os.clock() - t0) / dur
		if a >= 1 or not p.Parent then conn:Disconnect() p:Destroy() return end
		p.Position = from:Lerp(to, a) + Vector3.new(0, math.sin(a * 9) * 1.2, 0)
		-- bate as asas: ~4 batidas por segundo
		local flap = math.sin((os.clock() - t0) * 24) * 22
		wings[1].Rotation = flap
		wings[2].Rotation = -flap
	end)
end

-- O ar da região onde a pessoa está: quatro emissores que já existem e só ligam e desligam, olhados duas vezes por segundo.
local function fade(...: number): NumberSequence
	local v = { ... }
	local ks = {}
	for i, a in v do ks[i] = NumberSequenceKeypoint.new((i - 1) / (#v - 1), a) end
	return NumberSequence.new(ks)
end
function M.regionAir(lp: Player)
	local W = require(RS.Shared.Configs.World)
	local box = anchoredPart("RegionAir", Vector3.new(64, 9, 64))
	local function make(name: string, color: Color3, size: number, life: NumberRange, speed: NumberRange, spread: number, push: Vector3, alpha: NumberSequence, glow: number): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = name e.Texture = "rbxasset://textures/particles/sparkles_main.dds" e.Rate = 0
		e.Color = ColorSequence.new(color) e.Size = NumberSequence.new(size) e.Lifetime = life e.Speed = speed
		e.EmissionDirection = Enum.NormalId.Top e.SpreadAngle = Vector2.new(spread, spread) e.Acceleration = push
		e.Transparency = alpha e.LightEmission = glow e.LightInfluence = 1 - glow
		e.Parent = box
		return e
	end
	local air = {
		-- acende, apaga e acende de novo, sem pressa: duas vezes em cinco segundos
		firefly = make("VagaLume", Color3.fromRGB(236, 255, 120), 0.42, NumberRange.new(4.5, 6), NumberRange.new(0.4, 1.1), 180, Vector3.new(0.1, 0.05, 0), fade(1, 0.05, 0.15, 1, 1, 0.05, 0.2, 1), 1),
		ember = make("Fagulha", Color3.fromRGB(255, 120, 40), 0.3, NumberRange.new(3, 4.5), NumberRange.new(1.2, 2.6), 25, Vector3.new(0.5, 0.2, 0.2), fade(1, 0.1, 0.2, 0.5, 1), 1),
		dust = make("Po", Color3.fromRGB(226, 190, 140), 0.26, NumberRange.new(5, 7), NumberRange.new(0.3, 0.8), 180, Vector3.new(0.15, -0.05, 0), fade(1, 0.35, 0.3, 0.4, 1), 0.4),
		snow = make("Neve", Color3.fromRGB(240, 246, 255), 0.34, NumberRange.new(4, 5), NumberRange.new(3, 5), 22, Vector3.new(0.9, 0.3, 0.4), fade(1, 0.05, 0.1, 0.2, 1), 0.5),
	}
	-- o que cada região pede agora
	local function wanted(x: number, z: number): { [string]: number }
		local b = W.biome(x, z)
		local w = RS:GetAttribute("Weather")
		if b == "peak" then return { snow = 20 } end
		if W.biome(x, z, 24) == "peak" then return { snow = 8 } end -- a neve começa um pouco antes da pedra
		local wet = w == "Rain" or w == "Storm"
		if b == "ruins" then return { ember = if wet then 2 else 6 } end
		if b == "burrow" then return { dust = 9 } end
		if b ~= "village" and not wet and Sense.lamps() then return { firefly = 6 } end
		return {}
	end
	M.airOf = wanted
	task.spawn(function()
		while true do
			local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local out = root ~= nil and not lp:GetAttribute("Arena") and not lp:GetAttribute("InBattle")
			local want = if out and root then wanted(root.Position.X, root.Position.Z) else {}
			if out and root then box.Position = root.Position + Vector3.new(0, 2, 0) end
			local k = if Sense.less() then 0.5 else 1
			for name, e in air do
				local rate = (want[name] or 0) * k
				if e.Rate ~= rate then e.Rate = rate end
			end
			task.wait(0.5)
		end
	end)
end

function M.start()
	local lp = Players.LocalPlayer
	-- Copas, juncos e bandeirinhas balançam com o vento (só as mais próximas da câmera; mais forte na tempestade)
	do
		local swaying: { { part: BasePart, base: CFrame, phase: number, amp: number, tree: number?, hide: boolean } } = {}
		local gone: { [number]: boolean } = {} -- árvores com alguma folha escondida agora
		local lastScan, acc = 0, 0
		local WIND = { Clear = 1, Wind = 2.2, Rain = 1.6, Storm = 3.2 }
		local MAX = 240
		RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 1 / 30 then return end
			acc = 0
			local cam = workspace.CurrentCamera
			if not cam or lp:GetAttribute("Arena") then return end
			local now = os.clock()
			if now - lastScan > 1.5 then
				lastScan = now
				-- volta ao lugar antes de escolher de novo, mesmo a folha que saiu do mapa neste aparelho: ela volta como ficou
				local old: { [BasePart]: boolean } = {}
				for _, e in swaying do e.part.CFrame = e.base old[e.part] = true end
				table.clear(swaying)
				local cp = cam.CFrame.Position + cam.CFrame.LookVector * 24
				local most = if Sense.less() then MAX // 2 else MAX
				local near: { { part: BasePart, d: number } } = {}
				for _, p in CollectionService:GetTagged("Sway") do
					if p:IsA("BasePart") then
						local d = (p.Position - cp).Magnitude
						if d < 58 then table.insert(near, { part = p, d = d }) end
					end
				end
				-- não cabem todas: ficam as mais perto, que são as que se vê mexer e as que tapam a câmera
				if #near > most then table.sort(near, function(a, b) return a.d < b.d end) end
				for i = 1, math.min(#near, most) do
					local p = near[i].part
					local cf = p.CFrame
					old[p] = nil
					table.insert(swaying, { part = p, base = cf, phase = cf.X * 0.13 + cf.Z * 0.07 + cf.Y * 0.1, amp = math.clamp(p.Size.Magnitude * 0.026, 0.05, 0.26), hide = false })
				end
				-- cada bloco de copa sabe de que árvore é (a maior folha manda): ela some inteira, sem sobrar um bloco solto no ar
				local big = {}
				for _, e in swaying do if e.part.Size.Magnitude > 2.2 and e.part.Name ~= "Flag" then table.insert(big, e) end end
				table.sort(big, function(a, b) return a.part.Size.Magnitude > b.part.Size.Magnitude end)
				local trees: { { x: number, z: number, r: number } } = {}
				for _, e in big do
					local x, z = e.base.X, e.base.Z
					for i, t in trees do if (t.x - x) ^ 2 + (t.z - z) ^ 2 < t.r * t.r then e.tree = i break end end
					if not e.tree then
						table.insert(trees, { x = x, z = z, r = math.max(e.part.Size.X, e.part.Size.Z) / 2 + 4 })
						e.tree = #trees
					end
				end
				for _, e in swaying do -- o retalho pequeno (ponta do estandarte, fruto) vai junto com o pano grande dele
					if e.tree or e.part.Name == "Flag" then continue end
					for i, t in trees do if (t.x - e.base.X) ^ 2 + (t.z - e.base.Z) ^ 2 < t.r * t.r then e.tree = i break end end
				end
				for p in old do p.LocalTransparencyModifier = 0 end -- saiu da conta: não fica fantasma
			end
			local k = WIND[RS:GetAttribute("Weather") or "Clear"] or 1
			local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local eye = cam.CFrame.Position
			-- quem precisa ficar à vista: o jogador, ou os dois lados do que a cena mostra
			local film = WorldCamera.scene()
			local side = cam.CFrame.RightVector * 3
			local aims = if film then { film + side, film - side, film } elseif root then { root.Position, table.unpack(WorldCamera.near) } else {}
			if film then for _, c in WorldCamera.cast do table.insert(aims, c) end end
			local ps, cfs = table.create(#swaying), table.create(#swaying)
			table.clear(gone)
			local over = if root then root.Position.Y + 0.8 else math.huge
			for i, e in swaying do
				local w = now * 1.3 + e.phase
				-- folha entre a câmera e o jogador fica quase transparente
				local q = e.base.Position - eye
				-- perto da lente: taparia um canto inteiro da tela (a copa inteira, medida pelo chão, junto com o tronco; a bandeirinha some junto com a corda, que o Cutaway mede igual)
				local size = e.part.Size.Magnitude
				local hide = q.Magnitude - size * 0.5 < 9 or ((size > 2.2 or e.part.Name == "Flag") and e.base.Position.Y > over and (q * Vector3.new(1, 0, 1)).Magnitude < Cutaway.TREE)
				for _, a in aims do
					local to = a - eye
					local dir = to.Unit
					local t = q:Dot(dir)
					if t > 0 and t < to.Magnitude - 2 and (q - dir * t).Magnitude < math.max(1.6, size * 0.42) + (if film then 1 else 0) then hide = true break end
				end
				e.hide = hide
				if hide and e.tree and e.base.Position.Y > over then gone[e.tree] = true end
				ps[i] = e.part
				cfs[i] = e.base + Vector3.new(math.sin(w) * e.amp * k, 0, math.cos(w * 0.8) * e.amp * 0.6 * k)
			end
			for _, e in swaying do
				local hide = e.hide or e.tree ~= nil and gone[e.tree] and e.base.Position.Y > over
				local was = e.part.LocalTransparencyModifier
				local v = if hide then math.min(0.9, was + 0.12) else math.max(0, was - 0.12)
				if v ~= was then e.part.LocalTransparencyModifier = v end
			end
			if #ps > 0 then workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		end)
	end
	-- o moinho gira; mais rápido com vento
	do
		local ang = 0
		RunService.Heartbeat:Connect(function(dt)
			local cam = workspace.CurrentCamera
			for _, m in CollectionService:GetTagged("Windmill") do
				local hub = m:GetAttribute("Hub")
				if typeof(hub) ~= "CFrame" or (cam.CFrame.Position - hub.Position).Magnitude > 260 then continue end
				local w = RS:GetAttribute("Weather")
				ang = (ang + dt * (if w == "Storm" then 2.4 elseif w == "Wind" then 1.5 else 0.6)) % (math.pi * 2)
				local ps, cfs = {}, {}
				for _, p in m:GetChildren() do
					if p:IsA("BasePart") then
						local off = p:GetAttribute("Off")
						if typeof(off) ~= "CFrame" then off = hub:ToObjectSpace(p.CFrame) p:SetAttribute("Off", off) end
						table.insert(ps, p)
						table.insert(cfs, hub * CFrame.Angles(0, 0, ang) * (off :: CFrame))
					end
				end
				if #ps > 0 then workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
			end
		end)
	end
	-- janelas e lampiões acendem ao anoitecer, um de cada vez
	do
		local DAY, NIGHT = Color3.fromRGB(142, 190, 214), Color3.fromRGB(255, 92, 22)
		local function dress(p: Instance, wait: boolean)
			if not p:IsA("BasePart") then return end
			if wait then task.wait(math.random() * 5) end
			if not p.Parent then return end
			local gone = p:GetAttribute("Forgot") == true -- janela de casa que ninguém lembra: não acende (LumeController)
			local on = Sense.lamps() and not gone
			p.Material = if on then Enum.Material.Neon else Enum.Material.Plaster
			p.Color = if on then NIGHT elseif gone then Color3.fromRGB(96, 89, 76) elseif p.Name == "Glass" then DAY else Color3.fromRGB(236, 206, 140)
			local l = p:FindFirstChildOfClass("PointLight")
			if l then l.Enabled = on and not l:GetAttribute("Dim") end -- Dim: apagada por "Menos efeitos" (LightMood)
		end
		local function all() for _, p in CollectionService:GetTagged("NightLight") do task.spawn(dress, p, true) end end
		-- casa que perdeu ou ganhou a cor muda as janelas na hora, sem esperar a próxima noite
		local heard: { [Instance]: boolean } = {}
		local function add(p: Instance)
			dress(p, false)
			if heard[p] then return end
			heard[p] = true
			p:GetAttributeChangedSignal("Forgot"):Connect(function() dress(p, false) end)
		end
		for _, p in CollectionService:GetTagged("NightLight") do add(p) end
		CollectionService:GetInstanceAddedSignal("NightLight"):Connect(function(p) task.defer(add, p) end)
		local lit = Sense.lamps()
		local function look() local now = Sense.lamps() if now ~= lit then lit = now all() end end
		for _, a in { "Clock", "Night", "Weather" } do RS:GetAttributeChangedSignal(a):Connect(look) end
	end
	-- fogo de partículas: línguas de chama que sobem e afinam, com faíscas
	do
		local N, K = NumberSequence.new, NumberSequenceKeypoint.new
		local function emit(p: BasePart, texture: string, props: { [string]: any })
			local e = Instance.new("ParticleEmitter")
			e.Name = "Fogo3D"
			e.Texture = texture
			e.LightEmission, e.LightInfluence = 1, 0
			e.EmissionDirection = Enum.NormalId.Top
			e.LockedToPart = false
			for k, v in props do (e :: any)[k] = v end
			e.Parent = p
		end
		local function burn(p: Instance)
			if not p:IsA("BasePart") or p:FindFirstChild("Fogo3D") then return end
			local old = p:FindFirstChildOfClass("Fire")
			if old then old.Enabled = false end
			local k = if p:HasTag("Fogueira") then 1 else 0.6
			emit(p, "rbxasset://textures/particles/fire_main.dds", {
				Rate = 34, Lifetime = NumberRange.new(0.45, 0.85), Speed = NumberRange.new(3 * k, 5 * k), SpreadAngle = Vector2.new(14, 14),
				Rotation = NumberRange.new(-25, 25), RotSpeed = NumberRange.new(-60, 60),
				Size = N({ K(0, 2.6 * k), K(0.5, 1.9 * k), K(1, 0.2) }), Transparency = N({ K(0, 0.25), K(0.7, 0.45), K(1, 1) }),
				Color = ColorSequence.new(Color3.fromRGB(255, 196, 92), Color3.fromRGB(226, 64, 24)),
			})
			emit(p, "rbxasset://textures/particles/sparkles_main.dds", {
				Rate = 6, Lifetime = NumberRange.new(0.9, 1.8), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(28, 28),
				Acceleration = Vector3.new(0, 2, 0), Size = N({ K(0, 0.35 * k), K(1, 0) }), Color = ColorSequence.new(Color3.fromRGB(255, 190, 90)),
			})
		end
		for _, tag in { "Fogueira", "Brazier" } do
			for _, p in CollectionService:GetTagged(tag) do burn(p) end
			CollectionService:GetInstanceAddedSignal(tag):Connect(function(p) task.defer(burn, p) end)
		end
	end
	-- reflexos na água: risquinhos claros que nascem e somem
	task.spawn(function()
		local W = require(RS.Shared.Configs.World)
		while true do
			task.wait(if Sense.less() then 0.5 else 0.22)
			local cam = workspace.CurrentCamera
			local c = W.Pond.center
			if cam and (cam.CFrame.Position - c).Magnitude < 110 and not lp:GetAttribute("Arena") then
				local a, r = math.random() * 6.28, math.sqrt(math.random()) * 15
				local g = anchoredPart("Glint", Vector3.new(0.4, 0.06, 0.4))
				g.Material = Enum.Material.Neon
				g.Color = Color3.fromRGB(214, 242, 255)
				g.Position = c + Vector3.new(math.cos(a) * r, 0.54, math.sin(a) * r)
				local T = game:GetService("TweenService")
				T:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true), { Transparency = 0.25, Size = Vector3.new(math.random(12, 26) / 10, 0.06, 0.35) }):Play()
				task.delay(1.45, function() g:Destroy() end)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(math.random(9, 20))
			local cam = workspace.CurrentCamera
			if cam and not RS:GetAttribute("Night") and not lp:GetAttribute("InBattle") and workspace:FindFirstChild("World") and cam.CameraType ~= Enum.CameraType.Scriptable then
				spawnBird(cam)
			end
		end
	end)
	-- folhas e poeira de luz seguem a câmera
	local air = anchoredPart("AmbientAir", Vector3.new(90, 1, 90))
	local leaves = Instance.new("ParticleEmitter")
	leaves.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	leaves.Color = ColorSequence.new(Color3.fromRGB(190, 215, 120), Color3.fromRGB(235, 200, 110))
	leaves.Size = NumberSequence.new(0.35)
	leaves.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
	leaves.Lifetime = NumberRange.new(7, 11)
	leaves.Rate = 5
	leaves.Speed = NumberRange.new(0.5, 1.5)
	leaves.Acceleration = Vector3.new(3, -0.6, 1.2)
	leaves.RotSpeed = NumberRange.new(-90, 90)
	leaves.Rotation = NumberRange.new(0, 360)
	leaves.LightEmission = 0.4
	leaves.Parent = air

	M.regionAir(lp)

	for _, h in CollectionService:GetTagged("House") do if h:IsA("Model") then task.spawn(smokeFor, h) end end
	CollectionService:GetInstanceAddedSignal("House"):Connect(function(h) if h:IsA("Model") then task.defer(smokeFor, h) end end)

	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then air.Position = cam.CFrame.Position + Vector3.new(0, 14, 0) end
	end)
	-- de noite a poeira de luz some; "Menos efeitos" corta folhas e fumaça pela metade
	local function dust()
		local k = if Sense.less() then 0.5 else 1
		leaves.Rate = (if RS:GetAttribute("Night") then 1 else 5) * k
		for _, e in smokes do e.Rate = 3 * k end
	end
	RS:GetAttributeChangedSignal("Night"):Connect(dust)
	Sense.onLess(dust)
end
return M