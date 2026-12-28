--!strict
-- Marcos: uma coisa para lembrar em cada trilha. O ferreiro de pedra meio enterrado (ruínas), a árvore-avó com alguém dentro (mata),
-- os cata-ventos e as pedras que o vento segura no ar (subida do pico) e o espantalho que solta pipa (campina).
-- Aqui só nascem as peças; quem mexe nelas é o cliente (Controllers/Landmarks), pela etiqueta "Mover".
local CollectionService = game:GetService("CollectionService")
local W = require(game:GetService("ReplicatedStorage").Shared.Configs.World)
local K = require(script.Parent.Kit)
local box, shade, C = K.box, K.shade, K.C
local rgb = Color3.fromRGB
local M = {}
local SOLID = { solid = true }
local TEAL = rgb(60, 196, 190)
local SNOW, MOSS = rgb(206, 214, 232), rgb(120, 156, 112)
local LAMP = rgb(236, 206, 140) -- lampião apagado, a mesma cor dos da vila
local FLAGS = { rgb(92, 190, 200), rgb(246, 200, 92), rgb(170, 120, 214), rgb(232, 104, 96) }

local function at(m: Instance, F: CFrame): (number, number, number, number, number, number, Color3, any?) -> Part
	return function(x, y, z, sx, sy, sz, c, o) return box(m, F * CFrame.new(x, y, z), sx, sy, sz, c, o) end
end
-- conjunto que se mexe: o ponto de giro fica no modelo e cada peça guarda onde está em relação a ele
local function mover(root: Instance, kind: string, hub: CFrame, rate: number, build: (Model) -> ())
	local m = Instance.new("Model")
	m.Name = kind
	m:SetAttribute("Hub", hub)
	m:SetAttribute("Rate", rate)
	build(m)
	for _, p in m:GetChildren() do if p:IsA("BasePart") then p:SetAttribute("Off", hub:ToObjectSpace(p.CFrame)) end end
	CollectionService:AddTag(m, "Mover")
	m.Parent = root
end
-- ponto a tantos passos do começo da trilha, e para onde ela vai ali
local function along(pts: { { number } }, d: number): (Vector3, Vector3)
	local a, dir = Vector3.zero, Vector3.zAxis
	for i = 1, #pts - 1 do
		a = Vector3.new(pts[i][1], 0, pts[i][2])
		local b = Vector3.new(pts[i + 1][1], 0, pts[i + 1][2])
		local n = (b - a).Magnitude
		dir = (b - a).Unit
		if d <= n then break end
		d -= n
	end
	return a + dir * d, dir
end

