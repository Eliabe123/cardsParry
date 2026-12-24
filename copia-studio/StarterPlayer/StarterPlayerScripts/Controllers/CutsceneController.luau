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
local C = {}
local gui: ScreenGui
local playing = false
local SKIP: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true }

function C.play(id: string)
	local lines = Story.Cutscenes[id]
	local s = DataC.slot()
	if not lines or playing or (s and s.flags["cut_" .. id]) then return end
	playing = true
	Net.fire("CutsceneSeen", { id = id })
	local boss = Enemies.Bosses[id] ~= nil
	if boss then task.defer(Combat.cinema, true) end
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
	for _, l in lines do
		if skipped then break end
		label.Text = Text.pick(l)
		UI.tween(label, 0.5, { TextTransparency = 0 })
		local t0 = os.clock()
		while os.clock() - t0 < 3.2 and not skipped do task.wait(0.05) end
		UI.tween(label, 0.4, { TextTransparency = 1 })
		task.wait(0.4)
	end
	conn:Disconnect()
	if boss then Combat.cinema(false) end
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
			if def.species == d.enemy.species then task.spawn(C.play, bid) break end
		end
	end)
	Net.on("CombatEnded", function(d)
		if d.boss and d.win and d.species == Enemies.Bosses.boss1.species then
			task.delay(3, function() C.play("turn") end)
		end
	end)
end
return C
