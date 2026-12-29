--!strict
-- "Meu Caminho": a escada das oito patentes, o que falta, onde buscar, a Prova e os Recados do Mural. Abre pela patente no painel do mundo
-- e pelo mural. Fala com Plugins/RenownService (RankTrial, NoteSwap) e lê Logic/RenownRules e Logic/NoteRules.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TextService = game:GetService("TextService")
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Icons = require(script.Parent.Icons)
local Input = require(script.Parent.Input)
local Pixel = require(script.Parent.Pixel)
local Gen = require(script.Parent.SpriteGen)
local Fire = require(script.Parent.PixelFlame)
local Sense = require(script.Parent.WorldSense)
local C = require(RS.Shared.Configs.Renown)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Cards = require(RS.Shared.Configs.Cards)
local Story = require(RS.Shared.Configs.Story)
local World = require(RS.Shared.Configs.World)
local Well = require(RS.Shared.Configs.Well)
local Journey = require(RS.Shared.Configs.Journey)
local Wanted = require(RS.Shared.Configs.Wanted)
local Board = require(RS.Shared.Configs.WantedBoard)
local Gear = require(RS.Shared.Configs.Gear)
local R = require(RS.Shared.Logic.RenownRules)
local N = require(RS.Shared.Logic.NoteRules)
local SR = require(RS.Shared.Logic.StepRules)
local WR = require(RS.Shared.Logic.WantedRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.Parent.Controllers.DataController)
local Interact = require(script.Parent.Parent.Controllers.Interact)
local P = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, RIGHT, TOP = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
local GOLD = Color3.fromRGB(255, 226, 150)
local function L(pt: string, en: string): string return if Text.lang == "pt" then pt else en end
local function say(t: any): string return Text.pick(t) end

type Win = { gui: ScreenGui, panel: Frame, body: Frame?, tab: string, sel: number, tabs: { [string]: TextButton }, off: (() -> ())?, key: string }
local win: Win? = nil

local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, size: number, color: Color3?, more: any?): TextLabel
	local props: any = { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), TextSize = size, TextColor3 = color or T.text, ZIndex = 4 }
	if more then for k, v in more do props[k] = v end end
	return UI.label(parent, text, props)
end
local function bar(parent: Instance, x: number, y: number, w: number, h: number, frac: number, color: Color3, ticks: { number }?)
	local b = UI.bar(parent, color, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 4 })
	b.set(frac, false)
	for _, k in ticks or {} do UI.frame(b.frame, { Name = "Tick", Size = UDim2.new(0, 2, 1, 4), Position = UDim2.new(k, -1, 0, -2), BackgroundColor3 = if frac >= k then GOLD else T.dim, ZIndex = 8 }) end
	return b
end
-- a criatura da Prova, em pixel
local function portrait(parent: Instance, species: string, x: number, y: number, size: number)
	local spec: any = { kind = "creature", species = species }
	local f = UI.frame(parent, { Name = "Creature", Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x, y), BackgroundColor3 = T.ink, ZIndex = 4 })
	UI.px(f, T.accent)
	local hold = UI.frame(f, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, ZIndex = 5 })
	Pixel.render(Gen.grid(spec, "stand", "open", 1), Gen.palette(spec), hold)
end
P.portrait = portrait

-- "Ganha:" com o que já é da pessoa trocado pelo que ela recebe no lugar
function P.gives(s: any, rank: number): string
	local r = C.Ranks[rank]
	if r.relic then
		for _, id in Gear.RelicOrder do if not s.flags["relic_" .. id] then return L("Uma relíquia que falta: ", "A relic you are missing: ") .. say(Gear.Relics[id].name) end end
		return tostring(C.RelicGold) .. L(" de ouro", " gold")
	end
	return say(r.give)
end

-- ===== onde fica cada coisa =====
local function zone(s: any): Vector3
	local lv, best = s.trainer.level, World.Zones[1]
	for _, z in World.Zones do if z.level[1] <= lv and z.level[1] >= best.level[1] then best = z end end
	return best.center
end
local function external(module: string, s: any): (Vector3?, any?)
	local m = RS.Shared.Logic:FindFirstChild(module)
	if not m then return nil, nil end
	local ok, at, line = pcall(function() return (require :: any)(m).next(s) end)
	if not ok then return nil, nil end
	return at, line
