--!strict
-- O horizonte de cada elemento, atrás da arena das lutas comuns. Cada um tem um dono e pelo menos duas coisas vivas:
-- fogo = o vulcão que solta fumaça · água = o farol e a baleia · raio = o cristal que as pedras rodeiam · vento = moinhos, pipa e pássaros
-- terra = as mesas e a tartaruga do tamanho de um morro. O assunto fica no vão entre a carta e o inimigo, abaixo do painel de vida.
-- Tudo parado custa só na montagem. O que se mexe vai pela lista de K.move (uma chamada só ao motor) e em passos, como pixel.
local H = {}
local rgb = Color3.fromRGB
local NEON = { Material = Enum.Material.Neon }
type Tick = (number, number) -> () -- (tempo, fase)
local make: { [string]: (any) -> Tick } = {}

-- morro em degraus. slim = quanto cada andar estreita; col(k) = cor do andar k
local function stack(K: any, x: number, y: number, z: number, w: number, h: number, d: number, n: number, slim: number, col: (number) -> Color3): { BasePart }
	local out = {}
	local at = y
	for k = 1, n do
		local seg = h / n
		out[k] = K.part("Block", Vector3.new(w, seg + 0.2, d), CFrame.new(K.at(x + K.rng:NextNumber(-0.02, 0.02) * w, at + seg / 2, z)), col(k))
		at += seg
		w *= slim
		d *= math.max(slim, 0.86)
	end
	return out
end
-- volta v ao começo depois de passar de b (coisas que atravessam o fundo)
local function loop(v: number, a: number, b: number): number return a + (v - a) % (b - a) end
-- pássaro e morcego: duas asas que batem. Cada par é uma linha em flock
local function wings(K: any, n: number, span: number, col: Color3): { { a: BasePart, b: BasePart, f: number } }
	local out = {}
	for i = 1, n do
		local function w(): BasePart return K.part("Block", Vector3.new(span, 0.35, span * 0.5), CFrame.new(K.at(0, -30, -100)), col) end
		out[i] = { a = w(), b = w(), f = i }
	end
	return out
end
local function flap(K: any, w: { a: BasePart, b: BasePart, f: number }, pos: Vector3, span: number, up: number)
	local cf = CFrame.new(pos)
	K.move(w.a, cf * CFrame.Angles(0, 0, up) * CFrame.new(-span / 2, 0, 0))
	K.move(w.b, cf * CFrame.Angles(0, 0, -up) * CFrame.new(span / 2, 0, 0))
end

