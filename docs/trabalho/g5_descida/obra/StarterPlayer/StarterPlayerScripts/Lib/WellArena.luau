--!strict
-- A arena do Poço (Configs/Well): o fundo redondo, a parede de pedra em anéis que sobe até o círculo de céu, e a água que devolve a luz dele.
-- Quem chama é Lib/ArenaScene, com as mesmas ferramentas do covil dos Chefes. O céu encolhe a cada andar (M.depth) e o lugar troca a cada cinco,
-- diante dos olhos (M.place): a parede muda de cor anel por anel e as coisas de um lugar afundam para as do outro brotarem.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local W = require(RS.Shared.Configs.Well)
local M = {}
local rgb = Color3.fromRGB
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, INK = Color3.new(1, 1, 1), rgb(12, 9, 20)
local NEON = { Material = Enum.Material.Neon }
-- anéis da parede, do que abraça a arena até o fundo do túnel: raio, distância e altura do centro. Cada um é uma volta de pedras de verdade
local RINGS = { { 48, -6, 8 }, { 43, -20, 9.4 }, { 38, -34, 10.8 }, { 33.5, -48, 12 }, { 29.5, -62, 13.2 }, { 26, -76, 14.4 }, { 23, -90, 15.4 } }
local SEGS = 16
local SKY = V(0, 15.6, -96) -- o céu, no fim do túnel: cai entre a carta e o inimigo, logo abaixo do painel de vida
local AIR = { "mist", "leaf", "ember", "spark" }

-- ===== contas, sem peça nenhuma =====
function M.stageOf(n: number): number
	local at = 1
	for i, s in W.Stages do if n >= s.from then at = i end end
	return at
end
-- raio do céu no andar n: grande no 1, uma moeda no 10, um ponto no 20
function M.sky(n: number): number return math.max(0.3, 13 * 0.81 ^ (math.max(1, n) - 1)) end
function M.theme(i: number): any
	local s = W.Stages[i]
	return { ground = s.dark:Lerp(s.glow, 0.1), patch = s.stone:Lerp(s.glow, 0.3), stone = s.stone:Lerp(WHITE, 0.16), stone2 = s.stone:Lerp(s.dark, 0.28), rune = s.glow, far = s.dark, mid = s.stone, tint = WHITE:Lerp(s.glow, 0.1), prop = "", air = AIR[i] or "mist" }
end
local function wallColor(i: number, k: number, v: number): Color3
	local s = W.Stages[i]
	local c = s.stone:Lerp(WHITE, 0.1):Lerp(s.dark, math.min(0.8, (k - 1) * 0.12))
	return if v >= 0 then c:Lerp(s.glow, v) else c:Lerp(INK, -v)
end
local function waterColor(i: number, deep: boolean): Color3
	local s = W.Stages[i]
	return s.dark:Lerp(s.glow, if i == 3 then (if deep then 0.42 else 0.7) else (if deep then 0.2 else 0.36))
end

-- ===== o que está de pé agora =====
type Live = { K: any, n: number, i: number, walls: { { p: BasePart, k: number, v: number } }, water: { { p: BasePart, deep: boolean } }, glints: { { p: BasePart, at: Vector3, len: number, f: number } }, sky: { { p: BasePart, w: number, h: number, halo: boolean } }, cloud: BasePart, wick: { BasePart }, props: Folder?, tick: ((number) -> ())?, r: number, goal: number }
local live: Live? = nil

local function tw(p: Instance, secs: number, goal: { [string]: any }, wait: number?, style: Enum.EasingStyle?)
	TweenService:Create(p, TweenInfo.new(secs, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, wait or 0), goal):Play()
end
local function drawSky(L: Live, r: number)
	L.r = r
	local at = L.K.at
	for _, q in L.sky do q.p.Size = V(q.w * r, q.h * r, 0.6) end
	-- o reflexo é do céu: encolhe junto com ele
	local k = math.clamp(r / 13, 0.12, 1)
	for _, g in L.glints do g.p.Size = V(g.len * (0.35 + 0.65 * k), 0.12, if g.f % 3 == 0 then 1.6 else 0.9) end
	-- o Pavio olhando lá de cima: um pinguinho de fogo na beira, que some na distância
	local s = math.max(0.3, r * 0.12)
	L.wick[1].Size, L.wick[1].CFrame = V(s, s * 1.3, 0.5), CF(at(SKY.X + r * 0.5, SKY.Y - r * 0.78, SKY.Z + 1))
	L.wick[2].Size, L.wick[2].CFrame = V(s * 0.5, s * 0.6, 0.5), CF(at(SKY.X + r * 0.5, SKY.Y - r * 0.86, SKY.Z + 1.4))
	for _, p in L.wick do p.Transparency = if r < 1.6 then 1 else 0 end
	L.cloud.Size = V(r * 0.5, r * 0.16, 0.4)
