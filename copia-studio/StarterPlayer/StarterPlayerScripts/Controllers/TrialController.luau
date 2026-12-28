--!strict
-- Provas do Bento na tela: o posto ao lado do mural (quadro, boneco de treino e o Seu Bento) e a janela das 24, em três andares, com
-- o time desenhado e as três condições. Fala com Plugins/TrialService (TrialOpen, TrialStart, TrialNo). Contas: Logic/TrialRules.
-- As estrelas do fim da luta são desenhadas por Lib/ExtraResult, no painel de resultado.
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
local C = require(RS.Shared.Configs.Trials)
local R = require(RS.Shared.Logic.TrialRules)
local J = require(RS.Shared.Logic.JourneyRules)
local Enemies = require(RS.Shared.Configs.Enemies)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local DIM = Color3.fromRGB(86, 80, 108)

local win: any = nil
local last: number? = nil -- a última prova escolhida
type Post = { src: BasePart, folder: Folder, bento: any, near: boolean, sub: TextLabel }
local posts: { [Instance]: Post } = {}

local function busy(): boolean
	for _, a in { "InBattle", "Arena", "Cinema", "Dialog", "MenuOpen", "Telling", "Naming" } do
		local v = lp:GetAttribute(a)
		if v ~= nil and v ~= false then return true end
	end
	return false
end
local function star(parent: Instance, size: number, pos: UDim2, on: boolean, z: number)
	local art = Icons.put(parent, "star", size, pos, z)
	art:SetAttribute("On", on)
	if not on then for _, d in art:GetDescendants() do if d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundColor3 = DIM end end end
end

-- ===== a janela das 24 =====
function M.shut(quiet: boolean?)
	if win then win.shut(quiet) end
end
local function detail(n: number)
	local w, s = win, Data.slot()
	if not w or not s then return end
	local q = C.List[n]
	last = n
	w.sel = n
	if w.page then w.page:Destroy() end
	local page = UI.frame(w.hold, { Name = "Detail", Size = UDim2.fromOffset(286, 280), Position = UDim2.fromOffset(322, 52), BackgroundTransparency = 1, ZIndex = 3 })
	w.page = page
	for i, b in w.cells do UI.gold(b, i == n) end
	UI.label(page, n .. ". " .. Text.pick(q.name), { Name = "Title", Size = UDim2.fromOffset(280, 20), Font = T.fontBold, TextSize = 16, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 })
	UI.label(page, Text.pick(C.Text.level):format(q.level) .. "  ·  " .. Text.pick(C.Tiers[q.tier].name), { Size = UDim2.fromOffset(280, 14), Position = UDim2.fromOffset(0, 20), TextSize = 11, TextColor3 = T.dim, TextWrapped = false, ZIndex = 4 })
	-- os dois times
	UI.label(page, Text.pick(C.Text.yours), { Size = UDim2.fromOffset(130, 14), Position = UDim2.fromOffset(0, 40), TextSize = 11, TextColor3 = T.parry, Font = T.fontBold, ZIndex = 4 })
	UI.label(page, Text.pick(C.Text.theirs), { Size = UDim2.fromOffset(130, 14), Position = UDim2.fromOffset(150, 40), TextSize = 11, TextColor3 = T.bad, Font = T.fontBold, ZIndex = 4 })
	for i, sp in q.team do Art.face(page, sp, 36, UDim2.fromOffset((i - 1) * 40, 56), 4) end
	for i, e in q.foes do Art.face(page, e.species, 36, UDim2.fromOffset(150 + (i - 1) * 40, 56), 4) end
	local elite = q.foes[1].elite
	local rule = if q.rule then Text.pick(q.rule.desc) elseif elite then Text.pick(Enemies.Elites[elite]) .. ": " .. Text.pick(Enemies.Elites[elite].tip) else Text.pick(q.tip)
	UI.label(page, rule, { Name = "Rule", Size = UDim2.fromOffset(280, 30), Position = UDim2.fromOffset(0, 96), TextSize = 12, Font = T.fontBold, TextYAlignment = TOP, ZIndex = 4 })
	-- as três estrelas e o que cada uma pede
	local have = R.stars(s, q.id)
	local rows = { { "attack", Text.pick(C.Text.win) }, { "clock", Text.pick(C.Text.turns):format(q.turns) }, { C.Icons[q.extra.kind] or "star", Text.pick(R.extra(q)) } }
	for i, row in rows do
		local y = 130 + (i - 1) * 24
		star(page, 16, UDim2.fromOffset(0, y + 2), i <= have, 4)
		Icons.put(page, row[1], 16, UDim2.fromOffset(22, y + 2), 4)
		UI.label(page, row[2], { Name = "Cond" .. i, Size = UDim2.fromOffset(236, 20), Position = UDim2.fromOffset(44, y), TextSize = 13, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 })
	end
	local open, why = R.open(s, q.id)
	if rule ~= Text.pick(q.tip) then UI.label(page, "\"" .. Text.pick(q.tip) .. "\"", { Size = UDim2.fromOffset(280, 26), Position = UDim2.fromOffset(0, 202), TextSize = 11, TextColor3 = T.dim, TextYAlignment = TOP, ZIndex = 4 }) end
	if open then
		local used = false
		local b = UI.button(page, Text.pick(C.Text.start), function()
			if used then return end
			used = true
			Sfx.play("hit", 0.02, 0.8, 0.8)
			w.shut()
			Net.fire("TrialStart", { id = q.id })
		end, { Name = "Start", Size = UDim2.fromOffset(280, 46), Position = UDim2.fromOffset(0, 230), TextSize = 17, ZIndex = 4 })
		UI.main(b)
		b:SetAttribute("PadFirst", true)
	else
		Icons.put(page, "lock", 20, UDim2.fromOffset(4, 242), 4)
		UI.label(page, Text.pick(why or C.Text.locked), { Name = "Locked", Size = UDim2.fromOffset(250, 40), Position = UDim2.fromOffset(30, 232), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, ZIndex = 4 })
	end