end
function P.spot(s: any, look: R.Look): Vector3?
	local id, arg = look.id, look.arg
	if id == "flame" then return Journey.Pos end
	if id == "boss" then return World.Bosses[arg :: string].pos end
	if id == "step" then local q = SR.panel(s, arg :: string) return if q then SR.place(arg :: string, q.n) else nil end
	if id == "contract" then
		local ct, st = Story.Contracts[arg :: string], s.contracts[arg :: string]
		if st and st.state == "hunt" then return ct.target and ct.site or Sense.npc(ct.npc) end
		if st and st.state == "active" then for i, clue in ct.clues do if not st.clues[tostring(i)] then return clue.pos end end end
		return Sense.npc(ct.npc)
	end
	if id == "friend" then return Sense.npc(arg :: string) end
	if id == "species" then return zone(s) end
	if id == "wanted" then
		local night = RS:GetAttribute("Night") == true or not Flags.isOn("WorldLife")
		for _, w in Wanted.Order do if WR.out(s, w, night) then return Wanted.Posters[w].pos end end
		return Board.Pos
	end
	if id == "well" then return Well.Pos end
	if id == "rival" then local at = external("LeagueRules", s) return at end
	return nil
end

function P.opened(): boolean return win ~= nil end
function P.close()
	local w = win
	if not w then return end
	win = nil
	lp:SetAttribute("Dialog", nil)
	Sfx.play("close", 0.03)
	if w.off then w.off() end
	w.gui:Destroy()
end
-- a seta do painel leva até lá (Controllers/WorldHud)
local function guide(at: Vector3, name: string)
	lp:SetAttribute("WaySpot", at)
	lp:SetAttribute("WayName", name)
	lp:SetAttribute("Way", "spot")
	P.close()
end
local function toFire()
	lp:SetAttribute("Way", "fire")
	P.close()
end
local function nearFire(): boolean
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return false end
	for _, f in CollectionService:GetTagged("Fogueira") do
		local at = if f:IsA("BasePart") then f.Position else (f :: Model):GetPivot().Position
		if (at - root.Position).Magnitude <= 16 then return true end
	end
	return false
end

