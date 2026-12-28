--!strict
-- A Liga na tela: desenha os treinadores no mapa, o cartão de desafio (cara, fala, time, mania, prêmio e brasões) e, depois do duelo,
-- a cena do brasão ou a provocação com "Revanche". Fala com Plugins/LeagueService (LeagueOpen, LeagueFight, LeagueNo). Contas: Logic/LeagueRules.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Art = require(Lib.LeagueArt)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local L = require(RS.Shared.Configs.League)
local Rules = require(RS.Shared.Logic.LeagueRules)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local SEEN = 15

type View = { src: BasePart, npc: string, part: Part, bb: BillboardGui, an: any, tag: TextLabel, mark: TextLabel, bubble: TextLabel, near: boolean, said: number }
local views: { [Instance]: View } = {}
local folder: Folder
local win: any = nil
local pending: any = nil -- o fim de um duelo à espera de a arena fechar

local function busy(): boolean
	for _, a in { "InBattle", "Arena", "Cinema", "Dialog", "MenuOpen", "Telling", "Naming" } do
		local v = lp:GetAttribute(a)
		if v ~= nil and v ~= false then return true end
	end
	return false
end
local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end

-- ===== o cartão de desafio =====
function M.shut(quiet: boolean?)
	if win then win.shut(quiet) end
