--!nocheck
-- Liga o SERVIDOR REAL do jogo (copia-studio: Main + Core + Plugins) fora do Studio, com relogio virtual.
-- So sao trocados: APIs do Roblox (Instance, DataStore, Players, workspace) e o MapBuilder (mapa minimo).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3

local M = { clock = 0, log = {} }
-- ===== agenda =====
local q, seq = {}, 0
local function push(t, fn)
	seq += 1
	local e = { t = t, s = seq, fn = fn }
	local lo, hi = 1, #q + 1
	while lo < hi do
		local mid = (lo + hi) // 2
		local m = q[mid]
		if m.t < t or (m.t == t and m.s < seq) then lo = mid + 1 else hi = mid end
	end
	table.insert(q, lo, e)
end
M.push = push
function M.runUntil(t)
	while q[1] and q[1].t <= t do
		local e = table.remove(q, 1)
		M.clock = math.max(M.clock, e.t)
		e.fn()
	end
	M.clock = math.max(M.clock, t)
end
function M.runFor(s) M.runUntil(M.clock + s) end
function M.at(t, fn) push(t, function() M.spawn(nil, fn) end) end

local function resume(srv, co, ...)
	if srv and not srv.alive then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		local msg = tostring(err) .. "\n" .. debug.traceback(co)
		table.insert(M.log, msg)
		print("  [ERRO EM TAREFA] " .. msg)
	end