-- Ruínas: enterrado até o peito, ainda segura o martelo. Na outra mão, um fogo que ninguém apagou. De noite os olhos acendem.
local function smith(root: Instance)
	local m = K.model(root, "StoneSmith")
	local st, moss = rgb(146, 136, 148), rgb(112, 146, 92)
	local o = W.Marks.smith.pos
	local t = at(m, K.face(o + Vector3.new(0, 0.4, 0), Vector3.new(-32, 0, -80)) * CFrame.Angles(0.05, 0, 0.07)) -- tombou um pouco com os anos
	t(0, 2.2, 0, 14, 6, 7, shade(st, -0.06), SOLID) t(0, 5.6, -0.2, 16.4, 1.6, 8, shade(st, 0.08), SOLID)
	t(0, 2.6, 3.7, 8, 5.4, 0.6, shade(st, -0.24)) t(0, 4.4, 4.1, 1.6, 1.2, 0.3, C.gold) -- avental
	t(0, 9.8, 0.4, 7, 7, 6.4, st, SOLID)
	t(0, 13.6, 0.3, 7.8, 1.3, 7.2, shade(st, -0.16)) t(0, 14.8, -0.2, 6, 1.4, 5.6, shade(st, 0.06))
	t(0, 7.9, 3.9, 6, 3.4, 1.2, shade(st, -0.16)) t(0, 5.8, 4.2, 3.8, 1.6, 1, shade(st, -0.1)) -- barba em degraus
	t(0, 10.4, 4.1, 1.6, 2.2, 1.2, shade(st, 0.12))
	for _, x in { -1.95, 1.95 } do
		t(x, 12.5, 3.8, 2.6, 0.8, 0.8, shade(st, -0.22))
		K.light(t(x, 11.5, 3.6, 1.6, 0.9, 0.3, LAMP, { tag = "NightLight" }), C.ember, 11, 0.8).Enabled = false
	end
	-- o braço sai do chão com o martelo em pé
	t(11.4, 3.2, 2, 3.6, 8, 3.6, shade(st, -0.05), SOLID) t(11.4, 8.4, 2.2, 4.6, 3.4, 4.4, shade(st, 0.06), SOLID)
	for i = 0, 2 do t(10.2 + i * 1.15, 8.4, 4.45, 0.2, 2.8, 0.1, shade(st, -0.38)) end
	t(11.4, 9, 2.2, 1.1, 14, 1.1, C.woodDark)
	t(11.4, 15.2, 2.2, 8.4, 4, 4.2, shade(st, -0.12)) t(11.4, 15.2, 2.2, 1.7, 4.5, 4.7, C.gold) t(15.7, 15.2, 2.2, 0.5, 3.2, 3.4, shade(st, 0.14)) t(7.1, 15.2, 2.2, 0.5, 3.2, 3.4, shade(st, 0.05))
	-- a mão aberta com o fogo
	t(-11, 0.9, 6, 5.4, 1.7, 5, st, SOLID)
	for i = 0, 3 do t(-12.9 + i * 1.27, 2.2, 8, 0.98, 2.6 - math.abs(i - 1.5) * 0.4, 1, shade(st, 0.05)) end
	t(-8, 2, 5.2, 1, 2.2, 1.5, shade(st, -0.06))
	K.light(t(-11, 2.2, 5.6, 1.7, 0.9, 1.7, C.ember, { neon = true, tag = "Brazier" }), C.ember, 14, 0.6) -- fraca: a pedra continua cor de pedra
	-- musgo e rachaduras
	t(-5, 6.55, 0.6, 4.6, 0.3, 4.8, moss) t(5.6, 6.5, -1.6, 3, 0.3, 3, shade(moss, -0.12)) t(1.2, 15.6, -0.6, 3.2, 0.3, 3.6, moss) t(11, 17.3, 1.8, 3.4, 0.3, 3, moss) t(-7.1, 3.8, 1.6, 0.3, 3, 2.6, shade(moss, -0.1))
	t(2.7, 8.6, 3.66, 0.25, 3.4, 0.1, shade(st, -0.42)) t(2.2, 7, 3.66, 1.1, 0.25, 0.1, shade(st, -0.42)) t(-4.6, 3.4, 3.55, 0.25, 4, 0.1, shade(st, -0.42))
	for i, p in { { 8, 9 }, { -5, 10 }, { -14, 0 }, { 15, 7 } } do K.rock(m, o + Vector3.new(p[1], 0.2, p[2]), 0.7 + (i % 3) * 0.3, st) end
	-- lajes soltas na beira da trilha; mais perto da forja, a brasa aparece entre elas
	for i = 0, 14 do
		local p, dir = along(W.Paths[1].pts, 46 + i * 8)
		local side = Vector3.new(dir.Z, 0, -dir.X) * (if i % 2 == 0 then 1 else -1)
		local gap = 5 + (i * 7 % 5) * 0.55
		box(m, K.at(p + side * gap + Vector3.new(0, 0.55, 0), i * 47) * CFrame.Angles(0.06, 0, -0.05), 2.4 + (i % 3) * 0.7, 0.5, 2 + (i % 2) * 0.8, shade(st, -0.1 + (i % 4) * 0.05))
		if i % 3 == 0 then box(m, K.at(p + side * (gap + 2.6) + Vector3.new(0, 0.6, 0), i * 31), 1.8, 0.45, 1.5, shade(st, -0.16)) end
		if i >= 6 then box(m, K.at(p + side * (gap + 1.4) + Vector3.new(0, 0.5, 0), i * 59 + 20), 0.28, 0.16, 1.4 + (i - 6) * 0.22, C.ember, { neon = true }) end
	end
end

