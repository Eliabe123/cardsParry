-- Aplica em copia-studio as mesmas partes que foram coladas no Studio (curta1.luau, curta2...), com as mesmas somas. Assim a cópia é sempre o que o Studio tem.
-- uso: lune run ferramentas/aplica_curta <pasta das partes> [copia-studio]
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local PARTES, COP = process.args[1], process.args[2] or "copia-studio"
local function soma(s) local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local function arq(path, classe) return COP .. "/" .. table.concat(path, "/") .. (if classe == "Script" then ".server" elseif classe == "LocalScript" then ".client" else "") .. ".luau" end
local function acha(path) for _, c in { "ModuleScript", "Script", "LocalScript" } do if fs.isFile(arq(path, c)) then return arq(path, c) end end return nil end
local n = 0
local function aplica(P)
	for _, m in P do
		local f = acha(m.path)
		if m.apaga then fs.removeFile(f) n += 1 continue end
		local src = if f then (fs.readFile(f):gsub("\r\n", "\n")) else ""
		assert(f or m.cria, "nao achei " .. table.concat(m.path, "/"))
		assert(soma(src) == m.antes, "diferente: " .. table.concat(m.path, "/"))
		local lines = string.split(src, "\n")
		for i = #m.h, 1, -1 do
			local h = m.h[i]
			local novo = if h[3] == "" then {} else string.split(string.sub(h[3], 1, -2), "\n")
			local r = {}
			for k = 1, h[1] - 1 do r[#r + 1] = lines[k] end
			for _, l in novo do r[#r + 1] = l end
			for k = h[2] + 1, #lines do r[#r + 1] = lines[k] end
			lines = r
		end
		local s = table.concat(lines, "\n")
		assert(soma(s) == m.depois, "soma errada: " .. table.concat(m.path, "/"))
		if not f then
			f = arq(m.path, m.cria)
			local d = COP
			for i = 1, #m.path - 1 do d ..= "/" .. m.path[i] if not fs.isDir(d) then fs.writeDir(d) end end
		end
		fs.writeFile(f, (s:gsub("\n", "\r\n")))
		n += 1
	end
	return "ok"
end
local i = 1
while fs.isFile(PARTES .. "/curta" .. i .. ".luau") do
	luau.load(fs.readFile(PARTES .. "/curta" .. i .. ".luau"), { environment = { require = function() return aplica end, game = { ServerStorage = { cardsParry = { Cola = true } } } } })()
	i += 1
end
print(i - 1, "partes,", n, "passos aplicados em", COP)
