--!strict
-- Diálogo com NPCs, narrador, pistas, rolagem de d20 e sprites dos NPCs.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Animator = require(Lib.SpriteAnimator)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local T = UI.T
local C = {}
local gui: ScreenGui
local dlg: Frame
local dText: TextLabel
local dOpts: Frame
local dName: TextLabel
local nar: TextLabel
local dice: TextLabel
local narToken = 0
local curNpc = ""

local function narrate(text: string)
	narToken += 1
	local my = narToken
	nar.Text = text
	nar.Visible = true
	nar.TextTransparency = 0
	task.delay(4.5, function() if my == narToken then nar.Visible = false end end)
end

local function showView(v: any)
	curNpc = v.npc
	dlg.Visible = true
	dName.Text = ("%s  (amizade %d)"):format(v.name, v.friend)
	dText.Text = v.text
	for _, c in dOpts:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	UI.new("UIListLayout", dOpts, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, o in v.options do
		local multi = select(2, o.label:gsub("\n", "")) > 0
		UI.button(dOpts, o.label, function()
			if o.id == "close" then dlg.Visible = false return end
			if o.id:sub(1, 4) == "end_" then dlg.Visible = false end
			Net.fire("StoryChoose", { npc = v.npc, opt = o.id })
		end, { Size = UDim2.new(1, -6, 0, if multi then 44 else 30), TextSize = if multi then 12 else 14, LayoutOrder = i })
	end
end

local function attachNpc(part: BasePart)
	local id = part:GetAttribute("NpcId") :: string
	local n = Story.Npcs[id]
	if not n then return end
	local view = Instance.new("Part") view.Anchored = true view.CanCollide = false view.Transparency = 1 view.Size = Vector3.one view.Position = part.Position view.Parent = workspace
	local bb, an = Animator.billboard(view, { kind = "trainer", appearance = n.app }, 6.2, 0.1)
	bb.Parent = view
	UI.label(bb, n.name, { Size = UDim2.new(1.4, 0, 0.14, 0), Position = UDim2.new(-0.2, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
end

function C.start()
	gui = UI.gui("Story", 30)
	UI.scaleToFit(gui, 820, 400)
	dlg = UI.panel(gui, { Size = UDim2.fromOffset(520, 220), Position = UDim2.new(0.5, -260, 1, -230), Visible = false })
	dName = UI.label(dlg, "", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 4), Font = T.fontBold, TextColor3 = T.accent, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
	dText = UI.label(dlg, "", { Size = UDim2.new(1, -16, 0, 58), Position = UDim2.fromOffset(8, 28), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	dOpts = UI.frame(dlg, { Size = UDim2.new(1, -16, 1, -92), Position = UDim2.fromOffset(8, 86), BackgroundTransparency = 1 })
	nar = UI.label(gui, "", { Size = UDim2.new(0, 560, 0, 40), Position = UDim2.new(0.5, -280, 0, 60), Visible = false, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = Color3.fromRGB(230, 220, 255), TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center })
	nar.Font = Enum.Font.Merriweather
	dice = UI.label(gui, "", { Size = UDim2.fromOffset(160, 90), Position = UDim2.new(0.5, -80, 0.5, -90), Visible = false, Font = T.fontBold, TextSize = 64, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2 })
	Net.on("StoryView", showView)
	Net.on("Narrator", function(d) narrate(d.text) end)
	Net.on("ClueFound", function(d) UI.toast(("Pista %d/%d: %s"):format(d.n, d.total, d.text), T.accent, 6) end)
	Net.on("StoryDone", function(d) UI.toast(d.text, T.good, 6) end)
	Net.on("D20Roll", function(d)
		dice.Visible = true dice.TextColor3 = T.text
		local t0 = os.clock()
		while os.clock() - t0 < 1.4 do dice.Text = tostring(math.random(1, 20)) task.wait(0.06) end
		dice.Text = tostring(d.roll)
		dice.TextColor3 = if d.ok then T.good else T.bad
		task.wait(1.2)
		dice.Visible = false
		UI.toast(("d20: %d (precisava %d) — %s"):format(d.roll, d.need, if d.ok then "sucesso" else "falha"), if d.ok then T.good else T.bad, 3)
	end)
	CollectionService:GetInstanceAddedSignal("NpcSpot"):Connect(function(i) if i:IsA("BasePart") then task.defer(attachNpc, i) end end)
	for _, i in CollectionService:GetTagged("NpcSpot") do if i:IsA("BasePart") then attachNpc(i) end end
	-- fecha o diálogo ao se afastar ou entrar em luta
	task.spawn(function()
		local lp = Players.LocalPlayer
		while true do
			task.wait(0.5)
			if dlg.Visible then
				local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local np = Story.Npcs[curNpc] and require(RS.Shared.Configs.World).Npcs[curNpc].pos
				if lp:GetAttribute("InBattle") or not r or not np or (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(np.X, 0, np.Z)).Magnitude > 20 then dlg.Visible = false end
			end
		end
	end)
end
return C
