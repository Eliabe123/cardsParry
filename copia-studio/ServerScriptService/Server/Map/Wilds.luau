--!strict
-- Fora da vila: chão por região, trilhas, ruínas, campina, mata, toca, pico e o paredão que fecha o vale.
local W = require(game.ReplicatedStorage.Shared.Configs.World)
local Finds = require(game.ReplicatedStorage.Shared.Configs.Finds)
local Wanted = require(game.ReplicatedStorage.Shared.Configs.Wanted)
local Steps = require(game.ReplicatedStorage.Shared.Configs.Steps)
local K = require(script.Parent.Kit)
local C, box, shade, rng = K.C, K.box, K.shade, K.rng
local rgb = Color3.fromRGB
local M = {}
-- árvore ou pedra solta que cairia em cima de um achado: gasta os mesmos sorteios (o resto do mapa não sai do lugar) e não entra no mapa
local nowhere = Instance.new("Folder")
local function keep(root: Instance, p: Vector3): Instance return if Finds.close(p.X, p.Z, Finds.Apart) or Wanted.close(p.X, p.Z, 7) or Steps.close(p.X, p.Z, 5) then nowhere else root end

local SNOW = rgb(206, 214, 232)
-- cor do chão de cada região: base, manchas claras e escuras
local GROUND: { [string]: { Color3 } } = {
	grass = { rgb(118, 168, 98), rgb(134, 184, 106), rgb(104, 152, 92) },
	village = { rgb(118, 168, 98), rgb(134, 184, 106), rgb(104, 152, 92) },
	hill = { rgb(118, 168, 98), rgb(134, 184, 106), rgb(104, 152, 92) },
	pond = { rgb(118, 168, 98), rgb(134, 184, 106), rgb(104, 152, 92) },
	meadow = { rgb(146, 190, 100), rgb(172, 206, 112), rgb(128, 176, 94) },
	forest = { rgb(82, 132, 88), rgb(98, 150, 94), rgb(66, 112, 82) },
	ruins = { rgb(130, 122, 104), rgb(148, 138, 114), rgb(110, 100, 94) },
	peak = { rgb(112, 116, 138), SNOW, rgb(94, 96, 120) },
	burrow = { rgb(116, 94, 76), rgb(134, 110, 86), rgb(98, 78, 66) },
}

function M.ground(root: Instance)
	local main = box(root, CFrame.new(30, 0.22, -30), 780, 0.46, 620, C.grass, { solid = true, name = "GroundMain" })
	if workspace:FindFirstChildOfClass("Terrain") then main.Transparency = 1 main.CastShadow = false end -- quem aparece é o terreno (Kit.flush)
	-- regiões e manchas em grade grossa; a fronteira é recortada pelo ruído, como pontilhado
	K.paint(root, -350, -330, 410, 270, 10, 0.46, function(x, z)
		local b = W.biome(x, z, math.noise(x * 0.05, z * 0.05, 1) * 26)
		local g = GROUND[b]
		local n = math.noise(x * 0.045, z * 0.045, 7) + math.noise(x * 0.17, z * 0.17, 4) * 0.5
		if n > 0.3 then return g[2] elseif n < -0.3 then return g[3] end
		return g[1] -- cobre tudo: assim nenhuma placa mostra a lateral
	end)
	-- trilhas com borda comida e pedrinhas
	local edge, body, light = rgb(172, 140, 100), rgb(208, 178, 128), rgb(222, 194, 144)
	local edge2, body2, light2 = rgb(126, 122, 140), rgb(166, 162, 176), rgb(190, 190, 206) -- na subida do pico a terra dá lugar à pedra
	for _, p in W.Paths do
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, q in p.pts do x0 = math.min(x0, q[1]) z0 = math.min(z0, q[2]) x1 = math.max(x1, q[1]) z1 = math.max(z1, q[2]) end
		x0 = math.floor((x0 - 8) / 2) * 2 z0 = math.floor((z0 - 8) / 2) * 2
		K.paint(root, x0, z0, x1 + 8, z1 + 8, 2, 0.56, function(x, z)
			if W.biome(x, z) == "village" and x * x + (z - 8) ^ 2 < 33 * 33 then return nil end
			local best = math.huge
			for i = 1, #p.pts - 1 do
				local a, b = p.pts[i], p.pts[i + 1]
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
				best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
			end
			local d = best + math.noise(x * 0.21, z * 0.21, 11) * 1.8 - p.width / 2
			if d > 0.6 then return nil end
			local cold = W.biome(x, z, math.noise(x * 0.11, z * 0.11, 5) * 14) == "peak"
			if d > -0.7 then return if cold then edge2 else edge end
			if math.noise(x * 0.12, z * 0.12, 2) > 0.22 then return if cold then light2 else light end
			return if cold then body2 else body
		end)
	end
