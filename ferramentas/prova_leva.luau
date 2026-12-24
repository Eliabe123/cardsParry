--!nocheck
-- Prova das partes do leva_ao_studio fora do Studio: monta uma árvore igual a copia-studio, roda todas as partes e compara com a pasta.
-- uso: lune run prova_leva <pasta das partes> <pasta do código>
local fs, process, luau = require("@lune/fs"), require("@lune/process"), require("@lune/luau")
local PARTES, LAB, COP = process.args[1], process.args[2], "C:/cardsParry/copia-studio"
local ROOTS = { "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPlayer" }
local function inst(class, name)
	local kids = {}
	local o
	o = setmetatable({ _kids = kids, ClassName = class, Name = name, Source = "" }, {
		__newindex = function(t, k, v) if k == "Parent" then rawset(t, "_p", v) v._kids[t.Name] = t else rawset(t, k, v) end end,
		__index = { FindFirstChild = function(_, k) return kids[k] end, GetFullName = function(s) return s.Name end, Destroy = function(s) s._p._kids[s.Name] = nil end, GetAttribute = function(s, k) return rawget(s, "at_" .. k) end, SetAttribute = function(s, k, v) rawset(s, "at_" .. k, v) end },
	})
	return o
end
local game = inst("DataModel", "game")
local function load(dir, node)
	for _, f in fs.readDir(dir) do
		local p = dir .. "/" .. f
		if fs.isDir(p) then
			local c = node._kids[f] or inst("Folder", f)
			if not node._kids[f] then c.Parent = node end
			load(p, c)
		elseif f:sub(-5) == ".luau" then
			local n = f:sub(1, -6)
			local cl = "ModuleScript"
			if n:sub(-7) == ".server" then n = n:sub(1, -8) cl = "Script" elseif n:sub(-7) == ".client" then n = n:sub(1, -8) cl = "LocalScript" end
			local c = node._kids[n]
			if c then c.ClassName = cl else c = inst(cl, n) c.Parent = node end
			c.Source = fs.readFile(p):gsub("\r\n", "\n")
		end
	end
end
for _, r in ROOTS do local s = inst("Service", r) s.Parent = game if fs.isDir(COP .. "/" .. r) then load(COP .. "/" .. r, s) end end
local i = 1
local function roda(nome)
	local fn = luau.load(fs.readFile(PARTES .. "/" .. nome .. ".luau"), { debugName = nome, environment = {
		game = game, Instance = { new = function(c) return inst(c, "?") end },
		loadstring = function(s) local ok, e = pcall(luau.compile, s) return if ok then true else nil, e end,
	} })
	local ok, r = pcall(fn)
	if not ok then print("FALHOU " .. nome .. ": " .. tostring(r)) process.exit(1) end
	return r
end
while fs.isFile(PARTES .. "/parte" .. i .. ".luau") do
	roda("parte" .. i)
	if i % 7 == 0 then roda("parte" .. i) end -- repetir uma parte já feita não pode estragar nada
	i += 1
end
print(roda("troca"))
if game._kids.ServerStorage._kids.cardsParryNovo then print("a cesta sobrou") process.exit(1) end
-- compara
local bad, n = 0, 0
local function cmp(dir, node, path)
	for _, f in fs.readDir(dir) do
		local p = dir .. "/" .. f
		if fs.isDir(p) then cmp(p, node._kids[f] or inst("x", f), path .. "/" .. f)
		elseif f:sub(-5) == ".luau" then
			local nm = f:sub(1, -6):gsub("%.server$", ""):gsub("%.client$", "")
			local o = node._kids[nm]
			n += 1
			if not o or o.Source ~= fs.readFile(p):gsub("\r\n", "\n") then bad += 1 print("diferente: " .. path .. "/" .. f) end
		end
	end
end
for _, r in ROOTS do if fs.isDir(LAB .. "/" .. r) then cmp(LAB .. "/" .. r, game._kids[r], r) end end
print(("%d partes, %d scripts conferidos, %d diferentes"):format(i - 1, n, bad))
if bad > 0 then process.exit(1) end
