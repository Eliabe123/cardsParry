--!nocheck
-- Tira do código do jogo os bonecos usados no ícone e nas capas (arte/divulgacao/capas.py). uso: lune run capas <saida.json>
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local A = require("./D_apoio")
local d = A.new({})
local G = d.req(d.top.Lib.SpriteGen)
local cells = {}
local function put(name, spec, v, e)
	local pal = {}
	for k, c in G.palette(spec) do pal[k] = { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
	cells[name] = { grid = G.grid(spec, v, e, 1), pal = pal }
end
local function tr(name, outfit, hair, hairColor, skin, prop, v, e) put(name, { kind = "trainer", appearance = { outfit = outfit, hair = hair, hairColor = hairColor, skin = skin, prop = prop } }, v, e) end
for _, v in { "stand", "guard", "aim", "cast", "cheer" } do for _, e in { "idle", "angry", "happy" } do tr("t1_" .. v .. "_" .. e, 4, 3, 3, 1, nil, v, e) end end
tr("t2", 2, 1, 1, 4, nil, "aim", "angry") tr("t3", 3, 2, 6, 2, nil, "cast", "angry") tr("t4", 1, 1, 2, 3, nil, "guard", "angry")
for _, id in { "brasinha", "fagulha", "forjao", "lume", "gotinha", "maresia", "bolha", "anzol", "zunido", "pedraio", "chispa", "pilha", "pluma", "rajada", "redemunho", "ventania", "cascalho", "raiz", "geodo", "tocaia" } do
	for _, e in { "idle", "angry", "happy", "hurt" } do for _, v in { "stand", "attack", "windup" } do put(id .. "_" .. e .. "_" .. v, { kind = "creature", species = id }, v, e) end end
end
fs.writeFile(process.args[1], serde.encode("json", cells))
for _, n in { "t1_stand_idle", "t2", "brasinha_angry_stand", "forjao_angry_stand", "ventania_angry_stand" } do local g = cells[n].grid local w = 0 for _, r in g do w = math.max(w, #r) end print(n, w, #g) end