end

local function brazier(parent: Instance, pos: Vector3, color: Color3)
	box(parent, CFrame.new(pos + Vector3.new(0, 1.6, 0)), 1.2, 3.2, 1.2, C.stoneDark, { solid = true })
	box(parent, CFrame.new(pos + Vector3.new(0, 3.4, 0)), 2.6, 0.8, 2.6, C.iron)
	local f = box(parent, CFrame.new(pos + Vector3.new(0, 4.1, 0)), 1.6, 0.8, 1.6, color, { neon = true, tag = "Brazier" })
	K.light(f, color, 22, 1.6)
end
local function column(parent: Instance, pos: Vector3, h: number, s: number, color: Color3, broken: boolean)
	local cf = K.at(pos, rng:NextNumber(-14, 14))
	box(parent, cf * CFrame.new(0, 0.7 * s, 0), 4.4 * s, 1.4 * s, 4.4 * s, shade(color, -0.14), { solid = true })
	box(parent, cf * CFrame.new(0, 1.4 * s + h / 2, 0), 2.9 * s, h, 2.9 * s, color, { solid = true })
	for _, x in { -1, 1 } do box(parent, cf * CFrame.new(x * 0.75 * s, 1.4 * s + h / 2, 1.5 * s), 0.4 * s, h * 0.94, 0.16, shade(color, -0.12)) end
	if broken then
		box(parent, cf * CFrame.new(0.5 * s, 1.6 * s + h, -0.3 * s) * CFrame.Angles(0, 0.2, 0.12), 1.7 * s, 1.1 * s, 1.9 * s, shade(color, 0.08))
	else
		box(parent, cf * CFrame.new(0, 1.8 * s + h, 0), 3.6 * s, 0.9 * s, 3.6 * s, shade(color, 0.12))
		box(parent, cf * CFrame.new(0, 2.6 * s + h, 0), 4.6 * s, 0.9 * s, 4.6 * s, shade(color, 0.02))
	end
end