end
function M.spawn(srv, f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	resume(srv, co, ...)
	return co
end
function M.wait(srv, s)
	local co = coroutine.running()
	local t0 = M.clock
	push(M.clock + math.max(s or 0, 1 / 60), function() resume(srv, co, M.clock - t0) end)
	return coroutine.yield()
end

-- ===== sinais =====
local function signal(srv)
	local S = { list = {} }
	function S:Connect(fn)
		local c = { fn = fn, Connected = true }
		function c:Disconnect() c.Connected = false local i = table.find(S.list, c) if i then table.remove(S.list, i) end end
		table.insert(S.list, c)
		return c
	end
	function S:Once(fn) local c c = S:Connect(function(...) c:Disconnect() fn(...) end) return c end
	-- "Immediate" chama do ultimo ligado para o primeiro; "Deferred" na ordem em que ligaram
	function S:Fire(...)
		local l = table.clone(S.list)
		if srv.reverse then local r = {} for i = #l, 1, -1 do table.insert(r, l[i]) end l = r end
		for _, c in l do if c.Connected then M.spawn(srv, c.fn, ...) end end
	end
	return S
end

-- ===== DataStore de mentira, dividido por todos os servidores =====
local function deep(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = deep(x) end return o end
M.deep = deep
M.store = { data = {}, latency = 0.25, failNext = 0, writes = 0, log = {} }
function M.store.view(srv)
	local st = M.store
	local s = {}
	function s:UpdateAsync(key, fn)
		M.wait(srv, st.latency)
		if st.failNext > 0 then st.failNext -= 1 table.insert(st.log, { t = M.clock, srv = srv.name, what = "falhou" }) error("502: API Services rejected request") end
		local res = fn(deep(st.data[key]))
		if res == nil then table.insert(st.log, { t = M.clock, srv = srv.name, what = "recusado" }) return nil end
		st.data[key] = deep(res)
		st.writes += 1
		table.insert(st.log, { t = M.clock, srv = srv.name, what = "gravou" })
		return deep(res)
	end
	function s:GetAsync(key) M.wait(srv, st.latency) return deep(st.data[key]) end
	function s:RemoveAsync(key) M.wait(srv, st.latency) st.data[key] = nil end
	return s
end

-- ===== Instances =====
local function makeInst(srv)
	local methods = {}
	local mt = {}
	local SIG = { Triggered = true, OnServerEvent = true, Destroying = true, ChildAdded = true, PlayerAdded = true, PlayerRemoving = true, PromptGamePassPurchaseFinished = true, CharacterAdded = true }
	mt.__index = function(t, k)
		if methods[k] then return methods[k] end
		local p = rawget(t, "__p")
		if p[k] ~= nil then return p[k] end
		if SIG[k] then local s = signal(srv) p[k] = s return s end
		for _, c in rawget(t, "__c") do if c.Name == k then return c end end
		return nil
	end
	mt.__newindex = function(t, k, v)
		local p = rawget(t, "__p")
		if k == "Parent" then
			local old = p.Parent
			if old and rawget(old, "__c") then local i = table.find(rawget(old, "__c"), t) if i then table.remove(rawget(old, "__c"), i) end end
			p.Parent = v
			if v and rawget(v, "__c") then table.insert(rawget(v, "__c"), t) end
		else p[k] = v end
	end
	local function new(class, props)
		local o = setmetatable({ __p = { ClassName = class, Name = class, Enabled = true, Size = V3.new(1, 1, 1), Position = V3.zero }, __c = {}, __a = {} }, mt)
		for k, v in props or {} do o[k] = v end
		return o
	end
	function methods:GetAttribute(k) return rawget(self, "__a")[k] end
	function methods:SetAttribute(k, v) rawget(self, "__a")[k] = v local s = rawget(self, "__p")["$" .. k] if s then s:Fire() end end
	function methods:GetAttributeChangedSignal(k) local p = rawget(self, "__p") p["$" .. k] = p["$" .. k] or signal(srv) return p["$" .. k] end
	function methods:FindFirstChild(n) for _, c in rawget(self, "__c") do if c.Name == n then return c end end return nil end
	function methods:WaitForChild(n) local c = self:FindFirstChild(n) while not c do M.wait(srv, 0.1) c = self:FindFirstChild(n) end return c end
	function methods:FindFirstChildOfClass(n) for _, c in rawget(self, "__c") do if c.ClassName == n then return c end end return nil end
	function methods:GetChildren() return table.clone(rawget(self, "__c")) end
	function methods:IsA(n) local c = self.ClassName return c == n or n == "Instance" or (n == "BasePart" and c == "Part") end
	function methods:Destroy()
		for _, c in self:GetChildren() do c:Destroy() end
		self.Parent = nil
		for _, l in srv.tags do local i = table.find(l, self) if i then table.remove(l, i) end end
	end
	function methods:GetPivot() return { Position = self.Position } end
	function methods:PivotTo(cf) local r = self:FindFirstChild("HumanoidRootPart") if r then r.Position = cf.Position end end
	function methods:FireClient(pl, d) pl:hearNet(self.Name, d) end
	function methods:FireAllClients(d) for _, pl in srv.players do pl:hearNet(self.Name, d) end end
	function methods:hearNet(name, d) table.insert(rawget(self, "__p").inbox, { t = M.clock, name = name, d = deep(d) }) if self.hear then M.spawn(nil, self.hear, name, d) end end
	function methods:Kick(msg) self.kicked = msg srv.leave(self) end
	return new
end

-- ===== um servidor do jogo =====
function M.server(name, o)
	o = o or {}
	local root = o.root or (require("@lune/process").env.SIM or "..")
	local srv = { name = name, alive = true, reverse = o.reverse == true, tags = {}, players = {}, prints = {}, warns = {}, close = {} }
	local new = makeInst(srv)
	srv.new = new
	-- arvore de codigo
	local src, dirs, kids = {}, {}, {}
	local function walk(rel)
		kids[rel] = {}
		for _, n in fs.readDir(root .. "/" .. rel) do
			local p = rel .. "/" .. n
			if fs.isDir(root .. "/" .. p) then dirs[p] = true table.insert(kids[rel], n) walk(p)
			elseif n:sub(-5) == ".luau" then
				local id = n:sub(1, -6)
				src[rel .. "/" .. id] = fs.readFile(root .. "/" .. p)
				table.insert(kids[rel], id)
			end
		end
	end
	for _, top in { "ReplicatedStorage", "ServerScriptService", "StarterPlayer" } do dirs[top] = true walk(top) end
	for path, fn in o.patch or {} do src[path] = fn(src[path] or error("patch: sem " .. path)) end
	local nodes = {}
	local remotes = new("Folder", { Name = "Remotes" })
	local rsAttr = new("Folder", { Name = "ReplicatedStorage" })
	for k, v in o.attrs or {} do rsAttr:SetAttribute(k, v) end
	local function node(path, nm, parent)
		if nodes[path] then return nodes[path] end
		local n = setmetatable({ __path = path }, { __index = function(self, k)
			if k == "Parent" then return parent elseif k == "Name" then return nm end
			if path == "ReplicatedStorage" then
				if k == "GetAttribute" or k == "SetAttribute" or k == "GetAttributeChangedSignal" then return function(_, ...) return rsAttr[k](rsAttr, ...) end end
				if k == "WaitForChild" or k == "FindFirstChild" then return function(_, c) if c == "Remotes" then return remotes end local p = path .. "/" .. c if dirs[p] or src[p] then return node(p, c, nodes[path]) end return nil end end
			end
			if k == "GetChildren" then return function() local l = {} for _, c in kids[path] do table.insert(l, node(path .. "/" .. c, c, nodes[path])) end return l end end
			if k == "IsA" then return function(_, c) return c == "ModuleScript" and src[path] ~= nil and not path:find("%.server$") end end
			if k == "FindFirstChild" then return function(_, c) local p = path .. "/" .. c if dirs[p] or src[p] then return node(p, c, nodes[path]) end return nil end end
			local p = path .. "/" .. k
			if dirs[p] or src[p] then return node(p, k, nodes[path]) end
			error("simulador: nao existe " .. p)
		end })
		nodes[path] = n
		return n
	end
	srv.node = node
	-- workspace: chao plano em y = 0 e um solido opcional
	local ws = new("Workspace", { Name = "Workspace" })
	rawget(ws, "__p").Raycast = function(_, from, dir) return { Position = V3.new(from.X, 0, from.Z) } end
	rawget(ws, "__p").Blockcast = function() return nil end
	rawget(ws, "__p").GetPartBoundsInBox = function() return {} end
	rawget(ws, "__p").GetServerTimeNow = function() return 1.76e9 + M.clock end
	srv.workspace = ws
	local function sig() return signal(srv) end
	local Players = new("Players", { Name = "Players" })
	local pp = rawget(Players, "__p")
	pp.GetPlayers = function() return table.clone(srv.players) end
	pp.GetPlayerByUserId = function(_, id) for _, p in srv.players do if p.UserId == id then return p end end return nil end
	pp.GetHumanoidDescriptionFromUserId = function() error("sem avatar no simulador") end
	pp.PlayerAdded, pp.PlayerRemoving = sig(), sig()
	srv.Players = Players
	local guid = 0
	local tagSig = {}
	local Lighting = new("Lighting", { Name = "Lighting", ClockTime = 9 })
	srv.Lighting = Lighting
	local services = {
		Players = Players, Workspace = ws, Lighting = Lighting,
		HttpService = { GenerateGUID = function() guid += 1 return name .. "-" .. guid end, JSONEncode = function(_, v) return v end, JSONDecode = function(_, v) return deep(v) end },
		RunService = { IsStudio = function() return o.studio == true end }, LogService = { MessageOut = signal(srv) },
		DataStoreService = { GetDataStore = function() return M.store.view(srv) end },
		MarketplaceService = new("MarketplaceService"), PolicyService = { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = true } end },
		PathfindingService = { CreatePath = function() return { ComputeAsync = function() end, Status = 0 } end },
		CollectionService = {
			AddTag = function(_, i, t) srv.tags[t] = srv.tags[t] or {} table.insert(srv.tags[t], i) if tagSig[t] then tagSig[t]:Fire(i) end end,
			GetTagged = function(_, t) return table.clone(srv.tags[t] or {}) end,
			GetInstanceAddedSignal = function(_, t) tagSig[t] = tagSig[t] or sig() return tagSig[t] end,
		},
	}
	-- obra C: placar, chaves do painel, metricas, filtro de texto e versoes do save
	for k, v in require("./c_servicos")(M, srv, signal, deep) do services[k] = v end
	for k, v in o.services or {} do services[k] = v end
	local game = setmetatable({}, { __index = function(_, k)
		if k == "GetService" then return function(_, s) return services[s] or node(s, s, nil) end end
		if k == "BindToClose" then return function(_, fn) table.insert(srv.close, fn) end end
		return services[k] or node(k, k, nil)
	end })
	srv.game = game
	local taskShim = {
		wait = function(s) return M.wait(srv, s) end,
		spawn = function(f, ...) return M.spawn(srv, f, ...) end,
		defer = function(f, ...) local a = table.pack(...) push(M.clock, function() M.spawn(srv, f, table.unpack(a, 1, a.n)) end) end,
		delay = function(s, f, ...) local a = table.pack(...) push(M.clock + math.max(0, s or 0), function() if srv.alive then M.spawn(srv, f, table.unpack(a, 1, a.n)) end end) end,
	}
	local EPOCH = 1766600000
	local osShim = { clock = function() return M.clock end, time = function(t) if t then return os.time(t) end return EPOCH + math.floor(M.clock) + (M.skip or 0) end, date = os.date }
	-- com semente, sempre a mesma sequencia (como no Roblox); sem semente, o sorteio do simulador
	local RandomShim = { new = function(seed)
		local st = if seed then (math.floor(seed) * 48271 + 11) % 2147483647 else nil
		local function nx() if not st then return math.random() end st = (st * 48271 + 1) % 2147483647 return st / 2147483647 end
		local R = {}
		function R.NextInteger(_, a, b) return math.min(b, a + math.floor(nx() * (b - a + 1))) end
		function R.NextNumber(_, a, b) if a then return a + nx() * (b - a) end return nx() end
		function R.Shuffle(_, t) for i = #t, 2, -1 do local j = 1 + math.floor(nx() * i) t[i], t[j] = t[j], t[i] end end
		return R
	end }
	local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })
	local cache = {}
	srv.over = o.over or {}
	local req
	local function byPath(path) local n for x in path:gmatch("[^/]+") do n = if n then n[x] else node(x, x, nil) end return n end
	local function run(path)
		local env = setmetatable({
			game = game, workspace = ws, script = byPath(path), require = function(n) return req(n) end, task = taskShim, os = osShim, Random = RandomShim,
			warn = function(...) table.insert(srv.warns, table.concat({ ... }, " ")) if o.verbose then print("   [" .. name .. " warn]", ...) end end,
			print = function(...) table.insert(srv.prints, table.concat({ ... }, " ")) end,
			Vector3 = V3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, UDim2 = roblox.UDim2, Enum = Enum, ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
			Instance = { new = function(c) return new(c) end }, RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
		}, { __index = getfenv and getfenv(0) or _G })
		local fn = luau.load(src[path] or error("sem arquivo " .. path), { debugName = path, environment = env })
		return fn()
	end
	req = function(n)
		local path = n.__path
		if srv.over[path] ~= nil then local v = srv.over[path] return if type(v) == "function" then v(srv) else v end
		if cache[path] == nil then cache[path] = run(path) end
		return cache[path]
	end
	srv.req = function(path) return req(byPath(path)) end
	-- mapa minimo com as posicoes reais dos configs
	srv.over["ServerScriptService/Server/Plugins/MapBuilder"] = srv.over["ServerScriptService/Server/Plugins/MapBuilder"] or { start = function()
		local W = srv.req("ReplicatedStorage/Shared/Configs/World")
		local w = new("Folder", { Name = "World" }) w.Parent = ws
		local CS = services.CollectionService
		for id, f in W.Fires do local p = new("Part", { Name = "Flame", Position = f.pos + V3.new(0, 1.8, 0) }) p.Parent = w local x = new("ProximityPrompt") x.Parent = p p:SetAttribute("FireId", id) CS:AddTag(p, "Fogueira") end
		for id, n in W.Npcs do local p = new("Part", { Name = "NpcSpot_" .. id, Position = n.pos + V3.new(0, 1, 0) }) p.Parent = w p:SetAttribute("NpcId", id) CS:AddTag(p, "NpcSpot") end
		w:SetAttribute("Built", true)
	end }
	function srv.start() M.spawn(srv, run, "ServerScriptService/Server/Main.server") end
	-- jogador
	function srv.join(uid, po)
		po = po or {}
		local pl = new("Player", { Name = "p" .. uid, DisplayName = po.name or ("p" .. uid), UserId = uid, LocaleId = po.locale or "pt-br" })
		rawget(pl, "__p").inbox = {}
		pl.GetJoinData = function() return { ReferredByPlayerId = po.ref } end -- obra C: quem convidou
		pl.Parent = Players
		table.insert(srv.players, pl)
		local ch = new("Model", { Name = "p" .. uid }) ch.Parent = ws
		local hrp = new("Part", { Name = "HumanoidRootPart", Position = po.pos or V3.new(0, 3, 20) }) hrp.Parent = ch
		pl.Character = ch
		pp.PlayerAdded:Fire(pl)
		hrp.AssemblyLinearVelocity = V3.new(0, 0, 0) -- obra B2: parado, como uma peca de verdade
		return pl
	end
	function srv.leave(pl)
		local i = table.find(srv.players, pl)
		if not i then return end
		if srv.reverse then pp.PlayerRemoving:Fire(pl) table.remove(srv.players, i) pl.Parent = nil
		else table.remove(srv.players, i) pl.Parent = nil pp.PlayerRemoving:Fire(pl) end
	end
	-- fecha: roda os BindToClose e mata o servidor quando todos voltam (ou 30 s)
	function srv.shutdown(cb)
		local left = #srv.close
		local t0 = M.clock
		local function done() srv.alive = false if cb then cb(M.clock - t0) end end
		for _, fn in srv.close do M.spawn(srv, function() fn() left -= 1 if left == 0 then done() end end) end
		push(M.clock + 30, function() if srv.alive then done() end end)
	end
	function srv.fire(pl, remote, d) local r = remotes:FindFirstChild(remote) if not r then error("remote nao existe: " .. remote) end r.OnServerEvent:Fire(pl, d) end
	function srv.go(pl, pos) pl.Character:FindFirstChild("HumanoidRootPart").Position = pos end
	function srv.heard(pl, nm) local l = {} for _, m in rawget(pl, "__p").inbox do if m.name == nm then table.insert(l, m) end end return l end
	srv.Registry = function() return srv.req("ServerScriptService/Server/Core/Registry") end
	return srv
end
return M
