--!strict
-- As peças dos dez passos da Jornada (Controllers/StepWorld dá vida a elas) e a tabela das quatro notas: forma, cor e tom são sempre os mesmos
-- nas pedras da Toca, nas pedras de vento, nos cataventos e na tela (StepView). Toda peça é só desta tela: presa, sem colisão, sem sombra.
local Find = require(script.Parent.FindArt)
local Fire = require(script.Parent.PixelFlame)
local A = {}
local rgb = Color3.fromRGB
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local INK, STONE, WOOD, WOOD2, IRON = rgb(34, 24, 32), rgb(120, 114, 128), rgb(122, 82, 58), rgb(84, 56, 48), rgb(74, 74, 92)
local CREAM, ROOT, LEAF = rgb(250, 240, 214), rgb(112, 84, 62), rgb(104, 166, 88)
local WHITE = Color3.new(1, 1, 1)
export type Note = { shape: string, color: Color3, midi: number }

-- ===== as quatro notas, na ordem de Configs/Steps =====
A.Stones = {
	{ shape = "circle", color = rgb(255, 112, 98), midi = 72 }, -- dó, vermelho-coral
	{ shape = "triangle", color = rgb(255, 206, 74), midi = 76 }, -- mi, amarelo-ouro
	{ shape = "square", color = rgb(92, 150, 255), midi = 79 }, -- sol, azul
	{ shape = "diamond", color = rgb(72, 224, 196), midi = 74 }, -- ré, verde-água
} :: { Note }
A.Rise = { 72, 74, 76, 79, 81 } -- as cinco tochas, subindo
-- tom para Sfx.play("note", 0, volume, tom): 919 é a nota de verdade da gravação (medida em Controllers/Music)
function A.tone(midi: number): number return 440 * 2 ^ ((midi - 69) / 12) / 919 end
-- onde o Nilo senta no galho da Árvore Velha (Server/Map/Landmarks)
A.Seat = V(173.1, 10.9, 10.5)

-- ===== conjunto de peças que se move junto =====
export type Kit = { model: Model, parts: { BasePart }, offs: { CFrame }, at: CFrame }
type Opt = { rot: CFrame?, neon: boolean?, alpha: number?, round: boolean?, name: string? }
function A.kit(parent: Instance, name: string, at: CFrame): Kit
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return { model = m, parts = {}, offs = {}, at = at }
end
function A.add(k: Kit, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, o: Opt?): BasePart
	local q = o or {} :: Opt
	local p = Find.part(V(sx, sy, sz), color, q.neon)
	if q.name then p.Name = q.name end
	if q.alpha then p.Transparency = q.alpha end
	if q.round then (p :: Part).Shape = Enum.PartType.Cylinder end -- deitado: a altura é o X
	local off = CF(x, y, z) * (q.rot or CFrame.identity)
	p.CFrame = k.at * off
	p.Parent = k.model
	table.insert(k.parts, p)
	table.insert(k.offs, off)
	return p