function M.ruins(root: Instance)
	local r = K.model(root, "Ruins")
	local st = rgb(142, 128, 136)
	local o = W.Bosses.boss1.pos
	-- piso rachado com veios de brasa
	K.paint(r, o.X - 34, o.Z - 34, o.X + 34, o.Z + 34, 2, 0.72, function(x, z)
		local dx, dz = x - o.X, z - o.Z
		local d = math.sqrt(dx * dx + dz * dz) + math.noise(x * 0.14, z * 0.14, 8) * 6
		if d > 30 then return nil end
		local crack = math.abs(math.noise(x * 0.075, z * 0.075, 31))
		if crack < 0.028 and d > 9 then return C.ember end
		if d > 28 or (d > 15 and d < 16.6) then return rgb(98, 86, 100) end
		return if (math.floor(x / 4) + math.floor(z / 4)) % 2 == 0 then rgb(124, 112, 122) else rgb(134, 121, 130)
	end)
	for _, p in r:GetChildren() do if p:IsA("BasePart") and p.Color == C.ember then p.Material = Enum.Material.Neon end end
	for i = 0, 10 do
		local a = math.rad(i * 30 + 105) -- abre para o sul, onde chega a trilha
		column(r, o + Vector3.new(math.cos(a) * 25, 0.6, math.sin(a) * 25), if i % 3 == 1 then rng:NextNumber(3, 6) else rng:NextNumber(9, 14), 1, K.vary(st, 0.05), i % 3 == 1)
	end
	-- a forja antiga ao fundo
	local F = K.face(o + Vector3.new(0, 0.5, -29), o)
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, q: any?) return box(r, F * CFrame.new(x, y, z), sx, sy, sz, c, q) end
	for i = 0, 2 do b(0, 0.5 + i, -i, 26 - i * 3, 1, 10 - i * 2, shade(st, -0.1 + i * 0.06), { solid = true }) end
	b(0, 9, -4, 14, 12, 6, shade(st, -0.12), { solid = true })
	b(0, 15.6, -4, 16, 1.4, 7, shade(st, 0.06)) b(0, 20, -5, 7, 8, 4.6, shade(st, -0.16)) b(1, 24.6, -5, 5, 1.6, 4, shade(st, -0.05))
	b(0, 6.4, -0.9, 7.4, 6.4, 0.5, rgb(58, 40, 56))
	local mouth = b(0, 5.6, -0.6, 5.8, 4.6, 0.4, C.ember, { neon = true }) K.light(mouth, C.ember, 34, 2)
	b(0, 4.6, -0.3, 4, 2.4, 0.4, rgb(255, 150, 40), { neon = true })
	for i = -2, 2 do b(i * 1.3, 5.8, 0, 0.35, 5, 0.35, C.iron) end
	for _, x in { -9.6, 9.6 } do -- martelos de pedra guardando a boca
		b(x, 6, -1, 1.2, 9, 1.2, C.woodDark, { solid = true }) b(x, 11.4, -1, 5, 3, 3, shade(st, 0.02)) b(x, 11.4, -1, 5.4, 1, 3.4, C.gold)
	end
	for _, a in { 60, 120, 240, 300 } do brazier(r, o + Vector3.new(math.cos(math.rad(a)) * 19, 0.7, math.sin(math.rad(a)) * 19), C.ember) end
	-- portal na trilha
	local G = K.face(Vector3.new(-34.4, 0, -184), Vector3.new(-31, 0, -150))
	for _, x in { -8, 8 } do
		box(r, G * CFrame.new(x, 1, 0), 5, 2, 5, shade(st, -0.14), { solid = true })
		box(r, G * CFrame.new(x, 8, 0), 3.4, 13, 3.4, st, { solid = true })
		box(r, G * CFrame.new(x, 9, 1.8), 1.2, 3, 0.3, C.ember, { neon = true })
	end
	box(r, G * CFrame.new(0, 15.6, 0), 23, 2.6, 4.4, shade(st, 0.05))
	box(r, G * CFrame.new(-1.6, 17.5, 0) * CFrame.Angles(0, 0, 0.03), 15, 1.6, 3.6, shade(st, -0.08))
	box(r, G * CFrame.new(0, 15.6, 2.3), 3, 1.6, 0.3, C.ember, { neon = true })
	task.wait()
	-- o caminho até lá: colunas caídas, árvores queimadas, brasas
	for _, p in { { -52, -96, 0.8, true }, { -8, -104, 0.9, true }, { -58, -130, 1, false }, { 4, -134, 0.9, true }, { -62, -168, 1, true }, { -2, -172, 1, false }, { -46, -72, 0.7, true } } do
		column(r, Vector3.new(p[1] :: number, 0.4, p[2] :: number), rng:NextNumber(3, 8), p[3] :: number, K.vary(st, 0.05), p[4] :: boolean)
	end
	for _, p in { { -14, -90, 30 }, { -50, -146, 80 }, { 2, -152, -20 } } do -- tambores tombados
		local cf = K.at(Vector3.new(p[1], 1.6, p[2]), p[3])
		for i = 0, 2 do box(r, cf * CFrame.new(i * 3.7, -i * 0.12, i * 0.4) * CFrame.Angles(0, i * 0.12, 0), 3.4, 2.7, 2.7, K.vary(st, 0.07), { solid = true }) end
	end
	for _ = 1, 20 do
		local x, z = rng:NextNumber(-88, 30), rng:NextNumber(-236, -86)
		if W.pathGap(x, z) > 5 and (Vector3.new(x, 0, z) - o).Magnitude > 34 and W.biome(x, z) == "ruins" and not W.marked(x, z) then
			if rng:NextNumber() < 0.55 then K.deadTree(keep(r, Vector3.new(x, 0, z)), Vector3.new(x, 0.3, z), rng:NextNumber(0.9, 1.5)) else K.rock(keep(r, Vector3.new(x, 0, z)), Vector3.new(x, 0.3, z), rng:NextNumber(0.8, 1.7), rgb(120, 106, 112)) end
		end
	end
	-- estandartes da guarda antiga: o pano rasgado ainda balança. Fincados fora da trilha e sem corpo, para não travar ninguém
	for i, p in { { -17, -76 }, { -41, -108 }, { -9, -117 }, { -55, -142 }, { -11, -143 }, { -46, -164 }, { -15, -163 } } do
		local cf = K.at(Vector3.new(p[1], 0.4, p[2]), i * 31 % 40 - 20) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.09 else -0.07)
		local cloth = if i % 3 == 0 then rgb(112, 74, 96) else rgb(168, 72, 62)
		box(r, cf * CFrame.new(0, 3.9, 0), 0.4, 7.8, 0.4, C.woodDark) box(r, cf * CFrame.new(0.9, 7.2, 0), 2.6, 0.3, 0.3, C.woodDark) box(r, cf * CFrame.new(0, 8, 0), 0.7, 0.5, 0.7, C.gold)
		box(r, cf * CFrame.new(1.2, 5.8, 0), 1.9, 2.6, 0.16, cloth, { tag = "Sway" }) box(r, cf * CFrame.new(0.75, 3.9 + (i % 3) * 0.2, 0), 0.8, 1.6, 0.14, shade(cloth, -0.14), { tag = "Sway" })
		box(r, cf * CFrame.new(1.2, 6, 0.1), 0.7, 0.9, 0.12, C.ember, { tag = "Sway" })
	end
	-- o muro caído onde a Dona Cida se defende com a chaleira (passo "socorro"). Sem sorteio: o resto do mapa não sai do lugar
	local wall = K.model(r, "TeaWall")
	local M0 = K.at(Vector3.new(-48.3, 0.4, -136), 6)
	box(wall, M0 * CFrame.new(0, 1.3, 0), 5.6, 2.8, 2.2, shade(st, -0.04), { solid = true }) box(wall, M0 * CFrame.new(0.1, 3, 0), 5.2, 0.7, 2.6, shade(st, 0.12), { solid = true })
	box(wall, M0 * CFrame.new(-3.7, 2.4, 0) * CFrame.Angles(0, 0, 0.07), 2.2, 5, 2.4, shade(st, -0.12), { solid = true }) box(wall, M0 * CFrame.new(-3.9, 5.1, 0.1) * CFrame.Angles(0, 0.2, 0.16), 1.5, 0.9, 1.8, shade(st, 0.04))
	for i, q in { { -1.2, 0.9 }, { 1.3, 0.9 }, { 0.2, 1.9 } } do box(wall, M0 * CFrame.new(q[1], q[2], 1.12), 1.9, 0.12, 0.1, shade(st, -0.3)) end
	box(wall, M0 * CFrame.new(-2.2, 0.5, 2.1) * CFrame.Angles(0.2, 0.5, 0.1), 1.5, 1, 1.2, shade(st, -0.18)) box(wall, M0 * CFrame.new(1.7, 0.35, 2) * CFrame.Angles(0, 0.8, 0.14), 1.1, 0.8, 0.9, shade(st, 0.02))
	-- pistas da Dona Brasa: martelo nas cinzas, diário queimado, armadura sentada junto da bigorna
	box(r, K.at(Vector3.new(-18, 0.6, -120), 20), 4, 0.3, 3.4, rgb(72, 66, 74), { shadow = false })
	box(r, K.at(Vector3.new(-18, 1, -120), 50), 0.4, 0.4, 2.8, C.woodLight) box(r, K.at(Vector3.new(-18, 1.1, -120), 50) * CFrame.new(0, 0, -1.4), 1.6, 0.9, 0.9, C.iron)
	box(r, K.at(Vector3.new(-44, 0.75, -100), -15), 1.6, 0.35, 2, rgb(92, 54, 48)) box(r, K.at(Vector3.new(-44, 0.95, -100), -15), 1.3, 0.12, 1.7, C.cream)
	local A = K.at(Vector3.new(-30, 0.5, -136), 25)
	box(r, A * CFrame.new(-2.6, 1, 0), 1.6, 2, 1.6, C.stoneDark, { solid = true }) box(r, A * CFrame.new(-2.6, 2.3, 0), 3, 0.8, 1.4, C.iron)
	box(r, A * CFrame.new(1, 1.8, 0), 2, 2.2, 1.4, rgb(150, 156, 176)) box(r, A * CFrame.new(1, 3.5, 0), 1.3, 1.2, 1.2, rgb(172, 178, 198)) box(r, A * CFrame.new(1, 3.5, 0.62), 0.9, 0.3, 0.1, rgb(40, 34, 52))
	for _, x in { 0.5, 1.5 } do box(r, A * CFrame.new(x, 0.6, 1.2), 0.7, 0.7, 2.2, rgb(130, 136, 158)) end