-- ===== fogo: o vulcão =====
function make.Fire(K): Tick
	local part, at, shade, rng = K.part, K.at, K.shade, K.rng
	local rock = rgb(58, 34, 52)
	-- serra preta e baixa dos lados, para o vulcão mandar
	for i, q in { { -176, 60, 30 }, { -122, 46, 20 }, { 96, 44, 19 }, { 140, 62, 30 }, { 190, 60, 24 } } do
		stack(K, q[1], -1, -156 + i % 2 * 8, q[2], q[3], 26, 5, 0.74, function(k) return shade(rgb(92, 60, 76), -0.1 + k * 0.03) end)
	end
	-- cone largo com a boca partida
	local vx, vz = -10, -162
	stack(K, vx, -1, vz, 176, 34, 40, 10, 0.86, function(k) return shade(rock, -0.14 + k * 0.026) end)
	for _, q in { { -20, 34.6, 8 }, { 19, 35.4, 10 }, { -11, 33.6, 6 } } do part("Block", Vector3.new(q[3], 5, 8), CFrame.new(at(vx + q[1], q[2], vz + 2)), shade(rock, 0.12)) end
	local mouth = part("Block", Vector3.new(30, 2.4, 6), CFrame.new(at(vx, 33.6, vz + 3.4)), rgb(255, 150, 56), NEON)
	-- três rios de lava em degraus
	local lava: { BasePart } = {}
	for r, path in { { { 0, 31, 4 }, { 1.4, 27.6, 4.6 }, { -0.6, 24, 4 }, { -3, 20.6, 5 }, { -2, 17, 5.6 }, { 1.6, 13.6, 5 }, { 4, 10, 6 }, { 3, 6.4, 7 }, { 0, 2.8, 9 } }, { { -8, 28, 2 }, { -11.6, 24, 2.4 }, { -15, 20.6, 2.4 }, { -18, 17, 3 }, { -22, 13.6, 3 } }, { { 9, 28.6, 2 }, { 13, 24, 2 }, { 18, 20.6, 2.6 }, { 20, 17, 2.4 } } } do
		for i, q in path do
			local depth = 20 * 0.86 ^ ((q[2] :: number) / 3.4)
			table.insert(lava, part("Block", Vector3.new(q[3], 3.7, 1), CFrame.new(at(vx + q[1], q[2], vz + depth + 1)), rgb(214, 78, 24), NEON))
			if r == 1 and i % 2 == 0 then part("Block", Vector3.new(4, 0.8, 1.4), CFrame.new(at(vx + q[1] + 2, (q[2] :: number) - 1.8, vz + depth + 1)), rgb(176, 52, 20), NEON) end
		end
	end
	-- o aqueduto velho da forja, com um vão caído de onde a lava pinga
	local stone = rgb(92, 66, 78)
	for i = -6, 6 do
		local x = i * 17 + 5
		local h = 15 + rng:NextNumber(-1, 1)
		if math.abs(i) < 2 then h = 3 + (i + 1) * 1.5 elseif i == 4 then h = 6 end -- o meio caiu: por ali se vê o vulcão
		part("Block", Vector3.new(4.4, h, 6), CFrame.new(at(x, h / 2 - 1, -92)), K.vary(rng, stone, 0.02))
		part("Block", Vector3.new(6, 1.4, 7), CFrame.new(at(x, h - 0.6, -92)), shade(stone, 0.08))
		if h > 10 and math.abs(i) > 2 and i ~= 3 and i < 6 then
			part("Block", Vector3.new(18, 2.6, 6), CFrame.new(at(x + 8.5, 16.4, -92)), shade(stone, -0.04))
			for _, k in { -1, 1 } do part("Block", Vector3.new(4, 2.4, 5), CFrame.new(at(x + 8.5 + k * 5.6, 14, -92)), shade(stone, -0.14)) end
		end
	end
	local drip: { { p: BasePart, off: number } } = {}
	for i = 1, 5 do drip[i] = { p = part("Block", Vector3.new(1 + i % 2, 2.6, 1), CFrame.new(at(-42, 0, -88)), rgb(236, 104, 34), NEON), off = i * 3.1 } end
	part("Block", Vector3.new(12, 0.5, 6), CFrame.new(at(-41.4, 0.2, -87)), rgb(196, 62, 20), NEON)
	-- fumaça: cubos que sobem e engordam, e as pedras acesas que ele cospe
	local smoke: { { p: BasePart, f: number } } = {}
	for i = 1, if K.low then 6 else 13 do smoke[i] = { p = part("Block", Vector3.new(9, 7, 8) * (0.7 + (i % 4) * 0.22), CFrame.new(at(vx, 34, vz)), shade(rgb(112, 80, 92), (i % 3) * 0.07)), f = i / 13 } end
	local bombs: { BasePart } = {}
	for i = 1, if K.low then 0 else 6 do bombs[i] = part("Block", Vector3.new(1.8, 1.8, 1.8), CFrame.new(at(vx, 30, vz)), rgb(255, 170, 70), NEON) end
	return function(now, _)
		for i, s in smoke do
			local a = (now * 0.035 + s.f) % 1
			K.move(s.p, CFrame.new(at(vx + a * a * 74 + math.sin(i * 2.4 + a * 5) * 4, math.floor((33 + a * 44) * 2) / 2, vz - 4)) * CFrame.Angles(0, i, 0))
		end
		for i, d in drip do K.move(d.p, CFrame.new(at(-43.6 + (i % 3) * 1.8, 14 - (now * 7 + d.off) % 14, -88))) end
		-- a cada 9 s, um arroto de pedras acesas
		local t = now % 9
		for i, b in bombs do
			local a = math.clamp((t - i * 0.12) / 2.4, 0, 1)
			local side = (i - 3.5) * 7
			K.move(b, CFrame.new(at(vx + side * a, 32 + 62 * a - 74 * a * a - (if a >= 1 then 40 else 0), vz + 8 + a * 10)) * CFrame.Angles(now * 2, i, now))
		end
		-- a lava desce: uma onda de luz vai de cima para baixo
		for i, p in lava do p.Color = rgb(168, 48, 18):Lerp(rgb(255, 138, 46), 0.5 + 0.5 * math.sin(now * 1.5 - i * 0.8)) end
		mouth.Color = rgb(236, 104, 36):Lerp(rgb(255, 196, 96), if t < 2 then 1 - t / 2 else 0.25 + 0.2 * math.sin(now * 1.1))
	end
end

