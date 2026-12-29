--!strict
-- Vila do Lume, lagoa da Mara e morro do Tito.
local CollectionService = game:GetService("CollectionService")
local W = require(game.ReplicatedStorage.Shared.Configs.World)
local K = require(script.Parent.Kit)
local C, box, shade, rng = K.C, K.box, K.shade, K.rng
local rgb = Color3.fromRGB
local V = {}
local HEART = Vector3.new(0, 0, 14)

local function plaza(root: Instance)
	-- calçada em anéis, com a borda comida
	local a, b, line = rgb(202, 174, 130), rgb(188, 158, 114), rgb(164, 132, 98)
	K.paint(root, -42, -34, 42, 52, 2, 0.62, function(x, z)
		local d = math.sqrt(x * x + (z - 8) ^ 2) + math.noise(x * 0.12, z * 0.12, 3) * 5
		if d > 37 then return nil end
		if d > 34 then return line end
		local fire = math.sqrt(x * x + (z - 26) ^ 2)
		if fire < 6 then return rgb(150, 134, 128) end
		if fire < 8 then return line end
		local n = math.noise(x * 0.35, z * 0.35, 9)
		if math.abs(d - 20) < 1 or n > 0.42 then return b end
		return a
	end)
end

local function smithy(root: Instance)
	-- a forja aberta da Dona Brasa, ao lado da banca
	local m = K.model(root, "Smithy")
	local B = K.face(Vector3.new(16, 0, -20), HEART)
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, o: any?) return box(m, B * CFrame.new(x, y, z), sx, sy, sz, c, o) end
	b(0, 2, -1.5, 5, 4, 3.6, C.stoneDark, { solid = true })
	b(0, 4.4, -1.5, 5.6, 0.8, 4.2, C.stone)
	b(0, 7, -1.9, 2.6, 5, 2.4, C.stoneDark)
	b(0, 9.8, -1.9, 3.2, 0.8, 3, C.stone)
	local mouth = b(0, 2.1, 0.35, 2.6, 2, 0.4, C.ember, { neon = true })
	K.light(mouth, C.ember, 16, 1.6)
	b(0, 1.5, 0.6, 1.4, 0.6, 0.3, C.warm, { neon = true })
	-- bigorna no toco
	b(4, 0.7, 2, 2, 1.4, 2, C.wood, { solid = true })
	b(4, 1.8, 2, 1.1, 0.8, 1, C.iron)
	b(4, 2.4, 2, 2.6, 0.7, 1.3, shade(C.iron, 0.14))
	b(5.6, 2.45, 2, 0.9, 0.4, 0.7, shade(C.iron, 0.14))
	K.barrel(m, (B * CFrame.new(-4, 0, 0.6)).Position)
	-- espadas na parede de madeira
	b(-4.6, 3, -2.4, 3.4, 4.6, 0.4, C.wood, { solid = true })
	for i = -1, 1 do
		b(-4.6 + i, 3.3, -2.1, 0.35, 2.6, 0.2, rgb(206, 212, 226))
		b(-4.6 + i, 1.9, -2.05, 0.9, 0.25, 0.25, C.gold)
		b(-4.6 + i, 1.4, -2.05, 0.3, 0.8, 0.25, C.woodDark)
	end
end

