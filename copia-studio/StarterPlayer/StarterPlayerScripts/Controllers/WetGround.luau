--!strict
-- Chão molhado, só na tela de cada um: poças que nascem com a chuva e secam depois, respingo de quem pisa nelas ou anda na lagoa,
-- e pegadas que duram 20 s na neve do pico, na lama da Lagoa (e nas trilhas, quando chove). A espécie que você segue deixa pegada dourada.
-- Peças reaproveitadas e um laço lento: nada aqui roda por quadro.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lib = script.Parent.Parent.Lib
local Fx = require(Lib.PixelFx)
local Sfx = require(Lib.Sfx)
local Sense = require(Lib.WorldSense)
local W = require(RS.Shared.Configs.World)
local Data = require(script.Parent.DataController)
local M = {}
local rgb = Color3.fromRGB
local GROW, DRY = 24, 45 -- segundos de chuva para encher tudo; segundos de céu limpo para secar tudo
local PRINTS, PRINT_SECONDS, STRIDE = 44, 20, 1.7
local SEE = 80 -- passos da câmera: mais longe que isto não desenha pegada nem respingo
type Puddle = { x: number, z: number, size: number, at: number, y: number?, parts: { Part }, up: boolean }
local folder: Folder
local lp = Players.LocalPlayer
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.RespectCanCollide = true

local function plate(name: string, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.05, 0.2)
	p.Parent = folder
	return p
end
local function groundY(x: number, z: number, from: number): number?
	local world = workspace:FindFirstChild("World")
	if not world then return nil end
	rp.FilterDescendantsInstances = { world }
	local hit = workspace:Raycast(Vector3.new(x, from, z), Vector3.new(0, -14, 0), rp)
	return if hit then hit.Position.Y else nil
end
local function raining(): boolean local w = RS:GetAttribute("Weather") return w == "Rain" or w == "Storm" end

-- ===== Poças =====
-- três placas cruzadas: borda em degrau, como o resto do mapa
local SHAPE = { { 0, 0, 1, 0.6 }, { 0.06, -0.04, 0.62, 0.96 }, { -0.3, 0.28, 0.42, 0.3 } }
local WATER = { rgb(92, 128, 178), rgb(104, 144, 194), rgb(84, 118, 168) }
local puddles: { Puddle } = {}
local function setPuddle(p: Puddle, up: boolean)
	if p.up == up then return end
	if up then
		p.y = p.y or groundY(p.x, p.z, 10)
		if not p.y then return end -- o mapa ainda está chegando: tenta de novo no próximo passo
		if #p.parts == 0 then
			for i, s in SHAPE do
				local w = plate("Puddle", WATER[i])
				w.Reflectance = 0.3
				w.CFrame = CFrame.new(p.x + s[1] * p.size, (p.y :: number) + 0.02 + i * 0.012, p.z + s[2] * p.size) * CFrame.Angles(0, 0.35, 0)
				p.parts[i] = w
			end
		end
	end
	p.up = up
	for i, w in p.parts do
		local s = SHAPE[i]
		local goal = if up then { Transparency = 0.22, Size = Vector3.new(s[3] * p.size, 0.05, s[4] * p.size) } else { Transparency = 1, Size = Vector3.new(s[3] * p.size * 0.3, 0.05, s[4] * p.size * 0.3) }
		TweenService:Create(w, TweenInfo.new(6, Enum.EasingStyle.Sine), goal):Play()
	end
end
local function ring(at: Vector3, size: number, secs: number)
	local g = plate("Ripple", rgb(222, 240, 255))
	g.Material = Enum.Material.Neon
	g.CFrame = CFrame.new(at)
	g.Transparency = 0.35
	TweenService:Create(g, TweenInfo.new(secs, Enum.EasingStyle.Quad), { Size = Vector3.new(size, 0.03, size), Transparency = 1 }):Play()
	task.delay(secs + 0.05, function() g:Destroy() end)
end
local function ripple(p: Puddle) ring(Vector3.new(p.x + (math.random() - 0.5) * p.size * 0.6, (p.y :: number) + 0.09, p.z + (math.random() - 0.5) * p.size * 0.5), 0.9, 0.5) end
-- pé na água: gotas em volta e, para quem é o dono do pé, o som
local function splash(x: number, y: number, z: number, mine: boolean, loud: number)
	Fx.burst(Vector3.new(x, y + 0.6, z), rgb(170, 208, 240), if Sense.less() then 3 else 6, 6, { life = 0.45 })
	if mine then Sfx.play("step", 0.15, loud, 0.7) end
end

