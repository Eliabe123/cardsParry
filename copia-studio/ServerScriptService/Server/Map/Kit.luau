--!strict
-- Peças do mapa em estilo de maquete de pixels: tudo é bloco, com cor chapada e bordas em degrau, para combinar com os personagens.
local CollectionService = game:GetService("CollectionService")
local K = {}
local rgb = Color3.fromRGB
local INK, WHITE = rgb(30, 22, 52), Color3.new(1, 1, 1)
local PL, NEON = Enum.Material.Plaster, Enum.Material.Neon
K.rng = Random.new(2026)
local rng = K.rng
K.C = {
	grass = rgb(118, 168, 98), wood = rgb(122, 82, 58), woodDark = rgb(84, 56, 48), woodLight = rgb(164, 116, 76),
	plaster = rgb(236, 220, 188), stone = rgb(136, 134, 148), stoneDark = rgb(98, 94, 116), sand = rgb(222, 194, 140), sandDark = rgb(190, 158, 112),
	water = rgb(84, 166, 220), waterDeep = rgb(52, 116, 190), foam = rgb(196, 236, 250), gold = rgb(246, 200, 92), iron = rgb(74, 74, 92),
	ember = rgb(255, 88, 24), warm = rgb(255, 214, 130), red = rgb(206, 78, 70), cream = rgb(246, 236, 212),
}
local C = K.C
-- d > 0 clareia, d < 0 escurece puxando para o roxo (sombra colorida, como nos sprites)
function K.shade(c: Color3, d: number): Color3 return if d >= 0 then c:Lerp(WHITE, d) else c:Lerp(INK, -d) end
function K.vary(c: Color3, k: number): Color3 return K.shade(c, rng:NextNumber(-k, k)) end
local shade, vary = K.shade, K.vary

export type Opt = { solid: boolean?, neon: boolean?, shadow: boolean?, alpha: number?, name: string?, tag: string?, mat: Enum.Material? }
function K.box(parent: Instance, cf: CFrame, x: number, y: number, z: number, color: Color3, o: Opt?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(x, y, z)
	p.CFrame = cf
	p.Color = color
	p.Material = PL
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	local solid = o ~= nil and o.solid == true
	p.CanCollide = solid
	p.CanQuery = solid
	p.CastShadow = not (o and o.shadow == false) and math.max(x, y, z) > 1.5
	if o then
		if o.neon then p.Material = NEON p.CastShadow = false end
		if o.mat then p.Material = o.mat end
		if o.alpha then p.Transparency = o.alpha end
		if o.name then p.Name = o.name end
		if o.tag then CollectionService:AddTag(p, o.tag) end
	end
	p.Parent = parent
	return p
end
local box = K.box
function K.at(pos: Vector3, yaw: number?): CFrame return CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0) end
-- de frente (+Z) para um ponto
function K.face(pos: Vector3, to: Vector3): CFrame return CFrame.new(pos) * CFrame.Angles(0, math.atan2(to.X - pos.X, to.Z - pos.Z), 0) end
function K.model(parent: Instance, name: string): Model local m = Instance.new("Model") m.Name = name m.Parent = parent return m end
function K.light(p: BasePart, color: Color3, range: number, bright: number, shadows: boolean?): PointLight
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = bright l.Shadows = shadows == true l.Parent = p
	return l
end

-- Chão liso: em vez de ladrilhos (um quadrado de cada cor), o terreno do Roblox, que mistura os materiais nas bordas.
-- Cada material tem uma cor só, então os xadrezes somem. Quem pinta mais alto (top) ganha a célula. K.flush() escreve tudo de uma vez.
local GROUND: { { any } } = {
	{ Enum.Material.Grass, rgb(92, 134, 68) }, { Enum.Material.LeafyGrass, rgb(70, 112, 62) }, { Enum.Material.Ground, rgb(128, 98, 70) },
	{ Enum.Material.Sand, rgb(198, 170, 120) }, { Enum.Material.Sandstone, rgb(166, 130, 94) }, { Enum.Material.Cobblestone, rgb(142, 132, 118) },
	{ Enum.Material.Slate, rgb(122, 112, 126) }, { Enum.Material.Rock, rgb(124, 130, 156) }, { Enum.Material.Limestone, rgb(196, 186, 164) },
	{ Enum.Material.Snow, rgb(224, 230, 240) }, { Enum.Material.Mud, rgb(90, 70, 58) },
}
local cells: { [number]: { [number]: { any } } } = {}
local function nearest(c: Color3): Enum.Material
	local best, far = GROUND[1][1], math.huge
	for _, g in GROUND do
		local green = g[1] == Enum.Material.Grass or g[1] == Enum.Material.LeafyGrass
		if green ~= (c.G > c.R and c.G > c.B) then continue end -- mato é sempre mato: pela cor pura o verde claro virava pedra
		local o = g[2] :: Color3
		local d = (c.R - o.R) ^ 2 + (c.G - o.G) ^ 2 + (c.B - o.B) ^ 2
		if d < far then best, far = g[1], d end
	end
	return best