-- Mata: oca, com cogumelos que servem de escada e lanternas que alguém acende. Os olhos lá dentro fecham quando você chega perto.
local function oldTree(root: Instance)
	local m = K.model(root, "OldTree")
	local bark, green, dark = rgb(116, 82, 68), rgb(70, 126, 84), rgb(30, 22, 40)
	local o = W.Marks.tree.pos
	local F = K.face(o + Vector3.new(0, 0.3, 0), o + Vector3.new(-8, 0, 24))
	local t = at(m, F)
	t(0, 4.4, 0, 13, 9, 11, bark, SOLID) t(0.4, 12.6, -0.4, 10.6, 8.6, 9, shade(bark, 0.06), SOLID) t(1, 20.4, -0.8, 8.6, 8, 7.4, shade(bark, -0.05), SOLID)
	for _, p in { { -5.2, 5, 5.55, 6 }, { 5, 4.6, 5.55, 5 }, { -3.4, 13.4, 4.15, 5.4 }, { 3, 12.2, 4.15, 6.4 }, { 1.4, 15, 4.15, 3 } } do t(p[1], p[2], p[3], 0.45, p[4], 0.3, shade(bark, -0.26)) end
	for i = 1, 9 do -- raízes em volta, com a porta livre
		box(m, F * CFrame.Angles(0, math.rad(i * 36), 0) * CFrame.new(0, 1, 8.6) * CFrame.Angles(0.3, 0, 0), 2.7, 2.5, 8.6, shade(bark, if i % 2 == 0 then -0.12 else 0.02), SOLID)
	end
	-- a porta
	t(0, 3.7, 5.5, 5, 6.4, 0.3, dark) t(0, 7.2, 5.5, 3.2, 1, 0.3, dark)
	for _, s in { -1, 1 } do t(s * 2.85, 3.5, 5.7, 0.9, 6.6, 0.8, shade(bark, 0.18)) t(s * 2.1, 7.2, 5.7, 0.9, 1, 0.8, shade(bark, 0.14)) end
	t(0, 8.1, 5.7, 4, 0.9, 0.8, shade(bark, 0.2))
	t(0, 0.5, 7, 4.4, 0.6, 2.4, C.stone) -- soleira gasta: alguém entra e sai
	mover(m, "Peek", F * CFrame.new(0, 3.6, 5.7), 1, function(e)
		for _, x in { -0.8, 0.8 } do box(e, F * CFrame.new(x, 3.6, 5.72), 0.75, 1, 0.12, rgb(255, 208, 96), { neon = true }) end
	end)
	-- cogumelos em caracol, tronco acima
	for i = 0, 7 do
		local a, y = math.rad(-100 + i * 22), 2.6 + i * 2.15
		local w, d = 13, 11
		if y > 17 then w, d = 8.6, 7.4 elseif y > 8.8 then w, d = 10.6, 9 end
		local reach = math.min(w / 2 / math.max(0.01, math.abs(math.sin(a))), d / 2 / math.max(0.01, math.abs(math.cos(a))))
		local S = F * CFrame.Angles(0, a, 0) * CFrame.new(0, y, reach + 0.5)
		local cap = box(m, S, 3 - i * 0.14, 0.6, 2.4, TEAL, { neon = true })
		box(m, S * CFrame.new(0, -0.5, -0.3), 1.6, 0.5, 1.4, C.cream)
		if i % 3 == 1 then K.light(cap, TEAL, 12, 0.4) end
	end
	-- galhos com lanternas
	for _, s in { -1, 1 } do box(m, F * CFrame.new(s * 9.2, 15.4 + s * 0.8, 1.6) * CFrame.Angles(0, 0, s * 0.14), 10, 1.9, 1.9, shade(bark, -0.02)) end
	-- o galho do Nilo (passo "arvore"): sai para o lado da trilha, à vista de quem chega
	box(m, F * CFrame.new(4.4, 9.9, 7) * CFrame.Angles(0.03, 0, 0), 1.7, 1.5, 9, shade(bark, 0.1), SOLID) box(m, F * CFrame.new(4.4, 9.8, 12.2) * CFrame.Angles(-0.5, 0.3, 0), 1.1, 1, 2.6, shade(bark, -0.05))
	t(4.9, 10.5, 13.4, 2.6, 1.5, 2.2, shade(green, 0.1), { tag = "Sway" })
	for i, p in { { -12.6, 11.2 }, { -8.6, 12.4 }, { 8.4, 12.6 }, { 12.8, 11.4 } } do
		t(p[1], (p[2] + 15.4) / 2 + 0.5, 1.8, 0.14, 15.4 - p[2], 0.14, C.woodDark) t(p[1], p[2] + 0.9, 1.8, 1.5, 0.35, 1.5, C.iron)
		local l = t(p[1], p[2], 1.8, 1.1, 1.4, 1.1, LAMP, { tag = "NightLight" })
		if i % 2 == 1 then K.light(l, C.warm, 24, 1.3).Enabled = false end
	end
	for i, x in { -14, -10.6, -6.4, 6.2, 10.6, 15 } do t(x, (if x > 0 then 17.1 else 16) - (i % 3) * 0.8, 3 - (i % 2) * 2.4, 0.35, 6 + (i % 3) * 1.4, 0.35, shade(green, if i % 2 == 0 then -0.15 else 0.05), { tag = "Sway" }) end -- cipós
	t(0, 24, 0, 22, 5, 20, green, { tag = "Sway" }) t(-10, 21, 3, 13, 4.4, 12, shade(green, -0.14), { tag = "Sway" }) t(10.6, 22, 1, 13, 4.6, 12, shade(green, 0.07), { tag = "Sway" }) t(1, 28.4, -1, 15, 4.6, 14, shade(green, 0.15), { tag = "Sway" })
	for i, p in { { -10, 14 }, { 11, 13 }, { 15, 4 }, { -15, 5 } } do K.mushroom(m, o + Vector3.new(p[1], 0.35, p[2]), 0.9 + (i % 2) * 0.5, TEAL, true) end
