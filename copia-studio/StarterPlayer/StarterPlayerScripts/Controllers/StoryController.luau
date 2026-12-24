--!strict
-- Diálogo com NPCs, narrador, pistas, rolagem de d20 e sprites dos NPCs.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Animator = require(Lib.SpriteAnimator)
local Die = require(Lib.Die)
local Icons = require(Lib.Icons)
local CardReveal = require(Lib.CardReveal)
local HD = require(script.Parent.HD2D)
local WorldCamera = require(script.Parent.WorldCamera)
local Consequences = require(script.Parent.Consequences)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local Text = require(RS.Shared.Configs.Text)
local Data = require(script.Parent.DataController)
local T = UI.T
local lp = Players.LocalPlayer
local C = {}
local gui: ScreenGui
local dlg: Frame
local dText: TextLabel
local dOpts: ScrollingFrame
local dName: TextLabel
local dFace: Frame
local dHearts: Frame
local nar: TextLabel
local dTitle: TextLabel
local band: Frame
local nTitle: TextLabel
local curNpc = ""
local faceNpc = ""
-- quem está em cena: a peça do servidor manda na posição
local npcs: { [string]: { spot: BasePart, view: Part, an: any, look: number, near: boolean, mark: TextLabel } } = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- Narrador: uma frase de cada vez, com o tempo de leitura dela; as outras esperam na fila.
-- No meio da conversa ele também espera: a faixa taparia o rosto de quem fala.
local lines: { { text: string, title: string? } } = {}
local telling = false
local rolling = false -- o dado está na tela
local hush = 0
-- o que ficou velho sai da fila e da tela
local function quiet() table.clear(lines) hush += 1 end
local function narrate(text: string, title: string?)
	if #lines >= 4 then table.remove(lines, 1) end
	table.insert(lines, { text = text, title = title })
	if telling then return end
	telling = true
	lp:SetAttribute("Telling", true)
	task.spawn(function()
		while #lines > 0 do
			while dlg.Visible or rolling or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Arena") ~= nil do task.wait(0.15) end
			local l = table.remove(lines, 1) :: any
			if not l then break end
			local mine = hush
			local top = if l.title then 18 else 0
			nTitle.Text = l.title or ""
			nar.Text = l.text
			nar.Position = UDim2.new(0.5, -280, 0, 60 + top)
			band.Size = UDim2.fromOffset(640, 56 + top)
			nar.Visible, nTitle.Visible, band.Visible = true, l.title ~= nil, true
			nar.TextTransparency, nTitle.TextTransparency, band.BackgroundTransparency = 1, 1, 1
			UI.tween(band, 0.25, { BackgroundTransparency = 0.3 })
			UI.tween(nTitle, 0.25, { TextTransparency = 0 })
			UI.tween(nar, 0.35, { TextTransparency = 0 })
			local t = os.clock() + math.max(2.6, 1.4 + (utf8.len(l.text) or #l.text) * 0.05)
			while os.clock() < t and mine == hush and not dlg.Visible and lp:GetAttribute("Arena") == nil do task.wait(0.1) end
			UI.tween(nar, 0.25, { TextTransparency = 1 })
			UI.tween(nTitle, 0.25, { TextTransparency = 1 })
			UI.tween(band, 0.25, { BackgroundTransparency = 1 })
			task.wait(0.27)
			nar.Visible, nTitle.Visible, band.Visible = false, false, false
		end
		telling = false
		lp:SetAttribute("Telling", nil)
	end)
end

-- na conversa a câmera enquadra os dois acima do painel
local function frameTalk(npc: string, height: number)
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local e = npcs[npc]
	local sc = gui:FindFirstChildOfClass("UIScale")
	if not root or not e or (workspace.CurrentCamera.CameraType ~= Enum.CameraType.Custom and not WorldCamera.filming()) then return end
	local free = 1 - (height + 8) * (if sc then sc.Scale else 1) / workspace.CurrentCamera.ViewportSize.Y
	WorldCamera.talk(root, e.spot, math.clamp(free, 0.35, 0.8))
	local rig = HD.rig(lp)
	if rig then task.delay(0.45, function() rig.anim:setMirror((e.spot.Position - root.Position):Dot(workspace.CurrentCamera.CFrame.RightVector) < 0) end) end
end
-- hold: o painel some mas a câmera fica nos dois (o dado está rolando)
local holding = 0
local function closeDialog(hold: boolean?)
	if dlg.Visible then
		holding += 1
		local my = holding
		if hold then task.delay(7, function() if my == holding then WorldCamera.back() end end) else WorldCamera.back() end
	end
	if dlg.Visible then UI.leave(dlg, 24) Sfx.play("close") end
	dlg.Visible = false curNpc = "" lp:SetAttribute("Dialog", nil)
end
-- fala letra por letra, com uma voz para cada um; tocar no texto mostra tudo de uma vez
local VOICE: { [string]: number } = { mara = 1.25, tito = 1.7, brasa = 0.8 }
local typing = 0
local function typeOut(text: string, npc: string)
	typing += 1
	local my = typing
	dText.Text = text
	dText.MaxVisibleGraphemes = 0
	task.spawn(function()
		local n = utf8.len(text) or #text
		local i = 0
		while i < n do
			if my ~= typing or not dlg.Visible then return end
			if dText.MaxVisibleGraphemes == -1 then return end
			i = math.min(n, i + 2)
			dText.MaxVisibleGraphemes = i
			if i % 4 == 0 then Sfx.play("talk", 0.12, 1, VOICE[npc] or 1) end
			task.wait(0.035)
		end
		dText.MaxVisibleGraphemes = -1
	end)
end
local function showView(v: any)
	local fresh = not dlg.Visible or curNpc ~= v.npc
	curNpc = v.npc
	dlg.Visible = true
	dName.Text = v.name
	dHearts:ClearAllChildren()
	local n = math.max(#Story.FriendLevels, v.friend)
	for i = 1, n do Icons.put(dHearts, if i <= v.friend then "heart" else "heartoff", 18, UDim2.new(0.5, (i - 1 - n / 2) * 22 + 2, 0, 0), 2) end
	lp:SetAttribute("Dialog", true)
	-- nome do contrato em cima da fala; o painel tem a altura das opções
	local top = if v.title then 26 else 0
	dTitle.Visible = v.title ~= nil
	dTitle.Text = (v.title or "") .. (if v.note then "   ·   " .. v.note else "")
	dText.Position = UDim2.fromOffset(150, 10 + top)
	local head = 10 + top + 46
	local h = math.clamp(head + #v.options * 49 + 8, 190, 250)
	if not fresh then h = math.max(h, dlg.Size.Y.Offset) end -- o painel não encolhe no meio da conversa: os botões ficam no lugar
	dOpts.Position = UDim2.fromOffset(148, head)
	dOpts.Size = UDim2.new(1, -154, 1, -head - 4)
	dlg.Size = UDim2.fromOffset(580, h)
	typeOut(v.text, v.npc)
	-- rosto do NPC ao lado da fala
	if faceNpc ~= v.npc then
		faceNpc = v.npc
		dFace:ClearAllChildren()
		UI.px(dFace, T.line)
		local h = UI.frame(dFace, { Size = UDim2.fromOffset(124, 124), Position = UDim2.new(0.5, -62, 0, 6), BackgroundTransparency = 1 })
		C.face = Animator.new(h, { kind = "trainer", appearance = Story.Npcs[v.npc].app }):track()
	end
	if C.face then C.face:play("talk") end
	for _, c in dOpts:GetChildren() do if c:IsA("GuiButton") then c:Destroy() end end
	dOpts.CanvasPosition = Vector2.zero
	for i, o in v.options do
		local head, sub = string.match(o.label, "^(.-)\n(.*)$")
		local b = UI.button(dOpts, if sub then "" else o.label, function()
			if o.id == "close" then return closeDialog() end
			if o.id:sub(1, 4) == "end_" then closeDialog(o.id == "end_talk") end
			Net.fire("StoryChoose", { npc = v.npc, opt = o.id })
		end, { Size = UDim2.new(1, -8, 0, 44), TextSize = 14, LayoutOrder = i })
		if sub then
			UI.label(b, head, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 3), TextSize = 14, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
			UI.label(b, sub, { Size = UDim2.new(1, -16, 0, 17), Position = UDim2.fromOffset(8, 23), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	if fresh then
		frameTalk(v.npc, h)
		dlg.Position = UDim2.new(0.5, 0, 1, 16)
		Sfx.play("open")
		UI.tween(dlg, 0.2, { Position = UDim2.new(0.5, 0, 1, -8) })
	end
end

-- o contrato acabou: a câmera vai até a marca que ele deixou no mapa enquanto o narrador conta o que mudou
local function epilogue(d: any)
	holding += 1
	local t = os.clock()
	while os.clock() - t < 45 and (lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("MenuOpen") or dlg.Visible) do task.wait(0.2) end
	while rolling do task.wait(0.1) end
	quiet()
	Sfx.play("good")
	local spot = Consequences.spots[d.id]
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if spot and root and (root.Position - spot[1]).Magnitude < 130 then
		WorldCamera.show(spot[1], spot[2])
		narrate(d.text, d.title)
		task.wait(5.2)
		if not dlg.Visible then WorldCamera.back() end
	else narrate(d.text, d.title) end
end

-- carta de presente: espera a conversa, a luta e a cena de final acabarem, e abre uma de cada vez
local gifts: { any } = {}
local opening = false
local function openGifts()
	if opening then return end
	opening = true
	local function calm(): boolean
		return dlg.Visible or rolling or telling or WorldCamera.filming() or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("MenuOpen") ~= nil
	end
	task.wait(1)
	while #gifts > 0 do
		while calm() do task.wait(0.2) end
		local g = table.remove(gifts, 1) :: any
		local s = Data.slot()
		local open = true
		lp:SetAttribute("Dialog", true)
		local f = CardReveal.show(gui, { species = g.species, sync = g.sync, shiny = g.shiny, title = g.from, calm = s ~= nil and Data.settings ~= nil and Data.settings().reducedFlash, fresh = s ~= nil and (s.album.captured[g.species] or 1) <= 1 }, function() open = false end)
		while open and f.Parent and lp:GetAttribute("InBattle") == nil do task.wait(0.1) end
		f:Destroy()
		lp:SetAttribute("Dialog", nil)
		task.wait(0.3)
	end
	opening = false
end

local function attachNpc(spot: BasePart)
	local id = spot:GetAttribute("NpcId") :: string
	local n = Story.Npcs[id]
	if not n or npcs[id] then return end
	local view = Instance.new("Part") view.Name = "Npc_" .. id view.Anchored = true view.CanCollide = false view.CanQuery = false view.CanTouch = false view.Transparency = 1 view.Size = Vector3.one
	-- a peça do servidor fica meio stud acima do chão; o desenho tem 6,2 de altura e nasce no centro
	view.Position = spot.Position + Vector3.new(0, 2.5, 0) view.Parent = workspace
	local bb, an = Animator.billboard(view, { kind = "trainer", appearance = n.app }, 6.2, 0.1)
	bb.Parent = view
	local tag = UI.label(an.holder, n.name, { Size = UDim2.new(1.4, 0, 0.14, 0), Position = UDim2.new(-0.2, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
	local mark = UI.label(an.holder, "!", { Size = UDim2.fromScale(0.4, 0.3), Position = UDim2.fromScale(0.3, -0.47), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = Enum.Font.Arcade, TextColor3 = T.accent, TextStrokeTransparency = 0, TextStrokeColor3 = T.bg, Visible = false })
	npcs[id] = { spot = spot, view = view, an = an, look = os.clock() + math.random(4, 9), near = false, mark = mark, tag = tag }
	C.marks()
end
-- "!" quem tem contrato para você; "?" quem espera sua decisão
function C.marks()
	local s = Data.slot()
	for id, e in npcs do
		local txt = ""
		for _, cid in Story.Order do
			local ct = Story.Contracts[cid]
			if s and ct.npc == id then
				local st = s.contracts[cid]
				if (not st or st.state == "none") and s.trainer.level >= ct.level then txt = "!" elseif st and st.state == "ready" then txt = "?" end
			end
		end
		e.mark.Text = txt
		e.mark.Visible = txt ~= ""
	end
end
-- NPC vivo: anda quando a peça anda, olha para quem chega perto, conversa quando o diálogo está aberto
local function animateNpcs(dt: number)
	local cam = workspace.CurrentCamera
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for id, e in npcs do
		if not e.spot.Parent then continue end
		e.tag.Visible = lp:GetAttribute("Cinema") == nil
		local goal = e.spot.Position + Vector3.new(0, 2.5, 0)
		local cur = e.view.Position
		local nxt = cur:Lerp(goal, 1 - math.exp(-9 * dt))
		local vel = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z)
		if vel.Magnitude < 0.02 and math.abs(goal.Y - cur.Y) < 0.02 then nxt = goal end
		e.view.Position = nxt
		if e.mark.Visible then e.mark.Position = UDim2.fromScale(0.3, -0.47 + math.sin(os.clock() * 4) * 0.03) end
		local right = cam.CFrame.RightVector
		if vel.Magnitude > 0.15 then
			local d = vel.Unit:Dot(right)
			if math.abs(d) > 0.2 then e.an:setMirror(d < 0) end
			e.an.rate = math.clamp((goal - cur).Magnitude * 9 / 7, 0.6, 1.6)
			e.an:play("walk")
		else
			if e.an.pose == "walk" then e.an:play("idle") end
			local to = root and root.Position - nxt
			local near = to ~= nil and to.Magnitude < 14
			if near and to then
				local d = to:Dot(right)
				if math.abs(d) > 1 then e.an:setMirror(d < 0) end
				if not e.near and e.an.pose == "idle" then e.an:play("look") end -- percebeu você chegando
			end
			e.near = near
			if curNpc == id then if e.an.pose == "idle" then e.an:play("talk") end
			elseif e.an.pose == "talk" then e.an:play("idle")
			elseif os.clock() > e.look then e.look = os.clock() + math.random(6, 14) if e.an.pose == "idle" then e.an:play("look") end end
		end
	end
end

function C.start()
	gui = UI.gui("Story", 30)
	UI.scaleToFit(gui, 820, 400)
	dlg = UI.panel(gui, { Size = UDim2.fromOffset(580, 226), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Visible = false })
	dFace = UI.frame(dlg, { Size = UDim2.fromOffset(132, 136), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.bg })
	UI.px(dFace, T.line)
	dName = UI.label(dlg, "", { Size = UDim2.fromOffset(132, 20), Position = UDim2.fromOffset(8, 148), Font = T.fontPixel, TextColor3 = T.accent, TextSize = 13, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center })
	dHearts = UI.frame(dlg, { Size = UDim2.fromOffset(132, 18), Position = UDim2.fromOffset(8, 169), BackgroundTransparency = 1 })
	dTitle = UI.label(dlg, "", { Size = UDim2.new(1, -160, 0, 20), Position = UDim2.fromOffset(150, 9), TextSize = 14, Font = T.fontBold, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	dText = UI.label(dlg, "", { Size = UDim2.new(1, -164, 0, 44), Position = UDim2.fromOffset(150, 10), TextSize = 15, TextYAlignment = Enum.TextYAlignment.Top })
	dOpts = UI.new("ScrollingFrame", dlg, { Size = UDim2.new(1, -156, 1, -80), Position = UDim2.fromOffset(150, 74), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	UI.new("UIListLayout", dOpts, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", dOpts, { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }) -- senão a rolagem corta a borda dos botões
	band = UI.frame(gui, { Size = UDim2.fromOffset(640, 56), Position = UDim2.new(0.5, -320, 0, 56), BackgroundColor3 = T.bg, Visible = false })
	UI.new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) })
	nar = UI.label(gui, "", { Size = UDim2.fromOffset(560, 48), Position = UDim2.new(0.5, -280, 0, 60), Visible = false, Font = Enum.Font.Merriweather, TextSize = 16, TextColor3 = Color3.fromRGB(230, 220, 255), TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center })
	nTitle = UI.label(gui, "", { Size = UDim2.fromOffset(560, 18), Position = UDim2.new(0.5, -280, 0, 62), Visible = false, Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextStrokeTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center })
	Net.on("StoryView", showView)
	Input.onPressed("Cancel", function() if dlg.Visible then closeDialog() end end)
	Net.on("Narrator", function(d) narrate(d.text) end)
	Net.on("ClueFound", function(d) Sfx.play("reveal") narrate(d.text, ("%s %d/%d"):format(L("Pista", "Clue"), d.n, d.total)) end)
	Net.on("StoryDone", function(d) task.spawn(epilogue, d) end)
	Net.on("CardGift", function(d) table.insert(gifts, d) task.spawn(openGifts) end)
	Net.on("D20Roll", function(d)
		quiet()
		rolling = true
		task.delay(5, function() rolling = false end)
		Die.roll(gui, d.roll, d.need, d.ok, {
			need = L("Precisa de %d ou mais", "Needs %d or more"):format(d.need),
			good = L("%d! Deu certo!", "%d! It worked!"):format(d.roll),
			bad = L("%d. Não foi desta vez.", "%d. Not this time."):format(d.roll),
		})
		rolling = false
		if not d.ok then holding += 1 WorldCamera.back() end
	end)
	CollectionService:GetInstanceAddedSignal("NpcSpot"):Connect(function(i) if i:IsA("BasePart") then task.defer(attachNpc, i) end end)
	for _, i in CollectionService:GetTagged("NpcSpot") do if i:IsA("BasePart") then attachNpc(i) end end
	RunService.RenderStepped:Connect(animateNpcs)
	Data.onChange(C.marks)
	local tap = UI.new("TextButton", dlg, { Text = "", BackgroundTransparency = 1, Size = dText.Size, Position = dText.Position, ZIndex = 4, Selectable = false })
	tap.Activated:Connect(function() dText.MaxVisibleGraphemes = -1 end)
	-- fecha o diálogo ao se afastar ou entrar em luta
	task.spawn(function()
		while true do
			task.wait(0.5)
			if dlg.Visible then
				local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local e = npcs[curNpc]
				local np = e and e.spot.Position
				if lp:GetAttribute("InBattle") or not r or not np or (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(np.X, 0, np.Z)).Magnitude > 16 then closeDialog() end
			end
		end
	end)
end
return C
