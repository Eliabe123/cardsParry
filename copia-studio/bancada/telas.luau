--!nocheck
-- As outras telas do cliente, REAIS, contra os plugins REAIS do servidor.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local K = require("./cliente")
local W, L = K.W, K.L
local V3 = roblox.Vector3
local inst, signal, Enum = K.inst, K.signal, K.Enum
local X = { K = K, W = W, L = L }

local function deep(t) if type(t) ~= "table" then return t end local r = {} for k, v in t do r[k] = deep(v) end return r end

function X.new(o)
	o = o or {}
	W.reset() K.stopFrames() K.Render.list = {} K.errors = {}
	table.clear(L.refused)
	local ws = inst("Workspace") ws.Name = "Workspace"
	rawset(ws, "Raycast", function() return nil end)
	local tags, sigs, rsigs = {}, {}, {}
	local CS = {}
	function CS.GetTagged(_, t) local r = {} for i in tags[t] or {} do if i.Parent then table.insert(r, i) end end return r end
	function CS.GetInstanceAddedSignal(_, t) sigs[t] = sigs[t] or signal() return sigs[t] end
	function CS.HasTag(_, i, t) return tags[t] ~= nil and tags[t][i] == true end
	function CS.GetInstanceRemovedSignal(_, t) rsigs[t] = rsigs[t] or signal() return rsigs[t] end
	function CS.AddTag(_, i, t) tags[t] = tags[t] or {} tags[t][i] = true if sigs[t] then sigs[t]:Fire(i) end i.Destroying:Once(function() if tags[t] then tags[t][i] = nil end if rsigs[t] then rsigs[t]:Fire(i) end end) end
	local all = {}
	local PS = { PlayerRemoving = signal(), PlayerAdded = signal(), GetPlayers = function() local r = {} for _, p in all do if p.Parent then table.insert(r, p) end end return r end, GetPlayerByUserId = function(_, id) for _, p in all do if p.UserId == id and p.Parent then return p end end return nil end }
	local rsAttr, rsSig = {}, {}
	W.workspace, W.Instance, W.Enum, W.task = ws, { new = function(c, p) local i = inst(c) if p then i.Parent = p end return i end }, Enum, K.task
	local RS
	local G = L.new((require("@lune/process").env.SIM or ".."), function(w)
		RS = setmetatable({
			GetAttribute = function(_, k) return rsAttr[k] end,
			SetAttribute = function(_, k, v) if rsAttr[k] ~= v then rsAttr[k] = v if rsSig[k] then rsSig[k]:Fire() end end end,
			GetAttributeChangedSignal = function(_, k) rsSig[k] = rsSig[k] or signal() return rsSig[k] end,
		}, { __index = w.node("ReplicatedStorage", "ReplicatedStorage", nil), __newindex = function() end })
		w.services.ReplicatedStorage = RS
		w.services.CollectionService = CS
		w.services.Players = PS
		w.services.Lighting = inst("Lighting")
		w.over["ServerScriptService/Server/Map/Ground"] = {
			y = function() return 0 end, free = function(x, z) return V3.new(x, 0, z) end, near = function(p) return V3.new(p.X, 0, p.Z) end,
			inPond = function() return false end, inVillage = function(x, z) return (V3.new(x, 0, z) - V3.new(0, 0, 8)).Magnitude < 58 end,
			step = function(at, dir, dist) return at + dir * dist, dir end,
		}
	end)
	local core = "ServerScriptService/Server/Core/"
	local function srv(p) local n = nil for s in ("ServerScriptService/Server/" .. p):gmatch("[^/]+") do n = if n then n[s] else G.W.node(s, s, nil) end return G.W.req(n) end
	local WorldCfg = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.World)
	-- save: igual ao de verdade no que a tela percebe
	local D = G.Data
	local sched = {}
	function D.account(pl) return pl and pl.account end
	function D.slot(pl) return pl and pl.slot end
	function D.get(pl) return if pl.slot then { account = pl.account } else nil end
	function D.snapshot(pl) return { account = { settings = pl.account.settings, echoes = 0 }, slot = pl.slot } end
	-- obra D: as aventuras e os visuais da conta, no formato do contrato (seção 3)
	function D.snapshot(pl)
		local a, list = pl.account, {}
		for id, x in a.slots do
			local bosses, c = 0, x.vanguard and x.cards[x.vanguard]
			for _ in x.stats.bossWins do bosses += 1 end
			list[id] = { name = x.name, level = x.trainer.level, past = x.trainer.past, bosses = bosses, front = c and c.species, shiny = c and c.shiny or nil, appearance = x.trainer.appearance, tutorialDone = x.tutorialDone }
			if x == pl.slot then a.lastSlot = id end
		end
		return { account = { settings = a.settings, echoes = 0, lastSlot = a.lastSlot, slotId = a.lastSlot, cosmetics = a.cosmetics, slots = list }, slot = pl.slot }
	end
	function D.push(pl) if sched[pl] then return end sched[pl] = true W.delay(0.15, function() sched[pl] = nil if pl.Parent and pl.hear then pl.hear("DataSnapshot", deep(D.snapshot(pl))) end end) end
	function D.touch(pl) D.push(pl) end
	function D.save() return true end
	function D.waitFor(pl) return D.get(pl) end
	local add = D.addCard
	function D.addCard(pl, card, src, force) if not force and not D.hasRoom(pl) then return false end pl.slot.album.seen[card.species] = true pl.slot.album.captured[card.species] = (pl.slot.album.captured[card.species] or 0) + 1 add(pl, card) D.push(pl) return true end
	function D.removeCard(pl, u) local s = pl.slot if not s.cards[u] then return false end s.cards[u] = nil local i = table.find(s.deck, u) if i then table.remove(s.deck, i) end if s.vanguard == u then s.vanguard = s.deck[1] end D.push(pl) return true end
	-- obra B1: ouro e peças passam por estas portas, como no servidor de verdade
	D.gold = D.gold or function(pl, n) if pl.slot.gold + n < 0 then return false end pl.slot.gold += math.floor(n) D.push(pl) return true end
	D.giveGear = D.giveGear or function(pl, kind, id, origin)
		local flag = (if kind == "relic" then "relic_" else "own_") .. id
		if pl.slot.flags[flag] then return false end
		pl.slot.flags[flag] = true pl.slot.gear["g_" .. id] = { id = id, kind = kind, obtainedAt = 0, origin = origin } D.push(pl)
		return true
	end
	G.handlers.RequestSnapshot = function(pl) D.push(pl) end

	-- mapa
	local world = inst("Folder") world.Name = "World" world:SetAttribute("Built", true) world.Parent = ws
	for id, n in WorldCfg.Npcs do local p = inst("Part") p.Name = "Npc" p.Position = n.pos + V3.new(0, 0.5, 0) p:SetAttribute("NpcId", id) p.Parent = world CS:AddTag(p, "NpcSpot") end
	for id, f in WorldCfg.Fires do local p = inst("Part") p.Name = "Fire" p.Position = f.pos + V3.new(0, 1, 0) p:SetAttribute("FireId", id) p.Parent = world local pp = inst("ProximityPrompt") pp.Enabled = true pp.MaxActivationDistance = 10 pp.HoldDuration = 0 pp.KeyboardKeyCode = Enum.KeyCode.E pp.GamepadKeyCode = Enum.KeyCode.ButtonX pp.Parent = p CS:AddTag(p, "Fogueira") end
	require("./c_apoio").telas(D, G, signal) -- obra C
	local reg = srv("Core/Registry")
	reg.CombatService = G.C
	local mods = {}
	local plugins = { "Arena", "BattleSocial", "PartyService", "AppearanceService", "CardService", "DailyService", "FocusService", "SettingsService", "StoryService", "TutorialService", "WorldSpawns" }
	for _, n in o.plugins or {} do table.insert(plugins, n) end -- obra G2: outros plugins de verdade que o teste pedir
	for _, n in plugins do local m = srv("Plugins/" .. n) mods[n] = m reg[n] = m end
	reg.TrainerService = G.Trainer
	-- obra D: as chaves com os valores de fábrica de verdade, que podem mudar no meio do teste (X.flags)
	do
		local Fl = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.Flags)
		local set, ears = {}, {}
		Fl.Defaults = {}
		for k, v in fs.readFile((require("@lune/process").env.SIM or "..") .. "/ReplicatedStorage/Shared/Configs/Flags.luau"):match("defaults[^\n]*= {(.-)\n}"):gmatch("(%w+) = (%a+)") do Fl.Defaults[k] = v == "true" end
		Fl.isOn = function(n) if set[n] ~= nil then return set[n] end return Fl.Defaults[n] == true end
		Fl.set = function(n, v) set[n] = v for _, f in ears[n] or {} do K.spawn(f, Fl.isOn(n)) end end
		Fl.onChange = function(n, f) ears[n] = ears[n] or {} table.insert(ears[n], f) return { Disconnect = function() table.remove(ears[n], table.find(ears[n], f)) end } end
		X.flags = Fl
	end
	if o.server then o.server(G, D, srv) end
	-- gente
	local function body(pos) local c = inst("Model") local r = inst("Part") r.Name = "HumanoidRootPart" r.Position = pos r.CFrame = roblox.CFrame.new(pos) r.Parent = c local h = inst("Humanoid") h.Parent = c c.Parent = ws return c end
	X.body = body
	for i, po in o.players or { {} } do
		local pl = G.player(po)
		pl.sigs = {}
		function pl:SetAttribute(a, v) if self.attrs[a] == v then return end self.attrs[a] = v local s = self.sigs[a] if s then s:Fire() end end
		pl.Character = body(V3.new(-4 + i * 2, 3, 12)) pl.CharacterAdded = signal() pl.LocaleId = po.locale or "pt-br"
		pl.slot.tutorialDone = po.tutorialDone ~= false
		pl.slot.trainer.past = po.past or ""
		-- o cartão da patente já foi visto, para não ficar por cima das outras telas (po.ladder = quer vê-lo)
		if pl.slot.renown then pl.slot.renown.seen = po.ladder ~= true end
		function pl:Kick() pl.kicked = true end
		all[i] = pl
	end
	-- Part.CFrame e Position andam juntos no motor; aqui o servidor mexe no CFrame
	for _, m in mods do if m.init then m.init() end end
	for _, n in plugins do K.spawn(mods[n].start) end
	-- serviços do cliente
	local PPS = { Enabled = true, PromptShown = signal(), PromptHidden = signal(), PromptButtonHoldBegan = signal(), PromptButtonHoldEnded = signal(), PromptTriggered = signal() }
	local GS = { TouchControlsEnabled = true, SelectedObject = nil, TopbarInset = roblox.Rect.new(200, 0, 667, 58), GetPropertyChangedSignal = function() return signal() end }
	local warns = {}
	local d = K.device(G, all[1], all, {
		boot = true, workspace = ws, patch = o.patch, lat = o.lat or 0.05, touch = o.touch, w = o.w, h = o.h,
		services = { CollectionService = CS, ProximityPromptService = PPS, GuiService = GS, StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end }, Lighting = inst("Lighting"), ReplicatedStorage = RS, SoundService = inst("SoundService") },
		real = (function() local l = { "Controllers/DataController", "Controllers/WorldCamera", "Lib/CardReveal" } for _, x in o.real or {} do table.insert(l, x) end return l end)(), -- o.real: outras pecas de verdade que o teste pedir
		over = {
			["Controllers/Consequences"] = { spots = { lagoa = { V3.new(-46, 2.5, 52), 25 }, vento = { V3.new(68, 3.6, 28), 18 }, ruina = { V3.new(-38.5, 4, -118), 21 } } },
			["Lib/Logo"] = { new = function(g) local f = inst("Frame") f.Parent = g return { frame = f, slam = function() end } end },
			["Lib/TurnScene"] = { new = function() return { step = function() end, close = function() end } end },
			["Lib/Pixel"] = { render = function(_, _, p) local f = inst("Frame") f.Parent = p return f end, edge = function() return {} end },
		},
		onWarn = function(...) table.insert(warns, table.concat({ ... }, " ")) end,
	})
	d.warns = warns
	-- quem anda pelo mapa: o corpo manda na posição do boneco
	d.spotOf = function(id) for _, p in all do if p.UserId == id then local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") return r and r.CFrame.Position end end return nil end
	d.lp.CameraMinZoomDistance = 12
	local order = { "Coach", "CombatController", "CutsceneController", "DataController", "HubController", "Interact", "IntroController", "Signs", "StoryController", "WorldCamera", "WorldController", "WorldHud" }
	if fs.isFile((require("@lune/process").env.SIM or "..") .. "/StarterPlayer/StarterPlayerScripts/Controllers/CallFriend.luau") then table.insert(order, "CallFriend") end -- obra D
	for _, n in { "LumeController", "PavioController", "KeepsakeController", "FindsController", "HappeningsController", "WantedController", "WantedFolk", "StepView", "WorksController", "LeagueFolk", "TrialController", "RenownController" } do if fs.isFile((require("@lune/process").env.SIM or "..") .. "/StarterPlayer/StarterPlayerScripts/Controllers/" .. n .. ".luau") then table.insert(order, n) end end -- obra G1
	if fs.isFile((require("@lune/process").env.SIM or "..") .. "/StarterPlayer/StarterPlayerScripts/Controllers/StepWorld.luau") then table.insert(order, "StepWorld") end -- obra G4 (Mundo)
	if fs.isFile((require("@lune/process").env.SIM or "..") .. "/StarterPlayer/StarterPlayerScripts/Controllers/WellController.luau") then table.insert(order, "WellController") end -- obra G5 (Descida)
	if fs.isFile((require("@lune/process").env.SIM or "..") .. "/StarterPlayer/StarterPlayerScripts/Controllers/WellWorld.luau") then table.insert(order, "WellWorld") end -- obra G5 (Vila)
	local mod = {}
	for _, n in order do if not (n == "IntroController" and o.noIntro) then mod[n] = d.req(d.top.Controllers[n]) end end
	for _, n in order do if mod[n] and mod[n].start then K.spawn(mod[n].start) end end
	if o.noIntro then d.lp:SetAttribute("Ready", true) end
	-- motor dos avisos de interação
	local shown = {}
	local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
	local function prompts()
		local r = root(all[1])
		local now = {}
		if r and PPS.Enabled then
			for _, x in ws:GetDescendants() do
				if x.ClassName == "ProximityPrompt" and x.Enabled and x.Parent and x.Parent.Position and (x.Parent.Position - r.CFrame.Position).Magnitude <= (x.MaxActivationDistance or 10) then now[x] = true end
			end
		end
		for x in table.clone(shown) do if not now[x] then shown[x] = nil PPS.PromptHidden:Fire(x) end end
		for x in now do if not shown[x] then shown[x] = true PPS.PromptShown:Fire(x, Enum.ProximityPromptInputType.Keyboard) end end
		W.delay(0.1, prompts)
	end
	W.delay(0.3, prompts)
	-- a peça do Roblox liga Position e CFrame; aqui um passo por quadro faz isso
	local function sync() for _, p in all do local r = root(p) if r then local cf = r.CFrame if r.__cf ~= cf then r.Position = cf.Position rawset(r, "__cf", cf) end end end W.delay(1 / 30, sync) end
	sync()
	K.frames(o.fps or 30)
	function d.go(pl, pos) local r = root(pl) if r then r.CFrame = roblox.CFrame.new(pos) end end
	function d.trigger(x) if PPS.Enabled and shown[x] then PPS.PromptTriggered:Fire(x) W.delay(0.05, function() x.Triggered:Fire(all[1]) end) return true end return false end
	d.shown, d.PPS, d.GS, d.mods, d.all, d.G, d.WorldCfg, d.ws, d.RS, d.mod, d.root, d.CS = shown, PPS, GS, mods, all, G, WorldCfg, ws, RS, mod, root, CS
	-- botões que a pessoa consegue ver
	function d.buttons(filter)
		local out = {}
		for _, g in d.pg:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then
			for _, b in g:GetDescendants() do if b.ClassName == "TextButton" and b.Active then
				local vis, q = true, b
				while q and q ~= g do if q.Visible == false or q.Name == "Leaving" then vis = false break end q = q.Parent end
				if vis and (not filter or filter(b, g)) then table.insert(out, b) end
			end end
		end end
		return out
	end
	function d.textOf(b) if b.Text ~= "" then return b.Text end for _, l in b:GetDescendants() do if l.ClassName == "TextLabel" and l.Text ~= "" then return l.Text end end return "" end
	function d.findBtn(pat) for _, b in d.buttons() do if d.textOf(b):find(pat) then return b end end return nil end
	-- obra G3: a primeira carta da escolha das Lembranças, quando ela está na tela
	function d.choice() local g = d.pg:FindFirstChild("Keepsakes") return g and d.buttons(function(_, s) return s == g end)[1] end
	function d.click(b) K.spawn(function() b.Activated:Fire() end) end
	return d
end
return X
