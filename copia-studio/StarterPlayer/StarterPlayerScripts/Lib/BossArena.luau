--!strict
-- O covil de cada Chefe: a forja, a toca e o pico. Cada um tem fundo próprio e muda de verdade a cada fase.
-- Usa as ferramentas do ArenaScene (K). Cada construtor devolve o que roda a cada quadro: (tempo, dt, fase).
local TweenService = game:GetService("TweenService")
local B = {}
local rgb = Color3.fromRGB
local NEON = { Material = Enum.Material.Neon }
local SHADOW = { CastShadow = true }
type Tick = (number, number, number) -> ()

B.THEMES = {
	forjao = { ground = rgb(46, 32, 38), patch = rgb(58, 40, 44), stone = rgb(100, 78, 82), stone2 = rgb(74, 56, 66), rune = rgb(255, 118, 40), far = rgb(70, 44, 56), mid = rgb(58, 40, 50), tint = rgb(255, 234, 218), prop = "ruin", air = "ember" },
	tocaia = { ground = rgb(50, 38, 42), patch = rgb(62, 48, 48), stone = rgb(108, 88, 78), stone2 = rgb(80, 64, 62), rune = rgb(255, 196, 110), far = rgb(44, 34, 46), mid = rgb(54, 42, 50), tint = rgb(255, 242, 226), prop = "cave", air = "dust" },
	ventania = { ground = rgb(214, 230, 244), patch = rgb(232, 242, 250), stone = rgb(150, 156, 168), stone2 = rgb(110, 118, 138), rune = rgb(150, 250, 220), far = rgb(120, 140, 172), mid = rgb(104, 124, 152), tint = rgb(244, 250, 255), prop = "tree", air = "gale" },
} :: { [string]: any }

local make: { [string]: (any) -> Tick } = {}

-- céu próprio do covil, em faixas de pixel. Não depende da hora do dia do mapa e muda de cor aos poucos a cada fase.
-- pal[fase] = { alto, meio, horizonte }; devolve o que pinta: (fase, passo em segundos, clarão 0..1)
local ROWS = 22
local function backdrop(K: any, pal: { { Color3 } }, z: number, cloud: Color3?): (number, number, number) -> ()
	local p = K.part("Block", Vector3.new(1300, 330, 1), CFrame.new(K.at(0, 70, z)) * CFrame.Angles(0, math.pi, 0), pal[1][2])
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front g.LightInfluence = 0 g.Brightness = 1 g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize = Vector2.new(1300, 330) g.MaxDistance = 0 g.Parent = p
	local bands: { Frame } = {}
	for i = 1, ROWS do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0 f.Size = UDim2.new(1, 0, 1 / ROWS, 1) f.Position = UDim2.fromScale(0, (i - 1) / ROWS) f.Parent = g
		bands[i] = f
	end
	local puffs: { { f: Frame, x: number, v: number } } = {}
	if cloud then
		for i = 1, 44 do
			local f = Instance.new("Frame")
			local x, y, w = K.rng:NextNumber(), 0.2 + (i % 13) * 0.034, K.rng:NextInteger(5, 14) * 8
			f.BorderSizePixel = 0 f.BackgroundColor3 = cloud f.BackgroundTransparency = 0.45 f.ZIndex = 2
			f.Size = UDim2.fromOffset(w, 8 + (i % 2) * 8) f.Position = UDim2.new(x, 0, math.floor(y * 330 / 8) * 8 / 330, 0) f.Parent = g
			puffs[i] = { f = f, x = x, v = 0.004 + (i % 3) * 0.003 }
		end
	end
	local k = 1
	local painted = -1
	return function(stage, step, flash)
		k += (stage - k) * (1 - math.exp(-1.1 * step))
		for _, c in puffs do
			c.x = (c.x + c.v * step * stage) % 1.1
			c.f.Position = UDim2.new(c.x - 0.1, 0, c.f.Position.Y.Scale, 0)
		end
		local key = k + flash * 10
		if math.abs(key - painted) < 0.004 then return end
		painted = key
		local lo = math.clamp(math.floor(k), 1, 2)
		local t = math.clamp(k - lo, 0, 1)
		local a, b = pal[lo], pal[lo + 1]
		local top, mid, hor = a[1]:Lerp(b[1], t), a[2]:Lerp(b[2], t), a[3]:Lerp(b[3], t)
		for i, f in bands do
			local h = (i - 1) / (ROWS - 1) / 0.72 -- o horizonte fica a 72% da altura; abaixo dele, a mesma cor
			local c = if h < 0.5 then top:Lerp(mid, h * 2) else mid:Lerp(hor, math.min(1, h * 2 - 1))
			f.BackgroundColor3 = c:Lerp(Color3.new(1, 1, 1), flash * 0.45)
		end
		for _, c in puffs do c.f.BackgroundColor3 = (cloud :: Color3):Lerp(top, math.clamp((k - 1) * 0.42, 0, 0.84)):Lerp(Color3.new(1, 1, 1), flash * 0.6) end
	end