end

function M.meadow(root: Instance)
	local m = K.model(root, "Meadow")
	for _, p in { { 8, 108, 20 }, { 12, 112, 70 }, { 58, 146, -30 }, { 62, 142, 10 }, { 44, 98, 80 } } do K.hay(m, Vector3.new(p[1], 0.4, p[2]), p[3]) end
	K.hay(m, Vector3.new(10, 3, 110), 45)
	K.fence(m, Vector3.new(-14, 0.4, 96), Vector3.new(-18, 0.4, 132)) K.fence(m, Vector3.new(-18, 0.4, 136), Vector3.new(-2, 0.4, 158)) K.fence(m, Vector3.new(72, 0.4, 108), Vector3.new(80, 0.4, 136))
	-- espantalho
	local S = K.at(Vector3.new(38, 0.4, 134), 200)
	box(m, S * CFrame.new(0, 2.6, 0), 0.5, 5.2, 0.5, C.woodDark, { solid = true }) box(m, S * CFrame.new(0, 4, 0), 5.4, 0.5, 0.5, C.woodDark)
	box(m, S * CFrame.new(0, 3.7, 0.1), 2, 2.4, 1, rgb(196, 92, 76)) box(m, S * CFrame.new(0, 5.6, 0), 1.6, 1.5, 1.5, rgb(234, 206, 140))
	box(m, S * CFrame.new(0, 6.5, 0), 3, 0.35, 3, rgb(176, 130, 70)) box(m, S * CFrame.new(0, 7, 0), 1.6, 0.9, 1.6, rgb(192, 146, 82))
	for _, x in { -0.35, 0.35 } do box(m, S * CFrame.new(x, 5.7, 0.78), 0.25, 0.3, 0.1, rgb(50, 36, 50)) end
	for _, x in { -2.4, 2.4 } do box(m, S * CFrame.new(x, 3.7, 0), 0.9, 0.9, 0.9, rgb(232, 200, 104)) end
	-- dois lampiões na trilha: quem está começando também anda por aqui de noite
	K.lamp(root, Vector3.new(22.6, 0.4, 72), Vector3.new(16, 0, 72)) K.lamp(root, Vector3.new(34.4, 0.4, 104), Vector3.new(28, 0, 104))
	-- a árvore grande com balanço
	K.roundTree(m, Vector3.new(-2, 0.3, 122), 2.4, rgb(250, 170, 190))
	for _, x in { 4, 6.4 } do box(m, CFrame.new(x, 7, 122), 0.14, 11, 0.14, C.cream, { shadow = false }) end
	box(m, CFrame.new(5.2, 12.6, 122) , 9, 0.8, 0.8, C.wood) box(m, CFrame.new(5.2, 1.6, 122), 3, 0.3, 1.2, C.woodLight)
	for _, p in { { 60, 118, 1 }, { 52, 162, 1.2 }, { 14, 156, 1.1 }, { 84, 150, 1.3 }, { -28, 112, 1.2 } } do K.roundTree(m, Vector3.new(p[1], 0.3, p[2]), p[3], if rng:NextNumber() < 0.5 then rgb(246, 186, 120) else rgb(250, 170, 190)) end
