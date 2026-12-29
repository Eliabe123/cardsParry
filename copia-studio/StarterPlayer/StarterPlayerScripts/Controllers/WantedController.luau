--!strict
-- O mural de Procurados na tela da pessoa: a janela, os papéis pregados no quadro da vila (cada um vê os seus), a plaquinha "Procurar" e o carimbo
-- que bate no papel depois da captura. Quem paga e quem começa a luta é o servidor (WantedService). Quem está no mapa: WantedFolk.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Input = require(Lib.Input)
local Paper = require(Lib.WantedPaper)
local PathScreen = require(Lib.PathScreen)
local Renown = require(game:GetService("ReplicatedStorage").Shared.Configs.Renown)
local RR = require(game:GetService("ReplicatedStorage").Shared.Logic.RenownRules)
local Notes = require(game:GetService("ReplicatedStorage").Shared.Logic.NoteRules)
local Sense = require(Lib.WorldSense)
local W = require(RS.Shared.Configs.Wanted)
local B = require(RS.Shared.Configs.WantedBoard)
local R = require(RS.Shared.Logic.WantedRules)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Balance = require(RS.Shared.Configs.BalanceConfig)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Hud = require(script.Parent.WorldHud)
local Lume = require(script.Parent.LumeController)
local Pavio = require(script.Parent.PavioController)
local Happenings = require(script.Parent.HappeningsController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local PW, PH = 78, 131 -- o papel da grade
local track: string? = nil -- quem a plaquinha procura
local restTill: { [string]: number } = {}

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function steps(p: Vector3): number
	local me = rootPos()
	return if me then Vector2.new(me.X - p.X, me.Z - p.Z).Magnitude else math.huge
end
local function busy(): boolean return Interact.blocked() or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Telling") ~= nil end
local function isOn(): boolean return Flags.isOn("Wanted") end
local function looks(): any local s = Data.slot() return s and s.trainer.appearance or {} end
local function titleOf(id: string): string return Text.pick(Cosmetics.Items[W.Posters[id].title].name) end
-- minutos até ele sair no escuro; 0 = já está lá
local function dusk(w: W.Poster): number
	if not w.night or not Flags.isOn("WorldLife") or RS:GetAttribute("Night") == true then return 0 end
	return math.max(1, R.tillNight(tonumber(RS:GetAttribute("Clock")) or 12, Balance.World.DayLengthSeconds))
end

-- ===== a janela =====
type Win = { gui: ScreenGui, hold: Frame, page: Frame?, sel: string, btns: { [string]: TextButton }, act: TextButton?, dusk: TextLabel? }
local win: Win? = nil
local function shut(quiet: boolean?)
	local w = win
	if not w then return end
	win = nil
	lp:SetAttribute("Dialog", nil)
	if quiet then w.gui:Destroy() return end
	UI.leave(w.hold, 40, nil, "close")
	w.hold:Destroy()
	for _, v in w.gui:GetChildren() do if v.Name == "Shade" then UI.tween(v, UI.OUT, { BackgroundTransparency = 1 }) end end
	task.delay(UI.OUT + 0.05, function() w.gui:Destroy() end)
end
local function text(p: Instance, s: string, x: number, y: number, w: number, h: number, size: number, color: Color3, o: { [string]: any }?): TextLabel
	local props: { [string]: any } = { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), TextSize = size, TextColor3 = color, TextYAlignment = TOP, ZIndex = 4 }
	if o then for k, v in o do props[k] = v end end -- antes de criar: a letra é medida já com a fonte dela
	return UI.label(p, s, props)
end
local function pin(p: Instance, x: UDim)
	local f = UI.frame(p, { Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, UDim.new(0, 3)), BackgroundColor3 = Paper.RED, ZIndex = 8 })
	UI.corner(f, 4)
	UI.frame(f, { Size = UDim2.fromOffset(3, 3), Position = UDim2.fromOffset(2, 1), BackgroundColor3 = Color3.fromRGB(255, 150, 140), ZIndex = 9 })
end
local pick: (string, boolean?) -> ()
local function act(id: string)
	local w = win
	local s = Data.slot()
	if not w or not s then return end
	if R.state(s, id) == "done" then
		if w.act then UI.off(w.act, true) end
		Net.fire("WantedAgain", { id = id })
		task.delay(2.5, function() if win == w and w.sel == id then pick(id, true) end end) -- sem resposta: o botão volta
		return
	end
	if track == id then track = nil pick(id, true) else
		track = id
		Sfx.play("page", 0.03, 2)
		shut()
	end
