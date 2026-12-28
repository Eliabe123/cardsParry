--!strict
-- Cenário da luta, só no cliente: um ambiente por elemento do inimigo, com três camadas de fundo e coisas que se mexem.
-- O servidor só mantém o chão e os pontos. A arena do Boss muda a cada fase (S.setStage).
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Boss = require(script.Parent.BossArena)
local Horizon = require(script.Parent.ArenaHorizon)
local Well = require(script.Parent.WellArena)
local S = {}

type Theme = { ground: Color3, patch: Color3, stone: Color3, stone2: Color3, rune: Color3, far: Color3, mid: Color3, tint: Color3, prop: string, air: string }
local rgb = Color3.fromRGB
local THEMES: { [string]: Theme } = {
	Fire = { ground = rgb(92, 58, 54), patch = rgb(118, 68, 54), stone = rgb(112, 92, 98), stone2 = rgb(88, 70, 80), rune = rgb(255, 128, 48), far = rgb(122, 78, 96), mid = rgb(92, 56, 66), tint = rgb(255, 240, 228), prop = "ruin", air = "ember" },
	Water = { ground = rgb(70, 140, 176), patch = rgb(96, 168, 196), stone = rgb(120, 134, 150), stone2 = rgb(94, 110, 130), rune = rgb(120, 220, 255), far = rgb(104, 146, 168), mid = rgb(66, 122, 110), tint = rgb(236, 248, 255), prop = "reed", air = "mist" },
	Lightning = { ground = rgb(92, 88, 116), patch = rgb(110, 104, 136), stone = rgb(116, 112, 136), stone2 = rgb(90, 86, 112), rune = rgb(255, 224, 96), far = rgb(116, 110, 146), mid = rgb(82, 78, 110), tint = rgb(250, 246, 255), prop = "crystal", air = "spark" },
	Wind = { ground = rgb(118, 168, 98), patch = rgb(140, 188, 108), stone = rgb(142, 146, 140), stone2 = rgb(114, 122, 120), rune = rgb(170, 255, 214), far = rgb(132, 170, 168), mid = rgb(88, 142, 92), tint = rgb(248, 255, 246), prop = "tree", air = "leaf" },
	Earth = { ground = rgb(120, 96, 74), patch = rgb(138, 112, 84), stone = rgb(136, 116, 98), stone2 = rgb(108, 90, 78), rune = rgb(255, 204, 120), far = rgb(140, 118, 106), mid = rgb(104, 82, 68), tint = rgb(255, 248, 238), prop = "cave", air = "dust" },
}

local folder: Folder? = nil
local conn: RBXScriptConnection? = nil
local tint: ColorCorrectionEffect? = nil
local sway: { { part: BasePart, base: CFrame, phase: number, amp: number, dom: boolean? } } = {}
local runes: { BasePart } = {}
local debris: { { part: BasePart, base: Vector3, phase: number } } = {}
local emitters: { { e: ParticleEmitter, rate: number, dom: boolean? } } = {}
local lights: { PointLight } = {}
local stage = 1
local air = 1 -- quanto das partículas aparece
local lift = 0
local theme: Theme = THEMES.Wind
local dom: { el: string, theme: Theme, folder: Folder }? = nil -- Domínio aberto por cima do ambiente
local origin = Vector3.zero
local slabs: { { p: BasePart, k: string } } = {} -- a plataforma do Poço, que muda de cor com o lugar
local inWell = false

local function part(shape: string, size: Vector3, cf: CFrame, color: Color3, opt: { [string]: any }?): BasePart
	local p: BasePart
	if shape == "Wedge" then p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if shape == "Cylinder" then q.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then local ms = Instance.new("SpecialMesh") ms.MeshType = Enum.MeshType.Sphere ms.Parent = q end
		p = q
	end
	p.Size = size p.CFrame = cf p.Color = color
	p.Material = Enum.Material.Plaster
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if opt then for k, v in opt do (p :: any)[k] = v end end
	p.Parent = folder
	return p
end
local function vary(rng: Random, c: Color3, k: number): Color3
	local d = rng:NextNumber(-k, k)
	return Color3.new(math.clamp(c.R + d, 0, 1), math.clamp(c.G + d, 0, 1), math.clamp(c.B + d, 0, 1))
