--!nocheck
-- Obra D: monta cada tela e grava uma página por cena. uso: lune run D_foto <pasta de saída> [cena]
local process = require("@lune/process")
local A = require("./D_apoio")
local out, only = process.args[1], process.args[2]
local CENAS = require("./D_cenas")
local bad = 0
for _, c in CENAS do
	if only and not c.name:find(only) then continue end
	local d = c.run(A)
	A.save(d, out .. "/" .. c.name .. ".html", c.back)
	print("== " .. c.name)
	for _, e in A.errors(d) do bad += 1 print("  ERRO " .. e) end
	for _, e in A.Tela.audit(d) do print("  " .. e) end
end
print("erros: " .. bad)