end
local function grid(tier: number, quiet: boolean?)
	local w, s = win, Data.slot()
	if not w or not s then return end
	w.tier = tier
	for _, b in w.cells do b:Destroy() end
	table.clear(w.cells)
	for i, b in w.tabs do UI.gold(b, i == tier) end
	for k = 1, 8 do
		local n = (tier - 1) * 8 + k
		local q = C.List[n]
		local open = R.open(s, q.id)
		local home = UDim2.fromOffset(16 + ((k - 1) % 4) * 74, 104 + ((k - 1) // 4) * 76)
		local b = UI.button(w.hold, "", function() if win == w then detail(n) end end, { Name = "Cell" .. n, Size = UDim2.fromOffset(68, 70), Position = home, ZIndex = 3 })
		w.cells[n] = b
		UI.label(b, tostring(n), { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 6), Font = T.fontPixel, TextSize = 22, TextXAlignment = MID, TextColor3 = if open then T.text else T.dim, ZIndex = 4 })
		if open then for i = 1, 3 do star(b, 16, UDim2.fromOffset(8 + (i - 1) * 18, 44), i <= R.stars(s, q.id), 4) end
		else Icons.put(b, "lock", 18, UDim2.fromOffset(25, 42), 4) end
		if not quiet then
			b.Visible = false
			task.delay(0.03 * k, function() if b.Parent then UI.enter(b, UDim2.fromOffset(0, -18), nil, 0.16, home) end end)
		end
	end
end
-- a primeira que ainda tem estrela a ganhar
local function suggest(s: any): number
	for _, q in C.List do if R.open(s, q.id) and R.stars(s, q.id) == 0 then return q.n end end
	for _, q in C.List do if R.open(s, q.id) and R.stars(s, q.id) < 3 then return q.n end end
	return 1
end
function M.open(at: number?)
	local s = Data.slot()
	if win or not s or not Flags.isOn("Trials") or busy() then return end
	local window = Art.window("Trials", 620, 336, function() win = nil end)
	local w: any = window
	w.cells, w.tabs, w.page = {}, {}, nil
	win = w
	UI.label(w.hold, Text.pick(C.Text.title), { Size = UDim2.fromOffset(240, 24), Position = UDim2.fromOffset(322, 8), Font = T.fontPixel, TextSize = 20, TextColor3 = T.accent, TextWrapped = false, ZIndex = 4 })
	star(w.hold, 16, UDim2.fromOffset(322, 34), true, 4) -- o canto de cima à esquerda fica embaixo dos botões do Roblox no telefone
	UI.label(w.hold, Text.pick(C.Text.stars):format(R.total(s)), { Name = "Total", Size = UDim2.fromOffset(220, 16), Position = UDim2.fromOffset(344, 34), Font = T.fontBold, TextSize = 13, TextWrapped = false, ZIndex = 4 })
	for i = 1, 3 do
		w.tabs[i] = UI.button(w.hold, ({ "I", "II", "III" })[i], function() if win == w then grid(i) end end, { Name = "Tab" .. i, Size = UDim2.fromOffset(92, 44), Position = UDim2.fromOffset(16 + (i - 1) * 99, 54), TextSize = 16, ZIndex = 3 })
	end
	local n = at or last or suggest(s)
	grid(C.List[n].tier, true)
	UI.label(w.hold, Text.pick(C.Text.yours) .. ": " .. Text.pick({ pt = "emprestado pelo Bento. Perder não custa nada.", en = "lent by Bento. Losing costs nothing." }), { Size = UDim2.fromOffset(292, 40), Position = UDim2.fromOffset(16, 262), TextSize = 11, TextColor3 = T.dim, ZIndex = 4 })
	detail(n)
end

-- ===== o posto no mapa =====
local function block(folder: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or Enum.Material.WoodPlanks
	p.Parent = folder
	return p
end
local function refresh(v: Post)
	local s = Data.slot()
	local prompt = v.src:FindFirstChildOfClass("ProximityPrompt")
	if not s then return end
	local n = R.total(s)
	if prompt then
		prompt:SetAttribute("SubPt", C.Text.sub.pt:format(n))
		prompt:SetAttribute("SubEn", C.Text.sub.en:format(n))
	end
	v.sub.Text = n .. " / 72"
	-- antes da 1ª chama o Bento ainda não voltou para casa: quem cuida do posto é ele aqui; depois ele já está ao lado (Configs/Journey)
	if v.bento then v.bento.bb.Enabled = J.lit(s) < 1 end
end
local function attach(src: Instance)
	if posts[src] or not src:IsA("BasePart") then return end
	local folder = Instance.new("Folder")
	folder.Name = "PostoDoBento"
	folder.Parent = workspace
	local foot = CFrame.new(src.Position - Vector3.new(0, 2, 0))
	local wood, dark, straw = Color3.fromRGB(146, 100, 62), Color3.fromRGB(96, 64, 42), Color3.fromRGB(222, 188, 104)
	-- o quadro, em dois pés
	for _, x in { -2.6, 0.6 } do block(folder, Vector3.new(0.4, 4.4, 0.4), foot * CFrame.new(x, 2.2, -1.2), dark) end
	local board = block(folder, Vector3.new(3.8, 2.4, 0.3), foot * CFrame.new(-1, 3.6, -1.2), wood)
	block(folder, Vector3.new(4.2, 0.4, 0.8), foot * CFrame.new(-1, 5, -1.2), dark)
	-- o boneco de treino: poste, travessa, barriga e cabeça de palha
	block(folder, Vector3.new(0.5, 3.6, 0.5), foot * CFrame.new(2.8, 1.8, -0.4), dark)
	block(folder, Vector3.new(2.4, 0.35, 0.35), foot * CFrame.new(2.8, 2.8, -0.4), dark)
	block(folder, Vector3.new(1.2, 1.5, 0.9), foot * CFrame.new(2.8, 2.4, -0.4), straw, Enum.Material.Fabric)
	block(folder, Vector3.new(1.1, 1, 1), foot * CFrame.new(2.8, 4, -0.4), straw, Enum.Material.Fabric)
	block(folder, Vector3.new(0.7, 0.15, 0.1), foot * CFrame.new(2.8, 2.5, 0.1), Color3.fromRGB(196, 62, 52), Enum.Material.Plaster)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(4.2, 2)
	bb.StudsOffset = Vector3.new(0, 2.8, 0)
	bb.MaxDistance = 70
	bb.Adornee = board
	bb.Parent = board
	UI.label(bb, Text.pick(C.Text.title), { Size = UDim2.fromScale(1, 0.5), TextScaled = true, Font = T.fontBold, TextXAlignment = MID, TextStrokeTransparency = 0.2, TextColor3 = T.accent })
	local sub = UI.label(bb, "", { Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.55), TextScaled = true, Font = T.fontBold, TextXAlignment = MID, TextStrokeTransparency = 0.3 })
	local man = block(folder, Vector3.one, foot * CFrame.new(-4, 2.7, 0.2), dark)
	man.Transparency = 1
	local mb, an = Animator.billboard(man, { kind = "trainer", appearance = C.App }, 6, 0.1)
	mb.MaxDistance = C.Draw
	mb.Parent = man
	local v: Post = { src = src, folder = folder, bento = { bb = mb, an = an }, near = false, sub = sub }
	posts[src] = v
	refresh(v)
end
local function drop(src: Instance)
	local v = posts[src]
	if not v then return end
	posts[src] = nil
	v.bento.an:untrack()
	v.folder:Destroy()
end

function M.start()
	CollectionService:GetInstanceAddedSignal("TrialPost"):Connect(function(i) task.defer(attach, i) end)
	CollectionService:GetInstanceRemovedSignal("TrialPost"):Connect(drop)
	for _, i in CollectionService:GetTagged("TrialPost") do attach(i) end
	Data.onChange(function() for _, v in posts do refresh(v) end end)
	Flags.onChange("Trials", function() if not Flags.isOn("Trials") then M.shut(true) end end)
	Net.on("TrialOpen", function()
		task.spawn(function()
			local t = os.clock()
			while lp:GetAttribute("Naming") and os.clock() - t < 5 do task.wait(0.2) end -- o nome do lugar está na tela: abre assim que sair, em vez de engolir o toque
			M.open()
		end)
	end)
	Net.on("TrialNo", function(d)
		local no = type(d) == "table" and C.Text.no[d.key]
		if no then UI.toast(Text.pick(no), T.bad) end
	end)
	Net.on("CombatStarted", function() M.shut(true) end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for src, v in posts do
				if not src.Parent then drop(src) continue end
				local near = r ~= nil and (r.Position - v.src.Position).Magnitude < 16
				if near and not v.near and v.bento.bb.Enabled then v.bento.an:play("wave") end
				v.near = near
			end
		end
	end)
end
return M
