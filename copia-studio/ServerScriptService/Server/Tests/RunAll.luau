--!strict
-- Executa todos os módulos de Tests. Uso: require(game.ServerScriptService.Server.Tests.RunAll)()
return function(): (number, number, { string })
	local pass, fail, msgs = 0, 0, {}
	for _, m in script.Parent:GetChildren() do
		if m:IsA("ModuleScript") and m ~= script then
			local c = m:Clone() -- clone novo: o require guarda cache da versão antiga
			c.Parent = m.Parent
			local ok, suite = pcall(require, c)
			c:Destroy()
			if not ok then
				fail += 1 table.insert(msgs, m.Name .. ": erro ao carregar: " .. tostring(suite))
			else
				for name, fn in suite :: any do
					local s, e = pcall(fn)
					if s then pass += 1 else fail += 1 table.insert(msgs, m.Name .. "/" .. name .. ": " .. tostring(e)) end
				end
			end
		end
	end
	return pass, fail, msgs
end