-- onde a Dona Brasa trabalha: bigorna pequena com ferro em brasa, e a panela de sopa que ela faz demais
local function brasaCorner(root: Instance)
	local m = K.model(root, "BrasaCorner")
	local A = K.at(Vector3.new(21, 0.6, -8.2), 12)
	box(m, A * CFrame.new(0, 0.6, 0), 1.5, 1.2, 1.5, C.woodDark)
	box(m, A * CFrame.new(0, 1.4, 0), 0.9, 0.5, 0.8, C.iron)
	box(m, A * CFrame.new(0, 1.85, 0), 2.2, 0.5, 1.1, shade(C.iron, 0.14))
	box(m, A * CFrame.new(-1.35, 1.9, 0), 0.7, 0.3, 0.6, shade(C.iron, 0.14))
	box(m, A * CFrame.new(0.1, 2.14, 0), 1.1, 0.12, 0.3, C.ember, { neon = true })
	-- a panela no fogo baixo, com duas tigelas esperando alguém
	local P = K.at(Vector3.new(13.6, 0.6, -15.6), -20)
	for i = 0, 2 do box(m, P * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 0.25, 0.9), 1.9, 0.5, 0.5, if i == 1 then C.woodDark else C.wood) end
	box(m, P * CFrame.new(0, 0.4, 0), 1, 0.35, 1, C.ember, { neon = true })
	box(m, P * CFrame.new(0, 1.3, 0), 2.2, 1.2, 2.2, C.iron)
	box(m, P * CFrame.new(0, 1.95, 0), 2.5, 0.25, 2.5, shade(C.iron, 0.16))
	local soup = box(m, P * CFrame.new(0, 2.02, 0), 1.9, 0.2, 1.9, rgb(232, 150, 66))
	box(m, P * CFrame.new(0.5, 2.6, 0.2) * CFrame.Angles(0, 0, -0.35), 0.2, 1.7, 0.2, C.woodLight)
	for _, x in { -1.9, 2 } do box(m, P * CFrame.new(x, 0.35, 1.5), 0.9, 0.5, 0.9, C.cream) box(m, P * CFrame.new(x, 0.62, 1.5), 0.65, 0.06, 0.65, rgb(232, 150, 66)) end
	local s = Instance.new("ParticleEmitter")
	s.Name = "Fumaca" s.Texture = "rbxasset://textures/particles/smoke_main.dds" s.Color = ColorSequence.new(rgb(244, 236, 226)) s.Size = NumberSequence.new(0.8, 2.4)
	s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }) s.Lifetime = NumberRange.new(1.6, 2.6) s.Speed = NumberRange.new(1.4, 2.2) s.Rate = 3 s.Parent = soup
end

local function stall(root: Instance)
	local m = K.model(root, "MerchantStall")
	local B = K.face(Vector3.new(26, 0, -15), HEART)
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, o: any?) return box(m, B * CFrame.new(x, y, z), sx, sy, sz, c, o) end
	b(0, 1.6, 0, 9, 3.2, 2.6, C.wood, { solid = true })
	b(0, 3.35, 0, 9.6, 0.4, 3.2, C.woodLight)
	for i = -4, 4 do b(i, 1.6, 1.35, 0.15, 3, 0.15, C.woodDark) end
	for _, x in { -4.6, 4.6 } do b(x, 4.2, -2, 0.5, 8.4, 0.5, C.woodDark, { solid = true }) b(x, 3.8, 2, 0.5, 7.4, 0.5, C.woodDark) end
	-- toldo listrado com babado
	for i = 0, 7 do
		local c = if i % 2 == 0 then C.red else C.cream
		box(m, B * CFrame.new(-4.55 + i * 1.3, 8, 0.2) * CFrame.Angles(0.2, 0, 0), 1.3, 0.4, 5.8, c)
		b(-4.55 + i * 1.3, 6.95, 3.05, 1.3, 0.9, 0.3, c)
	end
	-- mercadoria: frascos, frutas e cartas
	for i, c in { rgb(232, 90, 90), rgb(96, 190, 230), rgb(140, 214, 120) } do
		b(-4 + i * 0.9, 3.95, 0.5, 0.6, 0.8, 0.6, c) b(-4 + i * 0.9, 4.5, 0.5, 0.3, 0.35, 0.3, C.cream)
	end
	b(0.6, 3.8, 0.2, 2.2, 0.5, 1.8, C.wood)
	for i = 0, 5 do b(0 + (i % 3) * 0.6, 4.2, -0.2 + math.floor(i / 3) * 0.7, 0.5, 0.5, 0.5, if i % 2 == 0 then rgb(238, 150, 60) else rgb(214, 70, 70)) end
	for i = 0, 2 do box(m, B * CFrame.new(3 + i * 0.7, 4.2, 0.2) * CFrame.Angles(-0.3, 0, (i - 1) * 0.2), 0.7, 1, 0.12, if i == 1 then C.gold else rgb(92, 74, 150)) end
	CollectionService:AddTag(m, "MerchantStall")
	K.crate(m, (B * CFrame.new(-7, 0, 0.5)).Position, 20)
	K.crate(m, (B * CFrame.new(-7, 2.2, 0.4)).Position, 50, 0.7)
	K.barrel(m, (B * CFrame.new(7, 0, -0.4)).Position, 10)
end

