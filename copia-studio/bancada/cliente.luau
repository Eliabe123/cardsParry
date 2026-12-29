--!nocheck
-- Roda o CombatController REAL (copia-studio) contra o CombatService REAL, com relógio virtual.
-- Só o motor é de mentira: Instance, TweenService, câmera, sprites, efeitos e sons.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local W = require("./mundo")
local L = require("./luta")
local ROOT = (require("@lune/process").env.SIM or "..")

local K = { errors = {} }
-- ===== corrotinas com o relógio virtual =====
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then table.insert(K.errors, { t = W.clock, err = tostring(err), tb = debug.traceback(co) }) end
end
local function spawn(fn, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	resume(co, ...)
	return co
end
K.spawn = spawn
local function signal()
	local s = { list = {} }
	function s:Connect(fn)
		local c = { fn = fn, Connected = true }
		function c:Disconnect() c.Connected = false local i = table.find(s.list, c) if i then table.remove(s.list, i) end end
		table.insert(s.list, c)
		return c
	end
	function s:Once(fn) local c c = s:Connect(function(...) c:Disconnect() fn(...) end) return c end
	function s:Wait() local co = coroutine.running() s:Once(function(...) resume(co, ...) end) return coroutine.yield() end
	function s:Fire(...) for _, c in table.clone(s.list) do if c.Connected then spawn(c.fn, ...) end end end
	return s
end
K.signal = signal
local taskShim = {
	spawn = spawn,
	defer = function(fn, ...) W.delay(0, function(...) spawn(fn, ...) end, ...) end,
	delay = function(t, fn, ...) W.delay(t, function(...) spawn(fn, ...) end, ...) end,
	wait = function(t) local co = coroutine.running() local t0 = W.clock W.delay(math.max(t or 0, 1 / 60), function() resume(co, W.clock - t0) end) return coroutine.yield() end,
	cancel = function() end,
}
K.task = taskShim

-- ===== Instance de mentira =====
local isInst = setmetatable({}, { __mode = "k" })
local EVENTS = { DescendantAdded = true, MouseButton1Down = true, MouseButton1Up = true, MouseEnter = true, MouseLeave = true, Activated = true, Destroying = true, Pressed = true, Released = true, ChildAdded = true, Changed = true, InputBegan = true, InputEnded = true, Triggered = true }
local DEF = { Visible = true, Active = true, ZIndex = 1, Enabled = true, BackgroundTransparency = 0, Rotation = 0, TextSize = 14, Scale = 1, Text = "", Transparency = 0 }
EVENTS.Focused, EVENTS.FocusLost = true, true -- obra D: caixa de texto
K.live = 0
local onNew = nil
local function inst(class)
	local props = { ClassName = class, Name = class }
	if class == "Part" then props.Position = roblox.Vector3.zero props.Size = roblox.Vector3.one end
	if class == "Frame" or class == "TextLabel" or class == "TextButton" or class == "ScrollingFrame" or class == "CanvasGroup" then
		props.Size = roblox.UDim2.new() props.Position = roblox.UDim2.new() props.AbsolutePosition = roblox.Vector2.new(0, 0) props.AbsoluteSize = roblox.Vector2.new(10, 10)
		props.BackgroundColor3 = roblox.Color3.new() props.TextColor3 = roblox.Color3.new(1, 1, 1) if class:find("^Text") then props.TextBounds = roblox.Vector2.new(0, 16) end
	end
	if class == "ProximityPrompt" then props.KeyboardKeyCode = K.Enum.KeyCode.E props.GamepadKeyCode = K.Enum.KeyCode.ButtonX props.MaxActivationDistance = 10 props.HoldDuration = 0 props.Enabled = true props.ActionText = "Interact" props.ObjectText = "" end
	if class == "ScrollingFrame" then props.CanvasPosition = roblox.Vector2.new(0, 0) end
	-- obra D: caixa de texto e imagem também têm lugar na tela
	if class == "TextBox" or class == "ImageLabel" then props.Size = roblox.UDim2.new() props.Position = roblox.UDim2.new() props.AbsolutePosition = roblox.Vector2.new(0, 0) props.AbsoluteSize = roblox.Vector2.new(10, 10) props.BackgroundColor3 = roblox.Color3.new() props.TextColor3 = roblox.Color3.new(1, 1, 1) end
	local kids, attrs, sigs, psig, asig = {}, {}, {}, {}, {}
	local o
	local M = {}
	function M.Destroy()
		if props.__dead then return end
		props.__dead = true
		if sigs.Destroying then sigs.Destroying:Fire() end
		for _, c in table.clone(kids) do c:Destroy() end
		o.Parent = nil
		K.live -= 1
	end
	function M.GetChildren() return table.clone(kids) end
	function M.GetDescendants() local r = {} local function go(x) for _, c in x:GetChildren() do table.insert(r, c) go(c) end end go(o) return r end
	function M.ClearAllChildren() for _, c in table.clone(kids) do c:Destroy() end end
	function M.IsA(_, k) return k == class or (k == "GuiObject" and props.AbsoluteSize ~= nil) or (k == "GuiButton" and class == "TextButton") or (k == "BasePart" and class == "Part") or (k == "LayerCollector" and (class == "ScreenGui" or class == "BillboardGui")) end
	function M.IsDescendantOf(_, a) local at = props.Parent while at do if at == a then return true end at = at.Parent end return false end
	function M.GetPivot() return roblox.CFrame.new(props.Position or roblox.Vector3.zero) end
	function M.PivotTo(_, cf) props.Position = cf.Position end
	function M.InputHoldBegin() end function M.InputHoldEnd() end
	function M.CaptureFocus() K.focused = o if sigs.Focused then sigs.Focused:Fire() end end function M.ReleaseFocus() K.focused = nil if sigs.FocusLost then sigs.FocusLost:Fire(false) end end -- obra D
	function M.FindFirstChildOfClass(_, k) for _, c in kids do if c.ClassName == k then return c end end return nil end
	function M.FindFirstChild(_, k) for _, c in kids do if c.Name == k then return c end end return nil end
	function M.WaitForChild(_, k) return M.FindFirstChild(nil, k) end
	function M.GetAttribute(_, k) return attrs[k] end
	function M.SetAttribute(_, k, v) if attrs[k] ~= v then attrs[k] = v if asig[k] then asig[k]:Fire() end end end
	function M.GetPropertyChangedSignal(_, k) psig[k] = psig[k] or signal() return psig[k] end
	function M.GetAttributeChangedSignal(_, k) asig[k] = asig[k] or signal() return asig[k] end
	function M.Clone() local n = inst(class) for k, v in props do if k ~= "Parent" and k ~= "__dead" then n[k] = v end end for _, c in kids do c:Clone().Parent = n end return n end
	function M._add(_, c) table.insert(kids, c) end
	function M._del(_, c) local i = table.find(kids, c) if i then table.remove(kids, i) end end
	o = setmetatable({}, {
		__index = function(_, k)
			if M[k] then return M[k] end
			if EVENTS[k] then sigs[k] = sigs[k] or signal() return sigs[k] end
			local v = props[k]
			if v ~= nil then return v end
			for _, c in kids do if c.Name == k then return c end end
			return DEF[k]
		end,
		__newindex = function(_, k, v)
			if k == "Parent" then
				local old = props.Parent
				if old and isInst[old] then old:_del(o) end
				props.Parent = v
				if v and isInst[v] then v:_add(o) end
				return
			end
			local old = props[k]
			props[k] = v
			if psig[k] and old ~= v then psig[k]:Fire() end
		end,
		__tostring = function() return class .. ":" .. tostring(props.Name) end,
	})
	isInst[o] = true
	K.live += 1
	if onNew then onNew(o, class) end
	return o
end
K.inst = inst
function K.onNew(fn) onNew = fn end

-- ===== Enum de mentira =====
local enumCache = {}
local Enum = setmetatable({}, { __index = function(_, k)
	enumCache[k] = enumCache[k] or setmetatable({}, { __index = function(t, n) local e = { Name = n, EnumType = k } rawset(t, n, e) return e end })
	return enumCache[k]
end })
K.Enum = Enum

-- ===== quadro a quadro =====
K.Render = signal()
local framing = false
function K.frames(fps)
	if framing then return end
	framing = true
	local dt = 1 / (fps or 60)
	local function step() if not framing then return end W.delay(dt, function() K.Render:Fire(dt) step() end) end
	step()
end
function K.stopFrames() framing = false end

-- ===== TweenService =====
local function lerpv(a, b, k)
	if type(a) == "number" and type(b) == "number" then return a + (b - a) * k end
	if typeof(a) == typeof(b) and (typeof(a) == "Vector3" or typeof(a) == "UDim2" or typeof(a) == "Color3") then return a:Lerp(b, k) end
	return if k >= 1 then b else a
end
local Tween = {}
function Tween.Create(_, o, info, goal)
	local tw = { Completed = signal() }
	function tw:Play()
		local t0 = W.clock + (info.delay or 0)
		local from
		local conn
		local function upd()
			if W.clock < t0 then return end
			if not from then from = {} for k in goal do from[k] = o[k] end end
			local k = if info.t <= 0 then 1 else math.clamp((W.clock - t0) / info.t, 0, 1)
			for p, v in goal do o[p] = lerpv(from[p], v, k) end
			if k >= 1 then conn:Disconnect() tw.Completed:Fire() end
		end
		conn = K.Render:Connect(upd)
	end
	function tw:Cancel() end
	return tw
end
local TweenInfo = { new = function(t, style, dir, rep, rev, d) return { t = t, delay = d or 0 } end }

-- ===== o aparelho de uma pessoa =====
-- pl = jogador do simulador; all = todos os jogadores; opts = { lat, size, settings }
function K.device(G, pl, all, opts)
	opts = opts or {}
	local D = { log = {}, pl = pl }
	local function note(kind, ...) table.insert(D.log, { t = W.clock, kind = kind, ... }) end
	D.note = note
	local lat = opts.lat or 0.04
	local cam = inst("Camera")
	cam.ViewportSize = roblox.Vector2.new(opts.w or 667, opts.h or 375)
	cam.CFrame = roblox.CFrame.new() cam.FieldOfView = 48 cam.CameraType = Enum.CameraType.Custom
	rawset(cam, "WorldToViewportPoint", function(_, pos)
		local p = cam.CFrame:PointToObjectSpace(pos)
		local v = cam.ViewportSize
		local tan = math.tan(math.rad(cam.FieldOfView / 2))
		local z = -p.Z
		if z <= 0.01 then return roblox.Vector3.new(0, 0, z), false end
		local x = (p.X / (z * tan * v.X / v.Y) + 1) / 2 * v.X
		local y = (1 - p.Y / (z * tan)) / 2 * v.Y
		return roblox.Vector3.new(x, y, z), x >= 0 and x <= v.X and y >= 0 and y <= v.Y
	end)
	D.cam = cam
	local workspaceM = opts.workspace or inst("Workspace")
	rawset(workspaceM, "CurrentCamera", cam)
	-- move muitas peças de uma vez (cenário da luta); D.moved conta quantas
	D.moved = 0
	rawset(workspaceM, "BulkMoveTo", function(_, parts, cfs) assert(#parts == #cfs, "BulkMoveTo: listas de tamanhos diferentes") D.moved += #parts for i, p in parts do p.CFrame = cfs[i] end end)
	D.workspace = workspaceM
	local pg = inst("PlayerGui") pg.Name = "PlayerGui"
	D.pg = pg
	pl.sigs = pl.sigs or {}
	function pl:SetAttribute(a, v) if self.attrs[a] == v then return end self.attrs[a] = v local s = self.sigs[a] if s then s:Fire() end end
	local lp = setmetatable({}, { __index = function(_, k)
		if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) if n == "PlayerGui" then return pg end end end
		if k == "SetAttribute" then return function(_, a, v) pl:SetAttribute(a, v) end end
		if k == "GetAttribute" then return function(_, a) return pl.attrs[a] end end
		if k == "GetAttributeChangedSignal" then return function(_, a) pl.sigs[a] = pl.sigs[a] or signal() return pl.sigs[a] end end
		return pl[k]
	end, __newindex = function(_, k, v) pl[k] = v end })
	D.lp = lp
	local list = {}
	for i, p in all do list[i] = if p == pl then lp else p end
	D.players = list
	local PlayersS = { LocalPlayer = lp, GetPlayers = function() local r = {} for _, p in list do if p.Parent then table.insert(r, p) end end return r end, PlayerAdded = signal(), PlayerRemoving = signal() }
	local UIS = inst("UserInputService")
	UIS.PreferredInput = if opts.touch then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse
	rawset(UIS, "GetStringForKeyCode", function() return "" end)
	rawset(UIS, "GetImageForKeyCode", function() return "" end)
	rawset(UIS, "GetFocusedTextBox", function() local b = K.focused return if b and b.Parent then b else nil end)
	local RunS = { IsStudio = function() return K.studio == true end, RenderStepped = K.Render, Heartbeat = K.Render, IsClient = function() return true end, BindToRenderStep = function() end, UnbindFromRenderStep = function() end }
	local rs = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
	local services = { Lighting = opts.lighting or inst("Lighting"), Players = PlayersS, RunService = RunS, TweenService = Tween, UserInputService = UIS, ReplicatedStorage = rs, GuiService = {}, TextService = { GetTextSize = function(_, s, ts) return roblox.Vector2.new(#s * ts * 0.55, ts) end }, HttpService = { JSONEncode = function() return "" end }, Workspace = workspaceM }
	services.StarterGui = services.StarterGui or { SetCore = function() end, SetCoreGuiEnabled = function() end }
	services.SocialService = services.SocialService or { CanSendGameInviteAsync = function() return true end, PromptGameInvite = function() note("social", "convite") end }
	services.MarketplaceService = services.MarketplaceService or { PromptGamePassPurchaseFinished = signal() }
	for k, v in opts.services or {} do services[k] = v end
	for k, v in K.services or {} do services[k] = v end -- obra D: medida de texto com a fonte de verdade
	D.services = services
	local gameM = { GetService = function(_, s) return services[s] or error("serviço sem mock " .. s) end, Workspace = workspaceM }

	-- rede com atraso
	local ears = {}
	local Net = {
		on = function(n, fn) ears[n] = ears[n] or {} table.insert(ears[n], fn) return { Disconnect = function() local i = table.find(ears[n], fn) if i then table.remove(ears[n], i) end end } end,
		fire = function(n, d) note("fire", n, d) W.delay(lat, function() if G.handlers[n] and pl.Parent then spawn(G.handlers[n], pl, d) end end) end,
	}
	pl.hear = function(n, d) W.delay(lat, function() note("hear", n, d) for _, fn in table.clone(ears[n] or {}) do spawn(fn, d) end end) end
	D.Net = Net

	-- sprites de mentira
	local function anim(tag)
		local a = { pose = "idle", base = "idle", spec = { appearance = {} } }
		function a:play(p) a.pose = p note("anim", tag, p) end
		function a:setBase(p) a.base = p end
		function a:flash(s) note("flashSprite", tag, s) end
		function a:_show() end -- obra D: o boneco do mapa chama quando o visual muda
		function a:warm() end function a:reset() a.pose = "idle" a.base = "idle" end function a:trim() end function a:untrack() end function a:destroy() a.dead = true end function a:setMirror() end function a:track() return a end
		return a
	end
	local rigs = {}
	local HD = { appearanceOf = function(p) local i = p.UserId % 4 + 1 return { body = i % 3 + 1, hair = i, outfit = i, skin = i, hairColor = 5 - i } end, rig = function(p)
		if not p.Parent then return nil end
		local id = p.UserId
		if not rigs[id] then rigs[id] = { anim = anim("rig" .. id), root = inst("Part") } end
		local spot = D.spotOf and D.spotOf(id)
		if spot then rigs[id].root.Position = spot end
		return rigs[id]
	end }
	D.rigs = rigs
	local boards = {}
	local Animator = { paused = false, all = function() return boards end, billboard = function(part, spec, size)
		local bb = inst("BillboardGui") bb.Size = roblox.UDim2.fromScale(size, size) bb.Parent = part
		local a = anim(tostring(spec.species or spec.kind)) a.holder = inst("Frame") a.holder.Visible = true a.holder.Parent = bb a.part = part a.size = size table.insert(boards, a) return bb, a
	end, new = function(h, spec) local a = anim("face" .. tostring(spec.species)) a.holder = inst("Frame") a.holder.Parent = h return a end }
	D.Animator = Animator
	local Sfx = { play = function(n) note("sfx", n) end }
	local stage = 1
	local Scene = { build = function() stage = 1 end, stage = function() return stage end, setStage = function(s) stage = s end, destroy = function() stage = 1 end, domain = function(el) if D.domain ~= el then D.domain = el note("domain", el) end end }
	local Fx = setmetatable({ less = false, card = function() return { move = function() end, body = inst("Frame"), destroy = function() end } end,
		-- aviso de golpe: conta quantos estão na tela (D.tells)
		tell = function(kind) note("tell", kind) D.tells = (D.tells or 0) + 1 local on = true return { set = function() end, destroy = function() if on then on = false D.tells -= 1 end end } end }, { __index = function(_, k) return function(...) note("fx", k) end end })
	local Music = setmetatable({}, { __index = function(_, k) return function(v) note("music", k, v) end end })
	local Icons = { put = function(p, n, size, pos, z) local f = inst("Frame") f.Name = "Icon_" .. tostring(n) f.Position = pos or roblox.UDim2.new() f.Parent = p return f end }
	local settings = opts.settings or { reducedShake = false, shake = 1, reducedFlash = false, assisted = false, textScale = 1, swapSides = false, lowFx = false, musicVolume = 1, sfxVolume = 1, language = "pt" }
	local Data = { settings = function() return settings end, slot = function() return pl.slot end, onChange = function() end }
	local WorldCamera = { FOV = 48, settle = function() end, talk = function() end, back = function() end }
	local CardReveal = { show = function(g, info, done) note("reveal", info.species) W.delay(1, function() spawn(done) end) end }

	-- árvore do cliente
	local nodes, src = {}, {}
	local base = "StarterPlayer/StarterPlayerScripts"
	for _, dir in { "Controllers", "Lib" } do for _, f in fs.readDir(ROOT .. "/" .. base .. "/" .. dir) do if f:sub(-5) == ".luau" then src[base .. "/" .. dir .. "/" .. f:sub(1, -6)] = fs.readFile(ROOT .. "/" .. base .. "/" .. dir .. "/" .. f) end end end
	local function node(path, name, parent)
		if nodes[path] then return nodes[path] end
		local n
		n = setmetatable({ __path = path, __client = true }, { __index = function(_, k)
			if k == "Parent" then return parent elseif k == "Name" then return name end
			return node(path .. "/" .. k, k, n)
		end })
		nodes[path] = n
		return n
	end
	local top = node(base, "StarterPlayerScripts", nil)
	local lib, ctr = base .. "/Lib/", base .. "/Controllers/"
	local over = {
		[lib .. "Sfx"] = Sfx, [lib .. "SpriteAnimator"] = Animator, [lib .. "ArenaScene"] = Scene, [lib .. "PixelFx"] = Fx, [lib .. "Icons"] = Icons, [lib .. "CardReveal"] = CardReveal,
		[ctr .. "Music"] = Music, [ctr .. "DataController"] = Data, [ctr .. "WorldCamera"] = WorldCamera, [ctr .. "HD2D"] = HD,
	}
	for k, v in opts.over or {} do over[base .. "/" .. k] = v end
	for _, k in opts.real or {} do over[base .. "/" .. k] = nil end
	local cache = {}
	local req
	req = function(n)
		local path = rawget(n, "__path")
		if path == "ReplicatedStorage/Shared/NetClient" then return Net end
		if not rawget(n, "__client") then return G.W.req(n) end
		if over[path] ~= nil then return over[path] end
		if cache[path] ~= nil then return cache[path] end
		local code = src[path] or error("sem arquivo " .. path)
		if opts.patch and opts.patch[path:match("[^/]+$")] then code = opts.patch[path:match("[^/]+$")](code) end
		local env = {
			game = gameM, workspace = workspaceM, script = n, require = req, task = taskShim, Enum = Enum, TweenInfo = TweenInfo, Random = W.Random,
			os = { clock = function() return W.clock end, time = os.time, date = os.date },
			Instance = { new = function(c, parent) local i = inst(c) if parent then i.Parent = parent end return i end },
			typeof = function(v) if isInst[v] then return "Instance" end return typeof(v) end,
			Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, UDim = roblox.UDim, UDim2 = roblox.UDim2,
			NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberRange = roblox.NumberRange, Rect = roblox.Rect,
			warn = function(...) note("warn", ...) if opts.onWarn then opts.onWarn(...) end end, RaycastParams = { new = function() return {} end },
		}
		local fn = luau.load(code, { debugName = path:match("[^/]+$"), environment = env })
		local r = fn()
		cache[path] = r
		return r
	end
	D.req = req
	D.top = top
	D.Combat = req(top.Controllers.CombatController)
	D.Input = req(top.Lib.Input)
	D.UI = req(top.Lib.UI)
	if not opts.boot then D.Combat.start() end
	function D.press(name) D.Input.action(name).Pressed:Fire() end
	-- acha um botão pelo texto dentro da tela da luta e aperta
	function D.find(pattern)
		local g = pg:FindFirstChild("Combat")
		if not g then return nil end
		for _, b in g:GetDescendants() do if b.ClassName == "TextButton" and b.Text:find(pattern) then return b end end
		return nil
	end
	function D.tap(b) if b.Active then b.Activated:Fire() end end
	return D
end

-- arena de mentira no mesmo formato da do servidor
function K.arena(G)
	local reg = G.W.req(G.W.node("ServerScriptService", "ServerScriptService", nil).Server.Core.Registry)
	local V3 = roblox.Vector3
	local GROUP = { V3.new(-8.5, 3.8, 0), V3.new(-19.2, 3.8, 0), V3.new(-7.7, 3.8, -7.5), V3.new(-21.2, 3.8, -7.5) }
	local center = V3.new(-490, 0, -620)
	reg.Arena = {
		enter = function(b)
			local spots = {}
			if #b.participants > 1 then for k = 1, 4 do spots[k] = center + GROUP[k] end else spots[1] = center + V3.new(-12, 3.8, 0) end
			b.arenaInfo = { slot = 1, enemyPos = center + V3.new(12.5, 4.5, 0), spots = spots, center = center }
		end,
		exit = function() end, join = function() end,
	}
	return function(b) return function(id) for i, p in b.participants do if p.userId == id then return b.arenaInfo.spots[i] + V3.new(0, 0.6, 0) end end end end
end
K.W, K.L = W, L
return K
