--!strict
-- Painel do mundo: nível, XP e bolsa; o objetivo da vez com seta e distância; o nome do lugar ao entrar nele;
-- e as marcas no mundo ("!" em quem tem contrato, brilho nas pistas).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local Text = require(RS.Shared.Configs.Text)
local Story = require(RS.Shared.Configs.Story)
local W = require(RS.Shared.Configs.World)
local Enemies = require(RS.Shared.Configs.Enemies)
local Cards = require(RS.Shared.Configs.Cards)
local CM = require(RS.Shared.Logic.CombatMath)
local B = require(RS.Shared.Configs.BalanceConfig)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local T = UI.T
local lp = Players.LocalPlayer
local H = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local BOSSES = { "boss1", "boss2", "boss3" }

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function flat(a: Vector3, b: Vector3): number return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude end

-- o que fazer agora: (título, linha de baixo, ponto no mapa)
function H.goal(s: any, from: Vector3): (string?, string?, Vector3?)
	for _, want in { "hunt", "ready", "active" } do
		for _, cid in Story.Order do
			local ct, st = Story.Contracts[cid], s.contracts[cid]
			if st and (st.state == want or (want == "ready" and st.state == "rolling")) then
				local title = Text.pick(ct.title)
				if want == "hunt" then return title, L("Enfrente ", "Face ") .. Text.pick(Cards.Species[ct.target.species].name), ct.site end
				if want == "ready" then return title, L("Decida com ", "Decide with ") .. Story.Npcs[ct.npc].name, W.Npcs[ct.npc].pos end
				local n, best, bd = 0, nil :: Vector3?, math.huge
				for i, clue in ct.clues do
					if st.clues[tostring(i)] then n += 1
					else local d = flat(clue.pos, from) if d < bd then best, bd = clue.pos, d end end
				end
				return title, L("Pistas: ", "Clues: ") .. n .. "/" .. #ct.clues, best
			end
		end
	end
	for _, cid in Story.Order do
		local ct, st = Story.Contracts[cid], s.contracts[cid]
		if (not st or st.state == "none") and s.trainer.level >= ct.level then return L("Alguém precisa de você", "Someone needs you"), L("Fale com ", "Talk to ") .. Story.Npcs[ct.npc].name, W.Npcs[ct.npc].pos end
	end
	for _, b in BOSSES do
		if (s.stats.bossWins[b] or 0) < 1 then
			local def = Enemies.Bosses[b]
			local nm = Text.pick((def :: any).name or Cards.Species[def.species].name)
			local ok = Enemies.canFace(b, s.trainer.level, s.stats.bossWins)
			if ok then return nm, L("Desafie o chefe", "Challenge the boss"), W.Bosses[b].pos end
			return L("Fique mais forte", "Grow stronger"), ("%s  %d/%d"):format(L("Nível para ", "Level for ") .. nm, s.trainer.level, def.needLevel), nil
		end
	end
	return L("Memória do Dia", "Memory of the Day"), L("Veja na fogueira", "Check the campfire"), W.Fires.village.pos
end

local function place(p: Vector3): (string?, string?)
	for id, b in W.Bosses do if flat(p, b.pos) < 38 then return Text.pick(b.name), L("Território de chefe", "Boss territory") end end
	if flat(p, W.Village.center) < W.Village.radius then return Text.pick(W.Village.name), L("Aqui ninguém ataca você", "Nobody attacks you here") end
	local best, bk = nil :: any, 1
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z, k end end
	if best then return Text.pick(best.name), L("Criaturas nível ", "Creatures level ") .. best.level[1] .. " a " .. best.level[2] end
	return nil, nil
end