end
function pick(id: string, quiet: boolean?)
	local w, s = win, Data.slot()
	if not w or not s then return end
	w.sel = id
	for k, b in w.btns do UI.gold(b, k == id) b.Rotation = if k == id then 0 else (b:GetAttribute("Tilt") :: number) end
	if w.page then w.page:Destroy() end
	local p, st = W.Posters[id], R.state(s, id)
	local page = UI.frame(w.hold, { Name = "Page", Size = UDim2.fromOffset(236, 266), Position = UDim2.fromOffset(348, 50), BackgroundTransparency = 1, ZIndex = 3 })
	w.page, w.act, w.dusk = page, nil, nil
	local paper = UI.frame(page, { Name = "Paper", Size = UDim2.fromOffset(236, if st == "locked" then 266 else 216), BackgroundColor3 = if st == "locked" then Paper.BACK else Paper.CREAM, ZIndex = 3 })
	UI.px(paper, Paper.FADE, 2, 4)
	pin(paper, UDim.new(0.5, 0))
	if not quiet and not Sense.less() then
		paper.Rotation = 4
		UI.enter(page, UDim2.fromOffset(26, 0))
		UI.tween(paper, 0.25, { Rotation = 0 }, Enum.EasingStyle.Back)
	end
	if not quiet then Sfx.play("page", 0.05, 1.6) end
	if st == "locked" then
		text(paper, "?", 0, 38, 236, 70, 64, Paper.FADE, { Font = Paper.SERIF, TextXAlignment = MID })
		text(paper, if p.flame == R.lit(s) + 1 then Text.pick(B.Next) else Text.pick(B.Later):format(p.flame), 14, 122, 208, 40, 15, Paper.INK, { Font = T.fontBold, TextXAlignment = MID })
		text(paper, Text.pick(B.LaterSub), 18, 172, 200, 64, 12, Paper.INK, { Font = Paper.SERIF, TextXAlignment = MID })
		return
	end
	local face = UI.frame(paper, { Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(10, 11), BackgroundColor3 = if id == "escuro" then Color3.fromRGB(54, 44, 76) else Color3.fromRGB(206, 184, 140), ZIndex = 4 })
	UI.stroke(face, Paper.FADE, 1)
	Paper.portrait(face, id, looks(), false, 5)
	text(paper, Text.pick(B.Head), 84, 10, 144, 14, 11, Paper.RED, { Font = T.fontBold, TextWrapped = false })
	text(paper, Text.pick(p.name), 84, 25, 146, 52, 18, Paper.INK, { Font = Paper.SERIF })
	text(paper, Text.pick(p.crime), 10, 83, 216, 34, 12, Paper.INK, { Font = Paper.SERIF })
	UI.frame(paper, { Size = UDim2.fromOffset(216, 1), Position = UDim2.fromOffset(10, 119), BackgroundColor3 = Paper.FADE, ZIndex = 4 })
	Icons.put(paper, "parry", 14, UDim2.fromOffset(10, 124), 5, Paper.RED)
	text(paper, Text.pick(p.rule), 30, 123, 198, 30, 12, Paper.INK, { Font = T.fontBold })
	Icons.put(paper, "north", 14, UDim2.fromOffset(10, 156), 5, Paper.FADE)
	local mins = if st == "open" then dusk(p) else 0
	w.dusk = text(paper, if mins > 0 then Text.pick(B.Dusk):format(mins) else Text.pick(p.where), 30, 155, 198, 28, 11, if mins > 0 then Paper.RED else Paper.INK)
	if st == "done" then
		text(paper, Text.pick(B.AgainSub), 10, 185, 216, 28, 11, Paper.FADE)
		Paper.stamp(paper, 84, 21, UDim2.fromOffset(45, 52), 9) -- em cima do retrato: o texto continua legível
	else
		text(paper, Text.pick(B.Prize):format(p.prize.gold, p.prize.seals, p.prize.xp), 10, 184, 218, 14, 12, Paper.RED, { Font = T.fontBold, TextWrapped = false })
		text(paper, Text.pick(B.TitlePrize):format(titleOf(id)), 10, 199, 218, 14, 11, Paper.INK, { TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	end
	local b = UI.button(page, Text.pick(if st == "done" then B.Again elseif track == id then B.Stop else B.Find), function() act(id) end, { Name = "Act", Size = UDim2.fromOffset(236, 44), Position = UDim2.fromOffset(0, 222), TextSize = 16, ZIndex = 4 })
	if track ~= id then UI.main(b) end
	w.act = b
end
local function gridPaper(w: Win, s: any, i: number, id: string)
	local p, st = W.Posters[id], R.state(s, id)
	local tilt = ({ -1.6, 1.2, -0.8, 1.8, 1.4, -1.2, 1, -1.8 })[i]
	local home = UDim2.fromOffset(12 + ((i - 1) % 4) * 83 + PW / 2, 50 + math.floor((i - 1) / 4) * 135 + PH / 2)
	local b = UI.button(w.hold, "", function() if win == w then pick(id) end end, { Name = "Poster_" .. id, Size = UDim2.fromOffset(PW, PH), AnchorPoint = Vector2.new(0.5, 0.5), Position = home, Rotation = tilt, BackgroundColor3 = if st == "locked" then Paper.BACK else Paper.CREAM, ZIndex = 3 })
	b:SetAttribute("Tilt", tilt)
	w.btns[id] = b
	pin(b, UDim.new(0.5, 0))
	if st == "locked" then
		text(b, "?", 0, 24, PW, 52, 44, Paper.FADE, { Font = Paper.SERIF, TextXAlignment = MID })
		Icons.put(b, "brasa", 18, UDim2.fromOffset(PW / 2 - 9, 88), 5, Paper.FADE)
	else
		local face = UI.frame(b, { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(8, 12), BackgroundColor3 = if id == "escuro" then Color3.fromRGB(54, 44, 76) else Color3.fromRGB(206, 184, 140), ZIndex = 4 })
		Paper.portrait(face, id, looks(), false, 5)
		text(b, Text.pick(p.name), 3, 77, PW - 6, 46, 11, Paper.INK, { Font = T.fontBold, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Center })
		if st == "done" then Paper.stamp(b, 74, 19, UDim2.fromOffset(PW / 2, 58), 9) end
	end
	-- os papéis caem no lugar um atrás do outro
	if Sense.less() then return end
	b.Visible = false
	task.delay(0.03 * i, function()
		if win ~= w then return end
		UI.enter(b, UDim2.fromOffset(0, -26), nil, 0.2, home)
	end)
end
function M.open(sel: string?)
	UI.clearToasts() -- "chegaram cartazes" ficava em cima do título
	local s = Data.slot()
	if win or not s or not isOn() or busy() then return end
	local g = UI.gui("WantedBoard", 45)
	UI.scaleToFit(g, 820, 400)
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(g, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.25, { BackgroundTransparency = 0.35 })
	local hold = UI.panel(g, { Name = "Board", Size = UDim2.fromOffset(596, 326), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(104, 70, 44), Active = true, ZIndex = 2 })
	UI.tint(hold, Color3.fromRGB(66, 42, 28))
	for i = 1, 3 do UI.frame(hold, { Size = UDim2.new(1, -8, 0, 2), Position = UDim2.fromOffset(4, i * 81), BackgroundColor3 = Color3.fromRGB(82, 54, 34), ZIndex = 2 }) end
	local w: Win = { gui = g, hold = hold, page = nil, sel = "", btns = {}, act = nil, dusk = nil }
	win = w
	-- em tela estreita os botões do Roblox moram em cima deste canto: o título anda para a direita
	local tx = math.clamp(UI.topbar(g) + 8 - (UI.view(g).X - 596) / 2, 16, 178)
	text(hold, Text.pick(B.Title), tx, 10, 170, 30, 24, Color3.fromRGB(255, 226, 150), { Font = Paper.SERIF, TextWrapped = false, TextStrokeTransparency = 0.5 })
	local n = R.count(s)
	local counted = text(hold, Text.pick(B.Count):format(n, #W.Order), 400, 16, 138, 20, 15, Paper.CREAM, { Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	local close = UI.button(hold, "X", function() shut() end, { Name = "Close", TextSize = 18, TextColor3 = Paper.CREAM, Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(548, 3), BackgroundColor3 = Color3.fromRGB(82, 54, 34), ZIndex = 4 })
	Input.backs(close, function() shut() end)
	-- os Recados do Seu Bento moram no mesmo mural (Lib/PathScreen)
	if Flags.isOn("Renown") and Flags.isOn("Notes") and RR.rank(s) >= Renown.NotesRank then
		local open = #Notes.open(s)
		local more = UI.button(hold, Text.pick(Renown.Text.tabNotes) .. (if open > 0 then " " .. open else ""), function() shut() PathScreen.open("notes") end, { Name = "Notes", TextSize = 14, TextColor3 = Paper.CREAM, Size = UDim2.fromOffset(104, 44), Position = UDim2.fromOffset(438, 3), BackgroundColor3 = Color3.fromRGB(128, 80, 40), ZIndex = 4 })
		UI.gold(more, open > 0)
		counted.Position, counted.Size, counted.TextSize = UDim2.fromOffset(300, 28), UDim2.fromOffset(132, 16), 12
	end
	local first: string? = nil
	for i, id in W.Order do
		gridPaper(w, s, i, id)
		if not first and R.state(s, id) == "open" then first = id end
	end
	pick(sel or track or first or W.Order[1], true)
	if w.act then w.act:SetAttribute("PadFirst", true) end
	UI.enter(hold, UDim2.fromOffset(0, 40), "open")
	Pavio.say("mural")
end

-- ===== os papéis no quadro da vila =====
type Pinned = { part: Part, home: CFrame, seed: number }
local boardFace: BasePart? = nil
local pinned: { Pinned } = {}
local pinKey = ""
local pinHad: { [string]: string } = {}
local folder: Folder
local function unpin() for _, q in pinned do q.part:Destroy() end table.clear(pinned) end
local function stateKey(s: any): string
	local l = { s.id or "", Text.lang }
	for _, id in W.Order do table.insert(l, R.state(s, id)) end
	if Flags.isOn("Renown") then table.insert(l, tostring(RR.rank(s))) table.insert(l, tostring(#Notes.open(s))) end
	return table.concat(l, "/")
end
-- um papel preso: peça só desta tela, com o desenho por cima
local function paper(at: CFrame, w: number, h: number, color: Color3, seed: number): SurfaceGui
	local part = Instance.new("Part")
	part.Name = "RenownPaper" part.Anchored = true part.CanCollide = false part.CanQuery = false part.CanTouch = false part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic part.Color = color part.Size = Vector3.new(w, h, 0.04)
	part.CFrame = at * CFrame.new(0, -h / 2, 0)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 40 g.MaxDistance = B.Draw g.LightInfluence = 0.35 g.Parent = part
	part.Parent = folder
	table.insert(pinned, { part = part, home = at, seed = seed })
	return g
end
-- os recados abertos no poste da esquerda; de "Um Nome" em diante o cartaz com a cara da pessoa; de "Assunto da Praça", o estandarte dela
local function pinMine(face: BasePart, s: any)
	if not Flags.isOn("Renown") then return end
	local rank = RR.rank(s)
	local front = face.Size.Z / 2 + 0.35
	if Flags.isOn("Notes") and rank >= Renown.NotesRank then
		for i = 1, math.min(3, #Notes.open(s)) do
			local g = paper(face.CFrame * CFrame.new(-5, 2.3 - i * 1.35 + 1.1, front) * CFrame.Angles(0, 0, math.rad(({ 5, -4, 3 })[i])), 0.95, 1.1, Color3.fromRGB(252, 226, 140), 20 + i)
			for k = 0, 2 do UI.frame(g, { Size = UDim2.fromScale(if k == 2 then 0.46 else 0.72, 0.07), Position = UDim2.fromScale(0.14, 0.32 + k * 0.18), BackgroundColor3 = Paper.FADE }) end
			pin(g, UDim.new(0.5, 0))
		end
	end
	if rank >= 3 then
		local g = paper(face.CFrame * CFrame.new(5.75, 0.75, front) * CFrame.Angles(0, 0, math.rad(-3)), 1.75, 2.3, Paper.CREAM, 31)
		UI.label(g, Text.pick(RR.name(rank)):upper(), { Own = true, Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.05), Font = T.fontBold, TextScaled = true, TextColor3 = Paper.RED, TextXAlignment = MID, Name = "Rank" })
		local pic = UI.frame(g, { Size = UDim2.fromScale(0.72, 0.6), Position = UDim2.fromScale(0.14, 0.3), BackgroundColor3 = Color3.fromRGB(214, 194, 150) })
		Paper.portrait(pic, "voce", looks(), true, 3)
		pin(g, UDim.new(0.5, 0))
	end
	if rank >= 4 then
		local g = paper(face.CFrame * CFrame.new(5.7, 3.35, front + 0.05), 1.1, 1.2, Color3.fromRGB(176, 58, 66), 44)
		UI.frame(g, { Size = UDim2.fromScale(1, 0.08), BackgroundColor3 = Color3.fromRGB(255, 206, 90) })
		UI.frame(g, { Size = UDim2.fromScale(1, 0.08), Position = UDim2.fromScale(0, 0.86), BackgroundColor3 = Color3.fromRGB(255, 206, 90) })
		Icons.put(g, "star", 28, UDim2.new(0.5, -14, 0.5, -14), 3, Color3.fromRGB(255, 226, 150))
	end
end
local function pinAll(face: BasePart, s: any)
	unpin()
	pinMine(face, s)
	for i, id in W.Order do
		local st = R.state(s, id)
		if st == "locked" then continue end
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local part = Instance.new("Part")
		part.Name = "WantedPaper" part.Anchored = true part.CanCollide = false part.CanQuery = false part.CanTouch = false part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic part.Color = Paper.CREAM part.Size = Vector3.new(1.75, 2.25, 0.04)
		-- a dobradiça é o prego, no alto do papel: o vento levanta a barra
		local home = face.CFrame * CFrame.new(-3.3 + col * 2.2, 2.42 - row * 2.45, face.Size.Z / 2 + 0.05) * CFrame.Angles(0, 0, math.rad(({ 3, -2, 1.5, -3, -2.5, 2, -1.5, 3 })[i]))
		part.CFrame = home * CFrame.new(0, -part.Size.Y / 2, 0)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 40 g.MaxDistance = B.Draw g.LightInfluence = 0.35 g.Parent = part
		UI.label(g, Text.pick(B.Head), { Own = true, Size = UDim2.fromScale(0.86, 0.15), Position = UDim2.fromScale(0.07, 0.04), Font = T.fontBold, TextScaled = true, TextWrapped = false, TextColor3 = Paper.RED, TextXAlignment = MID })
		local pic = UI.frame(g, { Size = UDim2.fromScale(0.72, 0.56), Position = UDim2.fromScale(0.14, 0.2), BackgroundColor3 = Color3.fromRGB(214, 194, 150) })
		Paper.portrait(pic, id, looks(), true, 3)
		for k = 0, 1 do UI.frame(g, { Size = UDim2.fromScale(if k == 0 then 0.74 else 0.5, 0.045), Position = UDim2.fromScale(0.13, 0.81 + k * 0.085), BackgroundColor3 = Paper.FADE }) end
		if st == "done" then Paper.stamp(g, 68, 17, UDim2.fromScale(0.5, 0.52), 8) end
		pin(g, UDim.new(0.5, 0))
		part.Parent = folder
		table.insert(pinned, { part = part, home = home, seed = i * 1.7 })
		-- chegou agora, com a pessoa olhando: o papel cresce no lugar com uma martelada
		if next(pinHad) ~= nil and pinHad[id] ~= st then
			local full = part.Size
			part.Size = full * 1.5
			UI.tween(part, 0.2, { Size = full }, Enum.EasingStyle.Back)
			if steps(face.Position) < 45 and not busy() then Sfx.play("anvil", 0.05, 1.6, 1.4) end
		end
	end
	table.clear(pinHad)
	for _, id in W.Order do pinHad[id] = R.state(s, id) end
end
local function tendBoard()
	local face, s = boardFace, Data.slot()
	if not face or not face.Parent then if #pinned > 0 then unpin() pinKey = "" end return end
	local pp = face:FindFirstChildOfClass("ProximityPrompt")
	if pp and pp.Enabled ~= isOn() then pp.Enabled = isOn() end
	if not s or not isOn() or steps(face.Position) > B.Draw then if #pinned > 0 then unpin() end pinKey = "" return end
	local key = stateKey(s)
	if key == pinKey then return end
	if pinKey == "" or pinKey:sub(1, #tostring(s.id or "") + 1) ~= tostring(s.id or "") .. "/" then table.clear(pinHad) end -- outra aventura: sem festa
	pinKey = key
	pinAll(face, s)
	local sign = face.Parent
	if sign then for _, l in sign:GetDescendants() do if l:IsA("TextLabel") and l:GetAttribute("Wanted") then l.Text = Text.pick(B.Title) end end end
end
local function wind(now: number)
	local face = boardFace
	if not face or #pinned == 0 or Sense.less() or steps(face.Position) > 55 then return end
	local k = if RS:GetAttribute("Weather") == "Storm" then 2.4 else 1
	for _, q in pinned do
		-- rajadas: quase parado, e de vez em quando a barra levanta
		local gust = math.max(0, math.sin(now * 0.7 + q.seed * 0.3)) ^ 3
		local lift = (0.03 + gust * 0.24 + math.sin(now * 5 + q.seed) * 0.05 * (0.3 + gust)) * k
		q.part.CFrame = q.home * CFrame.Angles(-math.clamp(lift, 0, 0.8), 0, math.sin(now * 1.9 + q.seed) * 0.018 * k) * CFrame.new(0, -q.part.Size.Y / 2, 0)
	end
end

-- ===== a plaquinha "Procurar", igual à dos Acontecimentos (e some enquanto há um) =====
type Plate = { f: Frame, name: TextLabel, sub: TextLabel, bar: Frame, aim: (Vector3, Vector3) -> (), of: string, up: boolean, from: number }
local plate: Plate? = nil
local AWAY, NAME_W = UDim2.fromOffset(-215, 0), 126
local function getPlate(): Plate?
	local host, arrow = Hud.below, Hud.arrow
	if plate or not host or not arrow then return plate end
	local f = UI.panel(host, { Name = "WantedPlate", Size = UDim2.fromOffset(196, 50), BackgroundTransparency = 0.1, Visible = false })
	UI.tint(f, T.accent)
	local _, aim = arrow(f, 28, UDim2.fromOffset(6, 9))
	local name = UI.label(f, "", { Size = UDim2.fromOffset(NAME_W + 2, 18), Position = UDim2.fromOffset(62, 5), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	name:SetAttribute("TextOwn", true) -- a letra é medida aqui, como a do objetivo
	Icons.put(f, "lens", 15, UDim2.fromOffset(42, 6), 3)
	plate = {
		f = f, name = name, aim = aim, of = "", up = false, from = 1,
		sub = UI.label(f, "", { Size = UDim2.fromOffset(150, 16), Position = UDim2.fromOffset(42, 24), TextSize = 12, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd }),
		bar = UI.frame(f, { Name = "Way", Size = UDim2.fromOffset(0, 3), Position = UDim2.fromOffset(8, 42), BackgroundColor3 = T.accent, ZIndex = 3 }),
	}
	return plate
end
local function tendPlate()
	local id, s = track, Data.slot()
	if id and (not isOn() or not s or R.state(s, id) ~= "open") then track = nil id = nil end
	local p = getPlate()
	if not p then return end
	if not id or Happenings.now() ~= nil then
		if p.up then p.up = false UI.show(p.f, false, UDim2.new(), AWAY) end
		return
	end
	local w = W.Posters[id]
	local d = steps(w.pos)
	local name = Text.pick(w.name)
	local key = name .. UI.textScale
	if p.of ~= key then
		p.of, p.from = key, math.max(d, 1)
		local px = math.floor(13 * UI.textScale + 0.5)
		while px > 11 and TextService:GetTextSize(name, px, T.fontBold, Vector2.new(4000, 40)).X > NAME_W do px -= 1 end
		p.name.TextSize = px
		p.name.Text = name
	end
	local mins, rest = dusk(w), math.ceil((restTill[id] or 0) - os.clock())
	p.sub.Text = if mins > 0 then Text.pick(B.Dusk):format(mins) elseif rest > 0 then Text.pick(B.Rest):format(rest) elseif d < 9 then Text.pick(B.Here) else Text.pick(B.Steps):format(math.floor(d + 0.5))
	p.sub.TextColor3 = if mins > 0 or rest > 0 then T.dim else T.text
	p.from = math.max(p.from, d)
	p.bar.Size = UDim2.fromOffset(math.floor(180 * math.clamp(1 - d / p.from, 0, 1)), 3) -- a barra enche conforme a pessoa chega
	if not p.up then p.up = true UI.show(p.f, true, UDim2.new(), AWAY) end
end

-- ===== capturado: o carimbo bate no papel =====
local got: { any } = {}
local held = 0 -- o prazo que esta tela pôs em HapEnd, para a janela de Lembrança esperar
local moment: ScreenGui? = nil
local LAST = 2.75
local function endMoment(g: ScreenGui)
	if moment ~= g then return end
	moment = nil
	lp:SetAttribute("Dialog", nil)
	held = os.clock() + 0.6
	lp:SetAttribute("HapEnd", held)
	g:Destroy()
end
local function celebrate(e: any)
	local w = W.Posters[e.id]
	local calm = Sense.less()
	local g = UI.gui("WantedGot", 46)
	moment = g
	UI.scaleToFit(g, 820, 400)
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(g, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.2, { BackgroundTransparency = 0.4 })
	local hold = UI.frame(g, { Name = "Hold", Size = UDim2.fromOffset(330, 330), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
	local home = UDim2.fromOffset(165, 124)
	local paper = UI.frame(hold, { Name = "Paper", Size = UDim2.fromOffset(196, 228), AnchorPoint = Vector2.new(0.5, 0.5), Position = home, BackgroundColor3 = Paper.CREAM, ZIndex = 3 })
	UI.px(paper, Paper.FADE, 2, 4)
	pin(paper, UDim.new(0.5, 0))
	text(paper, Text.pick(B.Head), 0, 12, 196, 26, 22, Paper.RED, { Font = Paper.SERIF, TextXAlignment = MID, TextWrapped = false })
	local face = UI.frame(paper, { Size = UDim2.fromOffset(124, 124), Position = UDim2.fromOffset(36, 44), BackgroundColor3 = if e.id == "escuro" then Color3.fromRGB(54, 44, 76) else Color3.fromRGB(206, 184, 140), ZIndex = 4 })
	Paper.portrait(face, e.id, looks(), false, 5)
	text(paper, Text.pick(w.name), 6, 174, 184, 48, 17, Paper.INK, { Font = Paper.SERIF, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Center })
	local pop = UI.new("UIScale", paper, { Scale = 1 }) :: UIScale
	if not calm then
		paper.Position, paper.Rotation = home - UDim2.fromOffset(0, 300), -9
		UI.tween(paper, 0.28, { Position = home, Rotation = 0 }, Enum.EasingStyle.Back)
	end
	Sfx.play("page", 0.02, 3, 0.8)
	local function at(secs: number, fn: () -> ()) task.delay(secs, function() if moment == g then fn() end end) end
	at(0.5, function()
		local st = Paper.stamp(paper, 178, 44, UDim2.fromOffset(98, 112), 9)
		local k = UI.new("UIScale", st, { Scale = if calm then 1 else 2.8 }) :: UIScale
		if not calm then UI.tween(k, 0.1, { Scale = 1 }, Enum.EasingStyle.Quad) end
	end)
	-- bateu: som seco, o papel afunda e treme uma vez
	at(0.6, function()
		Sfx.play("anvil", 0.02, 3, 0.8) Sfx.play("hit", 0.02, 0.8, 0.7)
		if calm then return end
		pop.Scale = 0.92
		UI.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		paper.Rotation = 3
		UI.tween(paper, 0.3, { Rotation = -1.5 }, Enum.EasingStyle.Back)
		if Data.settings().reducedFlash == true then return end
		for i = 1, 12 do
			local a = i / 12 * math.pi * 2
			local f = UI.frame(hold, { Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = home, BackgroundColor3 = if i % 2 == 0 then Paper.RED else T.accent, ZIndex = 2 })
			UI.tween(f, 0.5, { Position = home + UDim2.fromOffset(math.cos(a) * 160, math.sin(a) * 140), BackgroundTransparency = 1 })
		end
	end)
	at(0.95, function()
		Sfx.play("good", 0.02, 0.8)
		local l = text(hold, (if (e.xp or 0) > 0 then Text.pick(B.Prize):format(e.gold, e.seals, e.xp) else Text.pick(B.PrizeTop):format(e.gold, e.seals)), 0, 250, 330, 24, 18, T.accent, { Font = T.fontBold, TextXAlignment = MID, TextWrapped = false, TextStrokeTransparency = 0.3 })
		UI.enter(l, UDim2.fromOffset(0, 14))
	end)
	at(1.3, function()
		Sfx.play("reveal", 0.02, 0.6, 1.2)
		local l = text(hold, Text.pick(B.NewTitle):format(titleOf(e.id)), 0, 276, 330, 40, 16, T.text, { Font = T.fontBold, TextXAlignment = MID, TextStrokeTransparency = 0.3 })
		UI.enter(l, UDim2.fromOffset(0, 14))
	end)
	at(LAST - 0.2, function() UI.leave(hold, -30) hold.Visible = false UI.tween(veil, 0.18, { BackgroundTransparency = 1 }) end)
	at(LAST, function() endMoment(g) end)
	task.delay(LAST + 0.9, function()
		if e.n == #W.Order then UI.toast(Text.pick(B.All), T.accent, 4) end
		Pavio.say("wanted_got")
	end)
	veil.InputBegan:Connect(function(i: InputObject) -- com pressa: um toque depois do carimbo
		if moment == g and paper:FindFirstChild("Stamp") and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then endMoment(g) end
	end)
end
local function tendGot()
	if #got == 0 or moment then return end
	local now, mark = os.clock(), tonumber(lp:GetAttribute("HapEnd")) or 0
	if mark ~= held and mark > now then return end -- outro fim está na tela: espera a vez
	held = now + 30
	lp:SetAttribute("HapEnd", held)
	if busy() then return end
	celebrate(table.remove(got, 1))
end

-- ===== cartaz novo quando uma chama acende =====
local seen, seenSlot = -1, nil :: any
local news = 0
local function flame(n: number)
	local s = Data.slot()
	local id = s and s.id
	if id ~= seenSlot or seen < 0 then seenSlot, seen = id, n return end
	if n > seen then for i = seen + 1, n do news += R.arrive(i) end end
	seen = n
end
local function tendNews()
	if news == 0 or not isOn() or busy() or moment or #got > 0 or (tonumber(lp:GetAttribute("HapEnd")) or 0) > os.clock() or lp:GetAttribute("Naming") then return end
	local n = news
	news = 0
	Sfx.play("page", 0.03, 2.5) Sfx.play("reveal", 0.02, 0.5, 0.9)
	UI.toast(if n == 1 then Text.pick(B.New.one) else Text.pick(B.New.many):format(n), T.accent, 4)
	task.delay(1, function() Pavio.say("wanted_new") end)
end

-- para os testes
function M.window(): any return win end
function M.tracking(): string? return track end
function M.track(id: string?) track = id end
function M.moment(): any return moment end
function M.pinned(): { Pinned } return pinned end
M.close = shut

function M.start()
	folder = Instance.new("Folder") folder.Name = "WantedPapers" folder.Parent = workspace
	local function found(i: Instance)
		if not i:IsA("BasePart") then return end
		boardFace, pinKey = i, ""
		task.defer(function()
			local pp = i:FindFirstChildOfClass("ProximityPrompt") or i:WaitForChild("ProximityPrompt", 10) :: ProximityPrompt?
			if pp and pp:IsA("ProximityPrompt") and not pp:GetAttribute("Bound") then pp:SetAttribute("Bound", true) pp.Triggered:Connect(function() M.open() end) end
		end)
	end
	CollectionService:GetInstanceAddedSignal("WantedBoard"):Connect(found)
	CollectionService:GetInstanceRemovedSignal("WantedBoard"):Connect(function(i) if i == boardFace then boardFace = nil end end)
	for _, i in CollectionService:GetTagged("WantedBoard") do found(i) end
	Lume.onChange(flame)
	lp:GetAttributeChangedSignal("InBattle"):Connect(function()
		if not lp:GetAttribute("InBattle") then return end
		if win then shut(true) end
		if moment then endMoment(moment) end
	end)
	Net.on("Wanted", function(d)
		if type(d) ~= "table" then return end
		local w = if type(d.id) == "string" then W.Posters[d.id] else nil
		if d.s == "got" and w then table.insert(got, d) tendGot()
		elseif d.s == "rest" and w then
			restTill[d.id] = os.clock() + (tonumber(d.secs) or 60)
			if d.how == "Defeat" then return end
			task.spawn(function()
				local till = os.clock() + 20
				while busy() and os.clock() < till do task.wait(0.25) end
				UI.toast(Text.pick(if d.how == "Escaped" then B.Gone else B.Fled):format(Text.pick(w.name)), T.dim, 3)
			end)
		elseif d.s == "no" then
			UI.toast(Text.pick(B.No[d.why] or B.No.fail), T.bad)
			Sfx.play("bad", 0.02, 0.5)
			local v = win
			if v then pick(v.sel, true) end
		end
	end)
	task.spawn(function()
		local last: any = nil
		while true do
			task.wait(0.25)
			local s = Data.slot()
			if s and s.id ~= last then last = s.id track = nil table.clear(restTill) table.clear(got) news = 0 end -- cada aventura procura os seus
			if win and (steps(B.Pos) > B.Far or not isOn() or lp:GetAttribute("Cinema") ~= nil) then shut() end
			tendBoard() tendPlate() tendGot() tendNews()
		end
	end)
	RunService.RenderStepped:Connect(function()
		wind(os.clock())
		local p, id, me = plate, track, rootPos()
		if p and p.up and id and me then p.aim(me, W.Posters[id].pos) end
	end)
end
return M