local function well(root: Instance)
	local m = K.model(root, "Well")
	local B = K.at(Vector3.new(9, 0, 3), 20)
	for i = 0, 3 do
		local cf = B * CFrame.Angles(0, i * math.pi / 2, 0)
		box(m, cf * CFrame.new(0, 1.4, 2.1), 5, 2.8, 0.9, if i % 2 == 0 then C.stone else shade(C.stone, -0.08), { solid = true })
		box(m, cf * CFrame.new(0, 2.95, 2.1), 5.3, 0.4, 1.3, shade(C.stone, 0.16))
	end
	box(m, B * CFrame.new(0, 2, 0), 3.6, 0.3, 3.6, C.waterDeep)
	for _, x in { -2.3, 2.3 } do box(m, B * CFrame.new(x, 5, 0), 0.5, 5, 0.5, C.woodDark) end
	box(m, B * CFrame.new(0, 6.6, 0), 4.6, 0.45, 0.45, C.wood)
	-- corda e balde: quem ronca, treme e sobe com gente dentro é a tela de cada um (Controllers/WellWorld), pelas etiquetas
	box(m, B * CFrame.new(0.4, 5.6, 0), 0.12, 2, 0.12, C.cream, { shadow = false, tag = "WellRope" })
	box(m, B * CFrame.new(0.4, 4.2, 0), 1.5, 1.2, 1.5, C.woodLight, { tag = "WellBucket" })
	for _, y in { 3.8, 4.65 } do box(m, B * CFrame.new(0.4, y, 0), 1.66, 0.2, 1.66, C.iron, { tag = "WellBucket" }) end
	box(m, B * CFrame.new(0.4, 4.77, 0), 1.2, 0.08, 1.2, C.woodDark, { tag = "WellBucket", shadow = false })
	-- manivela
	box(m, B * CFrame.new(2.75, 6.6, 0), 0.5, 0.25, 0.25, C.iron) box(m, B * CFrame.new(3, 6.15, 0), 0.25, 1.15, 0.25, C.iron) box(m, B * CFrame.new(3.3, 5.7, 0), 0.7, 0.28, 0.28, C.wood)
	for i = 0, 2 do for _, z in { -1, 1 } do box(m, B * CFrame.new(0, 7.6 + i * 0.6, z * (2 - i * 0.75)), 6, 0.65, 1.1, shade(rgb(92, 128, 176), -i * 0.06)) end end
	box(m, B * CFrame.new(0, 9.2, 0), 6.3, 0.5, 1, rgb(126, 160, 200))
	-- com o poço 3D, as caixas ficam só como corpo sólido e apoio das etiquetas
	if K.prop("Well", root, B, 1.05) then
		for _, x in m:GetDescendants() do if x:IsA("BasePart") then x.Transparency = 1 x.CastShadow = false end end
	end
end

-- a plaquinha QUEM FOI MAIS FUNDO, ao lado do poço. Aqui só a madeira: quem escreve é a tela de cada um, na peça com a etiqueta "WellBoard"
local function wellBoard(root: Instance)
	local m = K.model(root, "WellBoard")
	local B = K.at(Vector3.new(15.9, 0, -0.6), -7)
	for _, x in { -3.45, 3.45 } do
		box(m, B * CFrame.new(x, 0.75, 0), 1, 0.9, 1, C.stone)
		box(m, B * CFrame.new(x, 4.1, 0), 0.5, 7, 0.5, C.woodDark, { solid = true })
	end
	for i = 0, 3 do box(m, B * CFrame.new(0, 2.25 + i * 1.5, 0), 6.6, 1.44, 0.4, if i % 2 == 0 then C.wood else shade(C.wood, -0.08), { solid = i == 1 }) end
	local face = box(m, B * CFrame.new(0, 4.5, 0.25), 6.4, 5.9, 0.06, shade(C.woodDark, -0.12), { shadow = false, name = "WellFace", tag = "WellBoard" })
	face.CanQuery = false
	-- o telhadinho azul do poço, e um pato de borracha que ninguém sabe de quem é
	for i = 0, 1 do box(m, B * CFrame.new(0, 7.95 + i * 0.45, -0.2), 7.8 - i * 1.6, 0.5, 1.4 - i * 0.6, shade(rgb(92, 128, 176), i * 0.12)) end
	box(m, B * CFrame.new(2.1, 8.9, -0.2), 1, 0.5, 0.6, C.gold) box(m, B * CFrame.new(2.45, 9.35, -0.2), 0.5, 0.5, 0.5, C.gold, { shadow = false }) box(m, B * CFrame.new(2.8, 9.3, -0.2), 0.3, 0.16, 0.3, C.red, { shadow = false })
end