end
local function swing(p: BasePart, amp: number, phase: number) table.insert(sway, { part = p, base = p.CFrame, phase = phase, amp = amp }) end
-- tudo que se mexe no quadro entra nesta lista e vai ao motor numa chamada só
local movers: { BasePart }, moves: { CFrame } = {}, {}
local function move(p: BasePart, cf: CFrame) local n = #movers + 1 movers[n] = p moves[n] = cf end
local INK = rgb(30, 22, 52)
local function shade(c: Color3, d: number): Color3 return if d >= 0 then c:Lerp(Color3.new(1, 1, 1), d) else c:Lerp(INK, -d) end
-- pinta o chão em células; iguais na mesma linha viram uma peça só (mesmo traço do mapa)
local function paint(c: Vector3, x0: number, z0: number, x1: number, z1: number, cell: number, top: number, thick: number, fn: (number, number) -> Color3?, opt: { [string]: any }?, each: ((BasePart) -> ())?)
	for z = z0, z1 - 0.01, cell do
		local from, col = x0, nil :: Color3?
		local x = x0
		while true do
			local v = if x < x1 then fn(x + cell / 2, z + cell / 2) else nil
			if v ~= col then
				if col then
					local p = part("Block", Vector3.new(x - from, thick, cell), CFrame.new(c + Vector3.new((from + x) / 2, top - thick / 2, z + cell / 2)), col, opt)
					if each then each(p) end
				end
				from, col = x, v
			end
			if x >= x1 then break end
			x += cell
		end
	end
end

-- ===== peças de cenário, em blocos como o mapa =====
local PROPS: { [string]: (Random, Vector3, number) -> () } = {}
function PROPS.tree(rng, pos, s)
	local lean = CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), math.rad(-rng:NextNumber(2, 6))) -- o vento sopra da esquerda para a direita
	local base = CFrame.new(pos) * lean
	part("Block", Vector3.new(1.3, 6, 1.3) * s, base * CFrame.new(0, 3 * s, 0), rgb(122, 82, 58), { CastShadow = true })
	local g = vary(rng, theme.mid, 0.05)
	for i, o in { { 0, 6.2, 0, 5.2, 1.2, 5.2, -0.2 }, { 0, 8.4, 0, 7.2, 3.4, 6.6, 0 }, { 0.5, 11, -0.3, 4.8, 2, 4.6, 0.16 }, { 3.4, 7.8, 1.2, 2.4, 2, 3, -0.1 }, { -3, 9, 1, 2.6, 2.2, 2.8, 0.08 } } do
		swing(part("Block", Vector3.new(o[4], o[5], o[6]) * s, base * CFrame.new(o[1] * s, o[2] * s, o[3] * s), shade(g, o[7]), { CastShadow = i == 2 }), 0.28 * s, pos.X * 0.2 + i * 0.3)
	end
end
function PROPS.reed(rng, pos, s)
	for i = 1, 6 do
		local h = rng:NextNumber(4, 7.5) * s
		local at = pos + Vector3.new(rng:NextNumber(-2.4, 2.4) * s, 0, rng:NextNumber(-1.2, 1.2) * s)
		swing(part("Block", Vector3.new(0.34 * s, h, 0.34 * s), CFrame.new(at + Vector3.new(0, h / 2, 0)), vary(rng, rgb(86, 150, 98), 0.05)), 0.22 * s, i + pos.X)
		if i % 2 == 1 then swing(part("Block", Vector3.new(0.7, 1.8, 0.7) * s, CFrame.new(at + Vector3.new(0, h + 0.4, 0)), rgb(134, 90, 62)), 0.3 * s, i + pos.X) end
	end
	-- vitória-régia com flor
	part("Block", Vector3.new(3.2 * s, 0.2, 3.2 * s), CFrame.new(pos + Vector3.new(3.4 * s, 0.2, 2 * s)) * CFrame.Angles(0, 0.4, 0), rgb(104, 184, 112))
	part("Block", Vector3.new(0.9, 0.7, 0.9) * s, CFrame.new(pos + Vector3.new(3.8 * s, 0.6, 2 * s)) * CFrame.Angles(0, 0.8, 0), rgb(250, 170, 200))
	part("Block", Vector3.new(3, 1.8, 2.4) * s, CFrame.new(pos + Vector3.new(-4 * s, 0.7 * s, 1.4 * s)) * CFrame.Angles(0.08, 0.5, 0), vary(rng, theme.stone, 0.04), { CastShadow = true })