end
local function mark(x0: number, z0: number, size: number, top: number, color: Color3)
	local mat = nearest(color)
	for vx = math.floor(x0 / 4), math.ceil((x0 + size) / 4) - 1 do
		local row = cells[vx]
		if not row then row = {} cells[vx] = row end
		for vz = math.floor(z0 / 4), math.ceil((z0 + size) / 4) - 1 do
			local old = row[vz]
			if not old or top >= old[2] then row[vz] = { mat, top } end
		end
	end
end
function K.flush()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain or not next(cells) then return end
	for _, g in GROUND do terrain:SetMaterialColor(g[1], g[2]) end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for vx, row in cells do
		x0, x1 = math.min(x0, vx), math.max(x1, vx)
		for vz in row do z0, z1 = math.min(z0, vz), math.max(z1, vz) end
	end
	-- uma camada só, de -4 a 0: a superfície fica em (ocupação - 0,5) * 4, então 0,64 põe o chão em y = 0,56
	for sx = x0, x1, 32 do
		local ex = math.min(sx + 31, x1)
		local mats, occ = {}, {}
		for i = 1, ex - sx + 1 do
			local m, o = {}, {}
			local row = cells[sx + i - 1]
			for k = 1, z1 - z0 + 1 do
				local c = row and row[z0 + k - 1]
				m[k], o[k] = if c then c[1] else Enum.Material.Air, if c then 0.64 else 0
			end
			mats[i], occ[i] = { m }, { o }
		end
		terrain:WriteVoxels(Region3.new(Vector3.new(sx * 4, -4, z0 * 4), Vector3.new((ex + 1) * 4, 0, (z1 + 1) * 4)), 4, mats, occ)
		task.wait()
	end
end
function K.reset()
	table.clear(cells)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then terrain:Clear() end
end

-- Pinta o chão numa grade. fn devolve a cor da célula (ou nil); células iguais na mesma linha viram uma peça só.
function K.paint(parent: Instance, x0: number, z0: number, x1: number, z1: number, cell: number, top: number, fn: (number, number) -> Color3?, o: Opt?): number
	local count = 0
	if not o and workspace:FindFirstChildOfClass("Terrain") then
		for z = z0, z1 - 0.01, cell do
			for x = x0, x1 - 0.01, cell do
				local c = fn(x + cell / 2, z + cell / 2)
				if c then mark(x, z, cell, top, c) end
			end
		end
		return count
	end
	for z = z0, z1 - 0.01, cell do
		local from, col = x0, nil :: Color3?
		local x = x0
		while true do
			local c = if x < x1 then fn(x + cell / 2, z + cell / 2) else nil
			if c ~= col then
				if col then
					count += 1
					local stone=box(parent, CFrame.new((from + x) / 2, top - 0.15, z + cell / 2), x - from, 0.3, cell, col, o or { shadow = false, solid = true })
     if top==.46 and cell==10 then
      if col.G>col.R and col.G>col.B then
       stone.Material=Enum.Material.Grass
       stone.Color=col:Lerp(rgb(87,137,83),.68)
      elseif col.B<col.R then stone.Material=Enum.Material.Ground
      else stone.Material=Enum.Material.Rock end
     elseif top==.56 and cell==2 then
      stone.Material=Enum.Material.Ground
      stone.Color=col:Lerp(rgb(160,130,96),.39)
     end
					if count % 200 == 0 then task.wait() end
				end
				from, col = x, c
			end
			if x >= x1 then break end
			x += cell
		end
	end
	return count
end

