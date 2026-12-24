--!strict
-- Desenha as criaturas do mapa como sprites. Interpola o movimento do servidor para ficar liso.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Animator = require(Lib.SpriteAnimator)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local W = {}
local views: { [BasePart]: { part: Part, an: any, bb: BillboardGui, last: Vector3, label: TextLabel?, tint: Color3, hidden: boolean, extra: { Instance }, tagFor: () -> string } } = {}
local ALERT = Color3.fromRGB(255, 90, 90)
local folder: Folder

local function attach(src: BasePart)
	if views[src] then return end
	local species = src:GetAttribute("Species")
	if type(species) ~= "string" then return end
	local sp = Cards.Species[species]
	local view = Instance.new("Part")
	view.Name = "CreatureView"
	view.Anchored = true view.CanCollide = false view.Transparency = 1 view.Size = Vector3.one
	view.Position = src.Position
	view.Parent = folder
	local size = (src:GetAttribute("Size") :: number?) or 6
	local elite = src:GetAttribute("Elite")
	local bb, an = Animator.billboard(view, { kind = "creature", species = species }, size, size * 0.3, true)
	bb.Parent = view
	local extra: { Instance } = {}
	local label
	-- o nível acompanha o jogador até o teto da área, então o nome é refeito quando ele sobe
	local function tagFor(): string
		local me = Data.slot()
		local tag = Text.pick(sp.name) .. "  " .. Text.get("lv") .. " " .. Enemies.wildLevel((src:GetAttribute("Level") :: number?) or 1, src:GetAttribute("Top") :: number?, if me then me.trainer.level else 1)
		if src:GetAttribute("Boss") then tag = "★ " .. tag end
		if elite then tag = Text.get("elite") .. " " .. Text.get(elite :: string) .. "\n" .. tag end
		return tag
	end
	local tag = tagFor()
	label = UI.label(an.holder, tag, { Size = UDim2.new(1.6, 0, 0.2, 0), Position = UDim2.new(-0.3, 0, -0.26, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = UI.T.fontBold, TextColor3 = if elite then Color3.fromRGB(255, 110, 110) else UI.T.text, TextStrokeTransparency = 0.3 })
	if elite then
		local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 70, 70) l.Range = 22 l.Brightness = 2.5 l.Parent = view
		table.insert(extra, l)
		local ring = Instance.new("Part") ring.Anchored = true ring.CanCollide = false ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.2, size * 0.9, size * 0.9) ring.Color = Color3.fromRGB(255, 60, 60) ring.Material = Enum.Material.Neon ring.Transparency = 0.5
		ring.CFrame = CFrame.new(src.Position.X, 0.7, src.Position.Z) * CFrame.Angles(0, 0, math.rad(90)) ring.Parent = view
		table.insert(extra, ring)
	end
	views[src] = { part = view, an = an, bb = bb, last = src.Position, label = label, tint = label.TextColor3, hidden = false, extra = extra, tagFor = tagFor }
end
local function detach(src: BasePart)
	local v = views[src]
	if v then v.an:untrack() v.part:Destroy() views[src] = nil end
end

function W.start()
	folder = Instance.new("Folder") folder.Name = "CreatureViews" folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then task.defer(attach, i) end end)
	CollectionService:GetInstanceRemovedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then detach(i) end end)
	for _, i in CollectionService:GetTagged("Creature") do if i:IsA("BasePart") then attach(i) end end
	local lp = Players.LocalPlayer
	-- subiu de nível: as criaturas do mapa acompanham, e o nome delas também
	local lastLevel = 0
	task.spawn(function()
		while true do
			task.wait(1)
			local me = Data.slot()
			local lv = if me then me.trainer.level else 1
			if lv ~= lastLevel then
				lastLevel = lv
				for _, v in views do if v.label then v.label.Text = v.tagFor() end end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local film = lp:GetAttribute("Cinema") ~= nil
		local me = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		for src, v in views do
			if not src.Parent then detach(src) continue end
			local target = src.Position
			local cur = v.part.Position
			local nxt = cur:Lerp(target, 1 - math.exp(-12 * dt))
			v.part.Position = nxt
			local vel = (nxt - cur) / math.max(dt, 1e-3)
			local flat = Vector3.new(vel.X, 0, vel.Z)
			if flat.Magnitude > 0.5 then
				local d = flat.Unit:Dot(cam.CFrame.RightVector)
				if math.abs(d) > 0.2 then v.an:setMirror(d < 0) end -- a arte olha para a direita
				v.an.rate = math.clamp(flat.Magnitude / 7, 0.6, 1.6)
				v.an:play("walk")
			else
				if v.an.pose == "walk" then v.an:play("idle") end
			end
			local engaged = src:GetAttribute("Engaged") == true
			if engaged ~= v.hidden then
				-- some o desenho, não a peça: tirar a peça do mapa apagava a sombra para sempre
				v.hidden = engaged
				v.bb.Enabled = not engaged
				for _, e in v.extra do if e:IsA("PointLight") then e.Enabled = not engaged else (e :: BasePart).Transparency = if engaged then 1 else 0.5 end end
			end
			if not engaged and v.extra[2] then (v.extra[2] :: BasePart).CFrame = CFrame.new(nxt.X, 0.7, nxt.Z) * CFrame.Angles(0, 0, math.rad(90)) end
			-- nome só de perto: de longe vira poluição
			if v.label then v.label.Visible = not film and me ~= nil and (me.Position - nxt).Magnitude < 60 end
			if v.label then v.label.TextColor3 = if src:GetAttribute("Alert") then ALERT else v.tint end
		end
	end)
	Net.on("WorldNotice", function(d) UI.toast(if type(d.text) == "table" then require(game:GetService("ReplicatedStorage").Shared.Configs.Text).pick(d.text) else d.text, UI.T.accent, 3) end)
end
return W