end
function PROPS.crystal(rng, pos, s)
	for i = 1, 4 do
		local h = rng:NextNumber(3, 8) * s * (if i == 1 then 1.25 else 0.8)
		local cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2) * s, 0, rng:NextNumber(-1, 1) * s)) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-16, 16)))
		part("Block", Vector3.new(1.3 * s, h, 1.3 * s), cf * CFrame.new(0, h * 0.42, 0), if i == 1 then shade(theme.rune, -0.25) else vary(rng, theme.stone2, 0.04), { Material = if i == 1 then Enum.Material.Neon else Enum.Material.Plaster, CastShadow = i ~= 1 })
	end
	part("Block", Vector3.new(4.4, 1.2, 3.4) * s, CFrame.new(pos + Vector3.new(0, 0.4 * s, 0)) * CFrame.Angles(0, 0.4, 0), shade(theme.stone2, -0.1), { CastShadow = true })
end
function PROPS.ruin(rng, pos, s)
	local h = rng:NextNumber(5, 11) * s
	local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), math.rad(rng:NextNumber(-3, 3)))
	local c = vary(rng, theme.stone, 0.05)
	part("Block", Vector3.new(4.4 * s, 1.4 * s, 4.4 * s), cf * CFrame.new(0, 0.7 * s, 0), shade(c, -0.14), { CastShadow = true })
	part("Block", Vector3.new(2.9 * s, h, 2.9 * s), cf * CFrame.new(0, 1.4 * s + h / 2, 0), c, { CastShadow = true })
	for _, x in { -0.75, 0.75 } do part("Block", Vector3.new(0.4 * s, h * 0.94, 0.16), cf * CFrame.new(x * s, 1.4 * s + h / 2, 1.5 * s), shade(c, -0.14)) end
	if rng:NextNumber() < 0.6 then
		part("Block", Vector3.new(3.6, 0.9, 3.6) * s, cf * CFrame.new(0, 1.8 * s + h, 0), shade(c, 0.12))
		part("Block", Vector3.new(4.6, 0.9, 4.6) * s, cf * CFrame.new(0, 2.6 * s + h, 0), c)
	else part("Block", Vector3.new(1.7, 1.1, 1.9) * s, cf * CFrame.new(0.5 * s, 1.6 * s + h, -0.3 * s) * CFrame.Angles(0, 0.2, 0.12), shade(c, 0.08)) end
	-- brasa no chão, em degraus
	for i = 0, 2 do part("Block", Vector3.new(2, 0.12, 0.8) * s, CFrame.new(pos + Vector3.new((2.6 + i * 1.7) * s, 0.24, (2.2 + (i % 2) * 0.8) * s)), rgb(255, 88, 24), { Material = Enum.Material.Neon }) end
