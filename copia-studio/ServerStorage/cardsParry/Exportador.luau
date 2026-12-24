--!strict
-- Ferramenta: divide todos os scripts em partes de até ~70 mil letras para copiar ao disco (copia-studio).
-- f(1), f(2)...: tudo. f(1, "delta"): só o que mudou desde a última f(0, "marca") (chamar a marca depois de o disco confirmar).
local function sum(s: string): string
	local a, b = 1, 0
	for i = 1, #s, 512 do
		for _, c in { string.byte(s, i, math.min(i + 511, #s)) } do a = (a + c) % 65521 b = (b + a) % 65521 end
	end
	return ("%d:%d:%d"):format(#s, a, b)
end
return function(part: number, mode: string?): string
	local H = game:GetService("HttpService")
	local list = {}
	for _, root in { game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer, game.ServerStorage, game.StarterGui, game.ReplicatedFirst } do
		for _, m in root:GetDescendants() do
			if m:IsA("LuaSourceContainer") then
				local src = (m :: any).Source
				if mode == "marca" then m:SetAttribute("Copiado", sum(src))
				elseif mode ~= "delta" or m:GetAttribute("Copiado") ~= sum(src) then table.insert(list, { m:GetFullName(), m.ClassName, src }) end
			end
		end
	end
	if mode == "marca" then return "marcado" end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	local parts, cur, size = {}, {}, 0
	for _, e in list do
		local n = #H:JSONEncode(e)
		if size + n > 70000 and #cur > 0 then table.insert(parts, cur) cur = {} size = 0 end
		table.insert(cur, e) size += n
	end
	table.insert(parts, cur)
	-- no delta o total vai com uma parte a mais de propósito: assim o importador nunca apaga nada do disco
	local out = H:JSONEncode({ part = part, total = #parts + (if mode == "delta" then 1 else 0), count = #list, scripts = parts[part] or {} })
	-- completa com espaços para a resposta sempre ir para arquivo, nunca para a conversa
	return out .. string.rep(" ", math.max(0, 78000 - #out))
end