-- ===== natureza =====
local function leaf(parent: Instance, cf: CFrame, x: number, y: number, z: number, color: Color3) 	local tilt = math.sin(cf.X*7 + cf.Z*3 + cf.Y)
	local shadeLeaf = color:Lerp(Color3.fromRGB(32,49,52),0.32)
	box(parent, cf*CFrame.Angles(tilt*0.14,tilt*0.55,-tilt*0.19),x,y,z,shadeLeaf,{tag="Sway"})
end
local function crown(parent:Instance,cf:CFrame,height:number,s:number,color:Color3):boolean
 local vault=game.ReplicatedStorage:FindFirstChild("DuelArt")
 local ref=vault and vault:FindFirstChild("Oak")
 local mesh=ref and ref:FindFirstChildWhichIsA("MeshPart",true)
 if not mesh then return false end
 local canopy=mesh:Clone()
 local ratio=(height+5*s)/mesh.Size.Y
 canopy.Size=mesh.Size*Vector3.new(ratio*.79,ratio,ratio*.79)
 canopy.CFrame=cf*CFrame.new(0,canopy.Size.Y*.5-.34,0)
 canopy.Color=Color3.new(1,1,1):Lerp(color,.38)
 canopy.Name="Carvalho"
 canopy.CastShadow=true
 canopy.Parent=parent
 return true
end
function K.roundTree(parent: Instance, pos: Vector3, s: number, color: Color3)
	local cf = K.at(pos, rng:NextInteger(0, 3) * 90 + rng:NextNumber(-12, 12))
	local h = rng:NextNumber(5, 6.5) * s * (1.23 + 0.21 * math.sin(pos.X))
	local trunk=box(parent, cf * CFrame.new(0, h / 2, 0), 1.3 * s, h, 1.3 * s, vary(C.wood, 0.1), { solid = true })
 if color.G>color.R and crown(parent,cf,h,s,color) then trunk.Transparency=1 return end
	box(parent, cf * CFrame.new(0.9 * s, h * 0.72, 0), 1.2 * s, 0.7 * s, 0.7 * s, C.woodDark)
	leaf(parent, cf * CFrame.new(0, h + 0.2 * s, 0), 5.2 * s, 1.2 * s, 5.2 * s, shade(color, -0.22))
	leaf(parent, cf * CFrame.new(0, h + 2.4 * s, 0), 7 * s, 3.4 * s, 6.6 * s, color)
	leaf(parent, cf * CFrame.new(1.4 * s, h + 4.6 * s, -0.3 * s), 4.8 * s, 2 * s, 4.6 * s, shade(color, 0.14))
	leaf(parent, cf * CFrame.new(3.4 * s, h + 1.8 * s, 1.2 * s), 2.4 * s, 2 * s, 3 * s, shade(color, -0.1))
	leaf(parent, cf * CFrame.new(-3 * s, h + 3 * s, -1.4 * s), 2.6 * s, 2.2 * s, 2.8 * s, shade(color, 0.07))
end
-- Modelos 3D de verdade (ReplicatedStorage/Props): o que existir entra no lugar das caixas. cf = chão, com +Z para a frente.
function K.prop(name: string, parent: Instance, cf: CFrame, scale: number): Model?
	local lib = game:GetService("ReplicatedStorage"):FindFirstChild("Props")
	local ref = lib and lib:FindFirstChild(name)
	if not ref then return nil end
	local c = (ref :: Model):Clone()
	c:ScaleTo(scale)
	local mid, size = c:GetBoundingBox()
	c:PivotTo(cf * CFrame.new(0, size.Y / 2, 0) * mid:ToObjectSpace(c:GetPivot()))
	c.Parent = parent
	return c
end
function K.pine(parent: Instance, pos: Vector3, s: number, color: Color3)
	if K.prop("Pine", parent, K.at(pos, rng:NextNumber(0, 360)), 0.95 * s) then return end
	local cf = K.at(pos, rng:NextNumber(0, 90))
	box(parent, cf * CFrame.new(0, 2 * s, 0), 1.2 * s, 4 * s, 1.2 * s, C.woodDark, { solid = true })
	local w = 7.4
	for i = 1, 5 do
		leaf(parent, cf * CFrame.new(0, (2.6 + i * 2) * s, 0) * CFrame.Angles(0, i * 0.35, 0), w * s, 2.05 * s, w * s, shade(color, -0.16 + i * 0.07))
		w -= 1.35
	end