local function gate(root: Instance, pos: Vector3, to: Vector3, text: string)
	local m = K.model(root, "Gate")
	local B = K.face(pos, to)
	for _, x in { -6.4, 6.4 } do
		box(m, B * CFrame.new(x, 1, 0), 2.6, 2, 2.6, C.stone, { solid = true })
		box(m, B * CFrame.new(x, 6, 0), 1.3, 9, 1.3, C.wood, { solid = true })
		box(m, B * CFrame.new(x, 8.6, 0.9), 1.5, 2.4, 0.2, C.red, { tag = "Sway" })
		box(m, B * CFrame.new(x, 8.6, 1.02), 0.6, 0.9, 0.2, C.gold, { tag = "Sway" })
	end
	box(m, B * CFrame.new(0, 10.6, 0), 16.4, 1.1, 1.5, C.woodDark)
	box(m, B * CFrame.new(0, 11.6, 0), 14.4, 0.9, 2.6, rgb(178, 88, 72))
	box(m, B * CFrame.new(0, 12.3, 0), 12.4, 0.7, 1.5, rgb(200, 108, 86))
	local s = box(m, B * CFrame.new(0, 9.1, 0), 9, 1.7, 0.5, C.woodLight)
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui") g.Face = f g.PixelsPerStud = 32 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 140 g.LightInfluence = 0.25 g.Parent = s
		local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.94, 0.76) l.Position = UDim2.fromScale(0.03, 0.12) l.Text = text l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = K.SIGN_INK l.TextStrokeColor3 = rgb(58, 36, 34) l.TextStrokeTransparency = 0.1 l.Parent = g
		game:GetService("CollectionService"):AddTag(l, "SignText")
	end
end

-- a placa pendurada na varandinha da porta: de quem é a casa. Nasce com "?"; quem escreve o nome é a tela de cada um (LumeController)
local function plate(house: Model, pos: Vector3, w: number, d: number, flame: number)
	local B = K.face(pos, HEART) * CFrame.new(-w * 0.2, 0, d / 2 + 2.15)
	for _, x in { -1.7, 1.7 } do box(house, B * CFrame.new(x, 6.5, 0), 0.12, 0.7, 0.12, C.iron, { shadow = false }) end
	local s = box(house, B * CFrame.new(0, 5.6, 0), 5, 1.4, 0.3, C.woodLight)
	s:SetAttribute("Keep", true) -- a madeira da placa não perde a cor: é a pergunta que chama no meio do cinza
	local g = Instance.new("SurfaceGui") g.Face = Enum.NormalId.Back g.PixelsPerStud = 32 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 90 g.LightInfluence = 0.25 g.Parent = s
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.92, 0.76) l.Position = UDim2.fromScale(0.04, 0.12) l.Text = "?" l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = K.SIGN_INK l.Parent = g
	l:SetAttribute("Flame", flame)
	game:GetService("CollectionService"):AddTag(l, "HousePlate")
end

local function garden(root: Instance, pos: Vector3, yaw: number)
	local m = K.model(root, "Garden")
	local B = K.at(pos, yaw)
	box(m, B * CFrame.new(0, 0.55, 0), 8, 0.7, 5, rgb(112, 78, 60))
	for i = 0, 2 do
		for j = 0, 3 do
			local x, z = -3 + j * 2, -1.6 + i * 1.6
			box(m, B * CFrame.new(x, 1.2, z), 0.9, 0.7, 0.9, rgb(96, 164, 84))
			box(m, B * CFrame.new(x, 1.75, z), 0.6, 0.5, 0.6, if i == 0 then rgb(238, 120, 60) elseif i == 1 then rgb(150, 210, 110) else rgb(214, 90, 160))
		end
	end
	for _, z in { -2.8, 2.8 } do K.fence(m, (B * CFrame.new(-4.4, 0, z)).Position, (B * CFrame.new(4.4, 0, z)).Position) end
end

