--!strict
-- Issue #04: esconde o avatar 3D e põe o sprite pixelado do Treinador (de todos os jogadores) no lugar.
-- Em cima da cabeça vão o nome e, embaixo dele, o título em uso. O gesto (atributo Emote) toca no boneco do mapa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local Animator = require(Lib.SpriteAnimator)
local UI = require(Lib.UI)
local Gen = require(Lib.SpriteGen)
require(Lib.WorldPoses)
local Text = require(RS.Shared.Configs.Text)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Renown = require(game:GetService("ReplicatedStorage").Shared.Configs.Renown)
local Data = require(script.Parent.DataController)
local H = {}
-- seat = boneco sentado na fogueira (CampCircle), que toma o lugar deste enquanto a pessoa descansa
type Rig = { anim: any, bb: BillboardGui, root: BasePart, humanoid: Humanoid, seat: any?, emote: string?, conns: { RBXScriptConnection }, unplate: () -> () }
local rigs: { [Player]: Rig } = {}
local function drop(p: Player)
	local r = rigs[p]
	if not r then return end
	for _, c in r.conns do c:Disconnect() end
	r.unplate()
	r.anim:untrack()
	r.bb:Destroy()
	rigs[p] = nil
end

-- nome em cima; o título, menor e dourado, embaixo dele (na luta, só o nome). Sobre a própria cabeça a pessoa vê só o título: o nome dela ela sabe, e tapava quem estava atrás.
-- Devolve a função que desliga a plaquinha.
function H.plate(holder: Instance, p: Player): () -> ()
	local mine = p == Players.LocalPlayer
	local name = UI.new("TextLabel", holder, { Name = "PlayerName", BackgroundTransparency = 1, Size = UDim2.new(1.4, 0, 0.14, 0), Position = UDim2.new(-0.2, 0, -0.14, 0), Text = p.DisplayName, TextScaled = true, Font = UI.T.fontBold, TextColor3 = UI.T.text, TextStrokeTransparency = 0.4, Visible = not mine })
	local title = UI.new("TextLabel", holder, { Name = "PlayerTitle", BackgroundTransparency = 1, Size = UDim2.new(1.4, 0, 0.1, 0), Position = UDim2.new(-0.2, 0, -0.11, 0), Text = "", TextScaled = true, Font = UI.T.font, TextColor3 = UI.T.accent, TextStrokeTransparency = 0.4, Visible = false })
	local function show()
		local id = p:GetAttribute("Title")
		local it = if type(id) == "string" then Cosmetics.Items[id] else nil
		local rank = p:GetAttribute("Rank") -- sem título escolhido, vale o nome da patente
		local said = if it and it.kind == "title" then it.name elseif type(rank) == "number" and Renown.Ranks[rank] then Renown.Ranks[rank].name else nil
		local on = said ~= nil and p:GetAttribute("InBattle") == nil
		title.Visible = on
		title.Text = if on and said then Text.pick(said) else ""
		name.Position = UDim2.new(-0.2, 0, if on then -0.25 else -0.14, 0)
	end
	show()
	local a = p:GetAttributeChangedSignal("Title"):Connect(show)
	local b = p:GetAttributeChangedSignal("InBattle"):Connect(show)
	local c = Data.onChange(show) -- trocou o idioma
	local d = p:GetAttributeChangedSignal("Rank"):Connect(show)
	return function() a:Disconnect() b:Disconnect() c() d:Disconnect() end
end

function H.appearanceOf(p: Player)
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
	if not root or not hum or p.Character ~= char or (rigs[p] and rigs[p].root == root) then return end
	drop(p)
	hideAvatar(char)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- espera o avatar terminar de montar para esconder tudo
	task.delay(1.5, function() if char.Parent then hideAvatar(char) end end)
	local bb, anim = Animator.billboard(root, { kind = "trainer", appearance = H.appearanceOf(p) }, 6.2, 0.1)
	bb.Parent = root
	local rig: Rig = { anim = anim, bb = bb, root = root, humanoid = hum, seat = nil, emote = nil, conns = {}, unplate = H.plate(anim.holder, p) }
	rigs[p] = rig
	table.insert(rig.conns, RunService.RenderStepped:Connect(function()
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
			-- andar interrompe o gesto
			if anim.pose == "idle" or anim.pose == anim.base or anim.pose == rig.emote then rig.emote = nil anim:play("walk") end
		elseif anim.pose == "walk" then anim:play("idle") end
	end))
	table.insert(rig.conns, p:GetAttributeChangedSignal("App"):Connect(function() anim.spec.appearance = H.appearanceOf(p) anim:destroy() anim:_show() end))
	-- gesto: o servidor grava "<id>:<n>", e n muda a cada uso para o mesmo gesto poder repetir
	table.insert(rig.conns, p:GetAttributeChangedSignal("Emote"):Connect(function()
		local s = p:GetAttribute("Emote")
		local it = if type(s) == "string" then Cosmetics.Items[string.split(s, ":")[1]] else nil
		local pose = it and it.kind == "emote" and it.pose
		if not pose or not Gen.poses[pose] or p:GetAttribute("InBattle") then return end
		rig.emote = pose
		local who = rig.seat or anim
		who:play("idle") -- repetir o gesto começa do primeiro quadro
		who:play(pose)
	end))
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
	-- quem está longe só tem corpo neste aparelho quando chega perto: sem isto ele aparecia como o boneco do Roblox
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, p in Players:GetPlayers() do
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if char and root and char:FindFirstChild("Humanoid") and not (rigs[p] and rigs[p].root == root) then attach(p, char) end
			end
		end
	end)
end
return H
