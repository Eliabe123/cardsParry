--!strict
-- Uso: require(Tests.RunAll)(Tests)  -- executa todos os módulos *_spec da pasta, sempre na versão atual
return function(folder: Instance): (number, number, { string })
	local pass, fail, msgs = 0, 0, {}
	for _, m in folder:GetChildren() do
		if m:IsA("ModuleScript") and m.Name:match("_spec$") then
			local c = m:Clone()
			c.Parent = folder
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
