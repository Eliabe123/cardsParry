--!strict
-- Os desenhos das Obras do Lume, em blocos no estilo do mapa. x e z a partir do meio do prédio (+z = a frente, lado da câmera),
-- y = a base da peça a partir do chão. s = degrau que põe a peça (0 = o canteiro marcado, que some quando a obra começa).
local W = require(game:GetService("ReplicatedStorage").Shared.Configs.Works)
local A = {}
local rgb = Color3.fromRGB
local WOOD, DARK, LIGHT = rgb(122, 82, 58), rgb(84, 56, 48), rgb(164, 116, 76)
local PLASTER, STONE, STONE2 = rgb(236, 220, 188), rgb(136, 134, 148), rgb(98, 94, 116)
local RED, GOLD, IRON, EMBER = rgb(206, 78, 70), rgb(246, 200, 92), rgb(74, 74, 92), rgb(255, 120, 40)
local CREAM, WATER, STRAW = rgb(246, 236, 212), rgb(84, 166, 220), rgb(222, 184, 104)
local GREEN, TEAL, PURPLE, BREAD = rgb(98, 146, 104), rgb(86, 160, 150), rgb(122, 98, 164), rgb(214, 150, 82)
export type Spec = { s: number, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, neon: boolean?, tilt: number?, yaw: number?, name: string? }

local out: { Spec } = {}
local stage = 0
local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, o: { neon: boolean?, tilt: number?, yaw: number?, name: string? }?)
	table.insert(out, { s = stage, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, c = c, neon = o and o.neon, tilt = o and o.tilt, yaw = o and o.yaw, name = o and o.name })
end
local function posts(hx: number, hz: number, h: number, c: Color3, t: number)
	for _, x in { -hx, hx } do for _, z in { -hz, hz } do b(x, 0, z, t, h, t, c) end end
end

local art: { [string]: () -> () } = {}
function art.forja()
	stage = 1
	b(0, 0, -0.3, 7.8, 0.4, 6.2, STONE2)
	b(0, 0.4, -3, 7.2, 3.4, 0.7, STONE) b(-3.4, 0.4, -1.6, 0.7, 2.4, 2.2, STONE) b(3.4, 0.4, -1.6, 0.7, 2.4, 2.2, STONE)
	b(-2.1, 0.4, -1.7, 2.4, 2.6, 2, STONE2) b(-2.1, 1, -0.65, 1.3, 1, 0.15, EMBER, { neon = true, name = "Fire" })
	b(1.5, 0.4, 0.8, 0.9, 1, 0.9, DARK) b(1.5, 1.4, 0.8, 2.2, 0.55, 0.9, IRON)
	posts(3.5, 2.4, 1, DARK, 0.5)
	stage = 2
	b(-2.1, 3, -1.9, 1.5, 5, 1.5, STONE) b(-2.1, 8, -1.9, 1.9, 0.5, 1.9, STONE2) b(-2.1, 8.5, -1.9, 0.8, 0.3, 0.8, EMBER, { neon = true })
	for _, x in { -3.5, 3.5 } do b(x, 0.4, 0.6, 0.5, 4.6, 0.5, DARK) end
	b(0.6, 5, -1.4, 6.4, 0.45, 3.4, RED, { tilt = 9 }) b(0.6, 4.75, 0.6, 6.4, 0.45, 0.9, rgb(172, 62, 58), { tilt = 9 })
	b(3, 0.4, 1.8, 1.4, 1.2, 1.4, WOOD) b(3, 1.6, 1.8, 1.1, 0.15, 1.1, WATER)
	stage = 3
	b(1.5, 1.95, 0.8, 2.4, 0.2, 1, GOLD)
	for i = 0, 2 do b(-0.4 + i * 1.3, 2.2, -2.55, 0.25, 1.7, 0.2, WOOD) b(-0.4 + i * 1.3, 3.6, -2.55, 0.9, 0.55, 0.35, IRON) end
	b(3.5, 5, 0.6, 0.3, 3.6, 0.3, DARK) b(2.6, 7.2, 0.6, 1.6, 1.3, 0.2, RED, { name = "Flag" }) b(2.6, 7.6, 0.72, 0.6, 0.5, 0.1, GOLD)
	b(-3.4, 2.8, -0.6, 0.6, 0.8, 0.6, rgb(255, 214, 130), { neon = true })
