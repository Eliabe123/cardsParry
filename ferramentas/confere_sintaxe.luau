-- Compila todos os .luau de uma pasta e mostra os que têm erro de sintaxe.
-- Uso: lune run confere_sintaxe <pasta>
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local root = process.args[1] or "../copia-studio"
local n, bad = 0, 0
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			walk(p)
		elseif name:sub(-5) == ".luau" then
			n += 1
			local ok, err = pcall(luau.compile, fs.readFile(p))
			if not ok then
				bad += 1
				print("ERRO " .. p .. "\n   " .. tostring(err):sub(1, 300))
			end
		end
	end
end
walk(root)
print(("%d arquivos, %d com erro"):format(n, bad))
if bad > 0 then process.exit(1) end