end

-- Subida do pico: cata-ventos que correm mais e têm menos pano quanto mais perto da tormenta, e pedras que o vento segura no ar.
local function climb(root: Instance)
	local st = rgb(112, 118, 148)
	for i = 1, 5 do
		local o = W.Marks["vane" .. i].pos
		local h, len = 8.2 + i * 0.8, 3.3 + i * 0.4
		local m = K.model(root, "VanePole")
		box(m, CFrame.new(o + Vector3.new(0, h / 2, 0)), 0.7, h, 0.7, C.woodDark, SOLID)
		for j = 0, 2 do box(m, K.at(o + Vector3.new(math.cos(j * 2.1) * 0.9, 0.7, math.sin(j * 2.1) * 0.9), j * 50), 1.5, 1.1, 1.3, shade(st, -0.1 + j * 0.08)) end
		local hub = CFrame.new(o + Vector3.new(0, h, 0.9))
		mover(root, "Vane", hub, 0.8 + i * 0.4, function(v)
			box(v, hub * CFrame.new(0, 0, 0.1), 1, 1, 0.7, C.gold)
			for j = 0, 3 do
				local B = hub * CFrame.Angles(0, 0, j * math.pi / 2)
				local col = FLAGS[(i + j) % 4 + 1]
				-- o vento já levou parte: no quarto uma pá é só a vareta, no último são duas
				if (i == 4 and j == 2) or (i == 5 and j % 2 == 1) then box(v, B * CFrame.new(len / 2 + 0.3, 0.2, 0), len, 0.3, 0.24, C.woodLight) continue end
				box(v, B * CFrame.new(len / 2 + 0.3, 0.6, 0), len, 1.2, 0.24, col)
				if i <= 2 then box(v, B * CFrame.new(len * 0.74, 1.4, 0), len * 0.52, 0.7, 0.24, shade(col, -0.2)) end
			end
		end)
	end
	-- a pedra furada: o vento passa por dentro
	local R = at(K.model(root, "PiercedRock"), K.at(W.Marks.rock.pos, 12))
	R(-8, 5.4, 0, 6, 11, 7, shade(st, -0.06), SOLID) R(-9, 1.6, 0.6, 9, 3.4, 9, shade(st, -0.16), SOLID) R(-6.4, 11.6, -0.3, 6.4, 3.4, 6, st, SOLID)
	R(8.4, 4.4, 0.3, 5, 9, 6, shade(st, -0.1), SOLID) R(9.4, 1.4, 0.8, 7.4, 3, 8, shade(st, -0.18), SOLID) R(6.6, 10.2, 0, 6, 3.6, 5.6, shade(st, 0.04), SOLID)
	R(-0.4, 13.4, -0.2, 13, 3, 5.6, shade(st, 0.08), SOLID) R(1.6, 15.3, -0.4, 9, 1.3, 4.6, SNOW) R(1.2, 16.1, -0.4, 6.4, 0.4, 3.6, SNOW) R(-9.4, 11.2, 0.6, 3.4, 0.4, 4, SNOW)
	for i = 0, 4 do R(-3.4 + i * 1.7, 11.7 - (i % 2) * 0.5, 0.4, 0.3, 1.6 + (i % 2) * 1.2, 0.3, FLAGS[i % 4 + 1], { tag = "Sway" }) end -- fitas que quem sobe amarrou
	local o = W.Bosses.boss3.pos
	for i = 1, 12 do
		local p: Vector3
		if i <= 6 then
			local q, dir = along(W.Paths[5].pts, 44 + i * 34)
			p = q + Vector3.new(-dir.Z, 0, dir.X) * (if i % 2 == 0 then 17 else 25) + Vector3.new(0, 6.5 + i % 3 * 1.6, 0) -- do lado de lá da trilha: do lado de cá tapavam a câmera
		else
			local a = math.rad((i - 7) * 60 + 20)
			p = o + Vector3.new(math.cos(a) * 41, 9 + (i % 3) * 3, math.sin(a) * 41)
		end
		local s = 1 + (i * 7 % 4) * 0.28
		local hub = CFrame.new(p) * CFrame.Angles(0, i * 1.3, 0)
		mover(root, "Float", hub, 1, function(v)
			box(v, hub, 3.4 * s, 1.9 * s, 2.8 * s, st)
			box(v, hub * CFrame.new(0.3 * s, 1.2 * s, 0), 2.3 * s, 0.9 * s, 2 * s, shade(st, 0.15))
			box(v, hub * CFrame.new(-0.2 * s, -1.4 * s, 0.1 * s), 1.9 * s, 1.3 * s, 1.5 * s, shade(st, -0.2))
			if i % 3 == 0 then box(v, hub * CFrame.new(0.7 * s, 2.2 * s, 0.2 * s) * CFrame.Angles(0, 0.5, 0.2), 0.7 * s, 1.8 * s, 0.7 * s, TEAL, { neon = true })
			else box(v, hub * CFrame.new(-0.4 * s, 1.75 * s, 0.2 * s), 1.7 * s, 0.35 * s, 1.4 * s, if W.biome(p.X, p.Z) == "peak" then SNOW else MOSS) end
		end)
	end