end

-- ===== as coisas de cada lugar. Cada uma devolve o que faz a cada passo =====
type Make = (any, (string, Vector3, CFrame, Color3, any?) -> BasePart, (number, number, number) -> Vector3) -> ((number) -> ())?
local make: { Make } = {}
-- 1: onde a água mora. Um cano que não fecha, um balde que ninguém achou e as moedas dos desejos
make[1] = function(K, part, at)
	local wood, iron = rgb(122, 82, 58), rgb(92, 96, 122)
	local tilt = CF(at(-34, 1.2, -19)) * ANG(0, 0.5, 0.5)
	part("Block", V(5, 5.6, 5), tilt, wood, { CastShadow = true })
	for _, y in { -1.6, 1.6 } do part("Block", V(5.4, 0.7, 5.4), tilt * CF(0, y, 0), iron) end
	part("Block", V(4, 0.6, 4), tilt * CF(0, 2.7, 0), rgb(40, 28, 34))
	part("Block", V(4.6, 4.6, 7), CF(at(27, 15, -36)), iron, { CastShadow = true })
	part("Block", V(3.2, 3.2, 1), CF(at(27, 15, -32.4)), INK)
	local fall = {}
	for i = 1, 4 do fall[i] = part("Block", V(2.4 - i % 2 * 0.8, 3.4, 0.9), CF(at(27, 10, -31.6)), rgb(168, 226, 255), { Material = Enum.Material.Neon, Transparency = 0.15 }) end
	local foam = {}
	for i = 1, 3 do foam[i] = part("Block", V(1.6, 0.8, 1.2), CF(at(25 + i, 0.5, -31)), WHITE, NEON) end
	for i = 1, 7 do part("Block", V(0.9, 0.16, 0.9), CF(at(-20 + i * 6.1 + (i % 2) * 1.6, 0.42, -33 - (i * 5) % 9)) * ANG(0, i, 0.12), rgb(255, 208, 92), NEON) end
	for i = 1, 3 do part("Block", V(4, 0.24, 3.4), CF(at(-24 + i * 5, 0.46, -31 - i * 3)) * ANG(0, i * 0.7, 0), rgb(86, 158, 112)) end
	local drop = part("Block", V(0.36, 1, 0.36), CF(at(-13, 20, -26)), rgb(190, 236, 255), NEON)
	return function(now)
		for i, p in fall do K.move(p, CF(at(27 + math.sin(i * 4) * 0.4, 13.6 - ((now * 13 + i * 3.4) % 13.6), -31.6))) end
		for i, p in foam do K.move(p, CF(at(24.6 + i * 1.2 + math.sin(now * 5 + i) * 0.4, 0.4 + math.abs(math.sin(now * 6 + i * 2)) * 0.9, -30.8))) end
		-- a goteira mais paciente do vale: uma gota a cada quatro segundos
		local a = now % 4
		K.move(drop, CF(at(-13, if a < 1.1 then 30 - a * a * 25 else -4, -26)))
	end
end
-- 2: embaixo de todas as raízes
make[2] = function(K, part, at)
	local bark = rgb(104, 78, 58)
	for i, q in { { -40, 26, -16, 0.55, 1.2 }, { -27, 30, -34, 0.3, 1 }, { -13, 27, -48, 0.18, 0.9 }, { 15, 28, -46, -0.2, 0.95 }, { 29, 30, -30, -0.34, 1.1 }, { 41, 24, -14, -0.6, 1.25 } } do
		-- cada raiz desce em cinco pedaços, entorta e entra na água
		local cf = CF(at(q[1], q[2], q[3])) * ANG(0.12, 0, q[4])
		for k = 1, 5 do
			local w = (3.6 - k * 0.42) * q[5]
			cf *= CF(0, -3.1, 0) * ANG(0, 0, -q[4] * 0.42 + math.sin(i * 3 + k) * 0.16)
			part("Block", V(w, 6.8, w), cf, K.shade(bark, -0.18 + (k % 2) * 0.1), { CastShadow = k > 3 })
			cf *= CF(0, -3.1, 0)
		end
		-- cipó com uma folha acesa na ponta
		local v = part("Block", V(0.3, 7, 0.3), CF(at(q[1] * 0.82 + 3, 20, q[3] - 1)), rgb(92, 140, 78))
		K.swing(v, 0.35, i * 1.3)
		K.swing(part("Block", V(1.3, 1.3, 0.5), CF(at(q[1] * 0.82 + 3, 16, q[3] - 1)) * ANG(0, 0, 0.78), rgb(186, 246, 130), NEON), 0.5, i * 1.3)
	end
	for i, x in { -31, -22, 24, 34 } do
		local c = 0.9 + i % 2 * 0.5
		part("Block", V(0.8, 2.2, 0.8) * c, CF(at(x, 1 * c, -24 - i % 3 * 4)), rgb(236, 224, 204))
		part("Block", V(3, 1, 3) * c, CF(at(x, 2.4 * c, -24 - i % 3 * 4)), rgb(150, 220, 104), NEON)
		part("Block", V(1.8, 0.6, 1.8) * c, CF(at(x, 3.1 * c, -24 - i % 3 * 4)), rgb(206, 255, 160), NEON)
	end
	return nil
