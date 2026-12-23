-- lune run dump.luau <modo> : escreve sheet.json {w,h,cells=[{grid,pal}]}
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Art = require("./SpriteArt")
local order = { "brasinha", "fagulha", "forjao", "lume", "gotinha", "maresia", "bolha", "anzol", "zunido", "pedraio", "chispa", "pilha", "pluma", "rajada", "redemunho", "ventania", "cascalho", "raiz", "geodo", "tocaia" }
local mode = process.args[1] or "all"
local cells = {}
if mode == "all" then
	for _, id in order do table.insert(cells, { grid = Art.creature(id, "open", 1), pal = Art.palette(id) }) end
elseif mode == "sil" then
	for _, id in order do table.insert(cells, { grid = Art.creature(id, "open", 1), pal = Art.palette(id), sil = true }) end
elseif mode == "expr" then
	for _, id in { process.args[2], process.args[3] } do
		for _, e in { "open", "blink", "happy", "angry", "scared", "hurt", "tired", "dizzy", "say" } do table.insert(cells, { grid = Art.creature(id, e, 2), pal = Art.palette(id) }) end
	end
end
fs.writeFile("sheet.json", serde.encode("json", cells))
print(#cells)