end

-- ===== 1. a forja: lagos de lava, a fornalha de boca aberta, quedas de lava e correntes =====
make.forjao = function(K)
	local part, at, rng, shade = K.part, K.at, K.rng, K.shade
	local sky = backdrop(K, {
		{ rgb(28, 18, 36), rgb(74, 34, 48), rgb(168, 70, 48) },
		{ rgb(32, 16, 30), rgb(104, 36, 40), rgb(214, 92, 42) },
		{ rgb(44, 14, 24), rgb(150, 42, 32), rgb(255, 142, 54) },
	}, -178)
	part("Block", Vector3.new(420, 1, 260), CFrame.new(at(0, -0.7, -60)), rgb(44, 30, 38))
	local lava: { BasePart } = {}
	local n0 = rng:NextNumber(0, 60)
	K.paint(at(0, 0, 0), -108, -72, 108, 34, 4, 0.05, 0.3, function(x, z)
		if x * x + z * z < 33 * 33 then return nil end
		local n = math.noise(x * 0.045 + n0, z * 0.07, 9)
		if n > 0.02 and n < 0.3 then return rgb(210, 70, 18) end
		return if n > -0.05 and n <= 0.35 then rgb(74, 42, 40) elseif math.noise(x * 0.16, z * 0.16, n0) > 0.22 then rgb(58, 40, 46) else nil
	end, nil, function(p) if p.Color.R > 0.7 then p.Material = Enum.Material.Neon table.insert(lava, p) end end)
	-- paredão de basalto em colunas
	for i = -13, 13 do
		local x = i * 10
		local z = -66 + (math.abs(x) / 130) ^ 2 * 46 + rng:NextNumber(-3, 3)
		if math.abs(x) < 26 then continue end
		local h = rng:NextNumber(20, 38)
		local c = K.vary(rng, rgb(60, 42, 54), 0.02)
		part("Block", Vector3.new(10.4, h, 10), CFrame.new(at(x, h / 2 - 1, z)), c)
		part("Block", Vector3.new(7, 5, 8), CFrame.new(at(x + rng:NextNumber(-2, 2), h + 1.4, z)), shade(c, 0.07))
		if i % 2 == 0 then part("Block", Vector3.new(0.7, h * 0.7, 0.4), CFrame.new(at(x + 2, h * 0.36, z + 5.1)), rgb(196, 62, 20), NEON) end
	end
	-- a fornalha: corpo em degraus, boca de fogo com dentes de ferro e dois olhos
	local fz = -58
	local body = rgb(84, 74, 92)
	for k, s in { { 52, 14, 18, 0 }, { 44, 12, 16, 14 }, { 34, 9, 14, 26 }, { 20, 6, 12, 35 } } do
		part("Block", Vector3.new(s[1], s[2], s[3]), CFrame.new(at(0, s[4] + s[2] / 2 - 1, fz - 4)), shade(body, -0.1 + k * 0.035))
		part("Block", Vector3.new(s[1] + 1.6, 1.4, s[3] + 1.6), CFrame.new(at(0, s[4] + s[2] - 1, fz - 4)), shade(body, 0.12))
	end
	local mouth: { BasePart } = {}
	for i, r in { { 28, 3 }, { 28, 3 }, { 26, 3 }, { 22, 3 }, { 16, 2.4 } } do
		table.insert(mouth, part("Block", Vector3.new(r[1], r[2] + 0.05, 1), CFrame.new(at(0, 1.4 + (i - 1) * 3, fz + 5.4)), ({ rgb(255, 170, 60), rgb(244, 124, 34), rgb(226, 88, 22), rgb(190, 58, 20), rgb(140, 38, 24) })[i], NEON))
	end
	part("Block", Vector3.new(32, 2, 2.4), CFrame.new(at(0, 15.6, fz + 5.6)), shade(body, 0.16))
	for _, x in { -15.4, 15.4 } do part("Block", Vector3.new(3, 15, 2.4), CFrame.new(at(x, 7, fz + 5.6)), shade(body, 0.08)) end
	local teeth: { { p: BasePart, base: CFrame } } = {}
	for i = -4, 4 do
		local p = part("Block", Vector3.new(1.4, 15, 1.2), CFrame.new(at(i * 3.1, 7.6, fz + 6.4)), rgb(40, 30, 40))
		table.insert(teeth, { p = p, base = p.CFrame })
	end
	local eyes: { BasePart } = {}
	for _, x in { -18, 18 } do -- dos lados, para o texto do turno não cobrir
		part("Block", Vector3.new(7, 6, 1), CFrame.new(at(x, 19.4, fz + 4.4)), rgb(52, 36, 46))
		table.insert(eyes, part("Block", Vector3.new(4.6, 3.6, 1.2), CFrame.new(at(x, 19.4, fz + 4.6)), rgb(120, 40, 20), NEON))
	end
	local glow = Instance.new("PointLight") glow.Color = rgb(255, 120, 50) glow.Range = 34 glow.Brightness = 1.2 glow.Parent = mouth[2]
	for _, x in { -19, 19 } do
		part("Block", Vector3.new(6, 16, 6), CFrame.new(at(x, 40, fz - 6)), shade(body, -0.06))
		local top = part("Block", Vector3.new(7.4, 1.6, 7.4), CFrame.new(at(x, 48, fz - 6)), shade(body, 0.1))
		K.emitter(top, { Texture = K.SMOKE, Color = ColorSequence.new(rgb(90, 66, 78)), Size = NumberSequence.new(6, 16), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(6, 9), Acceleration = Vector3.new(2, 0, 0) }, 3)
	end
	-- quedas de lava: blocos que escorrem
	local falls: { { p: BasePart, x: number, z: number, off: number, v: number } } = {}
	for _, x in { -44, 46 } do
		local z = -47
		part("Block", Vector3.new(9, 30, 1), CFrame.new(at(x, 14, z - 0.6)), rgb(176, 50, 18), NEON)
		part("Block", Vector3.new(14, 3, 5), CFrame.new(at(x, 29.4, z)), rgb(82, 58, 68))
		-- riscos finos e compridos, cada um na sua velocidade
		for i = 0, 9 do table.insert(falls, { p = part("Block", Vector3.new(rng:NextNumber(0.5, 1.3), rng:NextNumber(3, 8), 1.2), CFrame.new(at(x, 0, z)), rgb(244, 120, 40):Lerp(rgb(255, 190, 80), rng:NextNumber()), NEON), x = x - 3.8 + i * 0.84, z = z + (i % 3) * 0.1, off = rng:NextNumber(0, 28), v = rng:NextNumber(6, 12) }) end
	end
	-- correntes penduradas e bigornas
	for _, x in { -30, -23, 24, 31 } do
		for i = 0, 9 do K.swing(part("Block", if i % 2 == 0 then Vector3.new(1.5, 2.1, 0.5) else Vector3.new(0.5, 2.1, 1.5), CFrame.new(at(x, 40 - i * 1.9, -34)), rgb(82, 72, 92)), 0.08 * i, x) end
		K.swing(part("Block", Vector3.new(3.4, 1.2, 1.2), CFrame.new(at(x, 20.8, -34)), rgb(108, 96, 116)), 0.8, x)
	end
	for _, q in { { -36, -20, 0.5 }, { 38, -16, -0.4 }, { -20, -33, 0.2 } } do
		local cf = CFrame.new(at(q[1], 0, q[2])) * CFrame.Angles(0, q[3], 0)
		part("Block", Vector3.new(4, 2, 3), cf * CFrame.new(0, 1, 0), rgb(66, 56, 74), SHADOW) part("Block", Vector3.new(2.4, 2, 2), cf * CFrame.new(0, 3, 0), rgb(82, 72, 92)) part("Block", Vector3.new(7, 2, 3), cf * CFrame.new(0, 5, 0), rgb(108, 98, 120), SHADOW)
		part("Block", Vector3.new(2.6, 0.4, 1), cf * CFrame.new(0.4, 6.2, 0), rgb(255, 128, 40), NEON)
	end
	local lastGlow, open = 0, 0
	return function(now, dt, stage)
		for _, f in falls do
			local y = 27 - (now * f.v + f.off) % 27
			f.p.CFrame = CFrame.new(at(f.x, y, f.z))
		end
		-- a cada fase a grade sobe um pouco: a fornalha abre a boca
		open += ((stage - 1) * 5.6 - open) * (1 - math.exp(-1.6 * dt))
		for i, t in teeth do t.p.CFrame = t.base + Vector3.new(0, open + (if stage == 3 then math.sin(now * 2 + i) * 0.25 else 0), 0) end
		if now - lastGlow < 0.1 then return end
		sky(stage, now - lastGlow, 0)
		lastGlow = now
		local heat = (stage - 1) * 0.28
		for i, p in lava do p.Color = rgb(170, 48, 16):Lerp(rgb(255, 148, 48), math.clamp(0.3 + heat + 0.25 * math.sin(now * 1.1 + i * 0.7), 0, 1)) end
		for i, p in eyes do p.Color = rgb(90, 30, 20):Lerp(rgb(255, 206, 90), math.clamp((stage - 1) * 0.5 + 0.12 * math.sin(now * 2.4 + i), 0, 1)) end
		glow.Brightness = 0.5 + stage * 0.6 + math.sin(now * 5) * 0.2
	end