end
local add = A.add
function A.move(k: Kit, at: CFrame)
	k.at = at
	local cfs = {}
	for i, off in k.offs do cfs[i] = at * off end
	workspace:BulkMoveTo(k.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function A.fade(k: Kit, alpha: number) for _, p in k.parts do p.Transparency = alpha end end
function A.shade(c: Color3, d: number): Color3 return if d >= 0 then c:Lerp(WHITE, d) else c:Lerp(INK, -d) end
local shade = A.shade
function A.glow(p: BasePart, color: Color3, range: number, bright: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color l.Range = range l.Brightness = bright l.Parent = p
	return l
end
-- ponto sem desenho: prende balão, chama e sinal
function A.ghost(parent: Instance, name: string, pos: Vector3): BasePart
	local p = Find.part(Vector3.one, WHITE)
	p.Name = name p.Transparency = 1 p.Position = pos p.Parent = parent
	return p
end

-- ===== fuga: tocha da rua velha =====
-- a última peça é o carvão: apagado é cinza; aceso, é onde mora o fogo
function A.torch(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepTorch", at)
	add(k, 0, 0.3, 0, 1.7, 0.7, 1.7, STONE, { rot = ANG(0, 0.4, 0) })
	add(k, 0, 2.7, 0, 0.5, 4.6, 0.5, WOOD2)
	add(k, 0, 4.5, 0, 0.95, 0.4, 0.95, rgb(246, 200, 92))
	add(k, 0, 5.2, 0, 1.5, 1, 1.5, IRON)
	add(k, 0, 5.72, 0, 1.1, 0.24, 1.1, rgb(88, 84, 92), { name = "Coal" })
	return k
end
function A.lit(k: Kit): boolean return k.parts[5]:FindFirstChild("PixelFlame") ~= nil end
function A.light(k: Kit, colors: { Color3 })
	local coal = k.parts[5]
	if A.lit(k) then return end
	coal.Material = Enum.Material.Neon coal.Color = colors[2]
	Fire.attach(coal, 2.1, 3, 0, colors)
	A.glow(coal, colors[2], 24, 1.7)
end

-- ===== socorro: chaleira =====
function A.kettle(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepKettle", at)
	local c = rgb(214, 96, 84)
	add(k, 0, 0, 0, 1.6, 1.25, 1.2, c) add(k, 0, 0.76, 0, 1.15, 0.32, 0.95, shade(c, 0.25))
	add(k, 1.08, 0.2, 0, 0.9, 0.36, 0.38, shade(c, -0.2), { rot = ANG(0, 0, 0.6) })
	add(k, 0, 1.4, 0, 1.3, 0.22, 0.28, INK)
	return k
end

-- ===== fuga, o filme: martelo com a chama presa e bigorna =====
function A.hammer(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepHammer", at) -- o giro é na ponta do cabo
	add(k, 0, 3, 0, 0.7, 6.4, 0.7, WOOD2) add(k, 0, 6.6, 0, 4.4, 2.6, 2.6, shade(IRON, 0.12)) add(k, 0, 6.6, 0, 1.1, 2.9, 2.9, rgb(246, 200, 92), { name = "Core" })
	return k
end
function A.anvil(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepAnvil", at)
	add(k, 0, 0.9, 0, 2.4, 1.8, 1.8, shade(IRON, -0.2)) add(k, 0, 2.3, 0, 5, 1.1, 2.4, IRON) add(k, 0, 2.95, 0, 1.6, 0.3, 1.2, rgb(255, 140, 48), { neon = true, name = "Hot" })
	return k
end

-- ===== mapa: pedaço de papel =====
function A.paper(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepPaper", at)
	local page = rgb(238, 222, 186)
	add(k, 0, 0, 0, 2.5, 3, 0.1, page, { neon = true }) add(k, 0.82, -1.62, 0, 0.82, 0.55, 0.1, shade(page, -0.06), { neon = true }) -- rasgado embaixo
	add(k, -0.26, 0.6, 0, 1.5, 0.22, 0.2, rgb(120, 78, 64), { rot = ANG(0, 0, 0.3) }) -- os rabiscos aparecem dos dois lados
	add(k, 0.26, -0.06, 0, 1.2, 0.22, 0.2, rgb(120, 78, 64), { rot = ANG(0, 0, -0.5) })
	add(k, 0.46, -0.8, 0, 0.46, 0.46, 0.2, rgb(224, 78, 70), { rot = ANG(0, 0, 0.78) })
	return k
end
function A.leaf(parent: Instance, i: number): BasePart
	local p = Find.part(V(0.62, 0.1, 0.36), if i % 3 == 0 then rgb(232, 190, 92) else shade(LEAF, (i % 3) * 0.14))
	p.Name = "StepLeaf" p.Parent = parent
	return p
end
function A.streak(parent: Instance, len: number): BasePart
	local p = Find.part(V(0.16, 0.16, len), rgb(226, 246, 255), true)
	p.Name = "StepStreak" p.Transparency = 0.35 p.Parent = parent
	return p
end

-- ===== pedras de pisar: base escura e o desenho aceso por cima, os dois na mesma forma =====
export type Tile = { kit: Kit, i: number, face: { BasePart }, color: Color3, off: Color3, light: PointLight, at: CFrame }
local function slab(k: Kit, shape: string, s: number, y: number, h: number, color: Color3): { BasePart }
	if shape == "circle" then return { add(k, 0, y, 0, h, s * 2, s * 2, color, { rot = ANG(0, 0, math.pi / 2), round = true }) }
	elseif shape == "square" then return { add(k, 0, y, 0, s * 1.75, h, s * 1.75, color) }
	elseif shape == "diamond" then return { add(k, 0, y, 0, s * 1.6, h, s * 1.6, color, { rot = ANG(0, math.pi / 4, 0) }) } end
	local out = {} -- triângulo em degraus, com a ponta para longe da câmera
	for r = 0, 3 do table.insert(out, add(k, 0, y, s * (0.72 - r * 0.5), s * (2.1 - r * 0.56), h, s * 0.52, color)) end
	return out
end
function A.tile(parent: Instance, i: number, at: CFrame): Tile
	local n = A.Stones[i]
	local k = A.kit(parent, "StepTile" .. i, at)
	local off = n.color:Lerp(rgb(110, 104, 116), 0.5)
	slab(k, n.shape, 2.3, 0.02, 0.3, shade(STONE, -0.3))
	local face = slab(k, n.shape, 1.75, 0.16, 0.16, off)
	local l = A.glow(face[1], n.color, 14, 0)
	return { kit = k, i = i, face = face, color = n.color, off = off, light = l, at = at }
end
-- duas pegadas no meio da roda: é aqui que se começa
function A.feet(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepFeet", at)
	for _, s in { -1, 1 } do
		A.add(k, s * 0.62, 0.05, -0.28 - s * 0.22, 0.72, 0.1, 1.15, rgb(255, 226, 150), { neon = true })
		A.add(k, s * 0.58, 0.05, 0.72 - s * 0.22, 0.58, 0.1, 0.55, rgb(255, 226, 150), { neon = true })
	end
	return k
end
function A.glowTile(t: Tile, on: boolean, gray: boolean?)
	for _, p in t.face do
		p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = if gray then rgb(104, 100, 106) elseif on then t.color else t.off
	end
	t.light.Brightness = if on then 2.2 else 0
end
-- o desenho das quatro formas em quadradinhos, para um sinal no mundo ou na tela. Preenche o quadro todo
local ROWS: { [string]: { { number } } } = { -- { largura, altura } de cada faixa, de cima para baixo, em frações do quadro
	circle = { { 0.5, 0.14 }, { 0.8, 0.14 }, { 1, 0.44 }, { 0.8, 0.14 }, { 0.5, 0.14 } },
	triangle = { { 0.18, 0.2 }, { 0.42, 0.2 }, { 0.64, 0.2 }, { 0.84, 0.2 }, { 1, 0.2 } },
	square = { { 0.88, 0.88 } },
	diamond = { { 0.2, 0.143 }, { 0.48, 0.143 }, { 0.74, 0.143 }, { 1, 0.142 }, { 0.74, 0.143 }, { 0.48, 0.143 }, { 0.2, 0.143 } },
}
function A.glyph(parent: Instance, i: number, z: number?): Frame
	local n, hold = A.Stones[i], Instance.new("Frame")
	hold.Name = "Glyph" hold.BackgroundTransparency = 1 hold.BorderSizePixel = 0 hold.Size = UDim2.fromScale(1, 1) hold.Parent = parent
	for pass = 1, 2 do -- primeiro o contorno escuro, depois a cor
		local y = 0.5
		local tall = 0
		for _, r in ROWS[n.shape] do tall += r[2] end
		y -= tall / 2
		for _, r in ROWS[n.shape] do
			local f, pad = Instance.new("Frame"), if pass == 1 then 0.1 else 0
			f.BorderSizePixel = 0 f.AnchorPoint = Vector2.new(0.5, 0.5) f.BackgroundColor3 = if pass == 1 then INK else n.color f.ZIndex = (z or 1) + pass
			f.Size = UDim2.fromScale(r[1] * 0.86 + pad, r[2] * 0.86 + pad) f.Position = UDim2.fromScale(0.5, 0.5 + (y + r[2] / 2 - 0.5) * 0.86)
			f.Parent = hold
			y += r[2]
		end
	end
	return hold
end
function A.sign(part: BasePart, i: number, studs: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign" bb.Size = UDim2.fromScale(studs, studs) bb.LightInfluence = 0 bb.Brightness = 1.3 bb.MaxDistance = 120 bb.Adornee = part
	A.glyph(bb, i)
	bb.Parent = part
	return bb
end

-- ===== raízes na entrada da toca: seis braços que se cruzam. open de 0 (fechada) a 1 (enrolada no chão) =====
A.Gate = { a = V(315.6, 0.5, 117.8), b = V(325.3, 0.5, 97.9) } -- de braseiro a braseiro, atrás das pedras
export type Root = { kit: Kit, base: CFrame, side: number, open: number }
function A.roots(parent: Instance): { Root }
	local out = {}
	local a, b = A.Gate.a, A.Gate.b
	local dir = (b - a).Unit
	for i = 1, 6 do
		local p = a:Lerp(b, 0.14 + (i - 1) / 5 * 0.72)
		local side = if i % 2 == 0 then 1 else -1
		local base = CFrame.fromMatrix(p, dir, Vector3.yAxis)
		local k = A.kit(parent, "StepRoot", base)
		local c = shade(ROOT, (i % 3 - 1) * 0.1)
		local h = 6.2 + (i * 5 % 3) * 0.9
		-- três gomos em zigue-zague: vai para um lado, volta para o outro e a ponta enrola. Com as vizinhas, vira uma trança
		local x, y, z = 0, -0.6, if i % 2 == 0 then 0.55 else -0.55
		for g, q in { { 0.5, 0.62, 1.7 }, { -0.62, 0.56, 1.3 }, { 1.2, 0.26, 0.9 } } do
			local lean, len = side * q[1], h * q[2]
			local dx, dy = math.sin(lean), math.cos(lean)
			add(k, x + dx * len / 2, y + dy * len / 2, z, q[3], len + q[3] * 0.5, q[3], shade(c, (g - 1) * 0.09), { rot = ANG(0, 0, -lean) })
			x += dx * len y += dy * len
		end
		if i % 2 == 1 then add(k, x, y + 0.3, z, 1.2, 0.7, 1.1, LEAF, { rot = ANG(0, 0, side * 0.5) }) end
		table.insert(out, { kit = k, base = base, side = side, open = 0 })
	end
	return out
end
function A.uncurl(r: Root, open: number, shake: number?, deep: number?)
	r.open = open
	A.move(r.kit, r.base * CF(0, -open * 1.1 - (deep or 0), 0) * ANG((shake or 0) - open * 0.5, 0, r.side * open * 1.35))
end

-- ===== ninho no eixo =====
function A.nest(parent: Instance, at: CFrame): Kit
	local k = A.kit(parent, "StepNest", at)
	add(k, 0, 0, 0, 3.7, 0.8, 3, shade(WOOD, -0.2))
	for i, q in { { 0, 0.58, 1.45, 4.5, 0.12 }, { 0, 0.7, -1.4, 4.2, -0.16 }, { 0, 0.2, 1.65, 4, -0.24 } } do add(k, q[1], q[2], q[3], q[4], 0.46, 0.46, shade(WOOD, i * 0.09), { rot = ANG(0, q[5], q[5]) }) end
	for _, x in { -1.75, 1.75 } do add(k, x, 0.55, 0, 0.5, 0.56, 3.8, WOOD, { rot = ANG(x * 0.1, 0, 0) }) end
	add(k, 0.6, 0.95, 0.2, 1.2, 1.2, 1.05, rgb(224, 240, 250)) -- um ovo: ele é vizinho mesmo
	return k
end

-- ===== corrida: argola em oito pedaços e seta no chão =====
A.RingR, A.RingY = 4.9, 5.7
function A.ring(parent: Instance, at: CFrame, color: Color3): Kit
	local k = A.kit(parent, "StepRing", at)
	for i = 0, 7 do
		local t = i / 8 * math.pi * 2
		add(k, math.cos(t) * A.RingR, math.sin(t) * A.RingR, 0, 0.62, A.RingR * 0.86, 0.62, if i % 2 == 0 then color else shade(color, 0.5), { rot = ANG(0, 0, t), neon = true })
	end
	return k
end
function A.arrow(parent: Instance, at: CFrame, color: Color3): Kit
	local k = A.kit(parent, "StepArrow", at) -- a ponta olha para -Z
	for _, s in { -1, 1 } do add(k, s * 0.98, 0, 0, 0.85, 0.16, 3.2, color, { rot = ANG(0, s * 0.72, 0), neon = true }) end
	return k
end

-- ===== vento: o chapéu que não existe, só no tracejado =====
local DASH = { -- x, y, largura, altura de cada risco, em 24 avos
	{ 1, 17, 4, 1.4 }, { 7, 17, 4, 1.4 }, { 13, 17, 4, 1.4 }, { 19, 17, 4, 1.4 }, { 1, 14, 1.4, 2 }, { 21.6, 14, 1.4, 2 }, { 2, 13, 3, 1.4 }, { 19, 13, 3, 1.4 },
	{ 6, 10, 1.4, 3 }, { 6, 5, 1.4, 3 }, { 16.6, 10, 1.4, 3 }, { 16.6, 5, 1.4, 3 }, { 7.4, 3, 3, 1.4 }, { 13, 3, 3, 1.4 }, { 8, 12, 2.6, 1.4 }, { 13, 12, 2.6, 1.4 },
}
function A.hat(part: BasePart, studs: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "Hat" bb.Size = UDim2.fromScale(studs, studs) bb.LightInfluence = 0 bb.Brightness = 1.5 bb.MaxDistance = 160 bb.Adornee = part
	for pass = 1, 2 do for _, d in DASH do
		local f, pad = Instance.new("Frame"), if pass == 1 then 0.5 else 0
		f.BorderSizePixel = 0 f.BackgroundColor3 = if pass == 1 then rgb(46, 66, 104) else rgb(240, 252, 255) f.ZIndex = pass
		f.Position = UDim2.fromScale((d[1] - pad) / 24, (d[2] - pad) / 24) f.Size = UDim2.fromScale((d[3] + pad * 2) / 24, (d[4] + pad * 2) / 24)
		f.Parent = bb
	end end
	bb.Parent = part
	return bb
end

-- ===== baú: o pau que trava o eixo. De a (tampa) até b (o meio do catavento) =====
function A.jam(parent: Instance, a: Vector3, b: Vector3): Kit
	local k = A.kit(parent, "StepJam", CFrame.lookAt(a:Lerp(b, 0.5), b))
	local len = (b - a).Magnitude
	add(k, 0, 0, 0, 0.6, 0.6, len + 1.2, WOOD) add(k, 0, 0, -len * 0.42, 0.9, 0.9, 0.4, IRON)
	return k
end

-- ===== fita acesa de um catavento consertado: presa no conjunto que gira (atributo Off, Controllers/Landmarks) =====
function A.ribbons(vane: Instance, i: number, color: Color3)
	if vane:FindFirstChild("StepRibbon") then return end
	local len = 3.3 + i * 0.4
	local hub = vane:GetAttribute("Hub")
	for j = 0, 1 do
		local p = Find.part(V(len * 0.62, 0.42, 0.3), color, true)
		local off = ANG(0, 0, j * math.pi) * CF(len * 0.78, -0.24, 0.05)
		p.Name = "StepRibbon"
		p:SetAttribute("Off", off)
		p:SetAttribute("Lag", 0.05) -- a fita chega um tico depois da pá
		if typeof(hub) == "CFrame" then p.CFrame = hub * off end
		if j == 0 then A.glow(p, color, 12, 1) end
		p.Parent = vane
	end
end

-- ===== "de costas": o mesmo desenho de uma criatura, com os olhos e a barriga acesa trocados pela cor do lombo =====
function A.behind(grid: { string }, body: string, hide: string): { string }
	local out = {}
	for y, row in grid do out[y] = row:gsub("[" .. hide .. "]", body) end
	return out
end
return A