end
-- 3: quentinho demais. Alguém trouxe uma poltrona
make[3] = function(K, part, at)
	local red, iron = rgb(150, 58, 62), rgb(62, 48, 58)
	local seat = CF(at(-34, 2.2, -20)) * ANG(0, 0.6, 0)
	part("Block", V(6, 2, 5), seat, red, { CastShadow = true })
	part("Block", V(6, 5, 1.6), seat * CF(0, 3, -2.2), K.shade(red, -0.12), { CastShadow = true })
	for _, x in { -3.2, 3.2 } do part("Block", V(1.4, 3.6, 5), seat * CF(x, 0.8, 0), K.shade(red, 0.1)) end
	part("Block", V(1.6, 1.4, 1.6), seat * CF(3.2, 3.3, 0.6), rgb(238, 226, 206)) -- a caneca, no braço
	local steam = {}
	for i = 1, 3 do steam[i] = part("Block", V(0.7, 0.7, 0.4), CF(at(-31, 8, -20)), WHITE, { Material = Enum.Material.Neon, Transparency = 0.35 }) end
	local cup = (seat * CF(3.2, 4.4, 0.6)).Position
	for i, x in { -24, 23, 36 } do for k = 1, 5 do K.swing(part("Block", V(if k % 2 == 0 then 1.6 else 0.6, 2.4, if k % 2 == 0 then 0.6 else 1.6), CF(at(x, 32 - k * 2.6, -26 - i * 4)), iron), 0.1 * k, i) end end
	-- rachaduras de brasa na parede
	local cracks = {}
	for i, q in { { -38, 14, -27, 5 }, { -36, 11.4, -27, 3 }, { -34.6, 9, -27, 4 }, { 35, 17, -30, 4 }, { 33.4, 14.4, -30, 5 }, { 36, 11.8, -30, 3 }, { -24, 20, -46, 5 }, { 25, 9, -44, 4 } } do cracks[i] = part("Block", V(q[4], 0.9, 0.8), CF(at(q[1], q[2], q[3])), rgb(255, 132, 52), NEON) end
	local s = W.Stages[3]
	return function(now)
		for i, p in steam do local a = (now * 0.5 + i / 3) % 1 K.move(p, CF(cup + V(math.sin(now * 2 + i) * 0.5, a * 4, 0))) p.Transparency = 0.35 + a * 0.65 end
		for i, p in cracks do p.Color = s.glow:Lerp(rgb(190, 54, 32), 0.5 + 0.5 * math.sin(now * 1.7 + i * 0.9)) end
	end