end
function art.cozinha()
	stage = 1
	b(0, 0, 0, 5.6, 0.3, 5.4, STONE)
	b(-0.9, 0.3, 0.9, 3.2, 1.4, 1.4, WOOD) b(-0.9, 1.7, 0.9, 3.5, 0.25, 1.7, LIGHT)
	b(1.7, 0.3, 1.2, 0.6, 0.5, 0.6, EMBER, { neon = true, name = "Fire" }) b(1.7, 0.8, 1.2, 1.9, 1.3, 1.9, IRON) b(1.7, 2.1, 1.2, 2.2, 0.25, 2.2, rgb(104, 104, 120)) b(1.7, 2.2, 1.2, 1.6, 0.2, 1.6, rgb(232, 150, 66))
	stage = 2
	b(-1.2, 0.3, -1.6, 3, 1.8, 2, STONE2) b(-1.2, 2.1, -1.6, 2.5, 0.9, 1.7, STONE) b(-1.2, 3, -1.6, 1.6, 0.6, 1.2, STONE) b(-1.2, 0.9, -0.55, 1.2, 0.9, 0.15, EMBER, { neon = true, name = "Fire" })
	for i = 0, 2 do b(-2 + i * 1, 1.95, 0.9, 0.75, 0.45, 0.55, BREAD) b(-2 + i * 1, 2.4, 0.9, 0.5, 0.15, 0.3, rgb(236, 188, 116)) end
	stage = 3
	posts(2.6, 2.4, 5, DARK, 0.4)
	for i = 0, 5 do b(-2.5 + i, 5, 0, 1, 0.4, 5.6, if i % 2 == 0 then rgb(232, 128, 62) else CREAM) b(-2.5 + i, 4.4, 2.8, 1, 0.6, 0.2, if i % 2 == 0 then rgb(232, 128, 62) else CREAM) end
	b(-1.4, 3.6, -1.8, 0.8, 2.6, 0.8, STONE2) b(-1.4, 6.2, -1.8, 1.1, 0.3, 1.1, STONE)
	for i = 0, 2 do b(0.6 + i * 0.6, 3.7, 2.4, 0.35, 0.9, 0.35, rgb(176, 72, 60)) end
end
function art.cais()
	stage = 1
	for i = 0, 9 do b(1, 0.5, -1.4 + i * 1.15, 3.2, 0.3, 1.05, if i % 2 == 0 then WOOD else LIGHT) end
	for _, z in { -1.4, 2.6, 6.2, 9 } do for _, x in { -0.55, 2.55 } do b(x, -1.4, z, 0.45, 2.6, 0.45, DARK) end end
	b(1.8, 0.8, 0.2, 1.3, 0.7, 1, STRAW, { name = "Basket" }) b(1.8, 1.5, 0.2, 1.5, 0.15, 1.2, DARK, { name = "Basket" }) b(1.5, 1.6, 0.2, 0.45, 0.4, 0.45, RED, { name = "Basket" }) b(2.1, 1.6, 0.3, 0.45, 0.35, 0.45, GOLD, { name = "Basket" })
	stage = 2
	b(-2.4, 0, -0.6, 2.8, 2.8, 2.6, rgb(196, 214, 226)) b(-2.4, 2.8, -0.6, 3.3, 0.45, 3.1, rgb(86, 122, 178)) b(-2.4, 3.25, -0.6, 2.2, 0.45, 2.4, rgb(116, 150, 200))
	b(-2.4, 0, 0.75, 1, 1.9, 0.15, DARK)
	b(-0.2, 0.8, -1.3, 0.9, 1.1, 0.9, WOOD) b(-0.2, 1.9, -1.3, 1, 0.15, 1, IRON)
	b(2.6, 0.8, 5, 0.25, 3, 0.25, DARK) b(2.6, 3.8, 5, 0.7, 0.8, 0.7, rgb(255, 214, 130), { neon = true })
	stage = 3
	b(-2.4, 0.1, 7.4, 2.4, 0.9, 4.2, RED) b(-2.4, 1, 7.4, 2.8, 0.25, 4.6, DARK) b(-2.4, 0.3, 9.9, 1.4, 0.7, 0.9, RED)
	b(-2.4, 1.2, 7.2, 0.3, 5, 0.3, WOOD) b(-1.1, 2.4, 7.2, 2.2, 3.2, 0.15, CREAM, { name = "Flag" }) b(-2.4, 6.2, 7.2, 0.9, 0.5, 0.1, GOLD)
	b(-2.4, 1.25, 6, 1.1, 0.7, 1.1, STRAW)
