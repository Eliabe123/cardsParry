-- lune run dump_treinador.luau <modo> : escreve sheet.json com o Treinador (variantes, rostos ou visuais)
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Art = require("./SpriteArt")
local skins = { { 255, 220, 185 }, { 235, 185, 140 }, { 190, 135, 95 }, { 120, 80, 55 }, { 245, 205, 205 } }
local hairs = { { 74, 50, 42 }, { 225, 190, 90 }, { 190, 70, 50 }, { 60, 90, 180 }, { 235, 235, 240 }, { 150, 60, 190 } }
local outs = { { 70, 110, 170 }, { 170, 70, 80 }, { 70, 140, 90 }, { 150, 110, 60 }, { 110, 80, 150 } }
local base = { skin = skins[1], hair = hairs[1], outfit = outs[1], style = 1 }
local cells = {}
local function add(look: any, v: string, e: string, ph: number) table.insert(cells, { grid = Art.trainerGrid(look, v, e, ph), pal = Art.trainerPalette(look) }) end
local mode = process.args[1] or "poses"
if mode == "poses" then
	for _, v in { "stand", "walk1", "walk2", "walk3", "walk4", "aim", "fire", "guard", "cheer", "cast", "talk", "crouch", "kneel" } do
		add(base, v, if v == "cheer" then "happy" elseif v == "aim" or v == "fire" or v == "guard" then "angry" elseif v == "kneel" then "dizzy" else "open", 1)
	end
elseif mode == "rostos" then
	for _, e in { "open", "blink", "happy", "angry", "scared", "hurt", "tired", "dizzy", "say" } do add(base, "stand", e, 2) end
else
	for i, pr in { "nil", "nil", "nil", "hat", "hood", "band", "beard", "apron" } do
		add({ skin = skins[(i - 1) % 5 + 1], hair = hairs[(i - 1) % 6 + 1], outfit = outs[(i - 1) % 5 + 1], style = (i - 1) % 3 + 1, prop = if pr == "nil" then nil else pr }, "stand", "open", 1)
	end
end
fs.writeFile("sheet.json", serde.encode("json", cells))
print(#cells)