end

-- Campina: o espantalho solta pipa. Com vento ela dança mais.
local function kite(root: Instance)
	local hand = K.at(Vector3.new(38, 0.4, 134), 200) * CFrame.new(2.6, 4.1, 0.2)
	local fist = box(root, hand, 0.5, 0.5, 0.5, C.woodDark, { name = "KiteHand" })
	local hub = CFrame.new(hand.Position + Vector3.new(-11, 8.2, -7)) * CFrame.Angles(-0.25, 0.25, 0)
	mover(root, "Kite", hub, 1, function(v)
		local D = hub * CFrame.Angles(0, 0, math.pi / 4)
		local body = box(v, D, 3.4, 3.4, 0.16, rgb(232, 92, 84))
		for _, s in { -1, 1 } do box(v, D * CFrame.new(s * 0.85, -s * 0.85, 0.06), 1.7, 1.7, 0.16, C.cream) end
		for i = 1, 7 do -- a rabiola chega sempre um pouco depois
			box(v, hub * CFrame.new(0, -2.1 - i * 0.74, 0) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.55 else -0.55), 1.1, 0.5, 0.12, FLAGS[i % 4 + 1]):SetAttribute("Lag", i * 0.17)
		end
		local a0, a1, line = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent = fist a1.Parent = body
		line.Attachment0 = a0 line.Attachment1 = a1
		line.Width0 = 0.08 line.Width1 = 0.08 line.Segments = 1 line.FaceCamera = true line.LightInfluence = 1 line.Color = ColorSequence.new(C.cream) line.Transparency = NumberSequence.new(0.15)
		line.Parent = body
	end)
end

function M.build(root: Instance)
	smith(root) task.wait()
	oldTree(root) task.wait()
	climb(root)
	kite(root)
end
return M