end
function K.deadTree(parent: Instance, pos: Vector3, s: number, color: Color3?)
	local col = color or rgb(74, 58, 66)
	local cf = K.at(pos, rng:NextNumber(0, 360))
	box(parent, cf * CFrame.new(0, 3.4 * s, 0) * CFrame.Angles(0, 0, 0.06), 1.1 * s, 6.8 * s, 1.1 * s, col, { solid = true })
	box(parent, cf * CFrame.new(1.4 * s, 5.4 * s, 0) * CFrame.Angles(0, 0, -0.9), 0.6 * s, 3.4 * s, 0.6 * s, shade(col, 0.06))
	box(parent, cf * CFrame.new(-1.2 * s, 6.6 * s, 0.3 * s) * CFrame.Angles(0.2, 0, 0.8), 0.5 * s, 3 * s, 0.5 * s, shade(col, -0.1))
	box(parent, cf * CFrame.new(0.4 * s, 8 * s, 0) * CFrame.Angles(0, 0, -0.25), 0.5 * s, 3 * s, 0.5 * s, col)
end
function K.rock(parent: Instance, pos: Vector3, s: number, color: Color3?, top: Color3?)
	local col = vary(color or C.stone, 0.08)
	local cf = K.at(pos, rng:NextNumber(0, 360))
	if K.prop("Rock", parent, cf, 0.62 * s) then return end
	box(parent, cf * CFrame.new(0, 0.7 * s, 0) * CFrame.Angles(0.1, 0, 0.08), 3 * s, 2 * s, 2.4 * s, col, { solid = true })
	box(parent, cf * CFrame.new(0.3 * s, 1.7 * s, -0.1 * s) * CFrame.Angles(0.12, 0.3, 0), 1.9 * s, 1.1 * s, 1.6 * s, top or shade(col, 0.14))
	box(parent, cf * CFrame.new(1.7 * s, 0.4 * s, 0.7 * s) * CFrame.Angles(0, 0.6, 0.1), 1.4 * s, 1.1 * s, 1.3 * s, shade(col, -0.14))
end
function K.bush(parent: Instance, pos: Vector3, s: number, color: Color3, berry: Color3?)
	local cf = K.at(pos, rng:NextNumber(0, 90))
	leaf(parent, cf * CFrame.new(0, 0.9 * s, 0), 3 * s, 1.8 * s, 2.6 * s, color)
	leaf(parent, cf * CFrame.new(0.3 * s, 2 * s, 0), 2 * s, 0.9 * s, 1.8 * s, shade(color, 0.14))
	leaf(parent, cf * CFrame.new(-1.5 * s, 0.7 * s, 0.6 * s), 1.4 * s, 1.3 * s, 1.6 * s, shade(color, -0.12))
	if berry then for i = 1, 4 do box(parent, cf * CFrame.new((i - 2.5) * 0.75 * s, (1 + (i % 2) * 0.8) * s, 1.34 * s), 0.35 * s, 0.35 * s, 0.2 * s, berry) end end
end
function K.log(parent: Instance, pos: Vector3, yaw: number, len: number)
	local cf = K.at(pos, yaw)
	if K.prop("Bench", parent, cf, len / 5) then return end
	box(parent, cf * CFrame.new(0, 0.9, 0), len, 1.6, 1.6, C.wood, { solid = true })
	for _, x in { -len / 2, len / 2 } do box(parent, cf * CFrame.new(x, 0.9, 0), 0.2, 1.2, 1.2, C.woodLight) end
	box(parent, cf * CFrame.new(len * 0.15, 1.75, 0.2), len * 0.4, 0.25, 1, rgb(110, 160, 84))
end
function K.mushroom(parent: Instance, pos: Vector3, s: number, color: Color3, glow: boolean?)
	local cf = K.at(pos, rng:NextNumber(0, 90))
	box(parent, cf * CFrame.new(0, 0.8 * s, 0), 0.6 * s, 1.6 * s, 0.6 * s, C.cream)
	local cap = box(parent, cf * CFrame.new(0, 1.8 * s, 0), 2.2 * s, 0.8 * s, 2.2 * s, color, { neon = glow })
	box(parent, cf * CFrame.new(0, 2.4 * s, 0), 1.3 * s, 0.5 * s, 1.3 * s, shade(color, 0.2), { neon = glow })
	if glow then K.light(cap, color, 11, 0.9) end