-- ===== água: o farol nas ilhas baixas e a baleia =====
function make.Water(K): Tick
	local part, at, shade, rng = K.part, K.at, K.shade, K.rng
	-- mar até o fim, em faixas
	for i, c in { rgb(84, 160, 192), rgb(98, 176, 204), rgb(120, 194, 214) } do part("Block", Vector3.new(460, 0.4, 24), CFrame.new(at(0, 0.1 + i * 0.05, -110 - i * 24)), c) end
	local glints: { { p: BasePart, x: number, z: number, v: number } } = {}
	for i = 1, if K.low then 6 else 14 do
		local q = { x = rng:NextNumber(-150, 150), z = -72 - (i % 7) * 14, v = 1.6 + (i % 3) }
		glints[i] = { p = part("Block", Vector3.new(rng:NextNumber(6, 14), 0.3, 0.9), CFrame.new(at(q.x, 0.55, q.z)), rgb(186, 232, 242)), x = q.x, z = q.z, v = q.v }
	end
	-- ilhas baixas, com areia, mato e árvores deitadas pelo vento do mar
	for i, q in { { -150, -150, 74, 12 }, { -64, -146, 64, 8 }, { 62, -158, 70, 9 }, { 146, -148, 84, 14 }, { -112, -108, 30, 4 }, { 104, -104, 34, 5 } } do
		local x, z, w, h = q[1], q[2], q[3], q[4]
		part("Block", Vector3.new(w, 1.8, 20), CFrame.new(at(x, 0.6, z)), rgb(222, 204, 158))
		part("Block", Vector3.new(w * 0.86, h * 0.5, 16), CFrame.new(at(x + 2, h * 0.25 + 1, z)), rgb(96, 156, 118))
		part("Block", Vector3.new(w * 0.5, h * 0.5, 12), CFrame.new(at(x - w * 0.1, h * 0.75 + 0.8, z)), rgb(112, 174, 124))
		for k = 1, if h > 7 then 3 else 1 do
			local tx, base = x + (k - 2) * w * 0.24 + 6, (if h > 7 then h * 0.6 else 2)
			part("Block", Vector3.new(1.1, 9, 1.1), CFrame.new(at(tx, base + 4, z + 4)) * CFrame.Angles(0, 0, -0.18), rgb(128, 96, 76))
			K.swing(part("Block", Vector3.new(8, 2, 6), CFrame.new(at(tx + 1.6, base + 9, z + 4)), rgb(74, 138, 104)), 0.5, i + k)
			K.swing(part("Block", Vector3.new(4.6, 1.8, 4), CFrame.new(at(tx + 1, base + 10.6, z + 4)), rgb(98, 164, 118)), 0.7, i + k)
		end
	end
	-- o farol: listrado, com a luz que gira
	local lx, lz = -66, -142
	part("Block", Vector3.new(16, 5, 14), CFrame.new(at(lx, 6, lz)), rgb(134, 128, 138))
	for k = 0, 5 do part("Block", Vector3.new(9 - k * 0.7, 4.6, 9 - k * 0.7), CFrame.new(at(lx, 10.6 + k * 4.4, lz)), if k % 2 == 0 then rgb(238, 232, 220) else rgb(196, 82, 78)) end
	part("Block", Vector3.new(8, 1, 8), CFrame.new(at(lx, 35, lz)), rgb(74, 74, 96))
	local lamp = part("Block", Vector3.new(4, 3.6, 4), CFrame.new(at(lx, 37.2, lz)), rgb(255, 232, 150), NEON)
	part("Block", Vector3.new(6.6, 1.4, 6.6), CFrame.new(at(lx, 39.6, lz)), rgb(196, 82, 78)) part("Block", Vector3.new(3, 1.4, 3), CFrame.new(at(lx, 41, lz)), rgb(166, 66, 70))
	local beam = part("Block", Vector3.new(70, 3.4, 3.4), CFrame.new(at(lx, 37.2, lz)), rgb(255, 242, 190), { Material = Enum.Material.Neon, Transparency = 0.88 })
	-- dois barcos à vela
	local boats: { { hull: BasePart, sail: BasePart, z: number, v: number, x: number, s: number } } = {}
	for i = 1, 2 do
		local s = if i == 1 then 1 else 0.8
		boats[i] = { hull = part("Block", Vector3.new(9, 2, 4) * s, CFrame.new(at(0, 1, -120)), rgb(150, 92, 70)), sail = part("Wedge", Vector3.new(0.6, 9, 6) * s, CFrame.new(at(0, 6, -120)), if i == 1 then rgb(250, 240, 214) else rgb(240, 150, 110)), z = -96 - i * 22, v = 1.8 - i * 0.5, x = i * 44 - 74, s = s }
	end
	-- a baleia: costas, barriga, nadadeira, cauda e o esguicho
	local skin = rgb(44, 72, 122)
	local whale: { { p: BasePart, o: CFrame } } = {}
	for _, q in { { 24, 9, 11, 0, 0, 0, 0 }, { 15, 4, 9, -2, 5.6, 0, 1 }, { 20, 3, 11.4, 3, -4.6, 0, 2 }, { 8, 6, 8, -15, -0.6, 0, 0 }, { 6, 4, 5, -21, 1.4, 0, 0 }, { 5, 1.6, 15, -25, 3.4, 0, 1 }, { 1.2, 1.4, 11.6, 9, 1, 0, 3 } } do
		table.insert(whale, { p = part("Block", Vector3.new(q[1], q[2], q[3]) * 1.3, CFrame.new(at(0, -60, -108)), if q[7] == 2 then rgb(206, 224, 232) elseif q[7] == 3 then rgb(24, 26, 48) elseif q[7] == 1 then shade(skin, 0.12) else skin), o = CFrame.new(Vector3.new(q[4], q[5], q[6]) * 1.3) })
	end
	local spout: { BasePart } = {}
	for i = 1, 6 do spout[i] = part("Block", Vector3.one * (2.6 - i * 0.2), CFrame.new(at(0, -60, -108)), rgb(226, 244, 250)) end
	return function(now, _)
		for _, g in glints do K.move(g.p, CFrame.new(at(loop(g.x + math.floor(now * g.v), -170, 170), 0.55 + math.sin(now + g.x) * 0.12, g.z))) end
		K.move(beam, CFrame.new(at(lx, 37.2, lz)) * CFrame.Angles(0, now * 0.5, 0) * CFrame.new(37, 0, 0))
		lamp.Color = rgb(255, 214, 120):Lerp(rgb(255, 250, 220), 0.5 + 0.5 * math.cos(now * 0.5 - 1.6))
		for i, b in boats do
			local x = loop(b.x + now * b.v, -170, 170)
			local cf = CFrame.new(at(x, 1 + math.sin(now * 1.1 + i) * 0.3, b.z)) * CFrame.Angles(0, 0, math.sin(now * 0.9 + i) * 0.05)
			K.move(b.hull, cf) K.move(b.sail, cf * CFrame.new(0.6 * b.s, 5.6 * b.s, 0) * CFrame.Angles(0, -math.pi / 2, 0))
		end
		-- 18 s: sobe de nariz, passa, sopra e mergulha com a cauda no alto
		local t = (now + 13) % 18
		local a = math.clamp((t - 2) / 9, 0, 1)
		local up = math.sin(a * math.pi)
		local body = CFrame.new(at(-4 + a * 34, -13 + up * 18.5, -104)) * CFrame.Angles(0, 0, 0.5 - a * 1)
		for _, w in whale do K.move(w.p, body * w.o) end
		local s = math.clamp((t - 5.4) / 2.6, 0, 1)
		for i, p in spout do
			local h = math.sin(math.clamp(s * 1.5 - i * 0.07, 0, 1) * math.pi)
			K.move(p, body * CFrame.new(6.5 + (i % 3 - 1) * h * 3, 9 + h * (4 + i * 1.9), 0) + (if s <= 0 or s >= 1 then Vector3.new(0, -60, 0) else Vector3.zero))
		end
	end
