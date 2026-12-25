--!strict
-- A cena da tela de título: noite na fogueira da vila, o Treinador sentado, a carta da frente do deck e os moradores que já são amigos.
-- Tudo aqui é só desta tela: o corpo de verdade não sai do lugar, e o relógio do mundo volta ao fechar.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Animator = require(script.Parent.SpriteAnimator)
local Gen = require(script.Parent.SpriteGen)
local W = require(RS.Shared.Configs.World)
local Cards = require(RS.Shared.Configs.Cards)
local Story = require(RS.Shared.Configs.Story)
local S = {}
local V = Vector3.new
S.FIRE = W.Fires.village.pos
S.NIGHT = 21.3
-- lugares na roda, vistos da câmera (que olha do sul): ninguém tapa o fogo nem o outro
local ME, BEAST = V(-4.6, 0, 1.4), V(4.4, 0, 2.6)
local FRIENDS = { mara = V(-2.6, 0, -4.4), tito = V(2.2, 0, -4.8), brasa = V(6.6, 0, -2) } :: { [string]: Vector3 }
-- câmera: o fogo fica à direita, o lado esquerdo é do menu
function S.shot(): (CFrame, CFrame)
	local f = S.FIRE
	return CFrame.lookAt(f + V(-10, 5, 21), f + V(-5.4, 2.8, 0)), CFrame.lookAt(f + V(-5.5, 4.4, 19.5), f + V(-5.4, 2.6, 0))
end
function S.subject(): Vector3 return S.FIRE + ME + V(0, 3, 0) end -- o Treinador
-- mais perto do Treinador, para escolher o visual
function S.close(): CFrame
	local p = S.FIRE + ME
	return CFrame.lookAt(p + V(-3.4, 4, 11), p + V(-3.4, 3, 0))
end

local function ground(p: Vector3): Vector3
	local world = workspace:FindFirstChild("World")
	if not world then return p end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { world }
	local hit = workspace:Raycast(V(p.X, 4, p.Z), V(0, -8, 0), rp)
	return V(p.X, if hit and hit.Position.Y < 1.6 then hit.Position.Y else 0, p.Z)
end
-- o morador de verdade já está perto do fogo? então não precisa do desenho
local function realNear(id: string): boolean
	for _, p in CollectionService:GetTagged("NpcSpot") do
		if p:GetAttribute("NpcId") == id and p:IsA("BasePart") and (p.Position - S.FIRE).Magnitude < 14 then return true end
	end
	return false
end

function S.new(): any
	local folder = Instance.new("Folder")
	folder.Name = "TitleScene"
	folder.Parent = workspace
	local people: { [string]: { key: string, part: Part, an: any } } = {}
	local slot: any = nil
	local trying: any = nil -- visual que a pessoa está experimentando agora
	local function drop(id: string)
		local p = people[id]
		if not p then return end
		people[id] = nil
		p.an:untrack()
		p.part:Destroy()
	end
	-- key = o que está desenhado; igual ao de antes, não refaz
	local function put(id: string, key: string, spec: any, at: Vector3, size: number, lift: number, offset: number, pose: string?)
		if people[id] and people[id].key == key then return end
		drop(id)
		local g = Instance.new("Part")
		g.Name = "TitleSeat" g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Transparency = 1 g.Size = Vector3.one
		g.Position = ground(S.FIRE + at) + V(0, lift, 0)
		g.Parent = folder
		-- todos de frente para o fogo
		local bb, an = Animator.billboard(g, spec, size, offset, at.X > 0)
		bb.Parent = g
		if pose and Gen.poses[pose] then an:setBase(pose) end
		an:play("idle")
		people[id] = { key = key, part = g, an = an }
	end
	local function seat()
		if not slot then return end
		local a = trying or slot.trainer.appearance
		put("me", table.concat({ a.hair or 1, a.hairColor or 1, a.outfit or 1, a.skin or 1 }, ","), { kind = "trainer", appearance = a }, ME, 6.2, 3, 0.1, "sit")
		local front = slot.vanguard and slot.cards[slot.vanguard]
		local sp = front and Cards.Species[front.species]
		if front and sp then
			local size = sp.size * 1.5
			put("beast", front.species .. tostring(front.shiny == true), { kind = "creature", species = front.species, shiny = front.shiny }, BEAST, size, 1.7, size * 0.5 - 1.6)
		else drop("beast") end
		for id, at in FRIENDS do
			local n = Story.Npcs[id]
			local f = slot.friendship[id]
			if n and f and (f.claimed or 0) >= 1 and not realNear(id) then put(id, id, { kind = "trainer", appearance = n.app }, at, 6.2, 3, 0.1, "sit") else drop(id) end
		end
	end

	-- noite só nesta tela. O servidor continua mandando a hora dele: a última que chegou é a que volta no fim
	local real = RS:GetAttribute("Clock")
	local was = Lighting.ClockTime
	local clock = RS:GetAttributeChangedSignal("Clock"):Connect(function()
		local v = RS:GetAttribute("Clock")
		if v ~= S.NIGHT then
			real = v
			RS:SetAttribute("Clock", S.NIGHT)
		end
	end)
	RS:SetAttribute("Clock", S.NIGHT)
	-- o próprio boneco some enquanto o dele está sentado no fogo
	local hidden: BillboardGui? = nil
	local step = RunService.RenderStepped:Connect(function()
		if Lighting.ClockTime ~= S.NIGHT then Lighting.ClockTime = S.NIGHT end
		local c = Players.LocalPlayer.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local bb = r and r:FindFirstChild("Sprite")
		if bb and bb:IsA("BillboardGui") and bb.Enabled then hidden = bb bb.Enabled = false end
	end)
	local alive = true
	task.spawn(function()
		while alive do
			seat()
			task.wait(1)
		end
	end)
	local obj = {}
	function obj.set(s: any) slot = s seat() end
	function obj.wear(a: any) trying = a seat() end
	function obj.close()
		if not alive then return end
		alive = false
		step:Disconnect()
		clock:Disconnect()
		Lighting.ClockTime = if type(real) == "number" then real else was
		RS:SetAttribute("Clock", real)
		if hidden and hidden.Parent then hidden.Enabled = true end
		for id in table.clone(people) do drop(id) end
		folder:Destroy()
	end
	return obj
end
return S