-- ===== Pegadas =====
type Print = { part: Part, tween: Tween? }
local prints: { Print } = {}
local nextPrint = 0
local last: { [Instance]: { pos: Vector3, side: number } } = {}
local function step(who: Instance, pos: Vector3, big: number, wet: boolean, gold: boolean)
	local e = last[who]
	if not e then last[who] = { pos = pos, side = 1 } return end
	local d = Vector3.new(pos.X - e.pos.X, 0, pos.Z - e.pos.Z)
	if d.Magnitude < STRIDE then return end
	e.pos = pos
	if d.Magnitude > 12 then return end
	local snow = W.snowy(pos.X, pos.Z)
	if not snow and not W.muddy(pos.X, pos.Z, wet) then return end -- teletransporte não deixa rastro
	local y = groundY(pos.X, pos.Z, pos.Y + 1)
	if not y or y > 1.2 then return end -- em cima do cais, da ponte ou da pedra não
	e.side = -e.side
	local n = if Sense.less() then PRINTS // 2 else PRINTS
	nextPrint = nextPrint % n + 1
	local pr = prints[nextPrint]
	if not pr then pr = { part = plate("Footprint", rgb(120, 94, 72)), tween = nil } prints[nextPrint] = pr end
	if pr.tween then pr.tween:Cancel() end
	local dir = d.Unit
	local side = Vector3.new(-dir.Z, 0, dir.X) * e.side * 0.42 * big
	pr.part.Color = if gold then rgb(236, 190, 84) elseif snow then rgb(164, 176, 206) else rgb(112, 86, 66)
	pr.part.Size = Vector3.new(0.42 * big, 0.05, 0.72 * big)
	pr.part.CFrame = CFrame.lookAt(Vector3.new(pos.X, y + 0.035, pos.Z) + side, Vector3.new(pos.X, y + 0.035, pos.Z) + side + dir)
	pr.part.Transparency = if gold then 0.15 else 0.35
	local fade = 5
	local t = TweenService:Create(pr.part, TweenInfo.new(fade, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, PRINT_SECONDS - fade), { Transparency = 1 })
	pr.tween = t
	t:Play()
end

function M.start()
	folder = Instance.new("Folder") folder.Name = "WetGround" folder.Parent = workspace
	for i, q in W.Puddles do puddles[i] = { x = q.x, z = q.z, size = q.size, at = i / (#W.Puddles + 1), y = nil, parts = {}, up = false } end
	local wet = 0 -- 0 seco, 1 encharcado
	Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
	CollectionService:GetInstanceRemovedSignal("Creature"):Connect(function(c) last[c] = nil end)
	local function eye(): Vector3 local cam = workspace.CurrentCamera return if cam then cam.CFrame.Position else Vector3.zero end
	-- poças: enchem devagar, secam mais devagar
	task.spawn(function()
		while true do
			task.wait(0.5)
			local rain = raining()
			wet = math.clamp(wet + (if rain then 0.5 / GROW else -0.5 / DRY), 0, 1)
			local less = Sense.less()
			local near: { Puddle } = {}
			for i, p in puddles do
				setPuddle(p, wet >= p.at and not (less and i % 2 == 0))
				if p.up and (eye() - Vector3.new(p.x, 0, p.z)).Magnitude < SEE then table.insert(near, p) end
			end
			if rain and #near > 0 and not less and not lp:GetAttribute("Arena") then ripple(near[math.random(1, #near)]) end
		end
	end)
	-- quem anda: pegada na lama, respingo na poça e na lagoa
	local waded: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(p) waded[p] = nil end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			if lp:GetAttribute("Arena") then continue end
			local from, muddy = eye(), wet > 0.3
			local s = Data.slot()
			local tracked = s and s.album.tracked
			for _, c in CollectionService:GetTagged("Creature") do
				if c:IsA("BasePart") and not c:GetAttribute("Engaged") and (c.Position - from).Magnitude < SEE and not Sense.foreign(c) then
					step(c, c.Position, math.clamp(((c:GetAttribute("Size") :: number?) or 6) / 6.5, 0.7, 1.8), muddy, tracked ~= nil and c:GetAttribute("Species") == tracked)
				end
			end
			for _, n in CollectionService:GetTagged("NpcSpot") do if n:IsA("BasePart") and (n.Position - from).Magnitude < SEE then step(n, n.Position, 1, muddy, false) end end
			for _, p in Players:GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not r or p:GetAttribute("InBattle") or (r.Position - from).Magnitude > SEE then continue end
				local before = last[p]
				step(p, r.Position, 1, muddy, false)
				-- na água rasa da lagoa (no cais e no barco não): um passo sim, um não, espirra e deixa um anel que abre
				local x, z = r.Position.X, r.Position.Z
				if W.shore(x, z) < 20 and r.AssemblyLinearVelocity.Magnitude > 4 and os.clock() > (waded[p] or 0) then
					local y = groundY(x, z, r.Position.Y + 1)
					if y and y < 0.9 and r.Position.Y - y < 4.5 then
						waded[p] = os.clock() + 0.36
						splash(x, y, z, p == lp, 0.55)
						ring(Vector3.new(x, y + 0.12, z), 3.2, 0.7)
					end
				end
				if wet <= 0 or not before then continue end
				for _, q in puddles do
					if q.up and q.y and math.abs(r.Position.Y - q.y) < 5 and (r.Position.X - q.x) ^ 2 + (r.Position.Z - q.z) ^ 2 < (q.size * 0.55) ^ 2 and r.AssemblyLinearVelocity.Magnitude > 4 then
						splash(x, q.y, z, p == lp, 0.7)
					end
				end
			end
		end
	end)
end
return M