end

-- ===== 2. a toca: caverna fechada, costelas de um bicho antigo, placas de nomes e olhos no escuro =====
-- Ela se fecha fase a fase: na 2ª as costelas pendem para dentro, os dentes do teto descem e a parede do fundo racha em brasa;
-- na 3ª a parede abre e atrás dela há uma garganta que respira. Quem luta percebe que está dentro da boca.
make.tocaia = function(K)
	local part, at, rng, shade = K.part, K.at, K.rng, K.shade
	part("Block", Vector3.new(420, 1, 260), CFrame.new(at(0, -0.6, -60)), rgb(50, 38, 42))
	local n0 = rng:NextNumber(0, 60)
	K.paint(at(0, 0, 0), -100, -60, 100, 34, 5, 0.1, 0.2, function(x, z)
		if x * x + z * z < 26 * 26 then return nil end
		local n = math.noise(x * 0.06 + n0, z * 0.08, 3)
		return if n > 0.2 then rgb(66, 50, 50) elseif n < -0.25 then rgb(40, 30, 38) else nil
	end)
	-- paredes: três alturas, mais escuras em cima; nas pontas chegam perto
	local wall = rgb(66, 50, 56)
	local shut: { { p: BasePart, b: CFrame, side: number, far: number } } = {}
	for i = -15, 15 do
		local x = i * 9
		local z = -56 + (math.abs(x) / 135) ^ 2 * 62 + rng:NextNumber(-3, 3)
		local h = rng:NextNumber(9, 15)
		local low = part("Block", Vector3.new(10, h, 14), CFrame.new(at(x, h / 2 - 1, z)), K.vary(rng, wall, 0.015))
		local mid = part("Block", Vector3.new(10, 17, 16), CFrame.new(at(x + rng:NextNumber(-2, 2), h + 7, z - 3.5)), K.vary(rng, shade(wall, -0.22), 0.012))
		if math.abs(i) <= 2 then -- as cinco do meio correm para os lados
			local side = if i == 0 then 0 elseif i < 0 then -1 else 1
			for _, p in { low, mid } do table.insert(shut, { p = p, b = p.CFrame, side = side, far = if math.abs(i) == 2 then 0.55 else 1 }) end
		end
		part("Block", Vector3.new(10.4, 34, 18), CFrame.new(at(x, h + 31, z - 5 + rng:NextNumber(-1, 1))), K.vary(rng, shade(wall, -0.46), 0.01))
	end
	-- fundo escuro atrás de tudo, para o céu não vazar entre as pedras
	part("Block", Vector3.new(700, 150, 2), CFrame.new(at(0, 40, -96)), shade(wall, -0.7))
	-- teto com dentes de pedra
	local fangs: { { p: BasePart, b: CFrame, f: number } } = {}
	for i = -8, 8 do
		local x = i * 13 + rng:NextNumber(-3, 3)
		local z = rng:NextNumber(-44, -26)
		local y, w = 44, rng:NextNumber(6, 9)
		local c = K.vary(rng, shade(wall, -0.3), 0.015)
		for k = 1, 4 do
			local seg = rng:NextNumber(3, 6.5)
			local p = part("Block", Vector3.new(w, seg, w), CFrame.new(at(x, y - seg / 2, z)) * CFrame.Angles(0, k * 0.4, 0), if k > 2 then c:Lerp(rgb(196, 176, 150), (k - 2) * 0.36) else shade(c, k * 0.05))
			table.insert(fangs, { p = p, b = p.CFrame, f = 0.8 + (i % 3) * 0.2 })
			y -= seg w *= 0.62
		end
	end
	part("Block", Vector3.new(260, 4, 90), CFrame.new(at(0, 46, -34)), shade(wall, -0.6))
	-- costelas: o jogador luta dentro do que sobrou de algo enorme
	local bone, bone2 = rgb(214, 198, 172), rgb(168, 148, 136)
	local ribs: { { p: BasePart, b: CFrame, foot: CFrame, side: number } } = {}
	for i = -3, 4 do
		local x = i * 13 - 6
		local z = -33 - math.abs(x) * 0.05
		local foot = CFrame.new(at(x, 0, z))
		for k = 0, 5 do
			local a = k / 5
			local y = 1.6 + k * 3.7
			local p = part("Block", Vector3.new(2.5 - a * 0.9, 4.3, 2.5 - a * 0.9), CFrame.new(at(x + math.sin(a * 2.2) * 4.6, y, z + a * a * 7)) * CFrame.Angles(a * 0.42, 0, -0.3 + a * 0.62), if k % 2 == 0 then bone else shade(bone, -0.07), if k < 3 then SHADOW else nil)
			table.insert(ribs, { p = p, b = p.CFrame, foot = foot, side = if x < 0 then 1 else -1 })
		end
		part("Block", Vector3.new(4.2, 2, 4), CFrame.new(at(x, 0.8, z)), bone2)
	end
	-- os nomes esquecidos: placas de pedra riscadas
	for i = 1, 11 do
		local a = math.rad(186 + i * 14.5)
		local r = 33 + (i % 2) * 5
		local h = rng:NextNumber(3, 5)
		local cf = CFrame.new(at(math.cos(a) * r * 1.15, 0, math.sin(a) * r * 0.86)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.12, 0.12))
		part("Block", Vector3.new(2.8, h, 0.8), cf * CFrame.new(0, h / 2, 0), rgb(122, 112, 122), SHADOW)
		part("Block", Vector3.new(1.9, 0.6, 0.8), cf * CFrame.new(0, h + 0.3, 0), rgb(122, 112, 122))
		for k = 1, 2 do part("Block", Vector3.new(1.7 - k * 0.3, 0.26, 0.1), cf * CFrame.new(0, h - k * 0.9, 0.42), rgb(66, 56, 72)) end
	end
	-- a garganta, escondida atrás da parede até ela abrir: anéis de carne, cada um menor e mais fundo, e a brasa lá no fim
	local flesh = { rgb(56, 24, 36), rgb(78, 26, 36), rgb(108, 30, 36), rgb(146, 40, 36) }
	local gullet: { { p: BasePart, o: Vector3, k: number } } = {}
	for k = 1, 4 do
		local z, w, h = -64 - k * 7, 34 - k * 5, 30 - k * 3.6
		for _, q in { { 0, h, w + 8, 7 }, { 0, -1.4, w + 8, 5 }, { -w / 2 - 3, h / 2, 7, h }, { w / 2 + 3, h / 2, 7, h }, { -w / 2 + 1.4, h - 3.4, 5, 5 }, { w / 2 - 1.4, h - 3.4, 5, 5 } } do
			local o = Vector3.new(q[1] - 2, q[2], z)
			table.insert(gullet, { p = part("Block", Vector3.new(q[3], q[4], 6), CFrame.new(at(o.X, o.Y, o.Z)), flesh[k]), o = o, k = k })
		end
	end
	local pit = part("Block", Vector3.new(16, 18, 1), CFrame.new(at(-2, 8, -94.4)), rgb(60, 16, 26), NEON)
	-- dentes de baixo, enterrados atrás da plataforma: sobem na 2ª e na 3ª fase
	local lower: { { p: BasePart, b: CFrame, f: number } } = {}
	for i = -6, 6 do
		local x = i * 8.4 - 2
		local z = -36 - (1 - math.abs(i) / 6) * 8
		local h = 9 + (i % 2) * 3
		for k = 0, 2 do
			local p = part("Block", Vector3.new(4.6 - k * 1.4, h / 3 + 0.2, 4 - k * 1.2), CFrame.new(at(x, -h + h / 6 + k * h / 3, z)), shade(bone, -0.16 + k * 0.08))
			table.insert(lower, { p = p, b = p.CFrame, f = h })
		end
	end
	-- cogumelos que dão a luz da caverna
	local shrooms: { { cap: BasePart, tip: BasePart, a: Color3, b: Color3, l: PointLight } } = {}
	for i, q in { { -40, -14, 1.6 }, { -33, -26, 1.1 }, { 39, -12, 1.5 }, { 30, -27, 1.2 }, { -52, -24, 2.2 }, { 54, -26, 2 }, { 4, -31, 1 } } do
		local c, pos = q[3], at(q[1], 0, q[2])
		part("Block", Vector3.new(0.8, 2.4, 0.8) * c, CFrame.new(pos + Vector3.new(0, 1.2 * c, 0)), rgb(226, 210, 190))
		local cap = part("Block", Vector3.new(3, 1, 3) * c, CFrame.new(pos + Vector3.new(0, 2.7 * c, 0)), if i % 2 == 0 then rgb(60, 170, 150) else rgb(196, 104, 30), NEON)
		local tip = part("Block", Vector3.new(1.7, 0.6, 1.7) * c, CFrame.new(pos + Vector3.new(0, 3.5 * c, 0)), if i % 2 == 0 then rgb(110, 214, 190) else rgb(226, 146, 60), NEON)
		local l = Instance.new("PointLight") l.Color = cap.Color:Lerp(Color3.new(1, 1, 1), 0.2) l.Range = 22 l.Brightness = 1.8 l.Parent = cap
		table.insert(shrooms, { cap = cap, tip = tip, a = cap.Color, b = tip.Color, l = l })
	end
	-- um furo no teto: feixe de luz com poeira
	for k = 0, 2 do part("Block", Vector3.new(10 - k * 3, 52, 6 - k * 2), CFrame.new(at(-9, 22, -14)) * CFrame.Angles(0, 0, 0.2), rgb(255, 236, 190), { Transparency = 0.965, Material = Enum.Material.Neon }) end
	-- olhos no escuro: aparecem com as fases
	local eyes: { { a: BasePart, b: BasePart, t: number, need: number } } = {}
	for i = 1, 12 do
		local x = rng:NextNumber(-74, 74)
		local y = rng:NextNumber(13, 27)
		local z = -46 + (math.abs(x) / 135) ^ 2 * 62
		local s = rng:NextNumber(0.7, 1.3)
		local function eye(dx: number): BasePart return part("Block", Vector3.new(1.3 * s, 1 * s, 0.4), CFrame.new(at(x + dx * s, y, z)), rgb(255, 214, 84), { Material = Enum.Material.Neon, Transparency = 1 }) end
		table.insert(eyes, { a = eye(-1.1), b = eye(1.1), t = rng:NextNumber(0, 6), need = if i <= 5 then 2 else 3 })
	end
	local fallAt, close, breath, lastWarm, lastRib = 0, 0, 0, -1, -1
	local dead, hot = rgb(40, 30, 38), rgb(226, 74, 40)
	return function(now, dt, stage)
		-- close: 0 aberta, 1 na 2ª fase, 2 na 3ª. Teto, chão e parede só andam durante a virada
		local goal = stage - 1
		if math.abs(goal - close) > 0.004 then
			close += (goal - close) * (1 - math.exp(-1.7 * dt))
			if math.abs(goal - close) <= 0.004 then close = goal end
			for _, q in fangs do K.move(q.p, q.b - Vector3.new(0, close * 6.4 * q.f, 0)) end
			for _, q in lower do K.move(q.p, q.b + Vector3.new(0, close * 0.5 * q.f, 0)) end
			-- a rocha do fundo treme, racha (2ª) e abre (3ª)
			local gap = 2.2 * math.min(close, 1) + math.max(0, close - 1) * 10
			for _, q in shut do K.move(q.p, q.b + Vector3.new(q.side * gap * q.far, if q.side == 0 then -math.max(0, close - 0.7) * 26 else 0, 0)) end
			for _, m in shrooms do
				local k = math.clamp(close / 2, 0, 1)
				m.cap.Color = m.a:Lerp(dead, k) m.tip.Color = m.b:Lerp(dead, k * 0.9) m.l.Brightness = 1.8 * (1 - k)
			end
		end
		-- as costelas sobem e descem bem devagar: a caverna respira desde o começo
		if now - lastRib > 0.066 then
			lastRib = now
			local lift = math.sin(now * 1.2) * math.rad(1.6)
			for _, q in ribs do K.move(q.p, q.foot * CFrame.Angles(close * 0.11, 0, -q.side * (close * math.rad(11) + lift)) * q.foot:ToObjectSpace(q.b)) end
		end
		-- a garganta também: 1 vez a cada 4 s
		if close > 0.1 and now - lastWarm > 0.066 then
			lastWarm = now
			breath = 0.5 + 0.5 * math.sin(now * 1.6)
			local power = math.clamp(close / 2, 0, 1)
			pit.Color = rgb(60, 16, 26):Lerp(hot, power * (0.45 + 0.4 * breath))
			if close > 1 then for _, q in gullet do K.move(q.p, CFrame.new(at(-2 + (q.o.X + 2) * (1 - breath * 0.05 * q.k), q.o.Y + (if q.o.Y > 8 then -breath * q.k * 0.5 else 0), q.o.Z))) end end
		end
		for _, e in eyes do
			local on = stage >= e.need and (now + e.t) % 5.2 > 0.22
			local tr = if on then 0 else 1
			if e.a.Transparency ~= tr then e.a.Transparency = tr e.b.Transparency = tr end
		end
		-- pedrinhas caem do teto conforme ele se enfurece
		if stage >= 2 and now > fallAt then
			fallAt = now + (if stage == 3 then 0.5 else 1.2)
			local p = part("Block", Vector3.one * rng:NextNumber(0.6, 1.6), CFrame.new(at(rng:NextNumber(-40, 40), 42, rng:NextNumber(-30, -16))) * CFrame.Angles(now, now * 2, 0), rgb(110, 90, 88))
			local tw = TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(p.Position.X, at(0, 0.4, 0).Y, p.Position.Z) * CFrame.Angles(now + 3, now, 2) })
			tw.Completed:Once(function() p:Destroy() end)
			tw:Play()
		end
	end