end
function PROPS.cave(rng, pos, s)
	-- estalagmites empilhadas
	for i = 1, 3 do
		local h = rng:NextNumber(4, 9) * s * (if i == 1 then 1.2 else 0.7)
		local cf = CFrame.new(pos + Vector3.new((i - 2) * 2.8 * s, 0, rng:NextNumber(-1, 1) * s)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
		local col = vary(rng, theme.stone2, 0.05)
		local y, w = 0, h * 0.42
		for k = 1, 4 do
			local seg = h * (0.37 - k * 0.045)
			part("Block", Vector3.new(w, seg, w), cf * CFrame.new(0, y + seg / 2, 0) * CFrame.Angles(0, k * 0.3, 0), shade(col, -0.1 + k * 0.06), { CastShadow = k < 3 })
			y += seg
			w *= 0.68
		end
	end
	-- cogumelo aceso
	local c = rng:NextNumber(0.8, 1.4) * s
	local at = pos + Vector3.new(4.2 * s, 0, 1.8 * s)
	part("Block", Vector3.new(0.7, 1.8, 0.7) * c, CFrame.new(at + Vector3.new(0, 0.9 * c, 0)), rgb(236, 224, 204))
	part("Block", Vector3.new(2.6, 0.9, 2.6) * c, CFrame.new(at + Vector3.new(0, 2 * c, 0)), rgb(190, 92, 18), { Material = Enum.Material.Neon })
	part("Block", Vector3.new(1.5, 0.5, 1.5) * c, CFrame.new(at + Vector3.new(0, 2.7 * c, 0)), rgb(214, 132, 44), { Material = Enum.Material.Neon })
end

-- ===== fogo em pixel: colunas que sobem e descem em degraus, no mesmo traço dos personagens =====
local FLAME = { 0.25, 0.55, 0.8, 1, 0.75, 0.5, 0.2 }
local function flameColors(t: Theme): { Color3 } return { t.rune:Lerp(rgb(150, 30, 30), if t.air == "ember" then 0.35 else 0.1), t.rune, t.rune:Lerp(Color3.new(1, 1, 1), 0.65) } end
local flames: { { cols: { { Frame } } } } = {}
local function flame(bowl: BasePart)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(4.2, 5) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.Adornee = bowl bb.Parent = bowl
	local cols = {}
	local n = #FLAME
	for i = 1, n do
		local layers = {}
		for k, c in flameColors(theme) do
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0 f.BackgroundColor3 = c f.AnchorPoint = Vector2.new(0, 1) f.ZIndex = k
			f.Position = UDim2.fromScale((i - 1) / n, 1)
			f.Parent = bb
			layers[k] = f
		end
		cols[i] = layers
	end
	table.insert(flames, { cols = cols })
end
local function drawFlames(now: number)
	for q, fl in flames do
		for i, layers in fl.cols do
			local wob = 0.78 + 0.14 * math.sin(now * 8 + i * 1.9 + q) + 0.12 * math.sin(now * 13.7 + i * 3.1 + q * 2)
			for k, f in layers do
				local h = math.max(0, FLAME[i] * wob * (1.18 - k * 0.3) - (if k == 3 and (i < 3 or i > 5) then 1 else 0))
				f.Size = UDim2.fromScale(1 / 7 + 0.004, math.floor(h * 10 + 0.5) / 10)
			end
		end
	end
end

-- ===== partículas do ar =====
local function emitter(parent: BasePart, props: { [string]: any }, rate: number)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do (e :: any)[k] = v end
	rate *= air
	e.Rate = rate
	e.Parent = parent
	table.insert(emitters, { e = e, rate = rate })
end
local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.75, 0.3), NumberSequenceKeypoint.new(1, 1) })
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local AIR: { [string]: (BasePart) -> () } = {
	ember = function(p) emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(255, 190, 90), rgb(255, 90, 50)), Size = NumberSequence.new(0.5, 0.1), Transparency = FADE, Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(0.8, 1.2, 0), LightEmission = 1 }, 14) end,
	mist = function(p)
		emitter(p, { Texture = SMOKE, Color = ColorSequence.new(rgb(226, 244, 255)), Size = NumberSequence.new(7, 12), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.2, 0.8), Acceleration = Vector3.new(0.5, 0, 0) }, 3)
		emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(210, 246, 255)), Size = NumberSequence.new(0.4), Transparency = FADE, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0, 0.6), LightEmission = 0.8 }, 10)
	end,
	spark = function(p) emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(255, 244, 150), rgb(170, 220, 255)), Size = NumberSequence.new(0.7, 0.1), Transparency = FADE, Lifetime = NumberRange.new(0.4, 1.2), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(60, 60), LightEmission = 1 }, 12) end,
	gale = function(p) emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(240, 252, 255), rgb(170, 250, 224)), Size = NumberSequence.new(0.45), Transparency = FADE, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(16, 0.4, 0), LightEmission = 0.6 }, 16) end,
	leaf = function(p) emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(196, 226, 124), rgb(240, 214, 120)), Size = NumberSequence.new(0.5), Transparency = FADE, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(5, -0.3, 0), RotSpeed = NumberRange.new(-140, 140), Rotation = NumberRange.new(0, 360) }, 12) end,
	dust = function(p) emitter(p, { Texture = SPARK, Color = ColorSequence.new(rgb(255, 224, 170)), Size = NumberSequence.new(0.35), Transparency = FADE, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.2, 1), Acceleration = Vector3.new(0.3, -0.15, 0), LightEmission = 0.6 }, 12) end,
}

-- o covil tem fundo próprio (abismo, lava): o chão geral do mapa some só nesta tela enquanto a luta dura
local function hideBase(on: boolean)
	local b = workspace:FindFirstChild("Baseplate")
	if b and b:IsA("BasePart") then b.LocalTransparencyModifier = if on then 1 else 0 end
