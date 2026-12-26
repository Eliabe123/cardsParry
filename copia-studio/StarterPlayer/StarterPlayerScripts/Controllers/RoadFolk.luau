--!strict
-- Gente de passagem na estrada (RoadService): desenha quem espera por VOCÊ, com a aparência de Configs/Road.
-- O encontro dos outros não aparece nem deixa conversar. A pessoa olha quando você chega, fala durante a conversa,
-- acena com a resposta e vai embora andando.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local Text = require(RS.Shared.Configs.Text)
local Road = require(RS.Shared.Configs.Road)
local W = require(RS.Shared.Configs.World)
local Data = require(script.Parent.DataController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local LIFT = Vector3.new(0, 2.5, 0) -- a peça do servidor fica meio passo acima do chão; o desenho nasce no meio
local SEEN, TALK = 14, 12
type View = { src: BasePart, id: string, part: Part, bb: BillboardGui, an: any, tag: TextLabel, mark: TextLabel, near: boolean, look: number, talked: boolean, going: boolean, conns: { RBXScriptConnection } }
local views: { [Instance]: View } = {}
local folder: Folder

local function drop(src: Instance)
	local v = views[src]
	if not v then return end
	views[src] = nil
	for _, c in v.conns do c:Disconnect() end
	-- indo embora: termina a caminhada antes de sumir
	local function off() v.an:untrack() v.part:Destroy() end
	if v.going then task.delay(1.2, off) else off() end
end
-- segue viagem pela trilha, para longe de você, e some no caminho
local function depart(v: View)
	if v.going then return end
	v.going = true
	v.mark.Visible = false
	v.an:play("wave")
	task.delay(1, function()
		if not v.part.Parent then return end
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = v.part.Position
		local away = if r then Vector3.new(at.X - r.Position.X, 0, at.Z - r.Position.Z) else Vector3.xAxis
		away = if away.Magnitude > 0.5 then away.Unit else Vector3.xAxis
		-- entre oito direções, a que mais se afasta sem sair da trilha
		local best, bs = away, -math.huge
		for i = 0, 7 do
			local d = Vector3.new(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4))
			local p = at + d * 14
			local s = d:Dot(away) * 6 - math.max(0, W.pathGap(p.X, p.Z))
			if s > bs then best, bs = d, s end
		end
		local cam = workspace.CurrentCamera
		if cam then v.an:setMirror(best:Dot(cam.CFrame.RightVector) < 0) end
		v.an:play("walk")
		UI.tween(v.part, 3, { Position = at + best * 15 }, Enum.EasingStyle.Linear)
		task.delay(2.2, function() if v.bb.Parent then UI.tween(v.bb, 0.8, { Size = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Quad) end end)
	end)
end

local function attach(src: Instance)
	if views[src] or not src:IsA("BasePart") then return end
	local prompt = src:FindFirstChildOfClass("ProximityPrompt")
	if src:GetAttribute("Owner") ~= lp.UserId then
		if prompt then prompt.Enabled = false end
		return
	end
	local id = src:GetAttribute("RoadId")
	local meet = if type(id) == "string" then Road.Meets[id] else nil
	if not meet then return end
	local part = Instance.new("Part")
	part.Name = "RoadView"
	part.Anchored = true part.CanCollide = false part.CanQuery = false part.CanTouch = false part.CastShadow = false part.Transparency = 1
	part.Size = Vector3.one
	part.Position = src.Position + LIFT
	part.Parent = folder
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = meet.app }, 6.2, 0.1)
	bb.Parent = part
	local tag = UI.label(an.holder, Text.pick(meet.name), { Size = UDim2.new(2.4, 0, 0.14, 0), Position = UDim2.new(-0.7, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
	UI.new("UITextSizeConstraint", tag, { MaxTextSize = 16 }) -- quem está perto da câmera não vira letreiro
	local mark = UI.label(an.holder, "...", { Size = UDim2.fromScale(0.5, 0.26), Position = UDim2.fromScale(0.25, -0.44), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = Enum.Font.Arcade, TextColor3 = T.accent, TextStrokeTransparency = 0 })
	local v: View = { src = src, id = id :: string, part = part, bb = bb, an = an, tag = tag, mark = mark, near = false, look = 0, talked = false, going = false, conns = {} }
	views[src] = v
	table.insert(v.conns, src:GetAttributeChangedSignal("Leaving"):Connect(function() depart(v) end))
	table.insert(v.conns, src:GetAttributeChangedSignal("Happy"):Connect(function()
		v.talked = true
		mark.Visible = false
		an:play("wave")
	end))
	if src:GetAttribute("Leaving") then depart(v) end
end

function M.start()
	folder = Instance.new("Folder") folder.Name = "RoadView" folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("RoadNpc"):Connect(function(i) task.defer(attach, i) end)
	CollectionService:GetInstanceRemovedSignal("RoadNpc"):Connect(drop)
	for _, i in CollectionService:GetTagged("RoadNpc") do attach(i) end
	Data.onChange(function() for _, v in views do v.tag.Text = Text.pick(Road.Meets[v.id].name) end end)
	-- no máximo uma pessoa por vez: um laço lento basta
	task.spawn(function()
		while true do
			task.wait(0.25)
			for src, v in views do
				if not src.Parent then drop(src) continue end
				if v.going then continue end
				local cam = workspace.CurrentCamera
				local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not cam or not r then continue end
				v.mark.Visible = not v.talked and lp:GetAttribute("Dialog") == nil
				local to = r.Position - v.part.Position
				local d = Vector2.new(to.X, to.Z).Magnitude
				local side = to:Dot(cam.CFrame.RightVector)
				if d < 40 and math.abs(side) > 1 then v.an:setMirror(side < 0) end
				local near = d < SEEN
				if near and not v.near then
					if v.an.pose == "idle" then v.an:play("wave") end -- viu você chegando
					if not v.talked then Sfx.play("hover", 0.05, 1.2) end
				end
				v.near = near
				if d < TALK and lp:GetAttribute("Dialog") then
					if v.an.pose == "idle" then v.an:play("talk") end
				elseif v.an.pose == "talk" then v.an:play("idle")
				elseif os.clock() > v.look then
					v.look = os.clock() + math.random(4, 9)
					if v.an.pose == "idle" then v.an:play("look") end
				end
			end
		end
	end)
end
return M