end

function M.forest(root: Instance)
	local f = Instance.new("Folder") f.Name = "Forest" f.Parent = root
	local greens = { rgb(72, 128, 88), rgb(88, 146, 86), rgb(58, 110, 92), rgb(112, 152, 78) }
	local kept: { Vector3 } = {}
	local function free(p: Vector3, gap: number): boolean
		local b = W.biome(p.X, p.Z)
		if b == "village" or b == "pond" or b == "hill" or b == "meadow" or b == "ruins" then return false end
		if Vector3.new(p.X, 0, p.Z - 8).Magnitude < 72 or W.pathGap(p.X, p.Z) < 4.5 then return false end
		if W.marked(p.X, p.Z) then return false end
		for _, q in W.Bosses do if (p - q.pos).Magnitude < 40 then return false end end
		for _, q in W.Fires do if (p - q.pos).Magnitude < 15 then return false end end
		for _, q in kept do if (p - q).Magnitude < gap then return false end end
		return true
	end
	local o3 = W.Bosses.boss3.pos
	local function summit(p: Vector3): boolean return Vector3.new(p.X - o3.X, 0, p.Z - o3.Z).Magnitude < 74 end
	local n, tries = 0, 0
	while n < 170 and tries < 2600 do
		tries += 1
		local deep = rng:NextNumber() < 0.62
		local p = if deep then Vector3.new(rng:NextNumber(96, 318), 0.3, rng:NextNumber(-84, 146)) else Vector3.new(rng:NextNumber(-325, 385), 0.3, rng:NextNumber(-300, 245))
		if free(p, if deep then 11 else 20) then
			table.insert(kept, p)
			n += 1
			local b, f = W.biome(p.X, p.Z), keep(f, p)
			if b == "peak" then
				-- a subida já teve árvore verde (pinheiro ou copa): gasta os mesmos sorteios dela, e o resto do mapa não sai do lugar
				local green = not summit(p)
				local round = green and rng:NextNumber() >= 0.25
				K.deadTree(f, p, rng:NextNumber(1, 1.7), rgb(92, 92, 120))
				if green then rng:NextInteger(1, 3) end
				if round then rng:NextNumber() rng:NextNumber() end
			elseif b == "burrow" then K.deadTree(f, p, rng:NextNumber(1, 1.6))
			elseif rng:NextNumber() < (if b == "forest" then 0.5 else 0.25) then K.pine(f, p, rng:NextNumber(1, 1.7), greens[rng:NextInteger(1, 3)])
			else K.roundTree(f, p, rng:NextNumber(0.95, 1.5), if b == "forest" then greens[rng:NextInteger(1, 4)] else rgb(104, 166, 88)) end
			if n % 10 == 0 then task.wait() end
		end
	end
	-- vida no chão da mata
	for i = 1, 34 do
		local p = Vector3.new(rng:NextNumber(110, 310), 0.35, rng:NextNumber(-70, 130))
		if free(p, 5) and W.biome(p.X, p.Z) == "forest" then
			local k, f = i % 5, keep(f, p)
			if k == 0 then K.log(f, p, rng:NextNumber(0, 180), rng:NextNumber(6, 10))
			elseif k == 1 then K.mushroom(f, p, rng:NextNumber(1, 1.8), rgb(36, 170, 160), true) K.mushroom(f, p + Vector3.new(2.2, 0, 1), 0.8, rgb(36, 170, 160), true)
			elseif k == 2 then K.rock(f, p, rng:NextNumber(1, 2), rgb(112, 126, 118))
			elseif k == 3 then K.bush(f, p, rng:NextNumber(1, 1.6), greens[rng:NextInteger(1, 4)], rgb(220, 90, 140))
			else K.mushroom(f, p, rng:NextNumber(0.9, 1.5), rgb(222, 86, 78)) end
		end
	end
	for i, p in { { 108, 10 }, { 146, 32 }, { 190, 14 }, { 228, 40 }, { 262, 88 }, { 300, 88 } } do K.lamp(root, Vector3.new(p[1], 0.4, p[2]), Vector3.new(p[1], 0, if i % 2 == 1 then p[2] + 10 else p[2] - 10)) end
	K.sign(root, Vector3.new(240, 0.4, 28), -40, { "Fogueira da Mata", "Toca Funda" })