end
-- 4: estrelas onde não devia haver estrelas
make[4] = function(K, part, at)
	local stars = {}
	for i = 1, 26 do
		local a = i * 2.4
		local far = i % 3 == 0 -- uma em cada três mora lá no escuro do túnel, em volta do céu de verdade
		local r = if far then 5 + (i * 5) % 14 else 14 + (i * 7) % 20
		local s = (if far then 0.9 else 0.5) + (i % 4) * 0.24
		local pos = if far then at(SKY.X + math.cos(a) * r, SKY.Y + math.sin(a) * r, -88) else at(math.cos(a) * r * 1.1, 9 + math.abs(math.sin(a)) * r * 0.6, -26 - (i * 5) % 20)
		stars[i] = { p = part("Block", V(s, s, s), CF(pos), if i % 5 == 0 then rgb(255, 224, 140) else rgb(236, 226, 255), NEON), at = pos }
	end
	-- a lua minguante, caída de lado na água
	for i, q in { { 0, 0, 5, 2.4 }, { -2, 2.6, 3, 3.4 }, { -2.6, 5.6, 2.6, 3.4 }, { -1.6, 8.4, 3, 2.6 }, { 0.6, 10.2, 4, 2 } } do part("Block", V(q[3], q[4], 1.4), CF(at(-31, 3, -28)) * ANG(0, 0.3, 0.5) * CF(q[1], q[2] - 3, 0), rgb(255, 236, 176):Lerp(rgb(255, 214, 120), i % 2 * 0.5), NEON) end
	-- pedras da parede que esqueceram de cair
	local loose = {}
	for i = 1, 6 do loose[i] = part("Block", V(4.4, 2.6, 3), CF(at(-36 + i * 11, 8 + i % 3 * 4, -27 - i % 2 * 6)), K.shade(W.Stages[4].stone, i % 2 * 0.1), { CastShadow = true }) end
	return function(now)
		for i, q in stars do if i % 3 == math.floor(now * 5) % 3 then K.move(q.p, CF(q.at + V(0, math.sin(now * 0.7 + i) * 0.8, 0)) * ANG(0, 0, now * 0.3 + i)) end end
		for i, p in loose do K.move(p, CF(at(-36 + i * 11, 8 + i % 3 * 4 + math.sin(now * 0.5 + i * 1.7) * 1.2, -27 - i % 2 * 6)) * ANG(i + now * 0.08, i * 2, now * 0.05 * i)) end
	end
end
-- later = guarda quem balança para depois: o balanço escreve o lugar da peça a cada quadro e atropelava a subida
local function furnish(L: Live, i: number, later: { () -> () }?)
	local f = Instance.new("Folder")
	f.Name = "Lugar"
	f.Parent = L.K.folder
	L.props = f
	local K = if later then setmetatable({ swing = function(p: BasePart, amp: number, phase: number) table.insert(later, function() if p.Parent then L.K.swing(p, amp, phase) end end) end }, { __index = L.K }) else L.K
	L.tick = make[i](K, function(shape, size, cf, color, opt) local p = L.K.part(shape, size, cf, color, opt) p.Parent = f return p end, L.K.at)
end