end
function art.arena()
	stage = 1
	b(0, 0, 0, 7.8, 0.25, 6.8, rgb(222, 194, 140))
	b(1.8, 0.25, 0.4, 0.5, 2, 0.5, DARK) b(1.8, 2.2, 0.4, 1.5, 1.6, 1, STRAW, { name = "Dummy" }) b(1.8, 3.8, 0.4, 1, 1, 0.9, STRAW) b(1.8, 2.8, 0.4, 2.8, 0.35, 0.35, WOOD)
	b(1.8, 2.6, 0.95, 0.7, 0.7, 0.1, RED) b(1.8, 2.8, 1, 0.3, 0.3, 0.1, CREAM)
	stage = 2
	b(-2.2, 0.25, 0.6, 2, 0.4, 2, DARK) b(-2.2, 0.65, 0.6, 2.2, 1.7, 2.2, RED, { name = "Drum" }) b(-2.2, 2.35, 0.6, 2.4, 0.25, 2.4, CREAM) b(-2.2, 1.3, 1.75, 1.4, 0.35, 0.1, GOLD)
	for _, x in { -3.7, 3.7 } do for _, z in { -0.2, 3.1 } do b(x, 0.25, z, 0.35, 1.5, 0.35, WOOD) end b(x, 1.5, 1.45, 0.15, 0.2, 3.3, CREAM) end
	stage = 3
	b(0, 0.25, -3, 7.6, 4.6, 0.6, STONE, { name = "Wall" }) b(0, 4.85, -3, 8, 0.4, 0.9, STONE2)
	for _, x in { -3.6, 3.6 } do b(x, 5.25, -3, 0.35, 1.2, 0.35, DARK) b(x, 6.45, -3, 0.7, 0.8, 0.7, EMBER, { neon = true, name = "Fire" }) end
	b(0, 5.25, -3, 0.3, 1.7, 0.3, DARK) b(0.9, 6, -3, 1.5, 0.9, 0.15, rgb(196, 152, 100), { name = "Flag" })
end
function art.iris()
	stage = 1
	b(-0.6, 0, -0.6, 5, 3.4, 3.4, PLASTER) for _, x in { -3.05, 1.85 } do b(x, 0, 1.15, 0.35, 3.4, 0.35, DARK) end
	b(-1.6, 0, 1.15, 1.2, 2.3, 0.15, TEAL)
	b(2.6, 0, 1.4, 0.3, 1.5, 0.3, DARK) b(2.6, 1.5, 1.4, 1.1, 0.9, 0.9, RED, { name = "Mailbox" }) b(2.6, 2.4, 1.4, 1.2, 0.2, 1, rgb(172, 62, 58)) b(3.2, 1.9, 1.4, 0.15, 0.8, 0.15, GOLD)
	stage = 2
	b(-0.6, 3.4, -0.6, 5.8, 0.5, 4.3, TEAL) b(-0.6, 3.9, -0.6, 4.2, 0.55, 3, rgb(108, 182, 170)) b(-0.6, 4.45, -0.6, 2.4, 0.55, 1.8, rgb(130, 204, 190))
	b(0.6, 1.3, 1.16, 1, 1, 0.1, rgb(255, 214, 130), { neon = true }) b(0.6, 1.75, 1.22, 1.1, 0.12, 0.05, DARK)
	b(1.2, 4.45, -1.2, 0.8, 1.8, 0.8, STONE)
	stage = 3
	b(-3.1, 3.4, -1.8, 0.25, 5.4, 0.25, DARK) for i = 0, 2 do b(-2.4 + i * 0.75, 8.2 - i * 0.12, -1.8, 0.75, 0.9 - i * 0.2, 0.9 - i * 0.2, if i % 2 == 0 then CREAM else TEAL, { name = "Flag" }) end
	for _, p in { { -1.8, 0.2 }, { -0.4, 0.9 }, { 0.8, 0.1 } } do b(p[1], 4.45 + (if p[1] == -0.4 then 0.55 else 0), -0.6 + p[2], 0.6, 0.45, 0.45, CREAM) b(p[1] + 0.3, 4.8 + (if p[1] == -0.4 then 0.55 else 0), -0.6 + p[2], 0.3, 0.3, 0.3, rgb(214, 220, 232)) end
	b(0.5, 0, 1.6, 1, 0.7, 0.7, STRAW) b(0.5, 0.7, 1.6, 0.8, 0.15, 0.55, CREAM)