-- ===== Caminho =====
local show: () -> ()
local function ladder(w: Win, s: any, body: Frame)
	local rank = R.rank(s)
	local list = UI.new("ScrollingFrame", body, { Name = "Ranks", Size = UDim2.fromOffset(196, 228), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, #C.Ranks * 46), ScrollBarThickness = 4, ZIndex = 3 })
	for i, r in C.Ranks do
		local mine, done = i == rank, i < rank
		local row = UI.button(list, "", function() w.sel = i Sfx.play("page", 0.04, 1.4) show() end, { Name = "Rank_" .. i, Size = UDim2.fromOffset(188, 44), Position = UDim2.fromOffset(0, (i - 1) * 46), BackgroundColor3 = if mine then T.main elseif done then T.panel2 else T.panel, ZIndex = 4 })
		if i == w.sel then UI.gold(row, true) end
		Icons.put(row, if done then "check" elseif mine then "star" else "lock", 16, UDim2.fromOffset(8, 14), 6, if done then T.good elseif mine then GOLD else T.dim)
		label(row, say(r.name), 30, 5, 152, 18, 13, if done or mine then T.text else T.dim, { Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
		label(row, if mine then L("você está aqui", "you are here") elseif done then L("já é seu", "yours") else tostring(r.need) .. " " .. say(C.Text.renown), 30, 24, 152, 14, 11, if mine then GOLD else T.dim, { TextWrapped = false, ZIndex = 6 })
	end
	list.CanvasPosition = Vector2.new(0, math.clamp((rank - 2) * 46, 0, math.max(0, #C.Ranks * 46 - 228)))
end
local function trialPage(s: any, page: Frame, rank: number)
	local t = C.Trials[rank]
	portrait(page, t.show, 0, 2, 96)
	label(page, say(t.name), 108, 0, 272, 24, 18, GOLD, { Font = T.fontPixel, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	label(page, say(t.tag), 108, 26, 272, 18, 13, T.parry, { Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	label(page, "\"" .. say(t.line) .. "\"", 108, 46, 272, 52, 13, T.text, { TextYAlignment = TOP })
	label(page, say(C.Text.gain) .. P.gives(s, rank), 0, 108, 380, 32, 12, GOLD, { TextYAlignment = TOP, Font = T.fontBold })
	label(page, say(C.Text.trialFoot), 0, 144, 380, 16, 11, T.dim, { TextXAlignment = MID })
	local close = nearFire()
	local b = UI.button(page, say(if close then C.Text.fight else C.Text.showWay), function()
		if close then P.close() Net.fire("RankTrial", true) else toFire() end
	end, { Name = "Fight", Size = UDim2.fromOffset(200, 48), Position = UDim2.fromOffset(90, 172), TextSize = 18, ZIndex = 5 })
	UI.main(b)
	b:SetAttribute("PadFirst", true)
	if not close then label(page, say(C.Text.noFar), 0, 160, 380, 12, 11, T.dim, { TextXAlignment = MID }) end
end
local function looks(s: any, page: Frame, y: number)
	label(page, say(C.Text.look), 0, y, 380, 14, 11, T.dim, { Font = T.fontBold, TextWrapped = false })
	local list = R.look(s, 3)
	if #list == 0 then label(page, say(C.Text.nothing), 0, y + 20, 380, 40, 12, T.dim) end
	for i, look in list do
		local row = UI.frame(page, { Name = "Look_" .. look.id, Size = UDim2.fromOffset(380, 42), Position = UDim2.fromOffset(0, y + 16 + (i - 1) * 45), BackgroundColor3 = T.panel2, ZIndex = 3 })
		UI.corner(row, 6)
		label(row, say(look.text), 10, 0, 240, 42, 12, T.text)
		label(row, "+" .. look.worth, 254, 0, 46, 42, 14, GOLD, { Font = T.fontBold, TextXAlignment = RIGHT, TextWrapped = false })
		local at = P.spot(s, look)
		if at or look.id == "note" then
			UI.button(row, say(C.Text.go2), function()
				if look.id == "note" then local w = win if w then w.tab = "notes" show() end
				elseif at then guide(at, say(look.text)) end
			end, { Name = "Go", Size = UDim2.fromOffset(64, 44), Position = UDim2.fromOffset(312, -1), TextSize = 14, ZIndex = 5 })
		end
	end
end
local function path(w: Win, s: any, body: Frame)
	ladder(w, s, body)
	local page = UI.frame(body, { Name = "Page", Size = UDim2.fromOffset(380, 228), Position = UDim2.fromOffset(212, 0), BackgroundTransparency = 1, ZIndex = 3 })
	local rank, nx = R.rank(s), R.next(s)
	local sel = w.sel
	if nx and sel == nx.rank and nx.ready then trialPage(s, page, sel) return end
	local r = C.Ranks[sel]
	label(page, say(r.name), 0, 0, 290, 24, 20, GOLD, { Font = T.fontPixel, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	label(page, R.total(s) .. " " .. say(C.Text.renown), 292, 4, 88, 16, 12, T.dim, { TextXAlignment = RIGHT, TextWrapped = false })
	if nx and sel == nx.rank then
		local b = bar(page, 0, 28, 380, 18, nx.frac, T.accent, R.ticks(rank))
		b.text(say(C.Text.togo):format(nx.togo, say(r.name)))
		label(page, say(C.Text.gain) .. P.gives(s, sel), 0, 50, 380, 32, 12, T.text, { TextYAlignment = TOP })
		looks(s, page, 82)
	elseif sel <= rank then
		label(page, "\"" .. say(r.say) .. "\"", 0, 30, 380, 36, 13, T.text, { TextYAlignment = TOP })
		label(page, say(C.Text.gain) .. say(r.give), 0, 68, 380, 32, 12, T.dim, { TextYAlignment = TOP })
		if nx then
			label(page, say(C.Text.togo):format(nx.togo, say(R.name(nx.rank))), 0, 82, 380, 14, 11, T.accent, { TextWrapped = false })
		end
		if nx and nx.ready then
			local b = UI.button(page, say(C.Text.ready), function() w.sel = nx.rank show() end, { Name = "Ready", Size = UDim2.fromOffset(220, 48), Position = UDim2.fromOffset(80, 130), TextSize = 16, ZIndex = 5 })
			UI.main(b)
		else looks(s, page, 100) end
	else
		label(page, "\"" .. say(r.say) .. "\"", 0, 30, 380, 36, 13, T.dim, { TextYAlignment = TOP })
		label(page, say(C.Text.togo):format(math.max(0, r.need - R.total(s)), say(r.name)), 0, 72, 380, 18, 13, T.accent, { Font = T.fontBold, TextWrapped = false })
		label(page, say(C.Text.gain) .. P.gives(s, sel), 0, 96, 380, 32, 12, T.text, { TextYAlignment = TOP })
		if C.Trials[sel] then label(page, L("Este nome se ganha lutando: ", "This name is won by fighting: ") .. say(C.Trials[sel].name) .. ".", 0, 132, 380, 32, 12, T.parry, { TextYAlignment = TOP }) end
	end
end

-- ===== Recados =====
local function prize(p: any, renown: number): string
	local out = ("%d %s · %d %s"):format(p.gold, L("ouro", "gold"), p.seals, L(if p.seals == 1 then "Selo" else "Selos", if p.seals == 1 then "Seal" else "Seals"))
	if p.mats > 0 then out ..= " · " .. p.mats .. L(" materiais", " materials") end
	if renown > 0 then out ..= " · +" .. renown .. L(" Renome", " Renown") end
	return out
end
local function row(list: Instance, name: string, y: number, e: any, p: any, renown: number, wide: number): Frame
	local def = N.ById[e.id]
	local f = UI.frame(list, { Name = name, Size = UDim2.fromOffset(576, 56), Position = UDim2.fromOffset(0, y), BackgroundColor3 = T.panel2, ZIndex = 3 })
	UI.corner(f, 6)
	label(f, say(def.text), 10, 2, wide, 32, 13, T.text)
	local b = bar(f, 10, 38, 190, 12, e.n / def.n, if e.done then T.good else T.parry)
	local count = math.floor(e.n) .. "/" .. def.n
	if def.kind == "three" then count ..= " · " .. math.min(3, N.elements(e.els)) .. "/3 " .. L("elementos", "elements") end
	label(f, count, 206, 36, 150, 16, 12, T.dim, { TextWrapped = false, Font = T.fontBold })
	label(f, prize(p, renown), wide - 240, 36, 250, 16, 11, GOLD, { TextXAlignment = RIGHT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	return f
end
local function notes(w: Win, s: any, body: Frame)
	if R.rank(s) < C.NotesRank or not Flags.isOn("Notes") then
		Icons.put(body, "lock", 40, UDim2.fromOffset(280, 52), 5, T.dim)
		label(body, say(C.Text.locked), 100, 104, 400, 40, 15, T.text, { TextXAlignment = MID })
		local nx = R.next(s)
		if nx then bar(body, 150, 156, 300, 18, nx.frac, T.accent).text(say(C.Text.short):format(nx.togo)) end
		return
	end
	local st = R.data(s)
	local list = UI.new("ScrollingFrame", body, { Name = "Notes", Size = UDim2.fromOffset(588, 228), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ZIndex = 3 })
	local y = 0
	local function head(text: string)
		label(list, text, 4, y, 570, 18, 11, T.dim, { Font = T.fontBold, TextWrapped = false })
		y += 20
	end
	-- o da Semana, em cima e dourado
	local big = st.big
	if R.rank(s) >= C.WeeklyRank and big and N.ById[big.id] then
		head(say(C.Text.week))
		if big.done then label(list, say(C.Text.weekDone), 4, y, 570, 20, 12, T.good) y += 26
		else
			local f = row(list, "Weekly", y, big, C.Pay.weekly, C.Pay.weekly.renown, 556)
			f.BackgroundColor3 = Color3.fromRGB(92, 66, 30)
			UI.px(f, GOLD)
			y += 62
		end
	end
	-- sem o da Semana ainda, o aviso divide a linha com o título do dia: o serviço aberto aparece sem rolar
	if R.rank(s) < C.WeeklyRank then label(list, say(C.Text.weekLocked), 150, y, 424, 18, 11, T.dim, { TextXAlignment = RIGHT, TextWrapped = false }) end
	head(say(C.Text.day))
	local open = N.open(s)
	for i, e in open do
		row(list, "Daily_" .. i, y, e, C.Pay.daily, C.Pay.daily.renown, 556)
		y += 60
	end
	if #open == 0 then label(list, say(C.Text.dayDone), 4, y, 570, 20, 13, T.good) y += 28 end
	head(say(C.Text.jobs))
	for i, e in st.jobs or {} do
		local def = N.ById[e.id]
		if not def then continue end
		local p = C.Pay.jobs[def.tier or 1]
		local f = row(list, "Job_" .. i, y, e, p, if st.jobN < C.JobCap or st.jobDay ~= N.day(os.time()) then p.renown else 0, 488)
		UI.button(f, say(C.Text.swap), function() Net.fire("NoteSwap", i) Sfx.play("page", 0.05, 1.5) end, { Name = "Swap", Size = UDim2.fromOffset(66, 44), Position = UDim2.fromOffset(504, 6), TextSize = 13, ZIndex = 5 })
		y += 60
	end
	label(list, say(C.Text.keep), 4, y + 2, 570, 18, 11, T.dim, { TextXAlignment = MID })
	list.CanvasSize = UDim2.fromOffset(0, y + 24)
end

local function stateKey(s: any): string
	local st = R.data(s)
	local out = { R.total(s), R.rank(s), Text.lang, st.jobN or 0 }
	for _, list in { st.notes or {}, st.jobs or {}, { st.big } } do for _, e in list do table.insert(out, e.id .. ":" .. e.n .. tostring(e.done)) end end
	return table.concat(out, "|")
end
show = function()
	local w, s = win, Data.slot()
	if not w or not s then return end
	local scroll = w.body and w.body:FindFirstChild("Notes") :: ScrollingFrame?
	local at = if scroll then scroll.CanvasPosition else nil
	if w.body then w.body:Destroy() end
	w.key = stateKey(s)
	local body = UI.frame(w.panel, { Name = "Body", Size = UDim2.fromOffset(600, 228), Position = UDim2.fromOffset(0, 56), BackgroundTransparency = 1, ZIndex = 3 })
	w.body = body
	for id, b in w.tabs do UI.gold(b, id == w.tab) b.BackgroundColor3 = if id == w.tab then T.main else T.panel2 end
	if w.tab == "notes" then
		notes(w, s, body)
		local new = body:FindFirstChild("Notes") :: ScrollingFrame?
		if new and at then new.CanvasPosition = at end
	else path(w, s, body) end
end

function P.open(tab: string?, sel: number?)
	local s = Data.slot()
	if win or not s or not Flags.isOn("Renown") or s.tutorialDone ~= true or Interact.blocked() then return end
	UI.clearToasts()
	local g = UI.gui("PathScreen", 46)
	UI.scaleToFit(g, 820, 400)
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(g, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.25, { BackgroundTransparency = 0.35 })
	local view = UI.view(g)
	local _, top = UI.topbar(g)
	local y = math.max(math.min(math.max(8, top + 2), view.Y - 294), math.floor((view.Y - 290) / 2))
	local panel = UI.panel(g, { Name = "Window", Size = UDim2.fromOffset(600, 290), Position = UDim2.new(0.5, -300, 0, y), Active = true, ZIndex = 2 })
	local w: Win = { gui = g, panel = panel, body = nil, tab = tab or "path", sel = 1, tabs = {}, off = nil, key = "" }
	win = w
	local nx = R.next(s)
	w.sel = sel or (if nx then nx.rank else R.Max)
	local function tabButton(id: string, t: any, x: number)
		w.tabs[id] = UI.button(panel, say(t), function() w.tab = id Sfx.play("page", 0.04, 1.4) show() end, { Name = "Tab_" .. id, Size = UDim2.fromOffset(100, 44), Position = UDim2.fromOffset(x, 6), TextSize = 14, ZIndex = 4 })
	end
	tabButton("path", C.Text.tabPath, 8)
	tabButton("notes", C.Text.tabNotes, 114)
	Fire.ui(UI.frame(panel, { Size = UDim2.fromOffset(16, 22), Position = UDim2.fromOffset(234, 16), BackgroundTransparency = 1, ZIndex = 4 }), UDim2.fromScale(1, 1), UDim2.new(), Journey.Flames[1].colors, 5)
	label(panel, say(C.Text.path), 256, 14, 270, 26, 20, GOLD, { Font = T.fontPixel, TextWrapped = false })
	local close = UI.button(panel, "X", P.close, { Name = "Close", Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(550, 6), TextSize = 18, ZIndex = 4 })
	Input.backs(close, P.close)
	w.tabs[w.tab]:SetAttribute("PadFirst", true)
	local alive = true
	w.key = stateKey(s)
	local undo = Data.onChange(function()
		local now = Data.slot()
		if alive and win == w and now and stateKey(now) ~= w.key then show() end
	end)
	w.off = function() alive = false if type(undo) == "function" then undo() end end
	-- uma luta ou cena por cima: a tela sai
	local conns = {}
	for _, a in { "InBattle", "Arena", "Cinema" } do table.insert(conns, lp:GetAttributeChangedSignal(a):Connect(function() if win == w and lp:GetAttribute(a) ~= nil then P.close() end end)) end
	g.Destroying:Once(function() for _, c in conns do c:Disconnect() end end)
	show()
	UI.enter(panel, UDim2.fromOffset(0, 36), "open")
end
return P