-- ===== montar =====
-- K = ferramentas de ArenaScene (part, paint, shade, vary, swing, at, rng, move, folder, forget). Devolve o passo de cada quadro
function M.build(K: any, n: number): (number, number, number) -> ()
	local i = M.stageOf(n)
	local at, part, rng = K.at, K.part, K.rng
	local L: Live = { K = K, n = n, i = i, walls = {}, water = {}, glints = {}, sky = {}, wick = {}, props = nil, tick = nil, r = 0, goal = 0 } :: any
	live = L
	-- a água, rasa, com manchas em células
	table.insert(L.water, { p = part("Block", V(130, 1, 120), CF(at(0, -0.44, -34)), waterColor(i, true)), deep = true })
	local n0 = rng:NextNumber(0, 60)
	K.paint(at(0, 0, 0), -52, -56, 52, 8, 4, 0.14, 0.2, function(x: number, z: number): Color3?
		if x * x + z * z < 27 * 27 then return nil end
		return if math.noise(x * 0.05 + n0, z * 0.09, 5) + math.noise(x * 0.17, z * 0.2, n0) * 0.5 > 0.2 then waterColor(i, false) else nil
	end, nil, function(p: BasePart) table.insert(L.water, { p = p, deep = false }) end)
	-- a parede: cada pedra é uma peça só, com meia pedra de desencontro de um anel para o outro
	for k, r in RINGS do
		local wide = 2 * (r[1] + 9) * math.tan(math.pi / SEGS) + 0.5
		for s = 0, SEGS - 1 do
			local a = (s + (k % 2) * 0.5) / SEGS * math.pi * 2
			if r[3] + math.sin(a) * r[1] < -5 then continue end
			local out = if (s * 7 + k * 3) % 5 == 0 then -1.1 else 0 -- uma pedra ou outra sai da parede
			local v = (if (s + k) % 2 == 0 then 0.05 else -0.13) + rng:NextNumber(-0.05, 0.05) -- clara, escura: a volta de pedras se lê de longe
			local p = part("Block", V(9, wide, 14.6), CF(at(math.cos(a) * (r[1] + 4.5 + out), r[3] + math.sin(a) * (r[1] + 4.5 + out), r[2])) * ANG(0, 0, a), wallColor(i, k, v))
			table.insert(L.walls, { p = p, k = k, v = v })
		end
	end
	part("Block", V(70, 70, 1), CF(at(SKY.X, SKY.Y, SKY.Z - 3)), INK)
	-- o céu em degraus de pixel, com um halo fraco em volta. De noite, lá em cima também é noite
	local clock = RS:GetAttribute("Clock")
	local night = type(clock) == "number" and (clock >= 19 or clock < 6)
	local day, halo = if night then rgb(112, 132, 214) else rgb(206, 236, 255), if night then rgb(46, 52, 98) else rgb(92, 130, 170)
	for _, q in { { 2.7, 1.3, true }, { 1.3, 2.7, true }, { 2.14, 2.14, true }, { 2, 0.92, false }, { 0.92, 2, false }, { 1.58, 1.58, false } } do
		local h = q[3] == true
		table.insert(L.sky, { p = part("Block", V(1, 1, 0.6), CF(at(SKY.X, SKY.Y, SKY.Z - (if h then 1.2 else 0))), if h then halo else day, NEON), w = q[1] :: number, h = q[2] :: number, halo = h })
	end
	L.cloud = part("Block", V(1, 1, 0.4), CF(at(SKY.X, SKY.Y, SKY.Z + 0.6)), if night then rgb(150, 166, 230) else WHITE, NEON)
	L.wick = { part("Block", V(1, 1, 0.5), CF(at(0, 0, -96)), rgb(255, 136, 48), NEON), part("Block", V(1, 1, 0.5), CF(at(0, 0, -96)), rgb(255, 226, 130), NEON) }
	-- o reflexo dele na água, em pedaços claros que escorregam
	for g = 1, if K.low then 8 else 15 do
		local z = -30.5 - (g * 11) % 30
		local p = part("Block", V(4, 0.12, 1), CF(at(0, 0.26, z)), day:Lerp(W.Stages[i].glow, 0.35), { Material = Enum.Material.Neon, Transparency = 0.12 })
		table.insert(L.glints, { p = p, at = at(math.sin(g * 2.1) * (3 + g * 0.55), 0.26, z), len = 3 + (g * 5) % 6, f = g })
	end
	furnish(L, i)
	L.goal = M.sky(n)
	drawSky(L, L.goal)
	local due = 0
	return function(now: number, dt: number)
		if live ~= L then return end
		if math.abs(L.goal - L.r) > 0.01 then
			local r = L.r + (L.goal - L.r) * (1 - math.exp(-2.6 * dt))
			drawSky(L, if math.abs(L.goal - r) < 0.02 then L.goal else r)
		end
		if now < due then return end
		due = now + (if K.low then 0.12 else 0.06) -- anda em passos, como pixel
		for _, g in L.glints do K.move(g.p, CF(g.at + V(math.floor(math.sin(now * 0.9 + g.f * 1.7) * 4) * 0.4, 0, 0))) end
		K.move(L.cloud, CF(at(SKY.X + math.sin(now * 0.13) * L.r * 0.6, SKY.Y + L.r * 0.34, SKY.Z + 0.6)))
		if L.tick then L.tick(now) end
	end
end
-- o céu do andar n
function M.depth(n: number)
	local L = live
	if not L then return end
	L.n, L.goal = n, M.sky(n)
end
-- outro lugar, sem cortina: a cor corre pela parede e as coisas trocam por baixo. Devolve true se mudou
function M.place(i: number): boolean
	local L = live
	if not L or L.i == i or not W.Stages[i] then return false end
	L.i = i
	for _, w in L.walls do tw(w.p, 0.5, { Color = wallColor(i, w.k, w.v) }, 0.1 + (w.k - 1) * 0.14) end
	for q, w in L.water do tw(w.p, 0.6, { Color = waterColor(i, w.deep) }, (q % 5) * 0.08) end
	local old = L.props
	L.tick = nil
	if old then
		L.K.forget(old)
		for _, p in old:GetDescendants() do if p:IsA("BasePart") then tw(p, 0.6, { CFrame = p.CFrame - V(0, 40, 0) }, 0, Enum.EasingStyle.Sine) end end
		task.delay(0.8, function() old:Destroy() end)
	end
	task.delay(0.45, function()
		if live ~= L or L.i ~= i then return end
		local later = {}
		furnish(L, i, later)
		local mine = L.props :: Folder
		local go = L.tick
		L.tick = nil
		for k, p in mine:GetDescendants() do
			if p:IsA("BasePart") then local cf = p.CFrame p.CFrame = cf - V(0, 26, 0) tw(p, 0.7, { CFrame = cf }, (k % 6) * 0.05, Enum.EasingStyle.Back) end
		end
		task.delay(1.1, function() if live == L and L.props == mine then L.tick = go for _, fn in later do fn() end end end)
	end)
	return true
end
function M.stage(): number return if live then live.i else 1 end
function M.stop() live = nil end
return M