end
function art.ninho()
	local function ring(r: number, y: number, h: number, c: Color3, n: number, turn: number)
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2 + turn
			b(math.cos(a) * r, y, math.sin(a) * r, 1.5, h, 0.6, c, { yaw = math.deg(-a) + 90 })
		end
	end
	stage = 1
	b(0, 0, 0, 3.8, 0.35, 3.8, rgb(176, 138, 82))
	ring(2.1, 0, 0.8, STRAW, 10, 0) ring(2, 0.8, 0.35, rgb(196, 158, 92), 9, 0.3)
	for i, p in { { -0.7, -0.3 }, { 0.5, 0.4 }, { 0.4, -0.8 } } do b(p[1], 0.35, p[2], 0.7, 1, 0.15, if i == 2 then GOLD else PURPLE, { tilt = -14 }) end
	stage = 2
	ring(2.3, 1.15, 0.3, rgb(160, 116, 74), 8, 0.1)
	b(-2.2, 0, -2.2, 0.5, 3.6, 0.5, DARK) b(-1.4, 3, -2.2, 2, 0.3, 0.3, WOOD)
	b(-2.2, 3.6, -2.2, 2, 1, 2, GREEN) b(-2.2, 4.6, -2.2, 1.2, 0.7, 1.2, rgb(126, 176, 112))
	stage = 3
	b(2.2, 0, -2.2, 0.35, 4.4, 0.35, DARK) b(2.2, 4.4, -2.2, 1.1, 1.6, 0.25, GOLD, { neon = true, name = "Flag" }) b(2.2, 4.85, -2.02, 0.5, 0.7, 0.1, PURPLE)
	for i, p in { { -2.5, 1.9 }, { 2.4, 1.6 }, { 2.6, -0.4 }, { -0.4, -2.6 } } do b(p[1], 0, p[2], 0.3, 0.7, 0.3, GREEN) b(p[1], 0.7, p[2], 0.6, 0.4, 0.6, if i % 2 == 0 then rgb(238, 120, 140) else CREAM) end
end
function art.sino()
	stage = 1
	b(0, 0, 0, 4.2, 0.6, 3.4, STONE2) b(0, 0.6, 0, 3.4, 0.4, 2.6, STONE)
	for _, x in { -1.5, 1.5 } do b(x, 1, 0, 0.55, 7, 0.55, DARK) end
	b(0, 8, 0, 4, 0.5, 0.8, WOOD)
	b(0, 6.3, 0, 1.3, 1.5, 1.3, IRON, { name = "Bell" }) b(0, 6.1, 0, 1.6, 0.25, 1.6, IRON, { name = "Bell" })
	stage = 2
	b(0, 6.05, 0, 1.9, 0.3, 1.9, rgb(204, 140, 70), { name = "Bell" }) b(0, 6.35, 0, 1.55, 1.5, 1.55, rgb(204, 140, 70), { name = "Bell" })
	b(0, 8.5, 0, 4.6, 0.45, 2.6, RED) b(0, 8.95, 0, 3, 0.45, 1.8, rgb(206, 108, 86))
	b(0.9, 2, 0.5, 0.12, 4.2, 0.12, CREAM, { name = "Rope" })
	stage = 3
	b(0, 5.95, 0, 2.2, 0.35, 2.2, GOLD, { name = "Bell" }) b(0, 6.3, 0, 1.75, 1.6, 1.75, GOLD, { name = "Bell" }) b(0, 7.9, 0, 0.6, 0.35, 0.6, GOLD, { name = "Bell" })
	b(0, 9.4, 0, 1.6, 0.9, 1.2, rgb(178, 88, 72)) b(0, 10.3, 0, 0.3, 2.4, 0.3, DARK) b(0.75, 11.8, 0, 1.2, 0.8, 0.15, GOLD, { name = "Flag" })
	for _, x in { -2.1, 2.1 } do b(x, 7, 0, 0.5, 0.9, 0.15, RED, { name = "Flag" }) end
