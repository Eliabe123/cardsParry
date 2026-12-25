--!nocheck
-- Escreve em JSON os desenhos de preparo e golpe das 17 criaturas comuns (e o Treinador caído), para virar folha (bancada/P4_golpes.py).
-- uso: lune run P4_golpes <saida.json> [parado|cheio|caido|conta]   parado = parado, preparo, golpe, levou · cheio = quadro a quadro de preparo e golpe · caido = fim da queda · conta = desenhos guardados na luta
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local A = require("./D_apoio")
local out, what = process.args[1], process.args[2] or "parado"
local d = A.new({})
local G, Art, Pixel = d.req(d.top.Lib.SpriteGen), d.req(d.top.Lib.SpriteArt), d.req(d.top.Lib.Pixel)
local ORDER = { "brasinha", "fagulha", "lume", "gotinha", "maresia", "bolha", "anzol", "zunido", "pedraio", "chispa", "pilha", "pluma", "rajada", "redemunho", "cascalho", "raiz", "geodo" }
local rows = {}
local function pal(spec) local p = {} for k, v in G.palette(spec) do p[k] = { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } end return p end
-- a conta de SpriteAnimator._show: onde cai cada desenho na tela
local function cell(spec, k)
	local g = G.grid(spec, k.v or "stand", k.e or "open", k.p or 1)
	local big = #g / G.size(spec)
	local w, h, ra = (k.w or 1) * big, (k.h or 1) * big, math.rad(k.r or 0)
	local low = 0
	if ra ~= 0 then for _, q in Pixel.edge(g) do low = math.max(low, math.sin(ra) * q[1] * w + math.cos(ra) * q[2] * h) end end
	return { grid = g, w = w, h = h, r = k.r or 0, x = 0.5 + (k.x or 0) / 24 + math.sin(ra) * h / 2, y = 1 + (k.y or 0) / 24 - low - math.cos(ra) * h / 2 }
end
if what == "conta" then -- quantos desenhos e quadradinhos a carta e o inimigo guardam depois do aquecimento de CombatController
	local K = A.K
	local An = d.req(d.top.Lib.SpriteAnimator)
	local tn, tq, n = 0, 0, 0
	for _, id in ORDER do
		local line = id
		for _, w in { { "idle", "attack" }, { "idle", "windup", "attack", "hurt" } } do
			local holder = K.inst("Frame") holder.Parent = d.pg
			local an = An.new(holder, { kind = "creature", species = id }, false)
			K.frames(30) an:warm(w, true) A.W.run(function() return false end, 3)
			local a, q = 0, 0 for _, f in an.cache do a += 1 q += #f:GetChildren() end
			line ..= ("  %s %2d desenhos %5d quadradinhos"):format(if #w == 2 then "carta" else "inimigo", a, q) tn += a tq += q
			an:destroy()
		end
		n += 1 print(line)
	end
	print(("media por luta (carta + inimigo): %.1f desenhos, %.0f quadradinhos"):format(tn / n, tq / n))
	return
end
if what == "caido" then
	for style = 1, 3 do for _, o in { { 1 }, { 1, "hat" }, { 1, "hood" }, { 1, "band" }, { 1, "beard" }, { 1, "apron" }, { 6 } } do
		local spec = { kind = "trainer", appearance = { outfit = o[1], prop = o[2], hair = style, skin = 1, hairColor = style } }
		local ks = G.poses.down.keys
		table.insert(rows, { name = style .. (o[2] or (o[1] == 6 and "folhas" or "")), pal = pal(spec), cells = { cell(spec, ks[5]), cell(spec, ks[6]), cell(spec, ks[7]), cell(spec, ks[8]) } })
	end end
else
	for _, id in ORDER do
		local spec = { kind = "creature", species = id }
		local cells = {}
		if what == "cheio" then
			for _, name in { "windup", "attack", "hurt" } do for i, k in G.poseOf(spec, name).keys do if name ~= "windup" or i <= 6 then table.insert(cells, cell(spec, k)) end end end
		else
			for _, k in { { v = "stand" }, { v = "aim", e = "angry" }, { v = "aim", e = "angry", p = 2 }, { v = "fire", e = "angry" }, { v = "fire", e = "angry", p = 2 }, { v = "ouch", e = "hurt" } } do table.insert(cells, cell(spec, k)) end
		end
		table.insert(rows, { name = id, pal = pal(spec), cells = cells })
	end
end
fs.writeFile(out, serde.encode("json", rows))