function H.start()
	-- a mochila, a lista e os gestos do Roblox não têm uso aqui e tapariam o botão Menu
	task.spawn(function()
		for _ = 1, 10 do
			local ok = pcall(function() for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do StarterGui:SetCoreGuiEnabled(t, false) end end)
			if ok then return end
			task.wait(0.5)
		end
	end)
	local gui = UI.gui("WorldHud", 5)
	UI.scaleToFit(gui, 820, 400)
	local col = UI.frame(gui, { Size = UDim2.fromOffset(196, 100), BackgroundTransparency = 1 })
	local function dock() local _, h = UI.topbar(gui) col.Position = UDim2.fromOffset(8, math.max(8, h + 2)) end
	dock()
	pcall(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(dock) end)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(dock) end)
	-- nível, XP e bolsa
	local st = UI.panel(col, { Size = UDim2.fromOffset(170, 44), BackgroundTransparency = 0.15 })
	local badge = UI.frame(st, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = T.accent })
	UI.px(badge, Color3.fromRGB(255, 232, 168))
	local lv = UI.label(badge, "1", { Size = UDim2.fromScale(1, 1), Font = T.fontPixel, TextSize = 13, TextColor3 = T.bg, TextXAlignment = Enum.TextXAlignment.Center })
	Icons.put(st, "coin", 15, UDim2.fromOffset(46, 6), 2)
	local bag = UI.label(st, "", { Size = UDim2.fromOffset(50, 18), Position = UDim2.fromOffset(65, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	Icons.put(st, "seal", 15, UDim2.fromOffset(118, 6), 2)
	local sealsL = UI.label(st, "", { Size = UDim2.fromOffset(30, 18), Position = UDim2.fromOffset(137, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	local xp = UI.bar(st, T.parry, { Position = UDim2.fromOffset(46, 26), Size = UDim2.fromOffset(116, 11) })
	-- objetivo
	local ob = UI.panel(col, { Size = UDim2.fromOffset(196, 44), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 0.15, Visible = false })
	local arrow = UI.frame(ob, { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(6, 8), BackgroundTransparency = 1 })
	-- seta em pixel, em oito direções: dois desenhos (reta e na diagonal) girados de 90 em 90 graus
	local straight, diagonal = Icons.put(arrow, "north", 28, UDim2.new()), Icons.put(arrow, "northeast", 28, UDim2.new())
	local ot = UI.label(ob, "", { Size = UDim2.fromOffset(152, 18), Position = UDim2.fromOffset(42, 4), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local os_ = UI.label(ob, "", { Size = UDim2.fromOffset(152, 16), Position = UDim2.fromOffset(42, 22), TextSize = 12, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	-- nome do lugar
	local zone = UI.frame(gui, { Size = UDim2.fromOffset(420, 64), Position = UDim2.new(0.5, -210, 0.17, 0), BackgroundTransparency = 0.35, BackgroundColor3 = T.bg, Visible = false })
	UI.new("UIGradient", zone, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) })
	local zn = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 36), Font = T.fontPixel, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5 })
	local line = UI.frame(zone, { Size = UDim2.fromOffset(0, 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 39), BackgroundColor3 = T.accent })
	local zs = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 44), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6 })
	local zoneToken = 0
	local function banner(name: string, sub: string)
		zoneToken += 1
		local my = zoneToken
		zn.Text, zs.Text = name, sub
		zone.Visible = true
		zone.BackgroundTransparency = 1
		UI.tween(zone, 0.35, { BackgroundTransparency = 0.35 })
		for _, l in { zn, zs } do l.TextTransparency = 1 l.TextStrokeTransparency = 1 UI.tween(l, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.5 }) end
		line.Size = UDim2.fromOffset(0, 2) line.BackgroundTransparency = 0
		UI.tween(line, 0.5, { Size = UDim2.fromOffset(260, 2) })
		Sfx.play("reveal", 0.02, 0.35, 0.7)
		task.delay(2.6, function()
			if my ~= zoneToken then return end
			for _, l in { zn, zs } do UI.tween(l, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
			UI.tween(line, 0.35, { BackgroundTransparency = 1 })
			UI.tween(zone, 0.35, { BackgroundTransparency = 1 })
			task.wait(0.35)
			if my == zoneToken then zone.Visible = false end
		end)
	end

	local goalPos: Vector3? = nil
	local lastGoal = ""
	local lastGold = nil :: number?
	local function refresh()
		local s = Data.slot()
		if not s then return end
		local tr = s.trainer
		lv.Text = tostring(tr.level)
		bag.Text = tostring(s.gold) sealsL.Text = tostring(s.seals)
		if tr.level >= B.Progression.MaxLevel then xp.set(1) else xp.set(tr.xp / CM.xpForLevel(tr.level)) end
		if lastGold and s.gold > lastGold then bag.TextColor3 = T.accent UI.tween(bag, 1.2, { TextColor3 = T.text }) end
		lastGold = s.gold
	end
	Data.onChange(refresh)

	-- marcas nas pistas abertas
	local marks: { [Instance]: { part: Part, dot: Frame, spark: number } } = {}
	local function clueMark(c: BasePart)
		local p = Instance.new("Part")
		p.Name = "ClueMark" p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one p.Position = c.Position + Vector3.new(0, 2, 0)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(2.4, 2.4) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.Adornee = p bb.Parent = p
		local dot = UI.frame(bb, { Size = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = T.trap })
		UI.frame(dot, { Size = UDim2.fromScale(0.6, 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1) })
		local l = Instance.new("PointLight") l.Color = T.trap l.Range = 10 l.Brightness = 1.6 l.Parent = p
		p.Parent = workspace
		marks[c] = { part = p, dot = dot, spark = 0 }
	end

	local lastPlace, placeAt = "", 0
	task.spawn(function()
		while true do
			task.wait(0.25)
			local s, p = Data.slot(), rootPos()
			local free = not Interact.blocked()
			-- no celular a faixa do narrador ocupa este canto: o painel dá a vez
			local telling = lp:GetAttribute("Telling") ~= nil
			local sc = gui:FindFirstChildOfClass("UIScale")
			local tight = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1) < 1060
			col.Visible = free and s ~= nil and not (telling and tight)
			if not free then zone.Visible = false end
			if not s or not p then continue end
			-- pistas
			for _, c in CollectionService:GetTagged("Clue") do
				local cs = s.contracts[c:GetAttribute("ContractId") :: string]
				local on = cs ~= nil and cs.state == "active" and not cs.clues[tostring(c:GetAttribute("ClueIndex"))]
				if on and not marks[c] and c:IsA("BasePart") then clueMark(c) end
				if not on and marks[c] then
					Fx.burst(marks[c].part.Position, T.trap, 14, 9, { up = true, life = 0.7 })
					marks[c].part:Destroy() marks[c] = nil
				end
			end
			for c, m in marks do if not c.Parent then m.part:Destroy() marks[c] = nil end end
			if not free then continue end
			-- objetivo
			local a, b, g = H.goal(s, p)
			ob.Visible = a ~= nil and s.tutorialDone == true
			goalPos = g
			arrow.Visible = g ~= nil
			ot.Text = a or ""
			os_.Text = (b or "") .. (if g then ("   %d m"):format(math.floor(flat(p, g) * 0.28 + 0.5)) else "")
			local key = (a or "") .. (b or "")
			if key ~= lastGoal then
				if lastGoal ~= "" and ob.Visible then
					UI.tint(ob, T.accent) UI.tint(ob, T.edge, 1.5)
					Sfx.play("reveal", 0.02, 0.4)
				end
				lastGoal = key
			end
			-- lugar: precisa ficar um instante nele para o nome aparecer
			local zname, zsub = place(p)
			if zname and zname ~= lastPlace then
				placeAt += 0.25
				if placeAt >= 0.75 and not telling then lastPlace = zname placeAt = 0 banner(zname, zsub or "") end
			else placeAt = 0 end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if ob.Visible and goalPos then
			local p = rootPos()
			local cam = workspace.CurrentCamera
			if p then
				local to = goalPos - p
				local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
				local fx = Vector3.new(look.X, 0, look.Z)
				if fx.Magnitude > 0.01 then
					local step = math.floor(math.deg(math.atan2(to:Dot(right), to:Dot(fx.Unit))) / 45 + 0.5) % 8
					straight.Visible, diagonal.Visible = step % 2 == 0, step % 2 == 1
					arrow.Rotation = math.floor(step / 2) * 90
				end
			end
		end
		for c, m in marks do
			m.part.Position = (c :: BasePart).Position + Vector3.new(0, 2 + math.sin(t * 2.4) * 0.35, 0)
			m.dot.Rotation = 45 + math.sin(t * 1.2) * 20
			if t > m.spark then m.spark = t + 1.1 if (workspace.CurrentCamera.CFrame.Position - m.part.Position).Magnitude < 90 then Fx.burst(m.part.Position, T.trap, 3, 4, { up = true, life = 0.8 }) end end
		end
	end)
end
return H
