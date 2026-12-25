--!nocheck
-- Escreve as 16 animações (quadro a quadro, com a transformação do jogo) para virar uma folha (arte/sprites/tiras.py).
-- uso: lune run tiras <saida.json> trainer <roupa>|creature <espécie>
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local A = require("./D_apoio")
local d = A.new({})
local G = d.req(d.top.Lib.SpriteGen)
local P = d.req(d.top.Lib.SpritePoses)
local out, kind, what = table.unpack(process.args)
local spec = if kind == "trainer" then { kind = "trainer", appearance = { outfit = tonumber(what), hair = 1, skin = 1, hairColor = 1 } } else { kind = "creature", species = what }
local pal = {}
for k, c in G.palette(spec) do pal[k] = { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local list = {}
for _, name in { "idle", "walk", "windup", "attack", "parry", "hurt", "dodge", "cast", "victory", "tired", "fear", "stunned", "down", "talk", "look", "appear" } do
	local s = { name = name, keys = {} }
	for _, k in P[name].keys do table.insert(s.keys, { grid = G.grid(spec, k.v or "stand", k.e or "open", k.p or 1), pal = pal, x = k.x or 0, y = k.y or 0, w = k.w or 1, h = k.h or 1, r = k.r or 0 }) end
	table.insert(list, s)
end
fs.writeFile(out, serde.encode("json", list))
print(#list)
