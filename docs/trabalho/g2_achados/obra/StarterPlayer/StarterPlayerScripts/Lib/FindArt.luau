--!strict
-- O desenho dos Achados em blocos: baú (um jeito para cada fecho), pedra do nome e luneta. Só monta e posiciona; quem dá vida é o FindsController.
-- Toda peça é só desta tela: presa, sem colisão, sem sombra. Cada tipo se reconhece de longe pela forma, não só pela cor.
local RS = game:GetService("ReplicatedStorage")
local Fire = require(script.Parent.PixelFlame)
local R = require(RS.Shared.Logic.FindRules)
local Text = require(RS.Shared.Configs.Text)
local A = {}
local rgb = Color3.fromRGB
local WOOD, WOOD2, DARK = rgb(150, 98, 60), rgb(176, 120, 74), rgb(34, 24, 32)
local IRON, GOLD, LEAF = rgb(84, 84, 104), rgb(246, 196, 84), rgb(104, 166, 88)
A.GOLD = GOLD
A.VIOLET = rgb(196, 150, 255)
A.OPEN = 108 -- graus da tampa aberta

type Bit = { p: BasePart, off: CFrame, lid: boolean, tag: string? }
export type Piece = {
	model: Model, root: BasePart, base: CFrame, bits: { Bit }, hinge: CFrame, open: number, labels: { TextLabel }, flame: Instance?, lit: PointLight?,
}
type Opt = { lid: boolean?, neon: boolean?, rot: CFrame?, tag: string? }