end
function K.crystal(parent: Instance, pos: Vector3, s: number, color: Color3)
	for i = 1, 3 do
		local h = (if i == 1 then 5 else 2.8) * s
		local cf = K.at(pos + Vector3.new((i - 2) * 1.1 * s, 0, (i % 2) * 0.8 * s), i * 40) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, (i - 2) * 0.3)
		local p = box(parent, cf * CFrame.new(0, h * 0.42, 0), 1 * s, h, 1 * s, if i == 1 then color else shade(color, -0.2), { neon = i == 1, solid = i == 1 })
		if i == 1 then K.light(p, color, 14, 1) end
	end
end

-- ===== objetos =====
function K.fence(parent: Instance, a: Vector3, b: Vector3, color: Color3?)
	local col = color or C.woodLight
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 4 + 0.5))
	for i = 0, n do box(parent, K.face(a:Lerp(b, i / n), b + (b - a)) * CFrame.new(0, 1.5, 0), 0.6, 3, 0.6, shade(col, -0.1), { solid = true }) end
	local mid = K.face((a + b) / 2, b + (b - a))
	for _, y in { 1.1, 2.2 } do box(parent, mid * CFrame.new(0, y, 0), 0.3, 0.45, len, col) end
end
function K.lamp(parent: Instance, pos: Vector3, to: Vector3, tall: boolean?)
	local m = K.model(parent, "Lamp")
	local cf = K.face(pos, to)
	if K.prop("Lamp", m, cf, if tall then 2.5 else 1.9) then
		local k = if tall then 1.3 else 1
		local g = box(m, cf * CFrame.new(0, 6.3 * k, 1.8 * k), 0.5, 0.6, 0.5, C.warm, { tag = "NightLight", name = "Glow", alpha = 1, shadow = false })
		K.light(g, rgb(255, 190, 110), 19, 0.8)
		return
	end
	box(m, cf * CFrame.new(0, 0.4, 0), 1.4, 0.8, 1.4, C.stoneDark, { solid = true })
	box(m, cf * CFrame.new(0, 4, 0), 0.55, 7, 0.55, C.woodDark, { solid = true })
	box(m, cf * CFrame.new(0, 7.3, 0.8), 0.4, 0.4, 2.2, C.woodDark)
	if tall then box(m, cf * CFrame.new(0, 9.6, 0), 0.45, 4.6, 0.45, C.woodDark) box(m, cf * CFrame.new(0, 12, 0), 0.8, 0.5, 0.8, C.gold) end
	box(m, cf * CFrame.new(0, 7, 1.6), 1.3, 0.3, 1.3, C.iron)
	local g = box(m, cf * CFrame.new(0, 6.3, 1.6), 0.9, 1.1, 0.9, C.warm, { tag = "NightLight", name = "Glow" })
	K.light(g, rgb(255, 190, 110), 17, 0.65)
	box(m, cf * CFrame.new(0, 5.7, 1.6), 1.1, 0.2, 1.1, C.iron)
end
function K.barrel(parent: Instance, pos: Vector3, yaw: number?)
	local cf = K.at(pos, yaw)
	if K.prop("Barrel", parent, cf, 1) then return end
	box(parent, cf * CFrame.new(0, 1.3, 0), 1.9, 2.6, 1.9, C.wood, { solid = true })
	box(parent, cf * CFrame.new(0, 1.3, 0), 2.15, 1.3, 2.15, shade(C.wood, 0.1))
	for _, y in { 0.55, 2.05 } do box(parent, cf * CFrame.new(0, y, 0), 2.2, 0.28, 2.2, C.iron) end
end
function K.crate(parent: Instance, pos: Vector3, yaw: number?, s: number?)
	local k = s or 1
	local cf = K.at(pos, yaw)
	box(parent, cf * CFrame.new(0, 1.1 * k, 0), 2.2 * k, 2.2 * k, 2.2 * k, C.woodLight, { solid = true })
	for _, y in { 0.2, 2 } do box(parent, cf * CFrame.new(0, y * k, 0), 2.4 * k, 0.4 * k, 2.4 * k, C.wood) end
	box(parent, cf * CFrame.new(0, 1.1 * k, 0) * CFrame.Angles(0, 0, 0.75), 0.35 * k, 2.3 * k, 2.3 * k, C.wood)
