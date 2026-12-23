-- lune run verifica_poses.luau : confere as 16 animações contra a Régua e escreve poses.json para o desenho das tiras
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Art = require("./SpriteArt")
local Poses = require("./SpritePoses")
local ORDER = { "idle", "walk", "windup", "attack", "parry", "hurt", "dodge", "cast", "victory", "tired", "fear", "stunned", "down", "talk", "look", "appear" }
local VARS = { stand = 1, walk1 = 1, walk2 = 1, walk3 = 1, walk4 = 1, aim = 1, fire = 1, guard = 1, cheer = 1, cast = 1, talk = 1, crouch = 1, kneel = 1 }
local FACES = { open = 1, blink = 1, happy = 1, angry = 1, scared = 1, hurt = 1, tired = 1, dizzy = 1, say = 1 }
local look = { skin = { 255, 220, 185 }, hair = { 74, 50, 42 }, outfit = { 70, 110, 170 }, style = 1 }
local bad, total, drawings = 0, 0, {}
local function fail(m: string) bad += 1 print("FALHA " .. m) end
local n = 0
for k in Poses do n += 1 if not table.find(ORDER, k) then fail("estado fora da lista: " .. k) end end
if n ~= 16 then fail("esperava 16 estados, ha " .. n) end
local function g(k: any, f: string, d: number): number return k[f] or d end
local strips = {}
local who = process.args[1] or "treinador"
for _, name in ORDER do
	local p = Poses[name]
	if not p then fail("falta " .. name) continue end
	local c = #p.keys
	total += c
	if c < 6 or c > 12 then fail(name .. " tem " .. c .. " quadros (6 a 12)") end
	local strip = {}
	for i, k in p.keys do
		if k.v and not VARS[k.v] then fail(name .. i .. " corpo desconhecido " .. k.v) end
		if k.e and not FACES[k.e] then fail(name .. i .. " rosto desconhecido " .. k.e) end
		for f in k :: any do if not ({ v = 1, e = 1, p = 1, x = 1, y = 1, w = 1, h = 1, r = 1 })[f] then fail(name .. i .. " campo " .. f) end end
		if g(k, "y", 0) > 0 then fail(name .. i .. " entra no chao") end
		drawings[(k.v or "stand") .. (k.e or "open") .. (k.p or 1)] = true
		-- laço: o salto do fim para o começo não pode ser maior que o maior passo interno
		local grid, pal
		if who == "treinador" then grid, pal = Art.trainerGrid(look, k.v or "stand", k.e or "open", k.p or 1), Art.trainerPalette(look)
		else grid, pal = Art.creature(who, k.e or "open", k.p or 1), Art.palette(who) end
		table.insert(strip, { grid = grid, pal = pal, x = g(k, "x", 0), y = g(k, "y", 0), w = g(k, "w", 1), h = g(k, "h", 1), r = g(k, "r", 0) })
	end
	local function dist(a: any, b: any): number return math.abs(g(a, "x", 0) - g(b, "x", 0)) + math.abs(g(a, "y", 0) - g(b, "y", 0)) + math.abs(g(a, "h", 1) - g(b, "h", 1)) * 24 + math.abs(g(a, "r", 0) - g(b, "r", 0)) * 0.3 end
	local mx, seq = 0, p.keys
	for i = 2, c do mx = math.max(mx, dist(seq[i - 1], seq[i])) end
	if p.loop and dist(seq[c], seq[1]) > mx + 0.01 then fail(name .. " da um pulo ao repetir") end
	if not p.loop and not p.hold and dist(seq[c], {}) > 1.6 then fail(name .. " nao volta ao repouso") end
	table.insert(strips, { name = name, keys = strip })
	print(("%-8s %2d quadros %4.2f s%s"):format(name, c, c / p.fps, if p.loop then " laco" elseif p.hold then " segura no fim" else ""))
end
local d = 0 for _ in drawings do d += 1 end
print(("total %d quadros com %d desenhos do Treinador; falhas %d"):format(total, d, bad))
fs.writeFile("poses.json", serde.encode("json", strips))
if bad > 0 then process.exit(1) end
