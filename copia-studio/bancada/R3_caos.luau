--!nocheck
-- Revisao R3: 3 servidores, 6 pessoas trocando de servidor, DataStore lento, falhando antes E depois de gravar, servidor caindo.
-- Livro-caixa: nada some alem do que o servidor caido nao teve tempo de gravar, nada aparece em dobro, ninguem fica de fora. uso: lune run R3_caos "" [semente]
local T = require("./c_teste")("R3_caos")
local M = T.M
local SEM = tonumber(require("@lune/process").args[2])
local function falhando(taxa) -- cada chamada pode falhar antes de gravar ou perder so a resposta
	local view = M.store.view
	return function(srv)
		local st = view(srv)
		local upd = st.UpdateAsync
		function st:UpdateAsync(k, fn)
			local r = math.random()
			if r < taxa / 2 then M.wait(srv, math.random() * 3) error("502 antes") end
			local res = upd(self, k, fn)
			if r < taxa then M.wait(srv, math.random() * 3) error("504 resposta perdida") end
			return res
		end
		return st
	end, view
end
local function rodada(sem)
	math.randomseed(sem)
	M.store.data = {} M.versions = {}
	local novo, velho = falhando(0.25)
	M.store.view = novo
	local srvs = {}
	local function sobe(i) local s = T.server() s.D.onMail("prova", function(_, acc) acc.echoes += 1 return true end) srvs[i] = s end
	for i = 1, 3 do sobe(i) end
	-- por pessoa: marca = maior numero ja visto como gravado; feito = ultimo numero posto; certos/talvez = recados
	local g = {}
	for u = 1, 6 do g[u] = { uid = T.id(), srv = nil, pl = nil, feito = 0, minimo = 0, certos = 0, talvez = 0, fora = 0 } end
	local ruim = {}
	local nmail = 0
	local function slotDe(p) return p.pl and not p.pl.kicked and p.srv.alive and p.srv.D.slot(p.pl) end
	for passo = 1, 900 do
		for _, p in g do
			local s = slotDe(p)
			if p.pl and p.pl.kicked then p.minimo = math.min(p.minimo, p.feito) p.srv.leave(p.pl) p.pl = nil end
			if s then
				if not p.visto then -- acabou de entrar: confere o que voltou
					p.visto = true
					if s.stats.parries < p.minimo then table.insert(ruim, ("sumiu progresso: tinha %d gravado, voltou %d"):format(p.minimo, s.stats.parries)) end
					if s.stats.parries > p.feito then table.insert(ruim, "apareceu do nada") end
					p.feito = s.stats.parries
				end
				if math.random() < 0.5 then p.feito += 1 s.stats.parries = p.feito p.srv.D.touch(p.pl) end
				if math.random() < 0.03 then -- sai direito: tudo o que fez tem de estar la na volta
					p.saida = p.feito p.srv.leave(p.pl) p.minimo = p.feito p.pl = nil p.visto = false
				end
			elseif not p.pl and math.random() < 0.3 then
				p.srv = srvs[math.random(1, 3)] p.pl = p.srv.join(p.uid) p.visto = false
			end
		end
		if math.random() < 0.004 then -- um servidor cai; quem estava nele perde no maximo o que nao foi gravado
			local i = math.random(1, 3)
			srvs[i].alive = false
			for _, p in g do if p.srv == srvs[i] then
				local r = T.rec(p.uid) p.minimo = r and r.data and r.data.slots.slot1.stats.parries or 0
				p.pl = nil p.visto = false
			end end
			sobe(i)
		end
		if math.random() < 0.05 then
			local p, s = g[math.random(1, 6)], srvs[math.random(1, 3)]
			if T.rec(p.uid) then nmail += 1 local id = "m" .. nmail p.talvez += 1 M.spawn(s, function() if s.D.sendMail(p.uid, { id = id, k = "prova" }) then p.certos += 1 end end) end
		end
		M.runFor(1)
	end
	-- calmaria: todos saem, esperam as travas de quem caiu e entram uma ultima vez, sem falha
	for _, p in g do if p.pl then local s = slotDe(p) if s then p.minimo = p.feito end p.srv.leave(p.pl) p.pl = nil end end
	M.runFor(250) M.store.view = velho
	local fim = T.server() fim.D.onMail("prova", function(_, acc) acc.echoes += 1 return true end)
	for i, p in g do
		local pl = T.join(fim, p.uid)
		if not fim.D.slot(pl) then table.insert(ruim, "nao conseguiu entrar") continue end
		M.runFor(1)
		local v, e = fim.D.slot(pl).stats.parries, fim.D.account(pl).echoes
		if v < p.minimo or v > p.feito then table.insert(ruim, ("fim: gravado %d, feito %d, voltou %d"):format(p.minimo, p.feito, v)) end
		if e < p.certos or e > p.talvez then table.insert(ruim, ("recados: %d certos, %d no maximo, recebeu %d"):format(p.certos, p.talvez, e)) end
	end
	return ruim, nmail
end
for sem = SEM or 4, SEM or 5 do -- a 4 pegou o recado repetido
	T.test("caos semente " .. sem, function() local ruim, n = rodada(sem) assert(#ruim == 0, #ruim .. " problemas (" .. n .. " recados): " .. table.concat(ruim, " | "):sub(1, 700)) end)
end
T.done()
