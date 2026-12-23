--!strict
-- Issue #04: esconde o avatar 3D e põe o sprite pixelado do Treinador (de todos os jogadores) no lugar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local Animator = require(Lib.SpriteAnimator)
local UI = require(Lib.UI)
local H = {}
local lp = Players.LocalPlayer
local rigs: { [Player]: { anim: any, bb: BillboardGui, root: BasePart, humanoid: Humanoid, lastMirror: boolean, conn: RBXScriptConnection?, app: RBXScriptConnection? } } = {}
local function drop(p: Player)
	local r = rigs[p]
	if not r then return end
	if r.conn then r.conn:Disconnect() end
	if r.app then r.app:Disconnect() end
	r.anim:untrack()
	r.bb:Destroy()
	rigs[p] = nil
end

local function appearanceOf(p: Player)
	local s = p:GetAttribute("App")
	if type(s) == "string" then
		local t = string.split(s, ",")
		if #t >= 5 then return { body = tonumber(t[1]) or 1, hair = tonumber(t[2]) or 1, outfit = tonumber(t[3]) or 1, skin = tonumber(t[4]) or 1, hairColor = tonumber(t[5]) or 1 } end
	end
	return { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }
end

local function hideAvatar(char: Model)
	local function hide(d: Instance)
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then d.Transparency = 1 d.CastShadow = false
		elseif d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1
		elseif d:IsA("Accessory") then for _, x in d:GetDescendants() do if x:IsA("BasePart") then x.Transparency = 1 x.CastShadow = false end end end
	end
	for _, d in char:GetDescendants() do hide(d) end
	char.DescendantAdded:Connect(hide)
end

local function attach(p: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not root or not hum then return end
	drop(p)
	hideAvatar(char)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- espera o avatar terminar de montar para esconder tudo
	task.delay(1.5, function() if char.Parent then hideAvatar(char) end end)
	local bb, anim = Animator.billboard(root, { kind = "trainer", appearance = appearanceOf(p) }, 6.2, 0.1)
	bb.Parent = root
	local name = UI.new("TextLabel", anim.holder, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.14, 0), Position = UDim2.new(0, 0, -0.14, 0), Text = p.DisplayName, TextScaled = true, Font = UI.T.fontBold, TextColor3 = UI.T.text, TextStrokeTransparency = 0.4 })
	local rig = { anim = anim, bb = bb, root = root, humanoid = hum, lastMirror = false, conn = nil :: RBXScriptConnection?, app = nil :: RBXScriptConnection? }
	rigs[p] = rig
	rig.conn = RunService.RenderStepped:Connect(function()
		if not root.Parent then return end
		local cam = workspace.CurrentCamera
		local vel = root.AssemblyLinearVelocity
		local flat = Vector3.new(vel.X, 0, vel.Z)
		local speed = flat.Magnitude
		local inBattle = p:GetAttribute("InBattle") ~= nil
		if speed > 1 and not inBattle then
			local right = cam.CFrame.RightVector
			local d = flat.Unit:Dot(right)
			if math.abs(d) > 0.2 then anim:setMirror(d < 0) end
		end
		local want = if speed > 2 and not inBattle then "walk" else "idle"
		anim.rate = math.clamp(speed / 10, 0.6, 1.6)
		if want == "walk" then
			if anim.pose == "idle" or anim.pose == anim.base then anim:play("walk") end
		elseif anim.pose == "walk" then anim:play("idle") end
	end)
	rig.app = p:GetAttributeChangedSignal("App"):Connect(function() anim.spec.appearance = appearanceOf(p) anim:destroy() anim:_show() end)
end

local function track(p: Player)
	if p.Character then task.spawn(attach, p, p.Character) end
	p.CharacterAdded:Connect(function(c) attach(p, c) end)
end
function H.rig(p: Player) return rigs[p] end
function H.start()
	for _, p in Players:GetPlayers() do track(p) end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(drop)
end
return H
