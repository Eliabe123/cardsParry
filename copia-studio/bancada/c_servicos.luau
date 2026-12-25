--!nocheck
-- Obra C: servicos do Roblox que o servidor de mentira ainda nao tinha. Todos os servidores da mesma rodada dividem M (como no jogo de verdade).
-- M.ordered[nome][chave], M.config (valores do painel), M.analytics (lista de eventos), M.versions[chave], M.falha = { ordered, config, analytics, filter } (quantas vezes falhar)
return function(M, srv, signal, deep)
	M.ordered = M.ordered or {}
	M.config = M.config or { values = {}, snaps = {} }
	M.analytics = M.analytics or {}
	M.versions = M.versions or {}
	M.falha = M.falha or {}
	local function fail(kind) if (M.falha[kind] or 0) > 0 then M.falha[kind] -= 1 error("servico fora do ar: " .. kind) end end
	local function pages(list) return { GetCurrentPage = function() return list end, IsFinished = true } end

	local out = {}
	local function dataStore(name)
		if #name > 50 then error("nome grande demais") end
		local v = M.store.view(srv)
		local update = v.UpdateAsync
		function v:UpdateAsync(key, fn)
			return update(v, key, function(old)
				local new, ids = fn(old)
				if new ~= nil then
					assert(ids == nil or type(ids) == "table", "2o valor do UpdateAsync tem de ser a lista de contas")
					M.versions[key] = M.versions[key] or {}
					table.insert(M.versions[key], 1, { rec = deep(new), at = M.clock })
				end
				return new
			end)
		end
		local remove = v.RemoveAsync
		function v:RemoveAsync(key) remove(v, key) M.versions[key] = M.versions[key] or {} table.insert(M.versions[key], 1, { gone = true, at = M.clock }) end
		function v:ListVersionsAsync(key, _, _, _, size)
			M.wait(srv, M.store.latency)
			local l = {}
			for i, x in M.versions[key] or {} do if i <= (size or 100) then table.insert(l, { Version = tostring(#M.versions[key] - i + 1), CreatedTime = 1766600000000 + math.floor(x.at * 1000), IsDeleted = x.gone == true }) end end
			return pages(l)
		end
		function v:GetVersionAsync(key, ver) M.wait(srv, M.store.latency) local l = M.versions[key] return deep(l[#l - tonumber(ver) + 1].rec) end
		return v
	end
	local function ordered(name)
		M.ordered[name] = M.ordered[name] or {}
		local t = M.ordered[name]
		local s = {}
		function s:GetAsync(k) M.wait(srv, M.store.latency) fail("ordered") return t[k] end
		function s:UpdateAsync(k, fn)
			M.wait(srv, M.store.latency) fail("ordered")
			local v = fn(t[k])
			if v == nil then return nil end
			assert(type(v) == "number" and v == math.floor(v) and v >= 0, "placar so aceita numero inteiro: " .. tostring(v))
			t[k] = v
			M.orderedWrites = (M.orderedWrites or 0) + 1
			return v
		end
		function s:SetAsync(k, v) s:UpdateAsync(k, function() return v end) end
		function s:RemoveAsync(k) M.wait(srv, M.store.latency) fail("ordered") t[k] = nil end
		function s:GetSortedAsync(asc, size, lo, hi)
			assert(size >= 1 and size <= 100, "pagina fora de 1 a 100")
			M.wait(srv, M.store.latency) fail("ordered")
			M.orderedReads = (M.orderedReads or 0) + 1
			local l = {}
			for k, v in t do if (not lo or v >= lo) and (not hi or v <= hi) then table.insert(l, { key = k, value = v }) end end
			table.sort(l, function(a, b) if a.value ~= b.value then return if asc then a.value < b.value else a.value > b.value end return a.key < b.key end)
			while #l > size do table.remove(l) end
			return pages(l)
		end
		return s
	end
	out.DataStoreService = { GetDataStore = function(_, n) return dataStore(n) end, GetOrderedDataStore = function(_, n) return ordered(n) end, GetRequestBudgetForRequestType = function() return 100 end }

	function M.setConfig(k, v) -- muda no painel; os servidores ficam sabendo um pouco depois
		M.config.values[k] = v
		M.push(M.clock + 5, function() for _, s in M.config.snaps do s.UpdateAvailable:Fire() end end)
	end
	out.ConfigService = { GetConfigAsync = function()
		M.wait(srv, 0.4) fail("config")
		local s = { vals = deep(M.config.values), UpdateAvailable = signal(srv) }
		function s:GetValue(k) return s.vals[k] end
		function s:Refresh() s.vals = deep(M.config.values) end
		table.insert(M.config.snaps, s)
		return s
	end }

	local function log(what) return function(_, pl, ...)
		fail("analytics")
		assert(pl and pl.ClassName == "Player", "evento sem jogador")
		table.insert(M.analytics, { t = M.clock, what = what, uid = pl.UserId, a = { ... } })
	end end
	out.AnalyticsService = {
		LogOnboardingFunnelStepEvent = function(_, pl, step, name, f) assert(step == math.floor(step) and step >= 1, "passo") log("funil")(_, pl, step, name, f) end,
		LogEconomyEvent = function(_, pl, flow, cur, amount, balance, kind, sku, f)
			assert(amount > 0 and balance >= 0 and type(kind) == "string", "economia: " .. tostring(amount) .. "/" .. tostring(balance))
			log("ouro")(_, pl, flow, cur, amount, balance, kind, sku, f)
		end,
		LogCustomEvent = function(_, pl, name, value, f)
			for k, v in f or {} do assert(k:match("^CustomField0[123]$") and type(v) == "string", "campo proprio tem de ser texto") end
			log("evento")(_, pl, name, value, f)
		end,
	}
	out.TextService = { FilterStringAsync = function(_, text, uid)
		M.wait(srv, 0.15) fail("filter")
		M.filtered = (M.filtered or 0) + 1
		return { GetNonChatStringForBroadcastAsync = function() return (text:gsub("[Ff]eio", "####")) end }
	end }
	out.UserService = { GetUserInfosByUserIdsAsync = function(_, ids)
		M.wait(srv, 0.1) fail("users")
		local l = {}
		for _, id in ids do table.insert(l, 1, { Id = id, Username = "u" .. id, DisplayName = "P" .. id }) end
		return l
	end }
	return out
end
