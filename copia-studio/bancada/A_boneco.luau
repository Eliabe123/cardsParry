--!nocheck
-- Escreve os quadros de um boneco em JSON, para virar imagem (ferramentas/boneco.py). uso: lune run A_boneco <saida.json> trainer|creature <roupa ou espécie> <adereço ou -> [cabelo]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local A = require("./D_apoio")
local out, kind, what, prop, hair = table.unpack(process.args)
local d = A.new({})
local G = d.req(d.top.Lib.SpriteGen)
local spec = if kind == "trainer" then { kind = "trainer", appearance = { outfit = tonumber(what), prop = if prop ~= "-" then prop else nil, hair = tonumber(hair) or 1, skin = 1, hairColor = 1 } } else { kind = "creature", species = what }
local pal = {}
for k, v in G.palette(spec) do pal[k] = { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } end
local frames = {}
for _, v in { "stand", "walk1", "walk2", "walk3", "aim", "guard", "cheer", "cast", "talk", "crouch", "kneel" } do table.insert(frames, { v = v, grid = G.grid(spec, v, "idle", 1) }) table.insert(frames, { v = v .. "2", grid = G.grid(spec, v, "idle", 2) }) end
fs.writeFile(out, serde.encode("json", { pal = pal, frames = frames }))