end

-- ===== raio: agulhas de pedra, o cristal preso no ar e a trovoada =====
function make.Lightning(K): Tick
	local part, at, shade, rng = K.part, K.at, K.shade, K.rng
	local rock = rgb(92, 86, 128)
	-- agulhas altas e finas; em algumas a ponta se soltou e flutua
	local loose: { { p: BasePart, b: Vector3, f: number } } = {}
	for i = 0, 15 do
		local x = -186 + i * 25 + rng:NextNumber(-6, 6)
		local mid = math.abs(x) < 52
		local w, h = rng:NextNumber(9, 15), if mid then rng:NextNumber(14, 24) else rng:NextNumber(40, 66)
		local z = -138 - (i % 3) * 12
		local c = K.vary(rng, shade(rock, -(i % 3) * 0.05), 0.015)
		local list = stack(K, x, -1, z, w, h, w, 5, 0.8, function(k) return if k == 5 then shade(c, 0.26) else shade(c, -0.1 + k * 0.04) end)
		if i % 3 == 1 then
			local top = list[5]
			top.CFrame += Vector3.new(0, 4, 0)
			table.insert(loose, { p = top, b = top.CFrame.Position, f = i })
		end
	end
	-- cacos caídos no meio do caminho
	for i = 0, 12 do
		local x = -112 + i * 18 + rng:NextNumber(-5, 5)
		part("Block", Vector3.new(rng:NextNumber(8, 16), rng:NextNumber(3, 8), 8), CFrame.new(at(x, 1.6, -86 - (i % 3) * 7)) * CFrame.Angles(0, 0, rng:NextNumber(-0.35, 0.35)), K.vary(rng, shade(rock, -0.14), 0.02))
	end
	-- o cristal e as pedras que giram em volta dele
	local hub = Vector3.new(-6, 25, -128)
	local core = part("Block", Vector3.new(7, 7, 7), CFrame.new(at(hub.X, hub.Y, hub.Z)), rgb(236, 204, 84), NEON)
	local shell = { part("Block", Vector3.new(9.6, 5, 5), CFrame.new(), rgb(130, 120, 170)), part("Block", Vector3.new(5, 9.6, 5), CFrame.new(), rgb(150, 140, 190)) }
	for i = 0, 2 do part("Block", Vector3.new(26 - i * 7, 3, 16 - i * 4), CFrame.new(at(hub.X, 0.6 + i * 2.8, hub.Z)), shade(rock, -0.1 + i * 0.05)) end
	local ring: { BasePart } = {}
	local many = if K.low then 5 else 9
	for i = 1, many do ring[i] = part("Block", Vector3.new(5.4, 3, 3.4) * (0.7 + (i % 3) * 0.2), CFrame.new(), shade(rock, (i % 3) * 0.07)) end
	-- ilhas que flutuam, com cristal embaixo
	local isles: { { p: BasePart, b: Vector3, f: number } } = {}
	for i, q in { { -66, 34, -120, 15 }, { 52, 30, -132, 17 }, { 92, 44, -124, 12 }, { -112, 46, -130, 13 } } do
		local s = q[4]
		for _, o in { { 1, 0.26, 0, rock }, { 0.92, 0.12, 0.18, rgb(128, 118, 158) }, { 0.6, 0.3, -0.26, shade(rock, -0.14) }, { 0.2, 0.5, -0.56, rgb(222, 190, 80) } } do
			local p = part("Block", Vector3.new(s * (o[1] :: number), s * (o[2] :: number), s * 0.6 * (o[1] :: number)), CFrame.new(at(q[1], q[2] + s * (o[3] :: number), q[3])), o[4], if o[1] == 0.2 then NEON else nil)
			table.insert(isles, { p = p, b = p.CFrame.Position, f = i })
		end
	end
	-- teto de nuvem que anda, e o raio que cai atrás das agulhas
	local clouds: { { p: BasePart, x: number, y: number, z: number, v: number } } = {}
	for i = 1, if K.low then 7 else 14 do
		local q = { x = -190 + i * 27, y = 58 + (i % 3) * 7, z = -150 - (i % 2) * 12, v = 2 + (i % 3) }
		clouds[i] = { p = part("Block", Vector3.new(rng:NextNumber(34, 60), 7, 20), CFrame.new(at(q.x, q.y, q.z)), rgb(76, 70, 108)), x = q.x, y = q.y, z = q.z, v = q.v }
	end
	local bolts: { { BasePart } } = {}
	for b, x0 in { -84, 34, 118 } do
		bolts[b] = {}
		local x, y = x0, 60
		for i = 1, 6 do
			local nx, ny = x + (if i % 2 == 0 then -7 else 5) * (0.7 + (i % 3) * 0.3), y - 9.6
			local p1, p2 = at(x, y, -164), at(nx, ny, -164)
			bolts[b][i] = part("Block", Vector3.new(1.5 - i * 0.12, 1.5 - i * 0.12, (p2 - p1).Magnitude + 1), CFrame.lookAt((p1 + p2) / 2, p2), rgb(255, 246, 190), { Material = Enum.Material.Neon, Transparency = 1 })
			x, y = nx, ny
		end
	end
	local nextAt, hit, which, shown = 3, -9, 1, 1
	return function(now, _)
		local a = math.floor(now * 8) / 8 * 0.32
		K.move(core, CFrame.new(at(hub.X, hub.Y + math.sin(now * 0.8) * 1.2, hub.Z)) * CFrame.Angles(a, a * 1.6, 0.6))
		for i, s in shell do K.move(s, CFrame.new(at(hub.X, hub.Y + math.sin(now * 0.8) * 1.2, hub.Z)) * CFrame.Angles(0, a * 1.6 + i, 0.6)) end
		for i, p in ring do
			local t = i / many * math.pi * 2 + now * 0.3
			K.move(p, CFrame.new(at(hub.X + math.cos(t) * 21, hub.Y + math.sin(t * 2 + i) * 1.6 + math.cos(t) * 4, hub.Z + math.sin(t) * 13)) * CFrame.Angles(t, i, t * 0.6))
		end
		core.Color = rgb(206, 160, 58):Lerp(rgb(255, 236, 140), 0.5 + 0.5 * math.sin(now * 1.3))
		for _, l in loose do K.move(l.p, CFrame.new(l.b + Vector3.new(0, math.sin(now * 0.6 + l.f) * 1.6, 0)) * CFrame.Angles(0, now * 0.05 * (l.f % 3), 0.08)) end
		for _, l in isles do K.move(l.p, CFrame.new(l.b + Vector3.new(0, math.sin(now * 0.5 + l.f * 1.7) * 2, 0))) end
		for _, c in clouds do K.move(c.p, CFrame.new(at(loop(c.x + now * c.v, -200, 200), c.y, c.z))) end
		-- um raio a cada 5 a 9 s: acende e se apaga devagar. Com Menos clarão, ele nasce já apagado pela metade
		if now > nextAt then hit = now nextAt = now + rng:NextNumber(5, 9) which = rng:NextInteger(1, #bolts) end
		local k = math.clamp((now - hit) / 0.6, 0, 1)
		if k < 1 or shown < 1 then
			shown = k
			local soft = if K.calm then 0.7 else 0
			for i, b in bolts do for _, p in b do p.Transparency = if i == which then math.min(1, soft + k * k) else 1 end end
			for i, c in clouds do c.p.Color = rgb(76, 70, 108):Lerp(rgb(176, 166, 214), (1 - k) * (if K.calm then 0.15 elseif i % 3 == which % 3 then 0.8 else 0.3)) end
		end
	end
end

-- ===== vento: colinas redondas, moinhos, pássaros e a pipa que escapou =====
function make.Wind(K): Tick
	local part, at, shade, rng = K.part, K.at, K.shade, K.rng
	-- três fileiras de colinas baixas e largas, cada vez mais claras
	local tops: { [string]: number } = {}
	for row, q in { { -88, rgb(98, 156, 96), 7, 11 }, { -118, rgb(122, 176, 122), 12, 18 }, { -156, rgb(146, 190, 158), 18, 27 } } do
		for i = 0, 6 do
			local x = -170 + i * 57 + (row % 2) * 26 + rng:NextNumber(-8, 8)
			local h = rng:NextNumber(q[3] :: number, q[4] :: number)
			stack(K, x, -1, q[1] :: number, rng:NextNumber(72, 96), h, 24, 5, 0.8, function(k) return shade(K.vary(rng, q[2], 0.01), -0.08 + k * 0.045) end)
			tops[row .. ":" .. i] = h
		end
	end
	-- moinhos: torre, chapéu e as pás que giram em grupo
	local mills: { { b: Vector3, a: BasePart, c: BasePart, v: number, hub: BasePart } } = {}
	for i, q in { { -34, 12, -104, 1.15 }, { 30, 17, -138, 1 }, { 122, 14, -112, 1.2 }, { -122, 17, -134, 1.1 } } do
		local x, y, z, s = q[1], q[2], q[3], q[4]
		part("Block", Vector3.new(16 * s, y + 2, 12), CFrame.new(at(x, y / 2 - 1, z)), rgb(116, 172, 110))
		for k = 0, 2 do part("Block", Vector3.new(8 - k * 1.3, 6, 8 - k * 1.3) * s, CFrame.new(at(x, y + (2 + k * 5.4) * s, z)), if k % 2 == 0 then rgb(238, 226, 200) else rgb(224, 208, 180)) end
		part("Block", Vector3.new(7, 2, 7) * s, CFrame.new(at(x, y + 16.4 * s, z)), rgb(196, 98, 84)) part("Block", Vector3.new(4, 2, 4) * s, CFrame.new(at(x, y + 18.2 * s, z)), rgb(214, 122, 100))
		part("Block", Vector3.new(2, 3, 0.6) * s, CFrame.new(at(x, y + 1.6 * s, z + 4 * s)), rgb(110, 78, 70))
		local hub = at(x, y + 14.4 * s, z + 4.4 * s)
		local function blade(): BasePart return part("Block", Vector3.new(2.4, 23, 0.4) * s, CFrame.new(hub), rgb(250, 244, 226)) end
		mills[i] = { b = hub, a = blade(), c = blade(), v = 0.55 + i * 0.09, hub = part("Block", Vector3.new(2, 2, 1.4) * s, CFrame.new(hub), rgb(150, 104, 80)) }
	end
	local clouds: { { p: BasePart, x: number, y: number, z: number, v: number } } = {}
	for i = 1, if K.low then 4 else 9 do
		local x, y, z, w = -190 + i * 43, 44 + (i % 3) * 8, -172, rng:NextNumber(28, 46)
		for k = 0, 1 do table.insert(clouds, { p = part("Block", Vector3.new(w * (1 - k * 0.4), 6, 14), CFrame.new(at(x, y, z)), if k == 0 then rgb(232, 244, 248) else rgb(250, 254, 255)), x = x + k * 4, y = y + k * 5, z = z, v = 2.4 + (i % 3) * 0.8 }) end
	end
	local birds = wings(K, if K.low then 3 else 6, 2.6, rgb(70, 84, 104))
	-- a pipa: losango, vareta e rabiola
	local kite: { BasePart } = { part("Block", Vector3.new(6.4, 6.4, 0.5), CFrame.new(), rgb(232, 92, 84)), part("Block", Vector3.new(3, 3, 0.6), CFrame.new(), rgb(255, 214, 110)) }
	for i = 1, 5 do table.insert(kite, part("Block", Vector3.new(1.7, 1, 0.4), CFrame.new(), if i % 2 == 0 then rgb(255, 214, 110) else rgb(250, 246, 236))) end
	return function(now, _)
		for _, m in mills do
			local a = now * m.v
			K.move(m.a, CFrame.new(m.b) * CFrame.Angles(0, 0, a)) K.move(m.c, CFrame.new(m.b) * CFrame.Angles(0, 0, a + math.pi / 2))
		end
		for _, c in clouds do K.move(c.p, CFrame.new(at(loop(c.x + now * c.v, -210, 210), c.y, c.z))) end
		for i, b in birds do
			-- em V, com um atrasado que corre atrás
			local k = i // 2 * (if i % 2 == 0 then 1 else -1)
			local x = loop(now * 7 - math.abs(k) * 6 - (if i == #birds then 14 + math.sin(now * 0.7) * 6 else 0), -150, 150)
			flap(K, b, at(x, 33 + k * 2.6 + math.sin(now * 1.2 + i) * 1.4, -112), 2.6, math.sin(now * 7 + i * 1.3) * 0.7)
		end
		local kx, ky = 9 + math.sin(now * 0.6) * 9, 22 + math.sin(now * 1.1) * 3
		local lean = math.cos(now * 0.6) * 0.3
		for i, p in kite do
			if i <= 2 then K.move(p, CFrame.new(at(kx, ky, -96 + i * 0.2)) * CFrame.Angles(0, 0, math.pi / 4 + lean))
			else local d = i - 2 K.move(p, CFrame.new(at(kx - d * 2.1, ky - 3.6 - d * 1.5 + math.sin(now * 3 - d * 0.9) * 1.2, -96)) * CFrame.Angles(0, 0, math.sin(now * 3 - d) * 0.6)) end
		end
	end
end

-- ===== terra: mesas de topo reto, um arco, e a tartaruga que carrega o próprio morro =====
function make.Earth(K): Tick
	local part, at, shade, rng = K.part, K.at, K.shade, K.rng
	local band = { rgb(150, 96, 72), rgb(178, 118, 82), rgb(134, 84, 68), rgb(196, 142, 98), rgb(160, 104, 76), rgb(208, 162, 118) }
	local function mesa(x: number, z: number, w: number, h: number, d: number)
		local list = stack(K, x, -1, z, w, h, d, 6, 0.965, function(k) return band[k] end)
		part("Block", Vector3.new(w * 1.12, h * 0.2, d * 1.1), CFrame.new(at(x, h * 0.07, z)), shade(band[3], -0.12))
		return list
	end
	mesa(-168, -148, 70, 48, 30) mesa(-104, -156, 40, 34, 26) mesa(116, -150, 52, 42, 28) mesa(178, -146, 60, 54, 30) mesa(66, -166, 30, 23, 20) mesa(-60, -168, 36, 20, 20)
	-- o arco: duas pernas e a ponte
	for _, x in { 82, 104 } do for k = 0, 3 do part("Block", Vector3.new(9 - k * 0.6, 6, 10), CFrame.new(at(x + (if x == 82 then k * 0.8 else -k * 0.8), 2 + k * 5.6, -118)), band[k + 1]) end end
	part("Block", Vector3.new(32, 5, 10), CFrame.new(at(93, 25, -118)), band[6]) part("Block", Vector3.new(24, 2.4, 9), CFrame.new(at(93, 28.4, -118)), band[2])
	-- cascalho e tocos de rocha no meio do caminho
	for i = 0, 13 do
		local x = -118 + i * 18 + rng:NextNumber(-6, 6)
		local h = rng:NextNumber(3, 8)
		part("Block", Vector3.new(rng:NextNumber(9, 18), h, 9), CFrame.new(at(x, h / 2 - 1, -84 - (i % 3) * 6)), K.vary(rng, rgb(116, 84, 70), 0.02))
		part("Block", Vector3.new(7, 1.6, 7), CFrame.new(at(x + 1, h - 0.4, -84 - (i % 3) * 6)), rgb(150, 112, 84))
	end
	-- areia que escorre da mesa partida
	local sand: { { p: BasePart, off: number, x: number } } = {}
	for i = 1, 6 do sand[i] = { p = part("Block", Vector3.new(1.4, 5, 0.8), CFrame.new(), rgb(236, 204, 150)), off = i * 5.3, x = -108 + i * 1.5 } end
	part("Block", Vector3.new(20, 4, 10), CFrame.new(at(-103, 1, -138)), rgb(222, 188, 136))
	-- a tartaruga: o casco é uma mesa, com árvores em cima
	local skin = rgb(126, 132, 92)
	local tort: { { p: BasePart, o: CFrame, leg: number? } } = {}
	local function t(sx: number, sy: number, sz: number, x: number, y: number, z: number, c: Color3, leg: number?) table.insert(tort, { p = part("Block", Vector3.new(sx, sy, sz), CFrame.new(at(0, -60, -130)), c), o = CFrame.new(x, y, z), leg = leg }) end
	t(46, 5, 22, 0, 10, 0, shade(band[3], -0.1)) t(42, 5, 20, 0, 14.6, 0, band[2]) t(34, 5, 17, -1, 19, 0, band[4]) t(22, 4, 13, -2, 23, 0, rgb(130, 158, 92))
	t(1.6, 6, 1.6, -6, 27, 0, rgb(108, 78, 62)) t(9, 4, 8, -6, 31, 0, rgb(104, 146, 82)) t(1.4, 4, 1.4, 4, 26, 2, rgb(108, 78, 62)) t(6, 3, 6, 4, 29, 2, rgb(124, 164, 92))
	t(34, 3, 18, 0, 7, 0, rgb(186, 172, 120))
	for i, x in { -15, -6, 9, 17 } do t(7, 9, 7, x, 3.4, if i % 2 == 0 then 6 else -5, if i % 2 == 0 then skin else shade(skin, -0.16), i) end
	t(8, 6, 7, 25, 12, 0, shade(skin, -0.06), 5) t(12, 9, 9, 32, 15, 0, skin, 5) t(1.8, 2.6, 0.6, 34.4, 17, 4.8, rgb(34, 24, 40), 5) t(5, 1.2, 9.4, 36, 12.6, 0, shade(skin, -0.24), 5) t(8, 2.4, 3, -25, 8, 0, shade(skin, -0.1))
	local bats = wings(K, if K.low then 2 else 5, 2.8, rgb(62, 44, 58))
	return function(now, _)
		-- passos pesados: 1 a cada 1,6 s, o corpo afunda junto
		local step = now / 1.6
		local x = loop(-46 + now * 1.5, -170, 170)
		local body = CFrame.new(at(x, math.abs(math.sin(step * math.pi)) * 0.9, -136)) * CFrame.Angles(0, 0, math.sin(step * math.pi) * 0.012)
		for _, q in tort do
			if q.leg == 5 then K.move(q.p, body * CFrame.new(0, math.sin(step * math.pi + 0.8) * 1.1, 0) * q.o)
			elseif q.leg then
				local a = (step + (q.leg :: number) * 0.5) * math.pi
				K.move(q.p, body * q.o * CFrame.new(math.sin(a) * 3, math.max(0, math.cos(a)) * 2, 0))
			else K.move(q.p, body * q.o) end
		end
		for i, s in sand do K.move(s.p, CFrame.new(at(s.x, 30 - (now * 11 + s.off) % 30, -141.6))) end
		for i, b in bats do
			local a = now * (0.34 + i * 0.03) + i * 1.9
			flap(K, b, at(math.cos(a) * (40 + i * 6) + 4, 27 + math.sin(a * 2.3) * 6 + i, -92 + math.sin(a) * 16), 2.8, math.sin(now * 9 + i * 2) * 0.8)
		end
	end
end

function H.has(el: string): boolean return make[el] ~= nil end
function H.build(el: string, K: any): Tick return make[el](K) end
return H
