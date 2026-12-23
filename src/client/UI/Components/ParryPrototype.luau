--!strict
local storage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local Trove = require(storage.Packages.Trove)
local balance = require(storage.Shared.Configs.BalanceConfig).ParryPrototype
local _texts = require(storage.Shared.Configs.TestTexts)
local prototype = require(script.Parent.Parent.Parent.Controllers.ParryPrototype)

local function nowMs(): number
	return math.floor(os.clock() * 1000)
end

local function button(
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	parent: Instance
): TextButton
	local control = Instance.new("TextButton")
	control.Name = name
	control.Position = position
	control.Size = size
	control.BackgroundColor3 = Color3.fromRGB(40, 69, 88)
	control.BorderSizePixel = 0
	control.TextColor3 = Color3.fromRGB(255, 247, 218)
	control.Font = Enum.Font.GothamMedium
	control.TextSize = 17
	control.AutoLocalize = false
	control.Text = text
	control.Parent = parent
	return control
end

local function block(name: string, color: Color3, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(44, 44)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function mount(parent: ScreenGui, labels: typeof(_texts.ParryPrototype.pt))
	local scene = Instance.new("Frame")
	scene.Name = "Arena"
	scene.AnchorPoint = Vector2.new(0.5, 0.5)
	scene.Position = UDim2.fromScale(0.5, 0.5)
	scene.Size = UDim2.new(1, -32, 0, 218)
	scene.BackgroundColor3 = Color3.fromRGB(22, 34, 46)
	scene.BorderSizePixel = 0
	scene.ZIndex = 2
	scene.Visible = false
	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(448, 218)
	maxSize.Parent = scene

	local status = Instance.new("TextLabel")
	status.Name = "Result"
	status.Position = UDim2.new(0, 12, 0, 8)
	status.Size = UDim2.new(1, -112, 0, 44)
	status.BackgroundTransparency = 1
	status.TextColor3 = Color3.fromRGB(255, 247, 218)
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 17
	status.TextWrapped = true
	status.AutoLocalize = false
	status.Text = ""
	status.Parent = scene

	local enemyColor = Color3.fromRGB(222, 112, 84)
	local flashColor = Color3.fromRGB(255, 233, 172)
	local enemy = block("Enemy", enemyColor, scene)
	local player = block("Defender", Color3.fromRGB(99, 193, 219), scene)
	player.Position = UDim2.new(0.24, 0, 0, 100)
	local close =
		button("Close", labels.close, UDim2.new(1, -88, 0, 8), UDim2.fromOffset(80, 44), scene)
	local parry = button(
		"Parry",
		labels.parryButton,
		UDim2.new(0, 8, 1, -60),
		UDim2.new(0.5, -12, 0, 52),
		scene
	)
	local dodge =
		button("Dodge", labels.Dodge, UDim2.new(0.5, 4, 1, -60), UDim2.new(0.5, -12, 0, 52), scene)
	local repeatHit =
		button("Repeat", labels.start, UDim2.new(0, 8, 1, -60), UDim2.new(1, -16, 0, 52), scene)
	scene.Parent = parent

	local lifetime = Trove.new()
	local round = lifetime:Extend()
	local function open()
		if scene.Visible then
			return
		end
		round:Clean()
		status.Text = ""
		enemy.Position = UDim2.new(0.8, 0, 0, 100)
		enemy.BackgroundColor3 = enemyColor
		parry.Visible = false
		dodge.Visible = false
		repeatHit.Text = labels.start
		repeatHit.Visible = true
		scene.Visible = true
	end

	lifetime:Connect(close.Activated, function()
		scene.Visible = false
		round:Clean()
	end)
	lifetime:Connect(repeatHit.Activated, function()
		if not scene.Visible or not repeatHit.Visible then
			return
		end
		round:Clean()
		local trial = prototype.begin(nowMs())
		repeatHit.Visible = false
		parry.Visible = true
		dodge.Visible = true
		status.Text = labels.windup
		enemy.BackgroundColor3 = flashColor

		local function draw(clockMs: number): boolean
			local elapsed = clockMs - trial.startMs
			local progress = math.clamp(elapsed / (trial.hit.ImpactMs - trial.startMs), 0, 1)
			enemy.Position = UDim2.new(0.8 - 0.41 * progress, 0, 0, 100)
			enemy.BackgroundColor3 = if elapsed < balance.WarningFlashMs
				then flashColor
				else enemyColor
			local ended = prototype.advance(trial, clockMs)
			if trial.result then
				status.Text = labels[trial.result]
			end
			if ended then
				parry.Visible = false
				dodge.Visible = false
				repeatHit.Text = labels.retry
				repeatHit.Visible = true
			end
			return ended
		end

		local frameConnection: RBXScriptConnection
		frameConnection = round:Connect(runService.RenderStepped, function()
			if draw(nowMs()) then
				frameConnection:Disconnect()
			end
		end)
		for control, action in
			{ [parry] = "Parry", [dodge] = "Dodge" } :: { [TextButton]: "Parry" | "Dodge" }
		do
			round:Connect(control.InputBegan, function(input)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					local clockMs = nowMs()
					prototype.press(trial, clockMs, action)
					draw(clockMs)
				end
			end)
		end
	end)
	lifetime:Connect(parent.Destroying, function()
		lifetime:Destroy()
	end)

	return open
end

return table.freeze({ button = button, mount = mount })