end
function art.salao()
	stage = 1
	b(0, 0, 0, 8.8, 0.45, 4.8, STONE) b(0, 0.45, -1.8, 8, 3.8, 0.6, PLASTER)
	for _, x in { -3.9, 3.9 } do b(x, 0.45, 1.6, 0.8, 3.8, 0.8, CREAM) b(x, 4.25, 1.6, 1.2, 0.35, 1.2, STONE2) end
	b(0, 0.45, 0.6, 1, 1.5, 0.7, WOOD) b(0, 1.95, 0.6, 1.5, 0.2, 1, LIGHT, { tilt = 12 }) b(0, 2.15, 0.6, 1.1, 0.12, 0.7, CREAM, { tilt = 12 })
	stage = 2
	b(0, 4.6, 0, 9, 0.6, 4.6, PURPLE) b(0, 5.2, 0, 7, 0.55, 3.6, rgb(150, 126, 190)) b(0, 5.75, 0, 4.6, 0.55, 2.4, rgb(176, 154, 212))
	b(-1.9, 1.3, -1.45, 2.8, 2, 0.15, rgb(62, 92, 80)) for i = 0, 2 do b(-2.6 + i * 0.7, 2 + (i % 2) * 0.4, -1.35, 0.4, 0.12, 0.05, CREAM) end
	stage = 3
	for i = 0, 2 do b(2.2, 1.1 + i * 0.95, -1.35, 2.6, 0.15, 0.35, DARK) for k = 0, 4 do b(1.2 + k * 0.48, 1.25 + i * 0.95, -1.35, 0.3, 0.6, 0.3, ({ RED, TEAL, GOLD, PURPLE, GREEN })[(i + k) % 5 + 1]) end end
	b(0, 6.3, 0, 1.6, 1.2, 1.2, GOLD) b(0, 6.75, 0.65, 0.35, 0.35, 0.1, IRON) b(0, 7.5, 0, 0.9, 0.9, 0.9, rgb(255, 214, 130), { neon = true })
	for _, x in { -3.9, 3.9 } do b(x, 2.2, 2.05, 0.6, 1.6, 0.15, PURPLE, { name = "Flag" }) end
end

local cache: { [string]: { Spec } } = {}
function A.specs(id: string): { Spec }
	local got = cache[id]
	if got then return got end
	out = {}
	-- canteiro marcado: estacas, corda, pilha de tábuas e o lugar da placa
	stage = 0
	local size = W.Buildings[id].size
	local hx, hz = size.X / 2 - 0.4, size.Z / 2 - 0.4
	posts(hx, hz, 1.3, DARK, 0.35)
	for _, z in { -hz, hz } do b(0, 1, z, hx * 2, 0.12, 0.12, CREAM) end
	for _, x in { -hx, hx } do b(x, 1, 0, 0.12, 0.12, hz * 2, CREAM) end
	for i = 0, 2 do b(-hx + 1.2, i * 0.28, -hz + 0.9, 2, 0.25, 1.1 - i * 0.2, if i % 2 == 0 then LIGHT else WOOD, { yaw = i * 8 }) end
	b(0, 0, hz - 0.2, 0.3, 1.9, 0.3, DARK) b(0, 1.7, hz - 0.2, math.min(4, hx * 2), 1.5, 0.25, LIGHT, { name = "Sign" })
	art[id]()
	cache[id] = out
	return out
end
return A
