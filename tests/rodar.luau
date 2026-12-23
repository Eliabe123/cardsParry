--!strict
-- Roda todos os testes: `lune run tests/rodar`. Mostra só o que falhou.
local fs = require("@lune/fs")
local process = require("@lune/process")
local apoio = require("./apoio")

for _, arquivo in fs.readDir("tests") do
	local nome = string.match(arquivo, "^(.+)%.spec%.luau$")
	if nome then
		(require("./" .. nome .. ".spec") :: any)()
	end
end

for _, falha in apoio.falhas do
	print("FALHOU  " .. falha)
end
print(`Testes: {apoio.total - #apoio.falhas} de {apoio.total} passaram.`)
if #apoio.falhas > 0 or apoio.total == 0 then
	process.exit(1)
end