end

function S.destroy()
	hideBase(false)
	if conn then conn:Disconnect() conn = nil end
	if folder then folder:Destroy() folder = nil end
	if tint then tint:Destroy() tint = nil end
	table.clear(sway) table.clear(runes) table.clear(debris) table.clear(emitters) table.clear(lights) table.clear(flames)
	stage = 1 lift = 0
	dom = nil
	table.clear(slabs)
	inWell = false
	Well.stop()
end

-- o ar e a cor da tela, conforme a fase do Chefe e o Domínio aberto
local function mood(secs: number)
	for _, e in emitters do e.e.Rate = e.rate * (1 + (stage - 1) * 0.8) * (if dom and not e.dom then 0.25 else 1) end
	if not tint then return end
	local c = theme.tint:Lerp(theme.rune, 0.1 * (stage - 1))
	if dom then c = c:Lerp(dom.theme.tint, 0.7) end
	TweenService:Create(tint, TweenInfo.new(secs), { TintColor = c, Contrast = 0.06 * (stage - 1), Saturation = 0.05 * (stage - 1) + (if dom then 0.08 else 0) }):Play()
end
-- a cor do fogo dos braseiros segue o Domínio
local function fireColor(t: Theme)
	local cs = flameColors(t)
	for _, fl in flames do for _, layers in fl.cols do for k, f in layers do f.BackgroundColor3 = cs[k] end end end
	for _, l in lights do l.Color = t.rune end
end
local SINK = Vector3.new(0, 9, 0)
local function closeDomain()
	local d = dom
	if not d then return end
	dom = nil
	for i = #sway, 1, -1 do if sway[i].dom then table.remove(sway, i) end end
	for i = #emitters, 1, -1 do if emitters[i].dom then emitters[i].e.Enabled = false table.remove(emitters, i) end end
	-- tudo afunda de volta no chão
	for _, p in d.folder:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame - SINK }):Play() end
	end
	task.delay(2, function() d.folder:Destroy() end)
end
-- Domínio: a arena vira a casa da carta (manchas no chão, coisas que brotam, ar e luz). nil fecha. Pode ser chamado a cada estado da luta
function S.domain(el: string?)
	local home = folder
	if not home or (if dom then dom.el else nil) == el then return end
	closeDomain()
	local t = if el then THEMES[el] else nil
	if not el or not t then fireColor(theme) mood(0.6) return end
	local f = Instance.new("Folder")
	f.Name = "Dominio" f.Parent = home
	dom = { el = el, theme = t, folder = f }
	local mine = dom
	local before, nSway, nEmit = theme, #sway, #emitters
	folder, theme = f, t
	local rng = Random.new(#el * 97 + 11)
	local n0 = rng:NextNumber(0, 60)
	local cells: { { p: BasePart, d: number } } = {}
	local function cell(p: BasePart)
		table.insert(cells, { p = p, d = (p.Position - origin - Vector3.new(-10, 0, 0)).Magnitude })
		p.CFrame -= Vector3.new(0, 0.5, 0) -- começa escondida dentro da lajota
	end
	-- manchas que se espalham a partir de quem abriu; as runas ficam livres
	local function mask(x: number, z: number): number?
		local d = math.sqrt(x * x + z * z)
		if d > 25.2 or math.abs(d - 18.6) < 1.3 or math.abs(math.abs(x) / 9 + math.abs(z) / 12 - 1) < 0.13 then return nil end
		return math.noise(x * 0.11 + n0, z * 0.13, 7) + math.noise(x * 0.33, z * 0.33, n0) * 0.55
	end
	local c1, c2 = t.patch, shade(t.ground, 0.06)
	paint(origin, -26, -26, 26, 26, 2, 1.43, 0.3, function(x, z)
		local n = mask(x, z)
		return if not n then nil elseif n > 0.16 then c1 elseif n > -0.12 then c2 else nil
	end, nil, cell)
	paint(origin, -26, -26, 26, 26, 1, 1.5, 0.3, function(x, z)
		local n = mask(x, z)
		return if n and n > -0.1 and math.noise(x * 0.9, z * 0.9, n0 + 9) > 0.42 then t.rune else nil
	end, { Material = Enum.Material.Neon }, cell)
	local n = #f:GetChildren()
	-- coisas daquele lugar brotam atrás da plataforma
	local make = PROPS[t.prop]
	local many = if air < 1 then 3 else 6
	for i = 0, many - 1 do
		local a = math.rad(214 + i * (112 / (many - 1)))
		make(rng, origin + Vector3.new(math.cos(a) * 37, -0.2, math.sin(a) * 32), rng:NextNumber(0.5, 0.66))
	end
	local source = part("Block", Vector3.new(54, 1, 30), CFrame.new(origin + Vector3.new(0, if t.air == "ember" then 1.5 else 8, -4)), Color3.new(1, 1, 1), { Transparency = 1 })
	AIR[t.air](source)
	folder, theme = home, before
	for i = nEmit + 1, #emitters do emitters[i].dom = true end
	-- quem balança só começa a balançar depois de brotar
	local later = {}
	for i = #sway, nSway + 1, -1 do later[#later + 1] = sway[i] sway[i] = nil end
	for i, p in f:GetChildren() do
		if i > n and p ~= source and p:IsA("BasePart") then
			local cf = p.CFrame
			p.CFrame = cf - SINK
			TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12 + rng:NextNumber(0, 0.2)), { CFrame = cf }):Play()
		end
	end
	fireColor(t)
	mood(0.6)
	table.sort(cells, function(x, y) return x.d < y.d end)
	task.spawn(function()
		local k = 1
		for step = 1, 14 do
			while cells[k] and cells[k].d <= step * 2.8 do cells[k].p.CFrame += Vector3.new(0, 0.5, 0) k += 1 end
			task.wait(0.035)
			if dom ~= mine then return end
		end
		while cells[k] do cells[k].p.CFrame += Vector3.new(0, 0.5, 0) k += 1 end
		task.wait(0.4)
		if dom ~= mine then return end
		for _, s in later do s.dom = true table.insert(sway, s) end
	end)
