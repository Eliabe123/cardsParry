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
local nar: TextLabel
local dice: TextLabel
local narToken = 0
local curNpc = ""
local faceNpc = ""
-- quem está em cena: a peça do servidor manda na posição
local npcs: { [string]: { spot: BasePart, view: Part, an: any, look: number, near: boolean, mark: TextLabel } } = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

local function narrate(text: string)
	narToken += 1
	local my = narToken
	nar.Text = text
	nar.Visible = true
	nar.TextTransparency = 1
	UI.tween(nar, 0.25, { TextTransparency = 0 })
	task.delay(math.max(4, 1.5 + #text * 0.045), function()
		if my ~= narToken then return end
		UI.tween(nar, 0.3, { TextTransparency = 1 })
		task.wait(0.3)
		if my == narToken then nar.Visible = false end
	end)
end

local function closeDialog() dlg.Visible = false curNpc = "" lp:SetAttribute("Dialog", nil) end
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
	dName.Text = v.name .. "   " .. string.rep("♥", v.friend) .. string.rep("♡", math.max(0, #Story.FriendLevels - v.friend))
	lp:SetAttribute("Dialog", true)
	typeOut(v.text, v.npc)
	-- rosto do NPC ao lado da fala
	if faceNpc ~= v.npc then
		faceNpc = v.npc
		dFace:ClearAllChildren()
		UI.corner(dFace, 10)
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
			if o.id:sub(1, 4) == "end_" then closeDialog() end
			Net.fire("StoryChoose", { npc = v.npc, opt = o.id })
		end, { Size = UDim2.new(1, -8, 0, 44), TextSize = 14, LayoutOrder = i })
		if sub then
			UI.label(b, head, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 3), TextSize = 14, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
			UI.label(b, sub, { Size = UDim2.new(1, -16, 0, 17), Position = UDim2.fromOffset(8, 23), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	if fresh then
		dlg.Position = UDim2.new(0.5, -290, 1, -210)
		UI.tween(dlg, 0.2, { Position = UDim2.new(0.5, -290, 1, -234) })
	end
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
	dlg = UI.panel(gui, { Size = UDim2.fromOffset(580, 226), Position = UDim2.new(0.5, -290, 1, -234), Visible = false })
	dFace = UI.frame(dlg, { Size = UDim2.fromOffset(132, 136), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.bg })
	UI.corner(dFace, 10)
	dName = UI.label(dlg, "", { Size = UDim2.fromOffset(132, 40), Position = UDim2.fromOffset(8, 150), Font = T.fontBold, TextColor3 = T.accent, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center })
	dText = UI.label(dlg, "", { Size = UDim2.new(1, -160, 0, 62), Position = UDim2.fromOffset(150, 8), TextSize = 14, TextYAlignment = Enum.TextYAlignment.Top })
	dOpts = UI.new("ScrollingFrame", dlg, { Size = UDim2.new(1, -156, 1, -80), Position = UDim2.fromOffset(150, 74), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	UI.new("UIListLayout", dOpts, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	nar = UI.label(gui, "", { Size = UDim2.fromOffset(560, 48), Position = UDim2.new(0.5, -280, 0, 60), Visible = false, Font = Enum.Font.Merriweather, TextSize = 16, TextColor3 = Color3.fromRGB(230, 220, 255), TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center })
	dice = UI.label(gui, "", { Size = UDim2.fromOffset(160, 90), Position = UDim2.new(0.5, -80, 0.5, -90), Visible = false, Font = T.fontBold, TextSize = 64, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2 })
	Net.on("StoryView", showView)
	Input.onPressed("Cancel", function() if dlg.Visible then closeDialog() end end)
	Net.on("Narrator", function(d) narrate(d.text) end)
	Net.on("ClueFound", function(d) Sfx.play("reveal") UI.toast(("%s %d/%d: %s"):format(L("Pista", "Clue"), d.n, d.total, d.text), T.accent, 6) end)
	Net.on("StoryDone", function(d) Sfx.play("good") UI.toast(d.text, T.good, 6) end)
	Net.on("D20Roll", function(d)
		dice.Visible = true dice.TextColor3 = T.text
		local t0 = os.clock()
		while os.clock() - t0 < 1.4 do dice.Text = tostring(math.random(1, 20)) Sfx.play("hover") task.wait(0.06 + (os.clock() - t0) * 0.08) end
		dice.Text = tostring(d.roll)
		dice.TextColor3 = if d.ok then T.good else T.bad
		Sfx.play(if d.ok then "good" else "bad")
		task.wait(1.2)
		dice.Visible = false
		UI.toast(L(("d20: %d (precisava %d). %s"):format(d.roll, d.need, if d.ok then "Deu certo!" else "Não deu."), ("d20: %d (needed %d). %s"):format(d.roll, d.need, if d.ok then "Success!" else "Failed.")), if d.ok then T.good else T.bad, 3)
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
