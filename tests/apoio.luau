--!strict
-- Ajuda para os testes. Roda no Lune, fora do Studio.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local apoio = { falhas = {} :: { string }, total = 0 }

function apoio.casos(nome: string): { any }
	return serde.decode("json", fs.readFile("tests/casos/" .. nome .. ".json"))
end

local function texto(valor: any): string
	return if type(valor) == "table" then table.concat(valor, ",") else tostring(valor)
end

-- Mostra o que veio e o que era esperado: é isso que a IA precisa para achar o erro.
function apoio.igual(veio: any, esperado: any, caso: string)
	apoio.total += 1
	if texto(veio) ~= texto(esperado) then
		table.insert(apoio.falhas, `{caso}: veio {texto(veio)}, esperado {texto(esperado)}`)
	end
end

return apoio
