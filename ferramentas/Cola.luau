--!nocheck
-- Ferramenta de obra (ServerStorage.cardsParry.Cola, fora do jogo): recebe as mudanças em linhas, confere as somas e troca tudo de uma vez.
-- uso no execute_luau, modo Edit: return require(game.ServerStorage.cardsParry.Cola)(P, ultima)   (P sai de ferramentas/leva_ao_studio.py --curto)
local function soma(s) local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local function acha(path) local o = game for _, k in path do o = if o then o:FindFirstChild(k) else nil end return o end
return function(P, ultima)
	local SS = game.ServerStorage
	local cesta = SS:FindFirstChild("cardsParryNovo")
	if not cesta then cesta = Instance.new("Folder") cesta.Name = "cardsParryNovo" cesta.Parent = SS end
	local out = {}
	for _, m in P do
		local chave = table.concat(m.path, "/")
		local alvo, o = cesta:FindFirstChild(chave), acha(m.path)
		if not alvo and not o and not m.cria then error("nao achei " .. chave) end
		local src = if alvo then alvo.Source elseif o then o.Source else ""
		if alvo and (alvo:GetAttribute("Passo") or 0) >= m.k then out[#out + 1] = m.path[#m.path] .. " (ja estava)" continue end
		if soma(src) ~= m.antes then error("diferente do disco: " .. chave .. " " .. #src) end
		if m.apaga then
			alvo = Instance.new("ModuleScript") alvo.Name = chave alvo.Parent = cesta
			alvo:SetAttribute("Antes", m.antes) alvo:SetAttribute("Passo", m.k) alvo:SetAttribute("Fim", true) alvo:SetAttribute("Apaga", true)
			out[#out + 1] = "-" .. m.path[#m.path] continue
		end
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
		if soma(s) ~= m.depois then error("soma final errada: " .. chave) end
		if m.fim then local ok, e = loadstring(s) if not ok then error(chave .. ": " .. tostring(e)) end end
		if not alvo then
			alvo = Instance.new("ModuleScript") alvo.Name = chave alvo.Parent = cesta
			alvo:SetAttribute("Antes", m.antes) alvo:SetAttribute("Classe", m.cria or "ModuleScript")
		end
		alvo.Source = s
		alvo:SetAttribute("Passo", m.k) alvo:SetAttribute("Depois", m.depois) alvo:SetAttribute("Fim", m.fim == true)
		out[#out + 1] = m.path[#m.path]
	end
	local dito = "cesta: " .. table.concat(out, ", ")
	if not ultima then return dito end
	-- troca: confere tudo antes de mexer em qualquer coisa
	local ruim = {}
	for _, n in cesta:GetChildren() do
		local o = acha(string.split(n.Name, "/"))
		if soma(if o then o.Source else "") ~= n:GetAttribute("Antes") then ruim[#ruim + 1] = "mudou no meio: " .. n.Name end
		if not n:GetAttribute("Fim") then ruim[#ruim + 1] = "falta parte: " .. n.Name end
		if not n:GetAttribute("Apaga") and soma(n.Source) ~= n:GetAttribute("Depois") then ruim[#ruim + 1] = "cesta errada: " .. n.Name end
	end
	if #ruim > 0 then error(table.concat(ruim, " | ")) end
	local criados, mudados, apagados = 0, 0, 0
	for _, n in cesta:GetChildren() do
		local ks = string.split(n.Name, "/")
		local o = acha(ks)
		if n:GetAttribute("Apaga") then o:Destroy() apagados += 1
		elseif o then o.Source = n.Source mudados += 1
		else
			local pai = game
			for i = 1, #ks - 1 do
				local f = pai:FindFirstChild(ks[i])
				if not f then f = Instance.new("Folder") f.Name = ks[i] f.Parent = pai end
				pai = f
			end
			o = Instance.new(n:GetAttribute("Classe")) o.Name = ks[#ks] o.Source = n.Source o.Parent = pai
			criados += 1
		end
	end
	cesta:Destroy()
	SS.cardsParry:SetAttribute("UltimoPasso", os.time())
	-- a mesma conta de ferramentas/soma_geral.py
	local linhas = {}
	for _, nome in { "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "StarterPlayer" } do
		for _, o in game:GetService(nome):GetDescendants() do
			if o:IsA("LuaSourceContainer") then
				local p, x = o.Name, o.Parent
				while x and x ~= game do p = x.Name .. "/" .. p x = x.Parent end
				linhas[#linhas + 1] = p .. " " .. soma(o.Source)
			end
		end
	end
	table.sort(linhas)
	return dito .. ("\ntrocado: %d criados, %d mudados, %d apagados\n%d scripts, soma geral %d"):format(criados, mudados, apagados, #linhas, soma(table.concat(linhas, "\n")))
end