end
function K.hay(parent: Instance, pos: Vector3, yaw: number)
	local cf = K.at(pos, yaw)
	box(parent, cf * CFrame.new(0, 1.3, 0), 4, 2.6, 2.6, rgb(232, 200, 104), { solid = true })
	for _, x in { -1, 1 } do box(parent, cf * CFrame.new(x, 1.3, 0), 0.25, 2.7, 2.7, rgb(190, 146, 70)) end
	box(parent, cf * CFrame.new(0.4, 2.7, 0.2), 2.8, 0.25, 1.8, rgb(246, 220, 134))
end
K.SIGN_INK = rgb(255, 238, 204) -- letra clara com contorno escuro: lê de dia na madeira clara e de noite no escuro
function K.sign(parent: Instance, pos: Vector3, yaw: number, lines: { string })
	local m = K.model(parent, "Sign")
	local cf = K.at(pos, yaw)
	box(m, cf * CFrame.new(0, 2.6, 0), 0.6, 5.2, 0.6, C.woodDark, { solid = true })
	for i, t in lines do
		-- a tábua abraça o poste: de qualquer lado ela fica na frente dele e o nome se lê inteiro
		local b = box(m, cf * CFrame.new(0, 5 - i * 1.5, 0), 6.6, 1.3, 0.8, if i % 2 == 1 then C.woodLight else C.wood)
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui") g.Face = f g.PixelsPerStud = 32 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 90 g.LightInfluence = 0.25 g.Parent = b
			local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.94, 0.8) l.Position = UDim2.fromScale(0.03, 0.1) l.Text = t l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = K.SIGN_INK l.TextStrokeColor3 = rgb(58, 36, 34) l.TextStrokeTransparency = 0.1 l.Parent = g
			game:GetService("CollectionService"):AddTag(l, "SignText")
		end
	end
	box(m, cf * CFrame.new(0, 5.3, 0), 0.9, 0.3, 0.9, C.gold)
