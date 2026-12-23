--!strict
local storage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local soundService = game:GetService("SoundService")
local Trove = require(storage.Packages.Trove)
local config = require(storage.Shared.Configs.BalanceConfig)
local balance = config.ParryPrototype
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

local function audio(cue: typeof(balance.Audio.Warning), output: AudioDeviceOutput): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = cue.Asset
	player.Volume = cue.Volume
	player.PlaybackSpeed = cue.Speed
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Parent = output
	return player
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

	local health = status:Clone()
	health.Name = "Health"
	health.Position = UDim2.new(0, 0, 0, 124)
	health.Size = UDim2.new(1, 0, 0, 30)
	health.Parent = scene

	local enemyColor = Color3.fromRGB(222, 112, 84)
	local flashColor = Color3.fromRGB(255, 233, 172)
	local enemy = block("Enemy", enemyColor, scene)
	local playerColor = Color3.fromRGB(99, 193, 219)
	local player = block("Defender", playerColor, scene)
	player.Position = UDim2.new(0.24, 0, 0, 100)
	local reward = status:Clone()
	reward.Name = "ParryReward"
	reward.AnchorPoint = Vector2.new(0.5, 1)
	reward.Position = UDim2.new(0.24, 0, 0, 78)
	reward.Size = UDim2.fromOffset(44, 24)
	reward.Text = string.format("+%d", config.Combat.ParryAPGain)
	reward.TextColor3 = flashColor
	reward.Visible = false
	reward.Parent = scene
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
	local output = Instance.new("AudioDeviceOutput")
	lifetime:Add(output)
	output.Name = "ParryPrototypeAudio"
	output.Parent = soundService
	local warningSound = audio(balance.Audio.Warning, output)
	local parrySound = audio(balance.Audio.Parry, output)

	local function showHealth(value: number)
		health.Text = string.format(labels.health, value, balance.MaxHealth)
	end

	local function stopSounds()
		warningSound:Stop()
		parrySound:Stop()
	end

	local function open()
		if scene.Visible then
			return
		end
		round:Clean()
		status.Text = ""
		enemy.Position = UDim2.new(0.8, 0, 0, 100)
		enemy.BackgroundColor3 = enemyColor
		player.BackgroundColor3 = playerColor
		reward.Visible = false
		showHealth(balance.MaxHealth)
		parry.Visible = false
		dodge.Visible = false
		repeatHit.Text = labels.start
		repeatHit.Visible = true
		scene.Visible = true
	end

	lifetime:Connect(close.Activated, function()
		scene.Visible = false
		round:Clean()
		stopSounds()
	end)
	lifetime:Connect(repeatHit.Activated, function()
		if not scene.Visible or not repeatHit.Visible then
			return
		end
		round:Clean()
		stopSounds()
		local trial = prototype.begin(nowMs())
		repeatHit.Visible = false
		parry.Visible = true
		dodge.Visible = true
		status.Text = labels.windup
		enemy.BackgroundColor3 = flashColor
		player.BackgroundColor3 = playerColor
		reward.Visible = false
		showHealth(trial.health)
		warningSound.TimePosition = 0
		warningSound:Play()

		local function draw(clockMs: number): boolean
			prototype.advance(trial, clockMs)
			local parryAtMs = trial.parryAtMs
			local frozen = prototype.inHitstop(trial, clockMs)
			local visualMs = if parryAtMs and frozen then parryAtMs else clockMs
			local elapsed = visualMs - trial.startMs
			local progress = math.clamp(elapsed / (trial.hit.ImpactMs - trial.startMs), 0, 1)
			enemy.Position = UDim2.new(0.8 - 0.41 * progress, 0, 0, 100)
			enemy.BackgroundColor3 = if elapsed < balance.WarningFlashMs
				then flashColor
				else enemyColor
			player.BackgroundColor3 = if frozen then Color3.new(1, 1, 1) else playerColor
			reward.Visible = parryAtMs ~= nil and clockMs < parryAtMs + balance.ParryFeedbackMs
			if trial.result then
				status.Text = labels[trial.result]
			end
			showHealth(trial.health)
			local canDefend = not trial.closed
			parry.Visible = canDefend
			dodge.Visible = canDefend
			local canRepeat = prototype.canStartNext(trial, clockMs)
			if canRepeat then
				repeatHit.Text = labels.retry
				repeatHit.Visible = true
			end
			return canRepeat and not reward.Visible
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
					local hadParry = trial.parryAtMs ~= nil
					prototype.press(trial, clockMs, action)
					draw(clockMs)
					if not hadParry and trial.parryAtMs then
						warningSound:Stop()
						parrySound.TimePosition = 0
						parrySound:Play()
					end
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
