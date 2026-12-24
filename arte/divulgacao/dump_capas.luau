-- Tira do código do jogo os bonecos usados no ícone e nas capas. uso (nesta pasta): lune run dump_capas
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Art = require("../sprites/SpriteArt")
local skins = { { 255, 220, 185 }, { 235, 185, 140 }, { 190, 135, 95 }, { 120, 80, 55 }, { 245, 205, 205 } }
local hairs = { { 74, 50, 42 }, { 225, 190, 90 }, { 190, 70, 50 }, { 60, 90, 180 }, { 235, 235, 240 }, { 150, 60, 190 } }
local outs = { { 70, 110, 170 }, { 170, 70, 80 }, { 70, 140, 90 }, { 150, 110, 60 }, { 110, 80, 150 } }
local cells = {}
local function tr(name: string, s: number, h: number, o: number, st: number, v: string, e: string)
	local look = { skin = skins[s], hair = hairs[h], outfit = outs[o], style = st }
	cells[name] = { grid = Art.trainerGrid(look, v, e, 1), pal = Art.trainerPalette(look) }
end
tr("t1", 1, 3, 4, 3, "guard", "angry") tr("t1_feliz", 1, 3, 4, 3, "cheer", "happy") tr("t1_pe", 1, 3, 4, 3, "stand", "happy")
tr("t2", 4, 1, 2, 1, "aim", "angry") tr("t3", 2, 6, 3, 2, "cast", "angry") tr("t4", 3, 2, 1, 1, "guard", "angry")
for _, id in { "brasinha", "fagulha", "forjao", "lume", "gotinha", "maresia", "bolha", "anzol", "zunido", "pedraio", "chispa", "pilha", "pluma", "rajada", "redemunho", "ventania", "cascalho", "raiz", "geodo", "tocaia" } do
	for _, e in { "open", "angry", "happy", "hurt" } do cells[id .. "_" .. e] = { grid = Art.creature(id, e, 1), pal = Art.palette(id) } end
end
fs.writeFile("bonecos.json", serde.encode("json", cells))
print("ok")