end
local function faces(parent: Instance, team: { any }, x: number, y: number, wide: number)
	local size = math.min(38, math.floor((wide - (#team - 1) * 5) / #team))
	for i, e in team do
		local f = Art.face(parent, e.species, size, UDim2.fromOffset(x + (i - 1) * (size + 5), y), 4)
		f.Visible = false
		task.delay(0.12 + i * 0.08, function() if f.Parent then f.Visible = true Sfx.play("click", 0.05, 0.7 + i * 0.1) end end)
	end
end
function M.open(npc: string, golden: boolean?)
	local s = Data.slot()
	if win or not s or not Flags.isOn("League") or busy() then return end
	local state = Rules.state(s, npc)
	if not state then return end
	golden = golden == true and state.golden
	local who = L.person(npc)
	local w = Art.window("LeagueCard", 576, 324, function() win = nil end)
	win = w
	win.npc = npc
	local hold = w.hold
	UI.label(hold, if golden then Text.pick(L.Golden.badge) else Text.pick(L.Text.title), { Size = UDim2.fromOffset(206, 18), Position = UDim2.fromOffset(176, 8), Font = T.fontPixel, TextSize = 16, TextColor3 = T.accent, TextWrapped = false, ZIndex = 4 })
	for i, id in L.BadgeOrder do Art.badge(hold, id, Rules.badge(s, id), 34, UDim2.fromOffset(392 + (i - 1) * 40, 8), 4) end
	-- quem é
	local pic = UI.frame(hold, { Name = "Portrait", Size = UDim2.fromOffset(150, 196), Position = UDim2.fromOffset(14, 52), BackgroundColor3 = if golden then Color3.fromRGB(92, 72, 28) else Color3.fromRGB(44, 40, 66), ClipsDescendants = true, ZIndex = 3 })
	UI.px(pic, if golden then T.accent else T.edge, 2, 8)
	local face = Animator.new(UI.frame(pic, { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, ZIndex = 4 }), { kind = "trainer", appearance = who.app }):track()
	face:play("wave")
	UI.enter(pic, UDim2.fromOffset(-40, 0))
	UI.label(hold, Text.pick(who.name), { Size = UDim2.fromOffset(340, 24), Position = UDim2.fromOffset(178, 46), Font = T.fontBold, TextSize = 19, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 })
	UI.label(hold, Text.pick(who.trade), { Size = UDim2.fromOffset(340, 16), Position = UDim2.fromOffset(178, 70), TextSize = 12, TextColor3 = T.dim, TextWrapped = false, ZIndex = 4 })
	-- a fala, escrita aos poucos
	local f = state.open and Rules.fight(s, npc, golden) or nil
	local say: any = L.Fights[state.fid]
	local line = Text.pick(if golden then L.Golden.intro else say.intro)
	local box = UI.frame(hold, { Name = "Speech", Size = UDim2.fromOffset(384, 48), Position = UDim2.fromOffset(178, 92), BackgroundColor3 = T.bg, ZIndex = 3 })
	UI.px(box, T.accent, 2, 6)
	local talk = UI.label(box, "\"" .. line .. "\"", { Size = UDim2.new(1, -16, 1, -4), Position = UDim2.fromOffset(8, 2), Font = T.fontBold, TextSize = 14, ZIndex = 5 })
	talk.MaxVisibleGraphemes = 0
	task.spawn(function()
		local n = utf8.len(talk.Text) or #talk.Text
		for i = 3, n + 2, 3 do
			if not talk.Parent then return end
			talk.MaxVisibleGraphemes = i
			Sfx.play("talk", 0.12, 0.6, 0.9)
			task.wait(0.05)
		end
		if talk.Parent then talk.MaxVisibleGraphemes = -1 end
	end)
	if not f then
		-- ainda trancado: diz o porquê, com cadeado
		Icons.put(hold, "lock", 22, UDim2.fromOffset(180, 156), 5)
		UI.label(hold, Text.pick(state.why or L.Text.no.locked), { Name = "Locked", Size = UDim2.fromOffset(350, 44), Position = UDim2.fromOffset(210, 148), Font = T.fontBold, TextSize = 14, TextColor3 = T.accent, ZIndex = 4 })
		local b = UI.button(hold, Text.pick(L.Text.close), function() w.shut() end, { Name = "Leave", Size = UDim2.fromOffset(200, 46), Position = UDim2.fromOffset(270, 264), ZIndex = 4 })
		b:SetAttribute("PadFirst", true)
		return
	end
	UI.label(hold, Text.pick(L.Text.team) .. "  ·  " .. Text.pick(L.Text.level):format(f.level), { Size = UDim2.fromOffset(340, 16), Position = UDim2.fromOffset(178, 148), Font = T.fontBold, TextSize = 12, TextColor3 = T.parry, TextWrapped = false, ZIndex = 4 })
	faces(hold, f.team, 178, 168, 384)
	local mania = f.rule and Text.pick(f.rule.desc) or Text.pick(say.rule)
	if f.manias then mania = Text.pick(say.rule) .. (if golden then "  " .. Text.pick(L.Golden.extra) else "") end
	Icons.put(hold, "parry", 14, UDim2.fromOffset(178, 214), 5)
	UI.label(hold, mania, { Name = "Mania", Size = UDim2.fromOffset(364, 30), Position = UDim2.fromOffset(196, 212), TextSize = 12, Font = T.fontBold, TextYAlignment = TOP, ZIndex = 4 })
	local prize = Rules.prize(s, state.fid, golden)
	UI.label(hold, if prize then Text.pick(L.Text.prize):format(prize.gold, prize.seals, prize.xp) else Text.pick(L.Text.common), { Name = "Prize", Size = UDim2.fromOffset(384, 16), Position = UDim2.fromOffset(178, 244), TextSize = 12, TextColor3 = if prize then T.accent else T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 })
	local used = false
	local function fight(gold: boolean)
		if used then return end
		used = true
		Sfx.play("hit", 0.02, 0.8, 0.8)
		w.shut()
		Net.fire("LeagueFight", { npc = npc, golden = gold })
	end
	local main = UI.button(hold, Text.pick(if golden then L.Text.golden elseif state.done then L.Text.rematch else L.Text.fight), function() fight(golden == true) end, { Name = "Fight", Size = UDim2.fromOffset(if state.golden then 188 else 260, 46), Position = UDim2.fromOffset(178, 268), TextSize = 17, ZIndex = 4 })
	UI.main(main)
	main:SetAttribute("PadFirst", true)
	if state.golden then
		-- troca o cartão entre a revanche comum e a Volta de Ouro
		UI.button(hold, Text.pick(if golden then L.Text.rematch else L.Text.golden), function()
			w.shut(true)
			M.open(npc, not golden)
		end, { Name = "Golden", Size = UDim2.fromOffset(188, 46), Position = UDim2.fromOffset(374, 268), TextSize = 14, ZIndex = 4 })
	end
	UI.button(hold, Text.pick(L.Text.close), function() w.shut() end, { Name = "Leave", Size = UDim2.fromOffset(150, 46), Position = UDim2.fromOffset(14, 268), TextSize = 14, ZIndex = 4 })
end

-- ===== depois do duelo =====
function M.after(ex: any)
	local s = Data.slot()
	local who = L.person(ex.npc)
	local say: any = L.Fights[ex.fid]
	if win or not s or not who or not say then return end
	local tall = 214 + (if ex.badge then 70 else 0) + (if ex.titles then 20 else 0)
	local w = Art.window("LeagueAfter", 420, math.min(330, tall), function() win = nil end)
	win = w
	local hold = w.hold
	local won = ex.won == true
	UI.label(hold, Text.pick(who.name), { Size = UDim2.fromOffset(268, 22), Position = UDim2.fromOffset(100, 12), Font = T.fontBold, TextSize = 18, TextColor3 = if won then T.accent else T.bad, TextWrapped = false, ZIndex = 4 })
	local pic = UI.frame(hold, { Size = UDim2.fromOffset(86, 86), Position = UDim2.fromOffset(14, 46), BackgroundColor3 = Color3.fromRGB(44, 40, 66), ClipsDescendants = true, ZIndex = 3 })
	UI.px(pic, T.edge, 2, 8)
	local an = Animator.new(UI.frame(pic, { Size = UDim2.fromOffset(82, 82), Position = UDim2.fromOffset(2, 4), BackgroundTransparency = 1, ZIndex = 4 }), { kind = "trainer", appearance = who.app }):track()
	an:setBase(if won then "sad" else "victory") an:play(if won then "sad" else "victory")
	UI.label(hold, "\"" .. Text.pick(if won then say.lose else say.win) .. "\"", { Name = "Line", Size = UDim2.fromOffset(294, 86), Position = UDim2.fromOffset(112, 46), Font = T.fontBold, TextSize = 15, ZIndex = 4 })
	local y = 138
	if ex.prize then
		UI.label(hold, Text.pick(L.Text.won):format(ex.prize.gold, ex.prize.seals, ex.prize.materials), { Name = "Prize", Size = UDim2.fromOffset(392, 18), Position = UDim2.fromOffset(14, y), TextXAlignment = MID, Font = T.fontBold, TextSize = 14, TextColor3 = T.accent, ZIndex = 4 })
		y += 22
	end
	if ex.badge then
		-- o brasão cai no lugar e acende
		local b = L.Badges[ex.badge]
		local gem = Art.badge(hold, ex.badge, true, 58, UDim2.fromOffset(40, y), 5)
		local label = UI.label(hold, Text.pick(L.Text.gotBadge):format(Text.pick(b.name)), { Name = "GotBadge", Size = UDim2.fromOffset(296, 58), Position = UDim2.fromOffset(108, y), Font = T.fontPixel, TextSize = 16, TextColor3 = b.color:Lerp(Color3.new(1, 1, 1), 0.3), ZIndex = 4 })
		local pop = UI.new("UIScale", gem, { Scale = 3 })
		gem.Visible, label.Visible = false, false
		task.delay(0.5, function()
			if not gem.Parent then return end
			gem.Visible, label.Visible = true, true
			UI.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			Sfx.play("perfect") Sfx.play("good")
		end)
		y += 66
	end
	for _, id in ex.titles or {} do
		local it = Cosmetics.Items[id]
		if it and it.kind == "title" then
			UI.label(hold, Text.pick(L.Text.newTitle):format(Text.pick(it.name)), { Name = "NewTitle", Size = UDim2.fromOffset(392, 18), Position = UDim2.fromOffset(14, y), TextXAlignment = MID, Font = T.fontBold, TextSize = 13, TextColor3 = T.good, ZIndex = 4 })
			y += 20
		end
	end
	hold.Size = UDim2.fromOffset(420, math.min(330, y + 62))
	local ok = UI.button(hold, Text.get("continue"), function() w.shut() end, { Name = "Ok", Size = UDim2.fromOffset(if won then 200 else 150, 46), Position = UDim2.new(if won then 0.5 else 0, if won then -100 else 14, 1, -54), ZIndex = 4 })
	ok:SetAttribute("PadFirst", true)
	if not won then
		local again = UI.button(hold, Text.pick(L.Text.rematch), function() w.shut() Net.fire("LeagueFight", { npc = ex.npc, golden = ex.golden }) end, { Name = "Again", Size = UDim2.fromOffset(236, 46), Position = UDim2.new(0, 172, 1, -54), TextSize = 17, ZIndex = 4 })
		UI.main(again)
	end
	Sfx.play(if won then "good" else "bad")
end

-- ===== no mapa =====
local function drop(src: Instance)
	local v = views[src]
	if not v then return end
	views[src] = nil
	v.an:untrack()
	v.part:Destroy()
end
-- o que o aviso e a marca em cima da cabeça dizem para ESTA pessoa
local function refresh(v: View)
	local s = Data.slot()
	local state = s and Rules.state(s, v.npc)
	local prompt = v.src:FindFirstChildOfClass("ProximityPrompt")
	local who = L.person(v.npc)
	local on = state ~= nil and Flags.isOn("League")
	v.bb.Enabled = on
	if prompt then
		prompt.Enabled = on
		if state then
			local sub = if not state.open then state.why or L.Text.no.locked else who.name
			prompt:SetAttribute("SubPt", sub.pt)
			prompt:SetAttribute("SubEn", sub.en)
			prompt:SetAttribute("Tint", if not state.open then T.dim elseif state.done then T.good else T.accent)
		end
	end
	if not state then return end
	v.tag.Text = Text.pick(who.name)
	-- "!" = quer luta · visto = já vencido · cadeado desenhado em texto "..." = ainda não
	v.mark.Text = if not state.open then "..." elseif not state.done then "!" elseif state.golden then "*" else ""
	v.mark.TextColor3 = if state.open then T.accent else T.dim
end
local function attach(src: Instance)
	if views[src] or not src:IsA("BasePart") then return end
	local npc = src:GetAttribute("Npc")
	if type(npc) ~= "string" or not L.person(npc) then return end
	local who = L.person(npc)
	local part = Instance.new("Part")
	part.Name = "Liga_" .. npc
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency = true, false, false, false, false, 1
	part.Size = Vector3.one
	part.Position = src.Position + Vector3.new(0, 1, 0)
	part.Parent = folder
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = who.app }, if npc == "alzira" then 7 else 6.2, 0.1)
	bb.MaxDistance = L.Draw
	bb.Parent = part
	local tag = UI.label(an.holder, Text.pick(who.name), { Size = UDim2.new(2.6, 0, 0.14, 0), Position = UDim2.new(-0.8, 0, -0.17, 0), TextXAlignment = MID, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
	UI.new("UITextSizeConstraint", tag, { MaxTextSize = 16 })
	local mark = UI.label(an.holder, "", { Name = "Mark", Size = UDim2.fromScale(0.5, 0.26), Position = UDim2.fromScale(0.25, -0.46), TextXAlignment = MID, TextScaled = true, Font = Enum.Font.Arcade, TextColor3 = T.accent, TextStrokeTransparency = 0 })
	local bubble = UI.label(an.holder, "", { Name = "Bubble", Size = UDim2.new(3, 0, 0.3, 0), Position = UDim2.new(-1, 0, -0.78, 0), TextXAlignment = MID, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.2, Visible = false })
	UI.new("UITextSizeConstraint", bubble, { MaxTextSize = 15 })
	local v: View = { src = src, npc = npc, part = part, bb = bb, an = an, tag = tag, mark = mark, bubble = bubble, near = false, said = 0 }
	views[src] = v
	refresh(v)
end

local function step()
	local cam, at = workspace.CurrentCamera, rootPos()
	for src, v in views do
		if not src.Parent then drop(src) continue end
		if not cam or not at or not v.bb.Enabled then continue end
		local to = at - v.part.Position
		local d = Vector2.new(to.X, to.Z).Magnitude
		if d > L.Draw then v.near = false continue end
		local side = to:Dot(cam.CFrame.RightVector)
		if d < 40 and math.abs(side) > 1 then v.an:setMirror(side < 0) end
		local near = d < SEEN
		if near and not v.near and not busy() then
			-- chegou: ele chama, uma vez por visita
			v.an:play("wave")
			local s = Data.slot()
			local state = s and Rules.state(s, v.npc)
			if state and state.open and not state.done and os.clock() - v.said > 30 then
				v.said = os.clock()
				v.bubble.Text = Text.pick(L.Fights[state.fid].intro)
				v.bubble.Visible = true
				Sfx.play("talk", 0.1, 1)
				task.delay(3.5, function() if v.bubble.Parent then v.bubble.Visible = false end end)
			end
		end
		if not near then v.bubble.Visible = false end
		v.near = near
	end
	-- a janela fecha sozinha se a luta começou ou a pessoa se afastou
	if win and lp:GetAttribute("InBattle") ~= nil then M.shut(true) end
	if pending and not busy() then
		local ex = pending
		pending = nil
		M.after(ex)
	end
end

function M.start()
	folder = Instance.new("Folder")
	folder.Name = "LeagueView"
	folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("LeagueNpc"):Connect(function(i) task.defer(attach, i) end)
	CollectionService:GetInstanceRemovedSignal("LeagueNpc"):Connect(drop)
	for _, i in CollectionService:GetTagged("LeagueNpc") do attach(i) end
	Data.onChange(function() for _, v in views do refresh(v) end end)
	Flags.onChange("League", function() for _, v in views do refresh(v) end if not Flags.isOn("League") then M.shut(true) end end)
	Net.on("LeagueOpen", function(d)
		if type(d) ~= "table" or type(d.npc) ~= "string" then return end
		task.spawn(function()
			local t = os.clock()
			while lp:GetAttribute("Naming") and os.clock() - t < 5 do task.wait(0.2) end -- o nome do lugar está na tela: abre assim que sair, em vez de engolir o toque
			M.open(d.npc)
		end)
	end)
	Net.on("LeagueNo", function(d)
		local no = type(d) == "table" and L.Text.no[d.key]
		if no then UI.toast(Text.pick(no), T.bad) end
	end)
	Net.on("CombatStarted", function() pending = nil M.shut(true) end)
	Net.on("CombatEnded", function(r)
		local ex = type(r) == "table" and r.rewards and r.rewards.extra
		if ex and ex.kind == "league" and not r.watch then pending = ex end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			step()
		end
	end)
end
return M
