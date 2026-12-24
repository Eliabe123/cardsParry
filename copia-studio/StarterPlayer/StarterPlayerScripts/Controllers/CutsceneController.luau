--!strict
-- #33 Cutscenes feitas no próprio jogo: poucas e puláveis (toque, clique, Espaço ou botão do controle). Cada uma só aparece na 1ª vez.
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local Enemies = require(RS.Shared.Configs.Enemies)
local Text = require(RS.Shared.Configs.Text)
local DataC = require(script.Parent.DataController)
local T = UI.T
local Combat = require(script.Parent.CombatController)
local Sfx = require(Lib.Sfx)
local TurnScene = require(Lib.TurnScene)
local lp = game:GetService("Players").LocalPlayer
local C = {}
local gui: ScreenGui
local playing = false
local SKIP: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true }

-- o nome do Chefe batendo na tela: sempre, até para quem já viu a apresentação
local function nameCard(id: string, level: number)
	local def = Enemies.Bosses[id] :: any
	local box = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.bg, BackgroundTransparency = 1, ZIndex = 5 })
	UI.new("UIGradient", box, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	local name = UI.label(box, Text.pick(def.name), { Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 8), Font = Enum.Font.Arcade, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, ZIndex = 6 })
	local pop = UI.new("UIScale", name, { Scale = 2.4 }) :: UIScale
	local sub = UI.label(box, (if Text.lang == "en" then "BOSS  ·  " else "CHEFE  ·  ") .. Text.get("lv") .. " " .. level, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 62), Font = T.fontBold, TextSize = 15, TextColor3 = T.bad, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 6 })
	name.TextTransparency = 1
	UI.tween(box, 0.12, { BackgroundTransparency = 0.25 })
	UI.tween(name, 0.12, { TextTransparency = 0 })
	UI.tween(pop, 0.16, { Scale = 1 })
	task.wait(0.16)
	Sfx.play("break_", 0.02, 0.8)
	Sfx.play("hit", 0.02, 1, 0.6)
	Combat.thump(1.4)
	UI.tween(sub, 0.2, { TextTransparency = 0 })
	task.wait(1.25)
	UI.tween(box, 0.22, { BackgroundTransparency = 1 })
	UI.tween(name, 0.22, { TextTransparency = 1, TextStrokeTransparency = 1 })
	UI.tween(sub, 0.22, { TextTransparency = 1 })
	task.wait(0.24)
	box:Destroy()
end

function C.play(id: string, level: number?)
	local lines = Story.Cutscenes[id]
	local s = DataC.slot()
	if not lines or playing then return end
	if s and s.flags["cut_" .. id] then
		if level then playing = true task.wait(0.6) nameCard(id, level) playing = false end
		return
	end
	playing = true
	Net.fire("CutsceneSeen", { id = id })
	local boss = Enemies.Bosses[id] ~= nil
	if boss then task.defer(Combat.cinema, true) end
	-- a virada da história tem quadros próprios
	local shot: any = nil
	if id == "turn" and s then
		lp:SetAttribute("Cinema", true)
		-- a Vanguarda chega primeiro; cada espécie uma vez
		local deck: { string }, order = {}, { s.vanguard }
		for _, u in s.deck do table.insert(order, u) end
		for _, u in order do local c = s.cards[u] if c and not table.find(deck, c.species) then table.insert(deck, c.species) end end
		local rig = require(script.Parent.HD2D).rig(lp)
		shot = TurnScene.new(gui, rig and rig.anim.spec.appearance, deck, DataC.settings().reducedFlash == true, Text.lang)
	end
	local top = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
	local bot = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
	local label = UI.label(gui, "", { Size = UDim2.new(1, -120, 0, 60), Position = UDim2.new(0, 60, 1, -92), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(236, 228, 255) })
	local skip = UI.label(gui, (if Text.lang == "en" then "Tap to skip" else "Toque para pular"), { Size = UDim2.fromOffset(200, 18), Position = UDim2.new(1, -208, 0, 6), TextSize = 11, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Right })
	UI.tween(top, 0.5, { Size = UDim2.new(1, 0, 0, 46) })
	UI.tween(bot, 0.5, { Size = UDim2.new(1, 0, 0, 100) })
	local skipped = false
	local conn = UserInputService.InputBegan:Connect(function(i, gp)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or SKIP[i.KeyCode] then skipped = true end
	end)
	for i, l in lines do
		if skipped then break end
		if shot then shot.step(i) end
		label.Text = Text.pick(l)
		UI.tween(label, 0.5, { TextTransparency = 0 })
		local t0 = os.clock()
		while os.clock() - t0 < (if shot then 4 else 3.2) and not skipped do task.wait(0.05) end
		UI.tween(label, 0.4, { TextTransparency = 1 })
		task.wait(0.4)
	end
	conn:Disconnect()
	if level then nameCard(id, level) end
	if boss then Combat.cinema(false) end
	if shot then shot.close() lp:SetAttribute("Cinema", nil) end
	UI.tween(top, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
	UI.tween(bot, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
	task.wait(0.45)
	top:Destroy() bot:Destroy() label:Destroy() skip:Destroy()
	playing = false
end

function C.start()
	gui = UI.gui("Cutscene", 60)
	UI.scaleToFit(gui, 820, 400)
	Net.on("CombatStarted", function(d)
		if not d.enemy.isBoss then return end
		for bid, def in Enemies.Bosses do
			if def.species == d.enemy.species then task.spawn(C.play, bid, d.enemy.level or 1) break end
		end
	end)
	Net.on("CombatEnded", function(d)
		if d.boss and d.win and d.species == Enemies.Bosses.boss1.species then
			-- só depois da tela de resultado, já de volta ao mundo
			task.spawn(function()
				task.wait(1.5)
				while lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Dialog") ~= nil do task.wait(0.3) end
				task.wait(0.8)
				C.play("turn")
			end)
		end
	end)
end
return C
