--!strict
-- Ferramenta: divide todos os scripts em partes de até ~70 mil letras para copiar ao disco (copia-studio).
return function(part: number): string
	local H = game:GetService("HttpService")
	local list = {}
	for _, root in { game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer, game.ServerStorage, game.StarterGui, game.ReplicatedFirst } do
		for _, m in root:GetDescendants() do
			if m:IsA("LuaSourceContainer") then table.insert(list, { m:GetFullName(), m.ClassName, (m :: any).Source }) end
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	local parts, cur, size = {}, {}, 0
	for _, e in list do
		local n = #H:JSONEncode(e)
		if size + n > 70000 and #cur > 0 then table.insert(parts, cur) cur = {} size = 0 end
		table.insert(cur, e) size += n
	end
	table.insert(parts, cur)
	return H:JSONEncode({ part = part, total = #parts, count = #list, scripts = parts[part] or {} })
end