end

function M.burrow(root: Instance)
	local c = K.model(root, "Burrow")
	local o = W.Bosses.boss2.pos
	K.paint(c, o.X - 32, o.Z - 32, o.X + 32, o.Z + 32, 2, 0.66, function(x, z)
		local d = math.sqrt((x - o.X) ^ 2 + (z - o.Z) ^ 2) + math.noise(x * 0.13, z * 0.13, 6) * 7
		if d > 27 then return nil end
		if d > 24 then return rgb(84, 64, 58) end
		return if math.noise(x * 0.16, z * 0.16, 12) > 0.15 then rgb(128, 102, 80) else rgb(114, 90, 72)
	end)
	-- a boca da toca: um arco de rochas empilhadas, no lado oposto à trilha
	local B = K.face(o + Vector3.new(24, 0, 12), o)
	local rk = rgb(112, 92, 88)
	for i = -4, 4 do
		local a = i / 4 * 1.45
		local x, y = math.sin(a) * 15, 3 + math.cos(a) * 12
		box(c, B * CFrame.new(x, y, 0) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, -a + rng:NextNumber(-0.12, 0.12)), 7.4, 6.6, 9, K.vary(rk, 0.08), { solid = true })
		box(c, B * CFrame.new(x * 1.12, y + 2.4, -4), 6, 5, 8, K.vary(shade(rk, -0.14), 0.05))
	end
	box(c, B * CFrame.new(0, 6.6, -4), 22, 14, 3, rgb(34, 24, 40), { solid = true })
	for i = -2, 2 do box(c, B * CFrame.new(i * 3.4, 12.4 - math.abs(i) * 1.1, 1.6) * CFrame.Angles(0, 0, 0.78), 1.9, 1.9, 1.4, C.cream) end -- dentes de pedra
	-- olhos no escuro: piscam, e se fecham para quem chega perto (Controllers/Landmarks)
	local eyes = Instance.new("Model") eyes.Name = "Peek"
	eyes:SetAttribute("Hub", B * CFrame.new(0, 8, -2.3)) eyes:SetAttribute("Rate", 1)
	for _, x in { -5, 5 } do box(eyes, B * CFrame.new(x, 8, -2.3), 1.4, 1, 0.3, rgb(255, 150, 40), { neon = true }) end
	game:GetService("CollectionService"):AddTag(eyes, "Mover")
	eyes.Parent = c
	-- raízes penduradas na boca e capim seco em volta: o bafo da toca balança tudo
	for i, x in { -9.6, -6.2, 6.4, 10 } do box(c, B * CFrame.new(x, 9.6 - (i % 2) * 0.7, 4.6), 0.4, 4.6 + (i % 2) * 1.6, 0.4, rgb(104, 80, 62), { tag = "Sway", shadow = false }) end
	for i, a in { 62, 118, 150, 262, 300, 336 } do
		local p = o + Vector3.new(math.cos(math.rad(a)) * 25.5, 0.5, math.sin(math.rad(a)) * 25.5)
		if W.pathGap(p.X, p.Z) < 2 then continue end
		for j = 0, 3 do box(c, K.at(p + Vector3.new(math.cos(j * 1.9) * 0.8, 1 + j % 2 * 0.3, math.sin(j * 1.9) * 0.8), j * 40) * CFrame.Angles(0.14 * (j % 3 - 1), 0, 0.16 * (j % 2)), 0.3, 2 + (j + i) % 3 * 0.6, 0.3, if j % 2 == 0 then rgb(176, 146, 88) else rgb(148, 118, 74), { tag = "Sway", shadow = false }) end
	end
	for i = 0, 8 do
		local a = math.rad(i * 34 + 80)
		local p = o + Vector3.new(math.cos(a) * 29, 0.3, math.sin(a) * 29)
		if W.pathGap(p.X, p.Z) > 5 then if i % 3 == 0 then K.crystal(c, p, 1.4, rgb(240, 140, 30)) else K.rock(c, p, rng:NextNumber(1.8, 3), rk) end end
	end
	-- dois braseiros na entrada, um de cada lado da trilha: de noite a clareira era um buraco preto
	for _, a in { 170, 242 } do brazier(c, o + Vector3.new(math.cos(math.rad(a)) * 20, 0.6, math.sin(math.rad(a)) * 20), rgb(240, 140, 30)) end
	-- ossos antigos
	for _, q in { { -12, 10, 30 }, { 8, -14, 80 }, { -6, -18, 140 } } do
		local cf = K.at(o + Vector3.new(q[1], 0.9, q[2]), q[3])
		box(c, cf, 4.4, 0.6, 0.6, C.cream) for _, x in { -2.2, 2.2 } do for _, z in { -0.35, 0.35 } do box(c, cf * CFrame.new(x, 0, z), 0.8, 0.8, 0.7, C.cream) end end
	end
