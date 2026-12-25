--!nocheck
-- Escreve quadros já com a transformação de cada animação, para N2_quadros.py virar folha de fotos.
-- uso: lune run N2_quadros <saida.json> criatura:<espécie>|boneco:<adereço ou ->:<cabelo> <animação ou @pose/rosto/fase> ...
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local A = require("./D_apoio")
local args = process.args
local d = A.new({})
local G = d.req(d.top.Lib.SpriteGen)
pcall(function() d.req(d.top.Lib.WorldPoses) end)
local out = {}
local cur, pal
for i = 2, #args do
	local a = args[i]
	local k, w, h = a:match("^(%a+):([^:]+):?(.*)$")
	if k then
		cur = if k == "criatura" then { kind = "creature", species = w } else { kind = "trainer", appearance = { outfit = tonumber(process.env.ROUPA or "4"), prop = if w ~= "-" then w else nil, hair = tonumber(h) or 1, skin = 1, hairColor = 3 } }
		pal = {}
		for c, v in G.palette(cur) do pal[c] = { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } end
	else
		local keys
		if a:sub(1, 1) == "@" then
			local v, e, p = a:match("^@([^/]+)/([^/]+)/(%d)$")
			keys = { { v = v, e = e, p = tonumber(p) } }
		else
			local def = if G.poseOf then G.poseOf(cur, a) else G.poses[a]
			keys = def.keys
		end
		local row = { name = a, base = if cur.kind == "creature" then (if G.size then G.size(cur) else #G.grid(cur, "stand", "open", 1)) else 28, frames = {} }
		for _, q in keys do table.insert(row.frames, { grid = G.grid(cur, q.v or "stand", q.e or "open", q.p or 1), x = q.x or 0, y = q.y or 0, w = q.w or 1, h = q.h or 1, r = q.r or 0 }) end
		row.pal = pal
		table.insert(out, row)
	end
end
fs.writeFile(args[1], serde.encode("json", out))