end
-- varal de bandeirinhas entre dois pontos altos, com barriga no meio
local FLAGS = { rgb(230, 90, 84), rgb(246, 200, 92), rgb(98, 190, 134), rgb(94, 160, 226), rgb(196, 128, 220) }
function K.bunting(parent: Instance, a: Vector3, b: Vector3, sag: number)
	local n = math.max(6, math.floor((b - a).Magnitude / 2.6))
	local function at(t: number): Vector3 return a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0) end
	for i = 1, n do
		local p, q = at((i - 1) / n), at(i / n)
		box(parent, CFrame.lookAt((p + q) / 2, q), 0.12, 0.12, (q - p).Magnitude, C.woodDark, { shadow = false })
		local side = CFrame.lookAt((p + q) / 2, Vector3.new(q.X, (p.Y + q.Y) / 2, q.Z))
		local col = FLAGS[(i - 1) % #FLAGS + 1]
		box(parent, side * CFrame.new(0, -0.65, 0), 0.1, 0.9, 1.3, col, { shadow = false, tag = "Sway", name = "Flag" })
		box(parent, side * CFrame.new(0, -1.3, 0), 0.1, 0.5, 0.6, col, { shadow = false, tag = "Sway", name = "Flag" })
	end
end

-- ===== casa: base de pedra, reboco com vigas, telhado em degraus, porta, janelas com floreira e chaminé =====
function K.window(m: Instance, cf: CFrame, flower: boolean?, lit: boolean?)
	box(m, cf, 3, 3.2, 0.35, C.woodDark)
	local g = box(m, cf * CFrame.new(0, 0, 0.12), 2.3, 2.5, 0.35, rgb(142, 190, 214), { tag = "NightLight", name = "Glass" })
	if lit then K.light(g, rgb(255, 190, 110), 15, 0.45) end
	box(m, cf * CFrame.new(0, 0, 0.26), 0.25, 2.5, 0.25, C.woodDark)
	box(m, cf * CFrame.new(0, 0.1, 0.26), 2.3, 0.25, 0.25, C.woodDark)
	for _, s in { -1, 1 } do box(m, cf * CFrame.new(s * 2.05, 0, 0.1), 1, 3, 0.3, C.wood) end
	if flower then
		box(m, cf * CFrame.new(0, -1.9, 0.6), 3.2, 0.7, 0.9, C.woodLight)
		for i = -1, 1 do
			box(m, cf * CFrame.new(i * 0.95, -1.35, 0.6), 0.8, 0.5, 0.7, rgb(98, 158, 84))
			box(m, cf * CFrame.new(i * 0.95, -0.95, 0.65), 0.55, 0.45, 0.55, FLAGS[(i + 2) % #FLAGS + 1])
		end
	end
end
function K.house(parent: Instance, pos: Vector3, to: Vector3, w: number, d: number, roof: Color3, door: Color3): (Model, CFrame)
	local m = K.model(parent, "House")
	local B = K.face(pos, to)
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, o: Opt?) return box(m, B * CFrame.new(x, y, z), sx, sy, sz, c, o) end
	if K.prop("House", m, B, (w + 2.4) / 13.8) then
		CollectionService:AddTag(m, "House")
		return m, B
	end
	b(0, 0.7, 0, w + 1.2, 1.4, d + 1.2, C.stone, { solid = true })
	b(0, 4.9, 0, w, 7.2, d, C.plaster, { solid = true })
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do b(x * w / 2, 4.9, z * d / 2, 0.9, 7.2, 0.9, C.wood) end
		b(x * (w / 2 + 0.05), 5.6, 0, 0.45, 0.6, d, C.wood)
		b(x * (w / 2 + 0.05), 8.2, 0, 0.5, 0.7, d, C.wood)
	end
	for _, z in { -1, 1 } do b(0, 8.2, z * (d / 2 + 0.05), w, 0.7, 0.5, C.wood) end
	-- telhado: fileiras de telha em degrau, cada uma num tom
	local half = d / 2 + 1.5
	local y, i = 8.9, 0
	while half > 1 do
		local c = if i % 2 == 0 then roof else shade(roof, -0.13)
		for _, z in { -1, 1 } do b(0, y, z * (half - 0.95), w + 2.6, 1.15, 1.9, if i == 0 then shade(roof, -0.24) else c, { solid = i == 0 }) end
		local inner = 2 * (half - 1.7)
		if inner > 0.4 then b(0, y, 0, w - 0.1, 1.15, inner, C.plaster) end
		half -= 1.3
		y += 1.05
		i += 1
	end
	b(0, y - 0.15, 0, w + 3, 0.8, 2 * half + 1.4, shade(roof, 0.16))
	b(0, y - 3.4, 0, w + 0.5, 1.7, 1.7, C.woodDark) -- janelinha do sótão, dos dois lados
	b(0, y - 3.4, 0, w + 0.7, 1, 1, C.warm, { tag = "NightLight", name = "Glass" })
	-- porta
	local dx = -w * 0.2
	b(dx, 3.6, d / 2 + 0.1, 4, 5.8, 0.5, C.woodDark)
	b(dx, 3.4, d / 2 + 0.3, 3, 5, 0.4, door)
	for _, x in { -0.75, 0.75 } do b(dx + x, 3.4, d / 2 + 0.45, 0.14, 5, 0.2, shade(door, -0.3)) end
	b(dx + 1.1, 3.4, d / 2 + 0.6, 0.35, 0.35, 0.3, C.gold)
	b(dx, 0.5, d / 2 + 1.5, 4.6, 1, 2.2, C.stoneDark, { solid = true })
	b(dx, 6.9, d / 2 + 1, 4.8, 0.45, 2, shade(roof, 0.08))
	-- janelas
	K.window(m, B * CFrame.new(w * 0.24, 4.9, d / 2 + 0.1), true, true)
	K.window(m, B * CFrame.new(w / 2 + 0.1, 4.7, 0) * CFrame.Angles(0, math.pi / 2, 0), false)
	K.window(m, B * CFrame.new(-w / 2 - 0.1, 4.7, 0) * CFrame.Angles(0, -math.pi / 2, 0), true)
	K.window(m, B * CFrame.new(0, 4.7, -d / 2 - 0.1) * CFrame.Angles(0, math.pi, 0), false)
	-- chaminé
	b(w * 0.28, 13.4, -d * 0.2, 2, 6, 2, C.stone)
	b(w * 0.28, 16.2, -d * 0.2, 2.6, 0.7, 2.6, C.stoneDark, { name = "Chimney" })
	CollectionService:AddTag(m, "House")
	return m, B
end
return K