end

function M.peak(root: Instance)
	local c = K.model(root, "Stormpeak")
	local o = W.Bosses.boss3.pos
	local st = rgb(112, 118, 148)
	K.paint(c, o.X - 38, o.Z - 38, o.X + 38, o.Z + 38, 2, 0.7, function(x, z)
		local d = math.sqrt((x - o.X) ^ 2 + (z - o.Z) ^ 2) + math.noise(x * 0.12, z * 0.12, 14) * 6
		if d > 32 then return nil end
		if d > 29.5 or (d > 17 and d < 18.6) then return rgb(82, 86, 116) end
		return if (math.floor(x / 4) + math.floor(z / 4)) % 2 == 0 then rgb(118, 124, 152) else rgb(128, 134, 162)
	end)
	-- neve em montinhos: rala no começo da subida, cada vez mais junta perto do cume
	K.paint(root, -272, -324, -132, -180, 4, 0.52, function(x, z)
		local far = math.sqrt((x - o.X) ^ 2 + (z - o.Z) ^ 2)
		if far < 36 or W.biome(x, z) ~= "peak" or W.pathGap(x, z) < 1 then return nil end
		local n = math.noise(x * 0.09, z * 0.13, 23) + math.noise(x * 0.27, z * 0.27, 9) * 0.35
		if n < 0.16 + far * 0.0012 then return nil end
		return if n > 0.5 then rgb(228, 234, 246) else SNOW
	end, { shadow = false, name = "Snow" })
	-- agulhas de pedra que se inclinam com o vento, com veio de luz
	for i = 0, 9 do
		local a = math.rad(i * 30 + 75)
		local p = o + Vector3.new(math.cos(a) * 33, 0, math.sin(a) * 33)
		if W.pathGap(p.X, p.Z) > 5 then
			local h, w = rng:NextNumber(14, 30), 7
			local cf = K.at(p, rng:NextNumber(0, 90)) * CFrame.Angles(0.06, 0, -0.1)
			local y = 0
			for j = 1, 4 do
				local seg = h * (0.36 - j * 0.04)
				box(c, cf * CFrame.new(j * 0.35, y + seg / 2, 0) * CFrame.Angles(0, j * 0.25, 0), w, seg, w, shade(st, -0.12 + j * 0.06), { solid = j < 3 })
				y += seg - 0.3
				w *= 0.72
			end
			if i % 2 == 0 then local g = box(c, cf * CFrame.new(1.8, y + 1.4, 0) * CFrame.Angles(0, 0.7, 0), 1.6, 3.2, 1.6, rgb(50, 180, 190), { neon = true }) K.light(g, rgb(120, 240, 230), 26, 1.4) end
		end
	end
	-- mastros com bandeiras rasgadas
	for i, a in { 20, 160, 250, 330 } do
		local p = o + Vector3.new(math.cos(math.rad(a)) * 22, 0.6, math.sin(math.rad(a)) * 22)
		box(c, CFrame.new(p + Vector3.new(0, 6, 0)), 0.5, 12, 0.5, C.woodDark, { solid = true })
		for j = 0, 3 do box(c, CFrame.new(p + Vector3.new(1 + j * 1.3, 10.6 - (j % 2) * 0.25, 0)), 1.35, 2.4 - j * 0.45, 0.2, if i % 2 == 0 then rgb(92, 190, 200) else rgb(150, 110, 196), { tag = "Sway" }) end
	end
	for i = 0, 5 do -- lanternas da subida
		local t = i / 5
		-- a última fica depois da roda das notas (Steps, melodia): na frente da câmera, o poste tapava uma das pedras
		local p = if i < 5 then Vector3.new(-86 - t * 150, 0.4, -198 - t * 38) else Vector3.new(-254, 0.4, -240)
		K.lamp(root, p, p + Vector3.new(-4, -0.4, -12))
	end
	for _ = 1, 10 do
		local p = o + Vector3.new(rng:NextNumber(-70, 70), 0.3, rng:NextNumber(-48, 70))
		if (p - o).Magnitude > 40 and W.pathGap(p.X, p.Z) > 5 then K.rock(keep(c, p), p, rng:NextNumber(1.6, 3.2), st, SNOW) end
	end
	K.sign(root, Vector3.new(-62, 0.4, -191), 75, { "Pico da Tormenta" }) -- onde a trilha se separa da do 1º Chefe