end

-- ===== 3. o pico: plataforma no céu, mar de nuvens, arcos partidos, bandeiras e tempestade chegando =====
make.ventania = function(K)
	local part, at, rng, shade = K.part, K.at, K.rng, K.shade
	local sky = backdrop(K, {
		{ rgb(58, 122, 190), rgb(126, 186, 226), rgb(232, 240, 236) },
		{ rgb(48, 74, 134), rgb(112, 124, 176), rgb(240, 190, 168) },
		{ rgb(24, 26, 58), rgb(52, 58, 104), rgb(122, 118, 160) },
	}, -190, rgb(250, 252, 255))
	-- a rocha embaixo da plataforma
	for k, s in { { 52, 5 }, { 42, 7 }, { 28, 9 } } do part("Block", Vector3.new(s[1], s[2], s[1]), CFrame.new(at(0, -1 - k * 5, 0)) * CFrame.Angles(0, k * 0.5, 0), shade(rgb(96, 104, 124), -k * 0.08)) end
	-- mar de nuvens: placas que passam devagar, três profundidades
	local clouds: { { p: BasePart, x: number, y: number, z: number, v: number, c: Color3 } } = {}
	local sea = part("Block", Vector3.new(520, 1, 330), CFrame.new(at(0, -17, -70)), rgb(168, 194, 222))
	for i = 1, 62 do
		local z = -170 + (i % 21) * 10 + rng:NextNumber(-3, 3)
		local x = rng:NextNumber(-190, 190)
		local w = rng:NextNumber(22, 52)
		local y = -15 + (i % 3) * 2.4
		local c = rgb(206, 224, 242):Lerp(rgb(252, 254, 255), (i % 3) / 2)
		local p = part("Block", Vector3.new(w, 4.5, rng:NextNumber(12, 20)), CFrame.new(at(x, y, z)), c)
		table.insert(clouds, { p = p, x = x, y = y, z = z, v = 1.6 + (i % 3) * 0.8, c = c })
	end
	-- picos com neve saindo das nuvens
	for i = 0, 6 do
		local x = -160 + i * 53 + rng:NextNumber(-10, 10)
		local w, h = rng:NextNumber(34, 56), rng:NextNumber(26, 52)
		if math.abs(x) < 20 then h *= 0.6 end
		local y = -16
		local col = K.vary(rng, rgb(116, 134, 166), 0.02)
		for k = 1, 6 do
			local seg = h * (0.27 - k * 0.028)
			part("Block", Vector3.new(w, seg, 24 - k * 2), CFrame.new(at(x + rng:NextNumber(-1, 1) * 1.6, y + seg / 2, -128 - (i % 2) * 18)), if k >= 5 then rgb(240, 246, 252) elseif k == 4 then rgb(188, 204, 226) else shade(col, -0.05 + k * 0.03))
			y += seg - 0.2 w *= 0.7
		end
	end
	-- anel de arcos partidos com bandeiras
	local stone = rgb(146, 154, 172)
	for i = 0, 6 do
		local a = math.rad(200 + i * 23.3)
		local x, z = math.cos(a) * 31, math.sin(a) * 31
		local h = 11 + (i % 3) * 3.4
		part("Block", Vector3.new(4.6, 1.8, 4.6), CFrame.new(at(x, 0.9, z)), shade(stone, -0.14), SHADOW)
		part("Block", Vector3.new(2.8, h, 2.8), CFrame.new(at(x, 1.6 + h / 2, z)), stone, SHADOW)
		part("Block", Vector3.new(3.8, 1.2, 3.8), CFrame.new(at(x, 2 + h, z)), shade(stone, 0.14))
		if i == 1 or i == 4 then -- arco inteiro até o vizinho
			local b = math.rad(200 + (i + 1) * 23.3)
			local x2, z2 = math.cos(b) * 31, math.sin(b) * 31
			local h2 = 11 + ((i + 1) % 3) * 3.4
			local p1, p2 = at(x, 3.4 + h, z), at(x2, 3.4 + h2, z2)
			part("Block", Vector3.new(2.6, 2, (p2 - p1).Magnitude + 3), CFrame.lookAt((p1 + p2) / 2, p2), shade(stone, 0.06))
		end
		for k = 0, 3 do K.swing(part("Block", Vector3.new(2.5, 1.9, 0.16), CFrame.new(at(x + 2.6 + k * 2.3, h - 0.6 - k * 0.5, z + 1)), if k % 2 == 0 then rgb(74, 190, 164) else rgb(238, 246, 250)), 0.3 + k * 0.28, i + k * 0.9) end
	end
	-- pedras que o vento segura no ar
	local rocks: { { p: BasePart, b: Vector3, f: number } } = {}
	for i = 1, 9 do
		local x = (if i % 2 == 0 then 1 else -1) * rng:NextNumber(38, 74)
		local s = rng:NextNumber(4, 10)
		local pos = at(x, rng:NextNumber(-6, 14), rng:NextNumber(-66, -14))
		local p = part("Block", Vector3.new(s, s * 0.7, s), CFrame.new(pos), K.vary(rng, rgb(120, 130, 152), 0.02))
		local g = part("Block", Vector3.new(s * 1.06, s * 0.2, s * 1.06), CFrame.new(pos + Vector3.new(0, s * 0.42, 0)), rgb(112, 196, 152))
		table.insert(rocks, { p = p, b = pos, f = i }) table.insert(rocks, { p = g, b = pos + Vector3.new(0, s * 0.42, 0), f = i })
	end
	-- riscos de vento
	local gusts: { { p: BasePart, y: number, z: number, off: number, v: number } } = {}
	for i = 1, 12 do table.insert(gusts, { p = part("Block", Vector3.new(rng:NextNumber(7, 16), 0.16, 0.16), CFrame.new(at(0, 0, 0)), rgb(236, 250, 255), { Material = Enum.Material.Neon, Transparency = 0.55 }), y = rng:NextNumber(3, 24), z = rng:NextNumber(-30, 6), off = rng:NextNumber(0, 200), v = rng:NextNumber(46, 80) }) end
	local dark, flash, nextFlash, last = 0, 0, 4, 0
	return function(now, dt, stage)
		local gust = 0.7 + stage * 0.45
		for _, g in gusts do
			local x = -110 + (now * g.v * gust + g.off) % 220
			g.p.CFrame = CFrame.new(at(x, g.y + math.sin(now * 2 + g.off) * 0.5, g.z))
		end
		for _, r in rocks do r.p.CFrame = CFrame.new(r.b + Vector3.new(0, math.sin(now * 0.7 + r.f) * 1.4, 0)) * CFrame.Angles(0, now * 0.06 * r.f % 6.28, 0) end
		if now - last < 0.066 then return end
		local step = now - last
		last = now
		-- as nuvens escurecem a cada fase; na última, clareiam por dentro (nunca mais que um clarão a cada 3 s)
		dark += ((stage - 1) * 0.36 - dark) * (1 - math.exp(-1.2 * step))
		flash = math.max(0, flash - step * 3.2)
		if stage == 3 and now > nextFlash then nextFlash = now + rng:NextNumber(3.2, 6) flash = if K.calm then 0.25 else 0.8 end
		sky(stage, step, flash)
		for i, c in clouds do
			c.x += c.v * gust * step
			if c.x > 210 then c.x -= 420 end
			c.p.CFrame = CFrame.new(at(c.x, c.y, c.z))
			if i == 1 then sea.Color = rgb(168, 194, 222):Lerp(rgb(54, 60, 96), dark) end
			c.p.Color = c.c:Lerp(rgb(66, 72, 108), dark):Lerp(rgb(250, 250, 255), if i % 4 == 0 then flash else flash * 0.3)
		end
	end
end

function B.has(species: string): boolean return make[species] ~= nil end
function B.build(species: string, K: any): Tick return make[species](K) end
return B
