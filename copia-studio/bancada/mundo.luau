--!nocheck
-- Roda o código REAL da luta (copia-studio) fora do Studio, com relógio virtual: milhares de lutas em segundos.
-- Só são trocados: relógio e agenda (task/os.clock), rede (Router), save (DataService) e as arenas.
-- Regras, números, cartas, Bosses, talentos e o CombatService são os arquivos do jogo, sem cópia.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local W = {}

-- ===== agenda virtual (fila por tempo) =====
local heap, seq = {}, 0
W.clock = 0
local function less(a, b) if a.t ~= b.t then return a.t < b.t end return a.s < b.s end
local function pushEv(t, fn, args)
	seq += 1
	local e = { t = t, s = seq, fn = fn, a = args }
	local i = #heap + 1
	heap[i] = e
	while i > 1 do
		local p = i // 2
		if less(heap[i], heap[p]) then heap[i], heap[p] = heap[p], heap[i] i = p else break end
	end
end
local function popEv()
	local n = #heap
	if n == 0 then return nil end
	local top = heap[1]
	heap[1] = heap[n]
	heap[n] = nil
	n -= 1
	local i = 1
	while true do
		local l, r, m = i * 2, i * 2 + 1, i
		if l <= n and less(heap[l], heap[m]) then m = l end
		if r <= n and less(heap[r], heap[m]) then m = r end
		if m == i then break end
		heap[i], heap[m] = heap[m], heap[i]
		i = m
	end
	return top
end
function W.delay(secs, fn, ...) pushEv(W.clock + math.max(0, secs or 0), fn, table.pack(...)) end
function W.reset() table.clear(heap) end
-- roda até "stop()" ser verdade, a fila acabar ou passar do limite de tempo virtual
function W.run(stop, limit)
	local t0 = W.clock
	while not stop() do
		local nxt = heap[1]
		if not nxt then return "vazio" end
		-- minha copia: ao bater no limite, o evento seguinte continua na fila (o original jogava fora)
		if nxt.t - t0 > limit then W.clock = math.max(W.clock, t0 + limit) return "tempo" end
		local e = popEv()
		W.clock = math.max(W.clock, e.t)
		e.fn(table.unpack(e.a, 1, e.a.n))
	end
	return "ok"
end

-- ===== sorteio com semente =====
local RandomShim = {}
function RandomShim.new(seed)
	if seed then
		-- com semente, sai sempre a mesma sequência (Memória do Dia)
		local x = (math.floor(seed) * 48271 + 11) % 2147483647
		local function nx() x = (x * 48271 + 7) % 2147483647 return x / 2147483647 end
		return { NextInteger = function(_, a, b) return a + math.min(b - a, math.floor(nx() * (b - a + 1))) end, NextNumber = function(_, a, b) if a then return a + nx() * (b - a) end return nx() end }
	end
	return {
		NextInteger = function(_, a, b) return math.random(a, b) end,
		NextNumber = function(_, a, b) if a then return a + math.random() * (b - a) end return math.random() end,
	}
end

W.Random = RandomShim

-- ===== árvore de arquivos com cara de árvore do Studio =====
function W.load(root)
	local cache, over = {}, {}
	-- a lista de arquivos é lida antes: consultar o disco dentro de um "__index" não é permitido no Lune
	local src, dirs = {}, {}
	local function walk(rel)
		for _, name in fs.readDir(root .. "/" .. rel) do
			local p = rel .. "/" .. name
			if fs.isDir(root .. "/" .. p) then dirs[p] = true walk(p)
			elseif name:sub(-5) == ".luau" then src[p:sub(1, -6)] = fs.readFile(root .. "/" .. p) end
		end
	end
	for _, top in { "ReplicatedStorage", "ServerScriptService" } do dirs[top] = true walk(top) end
	local nodes = {}
	local function node(path, name, parent)
		if nodes[path] then return nodes[path] end
		local n = setmetatable({ __path = path }, {
			__index = function(_, k)
				if k == "Parent" then return parent elseif k == "Name" then return name end
				local p = path .. "/" .. k
				if dirs[p] or src[p] then return node(p, k, nodes[path]) end
				error("simulador: não existe " .. p)
			end,
		})
		nodes[path] = n
		return n
	end
	local signal = { Connect = function() return { Disconnect = function() end } end }
	local guid = 0
	local services = {
		HttpService = { GenerateGUID = function() guid += 1 return "g" .. guid end },
		Players = { PlayerRemoving = signal, PlayerAdded = signal, GetPlayers = function() return {} end },
		CollectionService = { GetTagged = function() return {} end, GetInstanceAddedSignal = function() return signal end },
		RunService = { IsStudio = function() return true end },
	}
	local game = setmetatable({}, { __index = function(_, k)
		if k == "GetService" then return function(_, s) return services[s] or node(s, s, nil) end end
		if k == "BindToClose" then return function() end end
		return services[k] or node(k, k, nil)
	end })
	local taskShim = {
		delay = W.delay, wait = function() error("task.wait não é usado na luta") end,
		spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end,
	}
	local osShim = { clock = function() return W.clock end, time = os.time, date = os.date }
	local req
	req = function(n)
		local path = n.__path
		if over[path] ~= nil then return over[path] end
		if cache[path] ~= nil then return cache[path] end
		local env = setmetatable({
			game = game, script = n, require = req, task = W.task or taskShim, os = osShim, Random = RandomShim, warn = function(...) W.warnings = (W.warnings or 0) + 1 W.lastWarning = table.concat({ ... }, " ") end,
			Vector3 = roblox.Vector3 or require("@lune/roblox").Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame, Enum = W.Enum or roblox.Enum,
			UDim2 = roblox.UDim2, Vector2 = roblox.Vector2,
			workspace = W.workspace, Instance = W.Instance, RaycastParams = { new = function() return {} end },
		}, { __index = getfenv and getfenv(0) or _G })
		local fn = luau.load(src[path] or error("sem arquivo " .. path), { debugName = path, environment = env })
		local r = fn()
		cache[path] = r
		return r
	end
	return { req = req, node = node, over = over, services = services }
end

return W
