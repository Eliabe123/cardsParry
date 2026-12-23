-- Monta o mapa no modo de edição só para olhar. Chame com "limpar" antes de salvar o lugar.
return function(op)
	local w = workspace:FindFirstChild("World") if w then w:Destroy() end
	if op == "limpar" then return "limpo" end
	local S = game.ServerScriptService.Server
	local tmp = Instance.new("Folder") tmp.Name = "_tmpMap" tmp.Parent = game.ServerStorage
	local cfg = game.ReplicatedStorage.Shared.Configs.World:Clone() cfg.Name = "WorldCfg" cfg.Parent = tmp
	local mp = S.Map:Clone() mp.Parent = tmp
	local pl = Instance.new("Folder") pl.Name = "Plugins" pl.Parent = tmp
	local mb = S.Plugins.MapBuilder:Clone() mb.Parent = pl
	for _, m in tmp:GetDescendants() do if m:IsA("ModuleScript") and m ~= cfg then
		m.Source = m.Source:gsub("require%(game%.ReplicatedStorage%.Shared%.Configs%.World%)", "require(game.ServerStorage._tmpMap.WorldCfg)"):gsub("require%(RS%.Shared%.Configs%.World%)", "require(game.ServerStorage._tmpMap.WorldCfg)")
	end end
	local t0 = os.clock()
	local ok, e = pcall(function() require(mb).build() end)
	tmp:Destroy()
	w = workspace:FindFirstChild("World")
	local by, n = {}, 0
	for _, d in w:GetDescendants() do if d:IsA("BasePart") then n += 1 local top = d while top.Parent ~= w do top = top.Parent end by[top.Name] = (by[top.Name] or 0) + 1 end end
	local o = {}
	for k, v in by do if v > 60 then table.insert(o, k .. "=" .. v) end end
	return tostring(ok) .. " " .. tostring(e) .. " pecas " .. n .. (" %.1fs "):format(os.clock() - t0) .. table.concat(o, " ")
end
