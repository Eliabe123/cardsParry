--!nocheck
-- Obra C: miniatura de testes para os roteiros com servidores de verdade. uso: local T = require("./c_teste")("nome do arquivo")
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
return function(file)
	local T = { M = M, ok = 0, bad = 0, n = 0, uid = 1000 }
	local only = require("@lune/process").args[1]
	function T.eq(a, b, msg) if a ~= b then error(("%s (veio %s, esperado %s)"):format(msg, tostring(a), tostring(b)), 2) end end
	function T.id() T.uid += 1 return T.uid end
	-- servidor novo e ja pronto. o: opcoes de servidor.luau
	function T.server(o) T.n += 1 local s = M.server("S" .. T.n, o) s.start() M.runFor(2) s.D = s.Registry().DataService s.R = s.Registry() return s end
	-- entra e espera carregar
	function T.join(s, uid, o)
		local pl = s.join(uid or T.id(), o)
		local t = M.clock
		while not s.D.slot(pl) and not pl.kicked and M.clock - t < 70 do M.runFor(0.25) end
		return pl
	end
	function T.last(s, pl, name) local l = s.heard(pl, name) return l[#l] and l[#l].d end
	function T.ask(s, pl, remote, d, answer, secs) local before = #s.heard(pl, answer) s.fire(pl, remote, d) M.runFor(secs or 0.5) local l = s.heard(pl, answer) return if #l > before then l[#l].d else nil end
	function T.keys(s, pl, name) local l = {} for _, m in s.heard(pl, name) do table.insert(l, m.d.key) end return table.concat(l, " ") end -- todos os avisos, na ordem
	function T.clear(pl) table.clear(rawget(pl, "__p").inbox) end
	function T.fire(s, pl, id) s.go(pl, s.req("ReplicatedStorage/Shared/Configs/World").Fires[id or "village"].pos + V3.new(3, 3, 0)) end -- ao lado da fogueira
	function T.at(pl) return pl.Character:FindFirstChild("HumanoidRootPart").Position end
	function T.call(s, fn, secs) local r = nil M.spawn(s, function() r = table.pack(fn()) end) M.runFor(secs or 1) return table.unpack(r or {}) end -- funcao do servidor que pode esperar
	function T.rec(uid) return M.store.data["u_" .. uid] end
	function T.test(name, fn)
		if only and not name:find(only, 1, true) then return end
		local errs = #M.log
		local ok, err = pcall(fn)
		M.store.failNext = 0
		for k in M.falha or {} do M.falha[k] = 0 end
		if ok and #M.log > errs then ok, err = false, "erro numa tarefa: " .. M.log[#M.log] end
		if ok then T.ok += 1 else T.bad += 1 print("FALHOU " .. name .. ": " .. tostring(err)) end
	end
	function T.done() print(("%s: %d ok, %d falhas"):format(file, T.ok, T.bad)) if T.bad > 0 then require("@lune/process").exit(1) end end
	return T
end