function A.part(size: Vector3, color: Color3, neon: boolean?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Size = size p.Color = color
	return p
end
local function add(k: Piece, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, o: Opt?): BasePart
	local q = o or {} :: Opt
	local p = A.part(Vector3.new(sx, sy, sz), color, q.neon)
	local off = CFrame.new(x, y, z) * (q.rot or CFrame.identity)
	p.CFrame = k.base * off
	p.Parent = k.model
	table.insert(k.bits, { p = p, off = off, lid = q.lid == true, tag = q.tag })
	return p
end
-- põe todas as peças no lugar: open = graus da tampa; shift = tremida, pulo ou aperto do corpo inteiro
function A.pose(k: Piece, open: number, shift: CFrame?)
	k.open = open
	local at = k.base * (shift or CFrame.identity)
	local lid = at * k.hinge * CFrame.Angles(-math.rad(open), 0, 0) * k.hinge:Inverse()
	local parts, cfs = {}, {}
	for i, b in k.bits do parts[i] = b.p cfs[i] = (if b.lid then lid else at) * b.off end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- mostra ou esconde as peças com esta etiqueta (olho aberto ou fechado, raiz, brasa...)
function A.show(k: Piece, tag: string, on: boolean)
	for _, b in k.bits do if b.tag == tag then b.p.Transparency = if on then 0 else 1 end end
end
local function new(name: string, pos: Vector3, yaw: number): Piece
	local m = Instance.new("Model")
	m.Name = name
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	local root = A.part(Vector3.one, GOLD)
	root.Name = "Root" root.Transparency = 1 root.Position = pos + Vector3.new(0, 1.4, 0) root.Parent = m
	return { model = m, root = root, base = base, bits = {}, hinge = CFrame.new(0, 1.2, -0.85), open = 0, labels = {}, flame = nil, lit = nil }
end

-- ===== baú =====
local function box(k: Piece, wood: Color3, wood2: Color3, metal: Color3)
	add(k, 0, 0.62, 0, 2.6, 1.16, 1.7, wood)
	add(k, 0, 0.12, 0, 2.72, 0.24, 1.82, DARK)
	add(k, 0, 1.17, 0, 2.24, 0.1, 1.36, DARK, { tag = "hole" })
	for _, x in { -0.86, 0.86 } do add(k, x, 0.62, 0, 0.3, 1.2, 1.8, metal) end
	add(k, 0, 1.42, 0, 2.7, 0.44, 1.8, wood2, { lid = true })
	add(k, 0, 1.76, 0, 2.3, 0.3, 1.36, wood2:Lerp(Color3.new(1, 1, 1), 0.12), { lid = true })
	for _, x in { -0.86, 0.86 } do add(k, x, 1.58, 0, 0.32, 0.72, 1.86, metal, { lid = true }) end
end
local function lock(k: Piece, color: Color3, neon: boolean?, tag: string?)
	add(k, 0, 1.22, 0.96, 0.6, 0.62, 0.16, color, { lid = true, neon = neon, tag = tag })
	add(k, 0, 1.16, 1.06, 0.16, 0.26, 0.06, DARK, { lid = true })
end
local function eyes(k: Piece, y: number, z: number, gap: number, lid: boolean)
	for _, x in { -gap, gap } do
		add(k, x, y, z, 0.52, 0.5, 0.1, rgb(255, 232, 140), { lid = lid, neon = true, tag = "awake" })
		add(k, x, y - 0.02, z + 0.07, 0.2, 0.3, 0.06, DARK, { lid = lid, tag = "awake" })
		add(k, x, y - 0.1, z, 0.56, 0.12, 0.1, DARK, { lid = lid, tag = "asleep" })
	end
end
local builders: { [string]: (Piece) -> () } = {}
function builders.plain(k)
	box(k, WOOD, WOOD2, IRON) lock(k, GOLD)
end
-- gorro de dormir: um degrau atrás do outro, tombando para o lado, com pompom
function builders.guard(k)
	box(k, rgb(112, 92, 128), rgb(136, 112, 156), IRON) lock(k, GOLD)
	local cap = rgb(92, 128, 214)
	add(k, 0, 2.06, 0, 1.9, 0.34, 1.3, rgb(244, 240, 250), { lid = true })
	add(k, 0.1, 2.46, 0, 1.5, 0.5, 1, cap, { lid = true })
	add(k, 0.4, 2.88, 0, 1, 0.42, 0.7, cap:Lerp(Color3.new(1, 1, 1), 0.2), { lid = true })
	add(k, 0.95, 3.02, 0, 0.7, 0.34, 0.5, cap, { lid = true })
	add(k, 1.45, 2.78, 0, 0.5, 0.5, 0.5, rgb(255, 250, 240), { lid = true })
end
-- lua em pé na tampa, e um rosto que só abre os olhos à noite
function builders.night(k)
	box(k, rgb(58, 62, 108), rgb(74, 80, 136), rgb(150, 156, 196)) eyes(k, 0.72, 0.9, 0.5, false)
	local moon = rgb(250, 236, 176)
	for _, q in { { 0.25, 2.1, 0.9 }, { -0.22, 2.42, 0.6 }, { -0.42, 2.84, 0.5 }, { -0.22, 3.26, 0.6 }, { 0.25, 3.58, 0.9 } } do
		add(k, q[1], q[2], 0, q[3], 0.44, 0.4, moon, { lid = true, neon = true, tag = "glow" })
	end
end
-- sapo: olhos em cima da cabeça, pés para os lados e a boca que é a própria tampa
function builders.rain(k)
	local g, g2 = rgb(96, 174, 92), rgb(126, 202, 104)
	add(k, 0, 0.56, 0, 3, 1.1, 2, g) add(k, 0, 0.5, 0.98, 2.2, 0.8, 0.14, rgb(224, 236, 170))
	add(k, 0, 1.14, 0.1, 2.6, 0.12, 1.7, rgb(206, 92, 104)) add(k, 0, 1.24, 0.5, 1, 0.14, 1.1, rgb(244, 142, 150), { tag = "tongue" })
	add(k, 0, 1.44, 0, 3.1, 0.5, 2.1, g2, { lid = true }) add(k, 0, 1.78, -0.1, 2.5, 0.26, 1.6, g2:Lerp(Color3.new(1, 1, 1), 0.14), { lid = true })
	for _, x in { -0.95, 0.95 } do
		add(k, x, 2.1, 0.3, 0.86, 0.8, 0.8, g2, { lid = true })
		add(k, x, 2.14, 0.72, 0.6, 0.52, 0.1, rgb(255, 248, 214), { lid = true, neon = true, tag = "awake" }) add(k, x, 2.12, 0.79, 0.22, 0.36, 0.06, DARK, { lid = true, tag = "awake" })
		add(k, x, 2.02, 0.72, 0.64, 0.12, 0.1, DARK, { lid = true, tag = "asleep" })
		add(k, x * 1.75, 0.2, 0.5, 0.9, 0.36, 1.5, g:Lerp(DARK, 0.15))
	end
end
-- fecho em brasa: chifres de ferro, rachaduras acesas e fogo de verdade no fecho
function builders.Water(k)
	local hot = rgb(255, 122, 44)
	box(k, rgb(86, 58, 60), rgb(104, 70, 68), rgb(56, 52, 66)) lock(k, hot, true, "hot")
	for _, x in { -1.2, 1.2 } do add(k, x, 2.06, 0, 0.4, 0.7, 0.4, rgb(56, 52, 66), { lid = true }) add(k, x * 1.16, 2.56, 0, 0.26, 0.5, 0.26, hot, { lid = true, neon = true, tag = "hot" }) end
	for _, q in { { -0.4, 0.5, 0.7, 0.3 }, { 0.45, 0.72, 0.6, -0.4 }, { 0.2, 0.34, 0.5, 0.2 } } do add(k, q[1], q[2], 0.87, q[3], 0.1, 0.06, hot, { neon = true, rot = CFrame.Angles(0, 0, q[4]), tag = "hot" }) end
	local seat = add(k, 0, 1.3, 1.1, 0.3, 0.3, 0.3, hot, { lid = true, neon = true, tag = "hot" })
	k.flame = Fire.attach(seat, 1.5, 1.9, -0.1, Fire.WARM)
end
-- raízes: três braços que abraçam o baú, com folhas e um brotinho curioso em cima
function builders.Fire(k)
	box(k, WOOD, WOOD2, rgb(110, 122, 92)) lock(k, GOLD)
	local r = rgb(108, 82, 58)
	for i, q in { { -0.95, -0.24 }, { 0, 0.16 }, { 0.98, 0.3 } } do
		local lean = CFrame.Angles(0, 0, q[2])
		add(k, q[1], 1.05, 1.06, 0.42, 2.3, 0.4, r:Lerp(DARK, i * 0.08), { rot = lean, tag = "root" })
		add(k, q[1], 2.1, 0, 0.46, 0.4, 2.3, r:Lerp(DARK, i * 0.06), { rot = lean, tag = "root" })
		add(k, q[1] * 1.3, 0.2, 1.4, 0.7, 0.4, 0.9, r, { tag = "root" })
	end
	add(k, -0.5, 1.5, 1.24, 0.8, 0.44, 0.2, LEAF, { rot = CFrame.Angles(0, 0, 0.5), tag = "root" }) add(k, 0.62, 0.8, 1.26, 0.7, 0.4, 0.2, LEAF, { rot = CFrame.Angles(0, 0, -0.6), tag = "root" })
	add(k, 0, 2.6, 0, 0.18, 0.8, 0.18, LEAF, { tag = "root" }) for _, x in { -0.34, 0.34 } do add(k, x, 3.02, 0, 0.66, 0.22, 0.4, LEAF:Lerp(Color3.new(1, 1, 1), 0.2), { rot = CFrame.Angles(0, 0, x), tag = "root" }) end
end
-- como o baú está agora: aberto e vazio, ou fechado. awake = de olho aberto (é hora dele)
function A.dress(k: Piece, lockKind: string?, taken: boolean, awake: boolean)
	A.show(k, "awake", awake and not taken) A.show(k, "asleep", not awake or taken)
	A.show(k, "tongue", taken or awake)
	A.show(k, "root", not taken)
	for _, b in k.bits do
		if b.tag == "hot" then b.p.Material = if taken then Enum.Material.SmoothPlastic else Enum.Material.Neon b.p.Color = if taken then rgb(64, 54, 60) else rgb(255, 122, 44)
		elseif b.tag == "glow" then b.p.Material = if awake then Enum.Material.Neon else Enum.Material.SmoothPlastic end
	end
	if k.flame and taken then k.flame:Destroy() k.flame = nil end
	A.pose(k, if taken then A.OPEN elseif lockKind == "rain" and awake then 34 else 0)
end
function A.chest(pos: Vector3, yaw: number, lockKind: string?): Piece
	local k = new("Chest", pos, yaw)
	builders[lockKind or "plain"](k)
	return k
end

-- ===== pedra do nome =====
-- uma lápide seria triste: é uma placa de jardim, torta, com musgo e um toco de vela que acende quando o nome volta
function A.stone(pos: Vector3, yaw: number): Piece
	local k = new("Stone", pos, yaw)
	local st = rgb(156, 152, 170)
	local tilt = CFrame.Angles(-0.12, 0, 0.03)
	add(k, 0, 0.2, 0, 3.1, 0.44, 1.3, st:Lerp(DARK, 0.25))
	local face = add(k, 0, 1.24, 0, 2.7, 1.8, 0.5, st, { rot = tilt })
	add(k, 0, 2.24, 0.1, 2.1, 0.34, 0.46, st:Lerp(Color3.new(1, 1, 1), 0.14), { rot = tilt })
	add(k, -1.1, 0.5, 0.5, 0.8, 0.34, 0.5, LEAF:Lerp(DARK, 0.2)) add(k, 1, 2.14, 0.16, 0.8, 0.22, 0.6, LEAF)
	add(k, 1.25, 0.72, 0.46, 0.3, 0.6, 0.3, rgb(244, 232, 206)) add(k, 1.25, 1.1, 0.46, 0.09, 0.2, 0.09, DARK)
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = f g.PixelsPerStud = 40 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 80 g.LightInfluence = 0.2 g.Parent = face
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.92, 0.66) l.Position = UDim2.fromScale(0.04, 0.17) l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = rgb(88, 84, 104) l.TextStrokeColor3 = DARK l.TextStrokeTransparency = 1
		l.Parent = g
		table.insert(k.labels, l)
	end
	return k
