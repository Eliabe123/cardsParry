--!nocheck
-- Roda todos os Tests/*_spec do jogo fora do Studio. uso: SIM=<pasta do codigo> lune run testes [nome]
local fs = require("@lune/fs")
local process = require("@lune/process")
local M = require("./servidor")
local A = M.server("T", { studio = true })
A.start()
M.runFor(3)
local root = process.env.SIM or ".."
local pass, fail = 0, 0
for _, f in fs.readDir(root .. "/ServerScriptService/Server/Tests") do
	local n = f:match("^(.+_spec)%.luau$")
	if n and (not process.args[1] or n:find(process.args[1], 1, true)) then
		local ok, suite = pcall(A.req, "ServerScriptService/Server/Tests/" .. n)
		if not ok then fail += 1 print("FALHOU ao carregar " .. n .. ": " .. tostring(suite)) continue end
		for name, fn in suite do
			-- alguns testes esperam (task.wait): cada um roda na agenda do relogio virtual
			local done, err = false, nil
			M.spawn(A, function() local s, e = pcall(fn) done = true if not s then err = tostring(e) end end)
			local t = 0
			while not done and t < 120 do M.runFor(0.5) t += 0.5 end
			if done and not err then pass += 1 else fail += 1 print("FALHOU " .. n .. "/" .. name .. ": " .. (err or "nao terminou")) end
		end
	end
end
print(("testes: %d ok, %d falhas"):format(pass, fail))
