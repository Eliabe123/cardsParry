--!nocheck
-- Conta o conteúdo do jogo (Configs), para medir "o dobro ou o triplo". uso: SIM=<cópia> lune run inventario
local process = require("@lune/process")
local fs = require("@lune/fs")
local L = require("./luta")
local raiz = process.env.SIM or "C:/cardsParry/copia-studio"
local G = L.new(raiz)
local Sh = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared
local function n(t) local c = 0 for _ in t do c += 1 end return c end
for _, f in fs.readDir(raiz .. "/ReplicatedStorage/Shared/Configs") do
	local nome = f:match("^(.-)%.luau$")
	if not nome then continue end
	local ok, mod = pcall(function() return G.W.req(Sh.Configs[nome]) end)
	if not ok or type(mod) ~= "table" then print(nome, "(não abriu)") continue end
	local partes = {}
	for k, v in mod do if type(v) == "table" then table.insert(partes, tostring(k) .. "=" .. n(v)) end end
	table.sort(partes)
	print(("%-13s %s"):format(nome, table.concat(partes, " ")))
end