end

local function slabColor(t: Theme, k: string): Color3 return if k == "slab" then t.stone elseif k == "slab2" then shade(t.stone, 0.07) elseif k == "rim" then shade(t.stone2, -0.08) else t.stone2 end
-- lair: espécie do Chefe, quando ele tem covil próprio · well: o andar, quando a luta é no Poço (Lib/WellArena)
function S.build(center: Vector3, element: string, isBoss: boolean, seedText: string, lair: string?, calm: boolean?, low: boolean?, well: number?)
	S.destroy()
	air = if low then 0.4 else 1
	inWell = well ~= nil
	local own = inWell or lair ~= nil and Boss.has(lair)
	theme = if well then Well.theme(Well.stageOf(well)) elseif own then Boss.THEMES[lair :: string] else THEMES[element] or THEMES.Wind
	origin = center
	local seed = 7
	for i = 1, #seedText do seed = (seed * 31 + seedText:byte(i)) % 2147483 end
	local rng = Random.new(seed)
	local f = Instance.new("Folder") f.Name = "ArenaScene" f.Parent = workspace
	folder = f
	local at = function(x: number, y: number, z: number): Vector3 return center + Vector3.new(x, y, z) end

	local tick: ((number, number, number) -> ())? = nil
	local horizon: ((number, number) -> ())? = nil
	if own then
		hideBase(true)
		tick = if well then Well.build({ part = part, paint = paint, shade = shade, vary = vary, swing = swing, at = at, rng = rng, calm = calm, low = low, move = move, folder = f, forget = function(o: Instance) for i = #sway, 1, -1 do if sway[i].part:IsDescendantOf(o) then table.remove(sway, i) end end end }, well)
			else Boss.build(lair :: string, { part = part, paint = paint, shade = shade, vary = vary, swing = swing, at = at, rng = rng, emitter = emitter, SMOKE = SMOKE, SPARK = SPARK, calm = calm, move = move })
	else
	-- chão do ambiente em manchas de pixel
	part("Block", Vector3.new(460, 1, 300), CFrame.new(at(0, -0.44, -60)), theme.ground, { Material = Enum.Material.Plaster })
	local n0 = rng:NextNumber(0, 60)
	local pa, pb = theme.patch, shade(theme.ground, -0.1)
	paint(center, -120, -84, 120, 30, 6, 0.12, 0.2, function(x, z)
		if x * x + z * z < 26 * 26 then return nil end
		local n = math.noise(x * 0.05 + n0, z * 0.06, 3) + math.noise(x * 0.16, z * 0.16, n0) * 0.5
		return if n > 0.26 then pa elseif n < -0.3 then pb else nil
	end)
	end
	-- plataforma de lajotas, com a borda em degrau
	local slab, slab2, rim = theme.stone, shade(theme.stone, 0.07), shade(theme.stone2, -0.08)
	local function keep(p: BasePart) if well then table.insert(slabs, { p = p, k = if p.Color == slab then "slab" elseif p.Color == slab2 then "slab2" elseif p.Color == rim then "rim" else "edge" }) end end
	paint(center, -30, -30, 30, 30, 2, 0.72, 0.9, function(x, z) return if x * x + z * z < 29.4 * 29.4 then rim else nil end, nil, keep)
	paint(center, -28, -28, 28, 28, 2, 1.33, 0.7, function(x, z)
		local d = math.sqrt(x * x + z * z)
		if d > 27 then return nil end
		if d > 25 or (d > 20.6 and d < 22.2) then return theme.stone2 end
		return if (math.floor(x / 4) + math.floor(z / 4)) % 2 == 0 then slab else slab2
	end, { CanQuery = true }, keep)
	for i = 1, 14 do -- pedras soltas na beira
		local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local h = 1.2 + rng:NextNumber(0, 1.2)
		part("Block", Vector3.new(rng:NextNumber(2, 4), h, 2.2), CFrame.new(at(math.cos(a) * 29.6, h / 2, math.sin(a) * 29.6)) * CFrame.Angles(0, rng:NextInteger(-1, 1) * 0.2, 0), vary(rng, theme.stone2, 0.05), { CastShadow = true })
		if well then table.insert(slabs, { p = f:GetChildren()[#f:GetChildren()] :: BasePart, k = "edge" }) end
	end
	-- runas acesas: anel e losango de carta, desenhados em pixel
	local function rune(p: BasePart) table.insert(runes, p) end
	paint(center, -20, -20, 20, 20, 0.8, 1.4, 0.1, function(x, z)
		local d = math.sqrt(x * x + z * z)
		if math.abs(d - 18.6) < 0.46 and math.abs(math.abs(math.deg(math.atan2(z, x))) % 45 - 22.5) < 17 then return theme.rune end
		return if math.abs(math.abs(x) / 9 + math.abs(z) / 12 - 1) < 0.06 and math.abs(x) > 0.8 and math.abs(z) > 0.8 then theme.rune else nil
	end, { Material = Enum.Material.Neon }, rune)

	if not own then
	-- camada 1: peças grandes logo atrás e nas pontas
	local make = PROPS[theme.prop]
	for i = 0, 8 do
		if i == 4 then continue end -- bem no meio fica o vão por onde se vê o horizonte
		local a = math.rad(196 + i * 18.5)
		local r = 40 + rng:NextNumber(0, 9)
		make(rng, at(math.cos(a) * r * 1.25, -0.2, math.sin(a) * r), rng:NextNumber(0.95, 1.35))
	end
	-- atrás delas, o horizonte deste elemento (ArenaHorizon): cada um com o seu desenho e o que se mexe nele
	horizon = Horizon.build(if Horizon.has(element) then element else "Wind", { part = part, shade = shade, vary = vary, swing = swing, at = at, rng = rng, move = move, calm = calm, low = low })
	end
	-- braseiros dos dois lados: luz viva no rosto de quem luta
	for _, x in { -27, 27 } do
		local top = at(x, 5.2, -10)
		part("Block", Vector3.new(1.3, 5, 1.3), CFrame.new(at(x, 2.5, -10)), theme.stone2, { CastShadow = true })
		part("Block", Vector3.new(2.2, 1, 2.2), CFrame.new(at(x, 1.2, -10)), shade(theme.stone2, -0.1))
		local bowl = part("Block", Vector3.new(3, 0.9, 3), CFrame.new(top), theme.stone)
		flame(bowl)
		local l = Instance.new("PointLight") l.Color = theme.rune l.Range = 30 l.Brightness = 1.6 l.Parent = bowl
		table.insert(lights, l)
	end
	-- arena de Boss: pedras soltas que sobem a cada fase
	if isBoss then
		for i = 1, 10 do
			local a = math.rad(188 + i * 15.5)
			local r = 30 + (i % 3) * 3
			local s = rng:NextNumber(1.6, 3.4)
			local base = at(math.cos(a) * r, 0.6, math.sin(a) * r)
			table.insert(debris, { part = part("Block", Vector3.new(s * 1.3, s, s), CFrame.new(base) * CFrame.Angles(i, i * 2, i * 3), vary(rng, theme.stone2, 0.05), { Material = Enum.Material.Plaster, CastShadow = true }), base = base, phase = i })
		end
	end
	local air = part("Block", Vector3.new(80, 1, 40), CFrame.new(at(0, if theme.air == "ember" then 1 else 9, -14)), Color3.new(1, 1, 1), { Transparency = 1 })
	AIR[theme.air](air)
	local t = Instance.new("ColorCorrectionEffect") t.Name = "ArenaTint" t.TintColor = theme.tint t.Parent = Lighting
	tint = t

	local t0, lastFlame, lastRune, lastFar = os.clock(), 0, 0, -1
	local farStep = if low then 0.12 else 0.05 -- o fundo anda em passos: ninguém nota e o celular respira
	conn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock() - t0
		table.clear(movers) table.clear(moves)
		for _, s in sway do move(s.part, s.base + Vector3.new(math.sin(now * (0.8 + stage * 0.25) + s.phase) * s.amp * (0.7 + stage * 0.3), 0, 0)) end
		-- as runas respiram; na última fase do Boss, mais forte e mais depressa (sempre abaixo de 3 vezes por segundo)
		local k = 0.5 + 0.5 * math.sin(now * (1.2 + stage * 0.9))
		local lit = if dom then dom.theme else theme
		local col = lit.rune:Lerp(lit.stone2, 0.55 - 0.35 * k)
		if now - lastRune > 0.07 then lastRune = now for _, p in runes do p.Color = col end end
		if tick then tick(now, dt, stage) end
		if horizon and now - lastFar >= farStep then lastFar = now horizon(now, stage) end
		if now - lastFlame > 0.09 then lastFlame = now drawFlames(now) end
		for _, l in lights do l.Brightness = 1.4 + 0.35 * math.sin(now * 7 + l.Range) * math.sin(now * 3.1) end
		if #debris > 0 then
			lift += ((stage - 1) * 5.5 - lift) * (1 - math.exp(-2.2 * dt))
			for _, d in debris do
				move(d.part, CFrame.new(d.base + Vector3.new(0, lift * (0.7 + (d.phase % 4) * 0.2) + (if lift > 0.3 then math.sin(now * 1.3 + d.phase) * 0.6 else 0), 0)) * CFrame.Angles(d.phase + now * 0.12 * (stage - 1), d.phase * 2 + now * 0.2 * (stage - 1), d.phase))
			end
		end
		if #movers > 0 then workspace:BulkMoveTo(movers, moves, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end

-- fase do Boss: 1, 2 ou 3. Mais partículas, runas mais quentes, pedras no ar e tela um pouco mais carregada.
function S.setStage(n: number)
	if not folder or n == stage then return end
	stage = n
	mood(1.2)
end
function S.stage(): number return stage end

-- ===== Poço: a mesma arena de um andar para o outro =====
function S.well(center: Vector3?): boolean return inWell and folder ~= nil and (center == nil or (center - origin).Magnitude < 1) end
-- o andar n: o céu encolhe; se o lugar mudou, a arena inteira troca de cor diante dos olhos. Devolve true quando trocou
function S.wellAt(n: number): boolean
	local home = folder
	if not inWell or not home then return false end
	Well.depth(n)
	local i = Well.stageOf(n)
	if not Well.place(i) then return false end
	theme = Well.theme(i)
	for k, q in slabs do TweenService:Create(q.p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (k % 9) * 0.05), { Color = slabColor(theme, q.k) }):Play() end
	fireColor(theme)
	-- o ar também é outro
	for q = #emitters, 1, -1 do local e = emitters[q] if not e.dom then e.e.Enabled = false table.remove(emitters, q) end end
	AIR[theme.air](part("Block", Vector3.new(80, 1, 40), CFrame.new(origin + Vector3.new(0, if theme.air == "ember" then 1 else 9, -14)), Color3.new(1, 1, 1), { Transparency = 1 }))
	mood(0.8)
	return true
end
return S