function V.build(root: Instance)
	plaza(root)
	local reds, blue, green, purple, straw = rgb(196, 92, 76), rgb(86, 122, 178), rgb(98, 146, 104), rgb(142, 100, 160), rgb(206, 150, 78)
	-- três casas ninguém lembra de quem são: ficam cinza na tela de cada um até a chama delas voltar (Configs/Journey, LumeController)
	local casa1 = K.house(root, Vector3.new(-32, 0, -19), HEART, 14, 12, reds, rgb(96, 140, 150))
	local casa2 = K.house(root, Vector3.new(0, 0, -36), HEART, 17, 13, blue, rgb(176, 84, 70))
	K.house(root, Vector3.new(38, 0, -25), HEART, 13, 12, purple, rgb(226, 178, 84))
	K.house(root, Vector3.new(33, 0, 46), HEART, 13, 12, green, rgb(140, 84, 60))
	local casa3 = K.house(root, Vector3.new(-14, 0, 56), HEART, 14, 12, straw, rgb(92, 116, 172))
	for n, casa in { casa1, casa2, casa3 } do casa:SetAttribute("Flame", n) end
	plate(casa1, Vector3.new(-32, 0, -19), 14, 12, 1) plate(casa2, Vector3.new(0, 0, -36), 17, 13, 2) plate(casa3, Vector3.new(-14, 0, 56), 14, 12, 3)
	K.house(root, Vector3.new(-39, 0, 6), HEART, 12, 12, rgb(172, 82, 96), rgb(100, 150, 104))
	task.wait()
	smithy(root) brasaCorner(root) stall(root) well(root) wellBoard(root)
	garden(root, Vector3.new(-23, 0, 47), 40)
	garden(root, Vector3.new(26, 0, 34), -60)
	-- troncos em volta da fogueira
	for i, a in { 35, 100, 215, 325 } do
		local r = math.rad(a)
		K.log(root, Vector3.new(math.cos(r) * 8.6, 0, 26 + math.sin(r) * 8.6), -a + 90, 5)
	end
	-- um toco para cada morador sentar à noite (World.Npcs.seat)
	for id, n in W.Npcs do box(root, K.at(Vector3.new(n.seat.X, 0.85, n.seat.Z - 0.5), #id * 23), 2, 0.6, 1.3, C.wood) end
	-- postes e varal de bandeirinhas: abertos para o sul, que é o lado da câmera de quem está na fogueira
	-- as bandeirinhas também perderam a cor: voltam com a última chama
	local flags = K.model(root, "Varal")
	flags:SetAttribute("Flame", 3)
	game:GetService("CollectionService"):AddTag(flags, "LumeGray")
	local poles = { Vector3.new(-23, 0, 33), Vector3.new(-19, 0, -6), Vector3.new(17, 0, -7), Vector3.new(25, 0, 24) }
	for i, p in poles do
		K.lamp(root, p, HEART, true)
		local q = poles[i + 1]
		if q then K.bunting(flags, p + Vector3.new(0, 11.6, 0), q + Vector3.new(0, 11.6, 0), 1.7) end
	end
	K.lamp(root, Vector3.new(22, 0, 45), HEART, true)
	task.wait()
	gate(root, Vector3.new(-16.4, 0, -35), Vector3.new(-24, 0, -58), "VILA DO LUME")
	gate(root, Vector3.new(43, 0, 17.4), Vector3.new(80, 0, 21), "VILA DO LUME")
	K.sign(root, Vector3.new(-9, 0, -25), 15, { "Ruínas da Forja", "Pico da Tormenta" })
	K.sign(root, Vector3.new(33, 0, 24.5), -75, { "Morro do Vento", "Mata Funda" })
	K.sign(root, Vector3.new(14, 0, 43), 170, { "Campina Clara" })
	K.sign(root, Vector3.new(-24, 0, 21), 100, { "Lagoa do Eco" })
	K.barrel(root, Vector3.new(-24, 0, -10)) K.barrel(root, Vector3.new(-22, 0, -12), 30) K.crate(root, Vector3.new(9, 0, -29), 25) K.barrel(root, Vector3.new(24, 0, 41), 15)
	K.fence(root, Vector3.new(-46, 0, -8), Vector3.new(-44, 0, -28)) K.fence(root, Vector3.new(-40, 0, -32), Vector3.new(-26, 0, -40))
	K.fence(root, Vector3.new(12, 0, -46), Vector3.new(32, 0, -38)) K.fence(root, Vector3.new(48, 0, -18), Vector3.new(47, 0, 6))
	K.fence(root, Vector3.new(22, 0, 56), Vector3.new(40, 0, 57))
	for _, b in { { -40, -8, 1 }, { -24, -30, 1.1 }, { 12, -40, 1 }, { 46, -14, 1.2 }, { 41, 34, 1 }, { -4, 60, 1 }, { -46, 16, 1.1 }, { 24, 50, 0.9 } } do
		K.bush(root, Vector3.new(b[1], 0.2, b[2]), b[3], rgb(92, 152, 86), if rng:NextNumber() < 0.5 then rgb(232, 90, 100) else rgb(246, 214, 110))
	end
	for _, t in { { -50, -14, 1.1 }, { 22, -46, 1.2 }, { 54, -8, 1 }, { -30, 68, 1.15 }, { 46, 58, 0.9 } } do K.roundTree(root, Vector3.new(t[1], 0.2, t[2]), t[3], rgb(104, 166, 88)) end
	task.wait()
	V.pond(root)
	V.hill(root)
end

function V.pond(root: Instance)
	local c = W.Pond.center
	local dist = W.shore
	K.paint(root, c.X - 30, c.Z - 30, c.X + 30, c.Z + 30, 2, 0.5, function(x, z)
		local d = dist(x, z)
		if d > 21 then return nil end
		if d > 19.4 then return C.foam end
		if d > 15 then return rgb(104, 186, 226) end
		if d > 9 then return C.water end
		return C.waterDeep
	end, { shadow = false, name = "Water" })
	K.paint(root, c.X - 32, c.Z - 32, c.X + 32, c.Z + 32, 2, 0.85, function(x, z)
		local d = dist(x, z)
		if d <= 21 or d > 25.5 then return nil end
		if d > 24 then return rgb(140, 172, 100) end
		return if math.noise(x * 0.3, z * 0.3, 5) > 0.2 then C.sandDark else C.sand
	end)
	-- cais em tábuas
	local dock = K.model(root, "Dock")
	for i = 0, 11 do box(dock, CFrame.new(-42, 1.55, 31.5 + i * 1.2), 4.4 + (i % 3) * 0.25, 0.4, 1.05, if i % 2 == 0 then C.woodLight else shade(C.woodLight, -0.12), { solid = true }) end
	for _, z in { 33, 38.4, 44 } do for _, x in { -44.3, -39.7 } do box(dock, CFrame.new(x, 1.6, z), 0.6, 3.2, 0.6, C.woodDark, { solid = true }) end end
	K.lamp(root, Vector3.new(-44.8, 0.4, 45.2), Vector3.new(-42, 0, 40))
	-- as duas varas da Mara, fincadas lado a lado, e as duas canecas entre elas. A dela (MaraRod) some só na tela enquanto está na mão dela
	for i, x in { -43.6, -40.4 } do
		local wood = if i == 1 then C.woodDark else C.woodLight -- a escura e gasta é a do pai
		local o = { tag = if i == 2 then "MaraRod" else nil, shadow = false }
		local out = if i == 1 then -0.3 else 0.3
		local R = CFrame.new(x, 1.75, 44.4) * CFrame.Angles(0.62, 0, -out * 0.6)
		box(dock, CFrame.new(x, 2.1, 44.4), 0.6, 0.8, 0.6, C.stoneDark)
		box(dock, R * CFrame.new(0, 2.4, 0), 0.26, 4.8, 0.26, wood, o)
		box(dock, R * CFrame.new(0, 0.9, 0), 0.4, 0.9, 0.4, if i == 1 then C.red else rgb(86, 122, 178), o)
		box(dock, R * CFrame.new(0, 6, 0), 0.16, 2.6, 0.16, shade(wood, 0.12), o)
		local tip = (R * CFrame.new(0, 7.2, 0)).Position
		box(dock, CFrame.new(tip.X, (tip.Y + 0.6) / 2, tip.Z), 0.08, tip.Y - 0.6, 0.08, C.cream, o)
		box(dock, CFrame.new(tip.X, 0.75, tip.Z), 0.5, 0.5, 0.5, C.red, { tag = if i == 2 then "MaraRod" else "Sway", shadow = false }) -- boia
	end
	for i, x in { -42.6, -41.5 } do
		box(dock, CFrame.new(x, 2.1, 43.2), 0.6, 0.7, 0.6, if i == 1 then C.cream else rgb(120, 170, 200))
		box(dock, CFrame.new(x, 2.42, 43.2), 0.42, 0.1, 0.42, rgb(150, 90, 50), { shadow = false })
		box(dock, CFrame.new(x + (if i == 1 then -0.42 else 0.42), 2.1, 43.2), 0.26, 0.34, 0.14, if i == 1 then C.cream else rgb(120, 170, 200), { shadow = false })
	end
	-- barco
	local B = K.at(Vector3.new(-52, 0.5, 45), 35)
	local boat = K.model(root, "Boat")
	box(boat, B * CFrame.new(0, 0.35, 0), 3, 0.5, 6.4, C.wood, { solid = true })
	for _, x in { -1.5, 1.5 } do box(boat, B * CFrame.new(x, 0.95, 0), 0.4, 1.2, 6.4, shade(C.red, 0.05)) end
	for _, z in { -3.3, 3.3 } do box(boat, B * CFrame.new(0, 0.95, z), 2.6, 1.2, 0.5, shade(C.red, -0.1)) end
	box(boat, B * CFrame.new(0, 1.1, 0.6), 2.8, 0.25, 1, C.woodLight)
	box(boat, B * CFrame.new(0.6, 1.5, -1) * CFrame.Angles(0.1, 0.5, 0.1), 0.25, 0.25, 6, C.woodLight)
	-- vitórias-régias e juncos
	for _, p in { { -58, 56, 1.2 }, { -55, 60, 0.9 }, { -44, 60, 1.1 }, { -40, 56, 0.8 }, { -62, 50, 1 } } do
		box(root, K.at(Vector3.new(p[1], 0.6, p[2]), p[1] * 7), 2.6 * p[3], 0.18, 2.6 * p[3], rgb(104, 184, 112), { shadow = false })
		if p[3] > 0.95 then box(root, K.at(Vector3.new(p[1] + 0.4, 0.95, p[2]), 45), 0.9, 0.6, 0.9, rgb(250, 170, 200)) end
	end
	for _, p in { { -66, 42 }, { -68, 58 }, { -58, 71 }, { -36, 68 }, { -30, 56 } } do
		for i = 1, 6 do
			local h = rng:NextNumber(2.6, 5)
			local at = Vector3.new(p[1] + rng:NextNumber(-2, 2), 0.6, p[2] + rng:NextNumber(-2, 2))
			box(root, CFrame.new(at + Vector3.new(0, h / 2, 0)), 0.3, h, 0.3, K.vary(rgb(98, 156, 92), 0.1), { tag = "Sway", shadow = false })
			if i % 2 == 0 then box(root, CFrame.new(at + Vector3.new(0, h, 0)), 0.55, 1.3, 0.55, rgb(134, 90, 62), { tag = "Sway", shadow = false }) end
		end
	end
	K.rock(root, Vector3.new(-70, 0.3, 50), 1.2) K.rock(root, Vector3.new(-46, 0.3, 74), 1) K.rock(root, Vector3.new(-28, 0.3, 64), 0.8)
	-- as pistas da Mara em cena: pegadas, rede rasgada, bilhete no cais
	for i = 0, 4 do box(root, K.at(Vector3.new(-30 - i * 1.3, 0.95, 46 + (i % 2) * 0.9), 20), 0.7, 0.06, 1.1, rgb(150, 120, 90), { shadow = false }) end
	for i = 0, 3 do
		box(root, CFrame.new(-62 + (i - 1.5) * 0.9, 1, 66), 0.16, 0.14, 3.4, C.cream, { shadow = false })
		box(root, CFrame.new(-62, 1.02, 66 + (i - 1.5) * 0.9), 3.4, 0.14, 0.16, C.cream, { shadow = false })
	end
	box(root, K.at(Vector3.new(-42, 1.85, 38.5), 25), 0.9, 0.08, 1.2, C.cream, { shadow = false })
end

function V.hill(root: Instance)
	local c = W.Hill.center
	local m = K.model(root, "Hill")
	-- três degraus de terra com grama em cima, borda em pixel
	for i, t in { { 17.5, 0.4, 2.1, rgb(150, 112, 78) }, { 14.5, 2.1, 3.7, rgb(138, 100, 72) }, { 12, 3.7, 5.2, rgb(128, 92, 68) } } do
		local r, y0, y1, dirt = t[1] :: number, t[2] :: number, t[3] :: number, t[4] :: Color3
		for z = -18, 16, 2 do
			local w = 0
			for x = 0, 18, 2 do if math.sqrt(x * x + (z + 1) ^ 2) + math.noise(z * 0.2, i * 3) * 2 < r then w = x + 2 end end
			if w > 0 then
				box(m, CFrame.new(c.X, (y0 + y1) / 2 - 0.3, c.Z + z + 1), w * 2, y1 - y0 - 0.6, 2, K.vary(dirt, 0.05), { solid = true })
				box(m, CFrame.new(c.X, y1 - 0.3, c.Z + z + 1), w * 2 + 0.4, 0.6, 2, if (z / 2) % 2 == 0 then rgb(132, 186, 104) else rgb(124, 176, 98), { solid = true })
			end
		end
	end
	-- escada de pedra, de frente para a trilha
	for i = 0, 8 do box(m, CFrame.new(c.X, 0.3 + i * 0.29, c.Z - 20 + i * 1.3), 5.4, 0.6 + i * 0.58, 1.4, if i % 2 == 0 then C.stone else shade(C.stone, 0.1), { solid = true }) end
	-- moinho: as pás giram no cliente
	local M = K.face(Vector3.new(65, 5.2, 54), Vector3.new(0, 0, 0))
	local mill = K.model(root, "Mill")
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, col: Color3, o: any?) return box(mill, M * CFrame.new(x, y, z), sx, sy, sz, col, o) end
	b(0, 0.6, 0, 8.6, 1.2, 8.6, C.stone, { solid = true })
	for i = 0, 3 do b(0, 3.2 + i * 3.8, 0, 7.4 - i * 0.9, 3.8, 7.4 - i * 0.9, if i % 2 == 0 then C.plaster else shade(C.plaster, -0.05), { solid = true }) end
	for i = 1, 3 do b(0, 1.3 + i * 3.8, 0, 8 - i * 0.9, 0.5, 8 - i * 0.9, C.wood) end
	for i = 0, 3 do b(0, 16.9 + i * 1.1, 0, 6.6 - i * 1.6, 1.15, 6.6 - i * 1.6, if i % 2 == 0 then rgb(196, 92, 76) else rgb(214, 112, 90)) end
	b(0, 3.1, 3.75, 2.8, 4.6, 0.4, C.woodDark) b(0, 3, 3.95, 2.1, 4, 0.3, rgb(92, 136, 170)) b(0.7, 3, 4.15, 0.3, 0.3, 0.2, C.gold)
	b(0, 9.2, 2.95, 1.8, 2, 0.5, C.woodDark) b(0, 9.2, 3.1, 1.2, 1.4, 0.4, C.warm, { tag = "NightLight", name = "Glass" })
	b(0, 14.4, 3.2, 1.1, 1.1, 2.4, C.woodDark)
	local blades = K.model(mill, "Blades")
	blades:SetAttribute("Hub", M * CFrame.new(0, 14.4, 4.4))
	CollectionService:AddTag(blades, "Windmill")
	for i = 0, 3 do
		local r = M * CFrame.new(0, 14.4, 4.4) * CFrame.Angles(0, 0, i * math.pi / 2)
		box(blades, r * CFrame.new(0, 5, 0), 0.45, 9.6, 0.4, C.wood)
		box(blades, r * CFrame.new(1.1, 5.6, 0.05), 1.9, 7.4, 0.2, C.cream)
		for j = 0, 3 do box(blades, r * CFrame.new(1.1, 2.6 + j * 2, 0.12), 2, 0.2, 0.25, C.woodLight) end
	end
	box(blades, M * CFrame.new(0, 14.4, 4.7), 1.3, 1.3, 0.8, C.gold)
	K.fence(root, Vector3.new(50, 5.2, 44), Vector3.new(50, 5.2, 55), C.cream)
	K.hay(root, Vector3.new(56, 5.2, 58), 30) K.crate(root, Vector3.new(59, 5.2, 47), 15)
	-- as pistas do Tito: pena azul, marcas de garra, sino quebrado
	box(root, CFrame.new(58, 5.6, 40) * CFrame.Angles(0, 0.4, 0.7), 0.4, 1.9, 0.12, rgb(96, 170, 240), { shadow = false })
	K.rock(root, Vector3.new(57, 3.6, 39), 0.5)
	for i = 0, 7 do box(root, CFrame.new(80, 0.5, 10) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(3.4, 0, 0) * CFrame.Angles(0, 0.4, 0), 0.25, 0.1, 1.7, rgb(92, 72, 62), { shadow = false }) end
	local B = K.at(Vector3.new(68, 0.4, 28), -20)
	local arch = K.model(root, "BellArch")
	for _, x in { -1.6, 1.6 } do box(arch, B * CFrame.new(x, 2.4, 0), 0.5, 4.8, 0.5, C.woodDark, { solid = true }) end
	box(arch, B * CFrame.new(0, 4.8, 0), 4.4, 0.5, 0.6, C.wood)
	box(arch, B * CFrame.new(0.3, 0.8, 1.2) * CFrame.Angles(0.9, 0, 0.5), 1.8, 1.6, 1.8, C.gold, { tag = "TitoBell" })
	box(arch, B * CFrame.new(0.3, 0.45, 2) * CFrame.Angles(0.9, 0, 0.5), 2.4, 0.5, 2.4, shade(C.gold, -0.15), { tag = "TitoBell" })
end
return V