end

-- paredão em volta do vale: ninguém sai do mapa e o fim do chão nunca aparece
function M.cliffs(root: Instance)
	local c = Instance.new("Folder") c.Name = "Cliffs" c.Parent = root
	local x0, x1, z0, z1 = -345, 405, -325, 265
	local function wall(x: number, z: number, sx: number, sz: number, inX: number, inZ: number)
		local h = 15 + math.noise(x * 0.02, z * 0.02, 17) * 16 + rng:NextNumber(-2, 2)
		local col = K.vary(rgb(132, 116, 118), 0.05)
		box(c, CFrame.new(x, h / 2, z), sx + 1, h, sz + 1, col, { solid = true })
		local cold = W.biome(x, z, 30) == "peak" -- o paredão atrás do pico também tem neve
		box(c, CFrame.new(x, h + 0.7, z), sx + 2.4, 1.6, sz + 2.4, K.vary(if cold then SNOW else rgb(112, 160, 94), 0.06))
		local s = h * rng:NextNumber(0.3, 0.6)
		local off = 10 + rng:NextNumber(0, 3)
		box(c, CFrame.new(x + inX * off, s / 2, z + inZ * off) * CFrame.Angles(0, rng:NextNumber(-0.12, 0.12), 0), if inX ~= 0 then 9 else sx * 0.7, s, if inZ ~= 0 then 9 else sz * 0.7, shade(col, -0.1), { solid = true })
		box(c, CFrame.new(x + inX * off, s + 0.4, z + inZ * off), if inX ~= 0 then 10 else sx * 0.74, 1, if inZ ~= 0 then 10 else sz * 0.74, if cold then shade(SNOW, -0.08) else rgb(104, 152, 92))
	end
	local step = 25
	for x = x0, x1, step do wall(x, z0, step, 16, 0, 1) wall(x, z1, step, 16, 0, -1) end
	for z = z0 + step, z1 - step, step do wall(x0, z, 16, step, 1, 0) wall(x1, z, 16, step, -1, 0) end
	for _, w in { { 30, z0 + 8, 760, 2 }, { 30, z1 - 8, 760, 2 }, { x0 + 8, -30, 2, 600 }, { x1 - 8, -30, 2, 600 } } do
		local p = box(c, CFrame.new(w[1], 40, w[2]), w[3], 80, w[4], C.stone, { solid = true, alpha = 1, shadow = false, name = "Edge" })
		p.CanQuery = false
	end
end
return M