end
-- shown = quantas letras já voltaram; warm = o nome voltou inteiro e está aceso
function A.write(k: Piece, name: any, shown: number, warm: boolean)
	for _, l in k.labels do
		l.Text = if warm then Text.pick(name) else R.fade(Text.pick(name), shown)
		l.TextColor3 = if warm then rgb(255, 232, 150) elseif shown > 0 then rgb(206, 180, 255) else rgb(88, 84, 104)
		l.TextStrokeTransparency = if warm or shown > 0 then 0.1 else 1
	end
	if warm and not k.flame then
		local wick = k.bits[#k.bits].p
		k.flame = Fire.attach(wick, 0.7, 1, -0.05, Fire.WARM)
		local l = Instance.new("PointLight") l.Color = Fire.WARM[2] l.Range = 9 l.Brightness = 0.8 l.Parent = wick
		k.lit = l
	end
end

-- ===== luneta =====
function A.scope(pos: Vector3, yaw: number): Piece
	local k = new("Scope", pos, yaw)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.5
		add(k, math.cos(a) * 0.55, 1.1, math.sin(a) * 0.55, 0.22, 2.4, 0.22, WOOD, { rot = CFrame.Angles(math.sin(a) * 0.42, 0, -math.cos(a) * 0.42) })
	end
	add(k, 0, 2.2, 0, 0.6, 0.3, 0.6, IRON)
	local up = CFrame.Angles(-0.2, 0, 0)
	for i, q in { { -0.95, 0.46 }, { -0.1, 0.58 }, { 0.9, 0.74 } } do add(k, 0, 2.6 + q[1] * 0.2, q[1], q[2], q[2], 1.1, if i % 2 == 0 then WOOD2 else GOLD, { rot = up }) end
	add(k, 0, 2.92, 1.52, 0.6, 0.6, 0.12, rgb(150, 220, 255), { rot = up, neon = true })
	add(k, 0.7, 2.3, 0, 0.12, 1.3, 0.12, WOOD, {}) add(k, 1.1, 2.75, 0, 0.8, 0.5, 0.08, rgb(232, 104, 96)) -- bandeirinha: dá para ver do pé do morro
	return k
end
return A
