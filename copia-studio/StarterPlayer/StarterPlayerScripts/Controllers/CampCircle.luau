--!strict
-- Fogueira viva: quem está descansando (atributo Resting, escrito pelo servidor) senta na roda, de frente para o fogo,
-- com a carta da frente do deck ao lado. Todos veem. É só desenho: o corpo de verdade continua onde a pessoa parou.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local W = require(RS.Shared.Configs.World)
local Cards = require(RS.Shared.Configs.Cards)
local Rules = require(RS.Shared.Logic.WorldRules)
local HD = require(script.Parent.HD2D)
local M = {}
-- lugares na roda, em graus: longe dos três onde os moradores sentam de noite (18, 82 e 161)
local SEATS = { 50, 130, 230, 310, 270, 195, 345, 110 }
local RING, OUTER = 6.4, 10.4 -- cheia a primeira roda, abre outra atrás
local REACH = 24 -- o corpo tem de estar perto do fogo
local SEE = 170 -- da câmera: mais longe que isto não desenha
type Beast = { front: string, part: Part, an: any }
type Camper = { fire: string, seat: number, rig: any, part: Part, an: any, beast: Beast?, unplate: () -> (), app: RBXScriptConnection, at: Vector3 }
local campers: { [Player]: Camper } = {}
local folder: Folder

local function spotPart(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "CampSeat"
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Transparency = 1
	p.Size = Vector3.one
	p.Position = pos
	p.Parent = folder
	return p
end
-- ponto da roda, na altura do chão
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.RespectCanCollide = true
local function ground(p: Vector3): Vector3
	local world = workspace:FindFirstChild("World")
	if not world then return Vector3.new(p.X, 0.5, p.Z) end
	rp.FilterDescendantsInstances = { world }
	local hit = workspace:Raycast(Vector3.new(p.X, 4, p.Z), Vector3.new(0, -8, 0), rp)
	return Vector3.new(p.X, if hit and hit.Position.Y < 1.6 then hit.Position.Y else 0.5, p.Z)
end
function M.seatAt(fire: string, i: number): Vector3
	local a = math.rad(SEATS[(i - 1) % #SEATS + 1] + (if i > #SEATS then 20 else 0))
	local r = if i > #SEATS then OUTER else RING
	return W.Fires[fire].pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end
local function freeSeat(fire: string): number
	local used: { [number]: boolean } = {}
	for _, c in campers do if c.fire == fire then used[c.seat] = true end end
	local i = 1
	while used[i] do i += 1 end
	return i
end

local function dropBeast(c: Camper)
	local b = c.beast
	if not b then return end
	b.an:untrack()
	b.part:Destroy()
	c.beast = nil
end
-- "bolha*" = Bolha brilhante
local function setBeast(c: Camper, front: any)
	local want = if type(front) == "string" then front else ""
	if c.beast and c.beast.front == want then return end
	dropBeast(c)
	local id = want:gsub("%*$", "")
	local sp = Cards.Species[id]
	if not sp then return end
	-- ao lado da pessoa, um pouco para trás: não tapa nem o fogo nem ela
	local out = Vector3.new(c.at.X - W.Fires[c.fire].pos.X, 0, c.at.Z - W.Fires[c.fire].pos.Z).Unit
	local pos = ground(c.at + Vector3.new(-out.Z, 0, out.X) * 3.2 + out * 0.8)
	local size = sp.size * 1.5
	local part = spotPart(pos + Vector3.new(0, 1.7, 0))
	local bb, an = Animator.billboard(part, { kind = "creature", species = id, shiny = want ~= id }, size, size * 0.5 - 1.6, true)
	bb.Parent = part
	an:play("appear")
	c.beast = { front = want, part = part, an = an }
end

local function sit(p: Player, fire: string, rig: any)
	local seat = freeSeat(fire)
	local at = ground(M.seatAt(fire, seat))
	local goal = at + Vector3.new(0, 3, 0)
	local from = rig.root.Position
	local part = spotPart(from)
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = HD.appearanceOf(p) }, 6.2, 0.1)
	bb.Parent = part
	an:setMirror(rig.anim.mirror == true)
	rig.bb.Enabled = false
	rig.seat = an
	local c: Camper = {
		fire = fire, seat = seat, rig = rig, part = part, an = an, beast = nil, unplate = HD.plate(an.holder, p), at = at,
		app = p:GetAttributeChangedSignal("App"):Connect(function() an.spec.appearance = HD.appearanceOf(p) an:destroy() an:_show() end),
	}
	campers[p] = c
	-- anda até o lugar e só então senta
	local secs = math.clamp((goal - from).Magnitude / 16, 0.2, 0.7)
	an:play("walk")
	UI.tween(part, secs, { Position = goal })
	task.delay(secs, function()
		if campers[p] ~= c then return end
		an:setBase("sit")
		an:play("idle")
		setBeast(c, p:GetAttribute("Front"))
	end)
end
local function rise(p: Player)
	local c = campers[p]
	if not c then return end
	campers[p] = nil
	c.app:Disconnect()
	c.unplate()
	dropBeast(c)
	c.an:untrack()
	c.part:Destroy()
	if c.rig.seat == c.an then c.rig.seat = nil end
	if c.rig.bb.Parent then c.rig.bb.Enabled = true end
end

function M.start()
	folder = Instance.new("Folder") folder.Name = "CampCircle" folder.Parent = workspace
	Players.PlayerRemoving:Connect(rise)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local cam = workspace.CurrentCamera
			if not cam then continue end
			for p in campers do if not p.Parent then rise(p) end end
			local asleep = Rules.habit((RS:GetAttribute("Clock") :: number?) or 12) == "sleep"
			for _, p in Players:GetPlayers() do
				local fire = p:GetAttribute("Resting")
				local f = if type(fire) == "string" then W.Fires[fire] else nil
				local rig = HD.rig(p)
				local here = f ~= nil and rig ~= nil and rig.root.Parent ~= nil and p:GetAttribute("InBattle") == nil
					and (rig.root.Position - f.pos).Magnitude < REACH and (cam.CFrame.Position - f.pos).Magnitude < SEE
				local c = campers[p]
				-- renasceu, foi para outra fogueira ou levantou
				if c and (not here or c.rig ~= rig or c.fire ~= fire) then rise(p) c = nil end
				if not here then continue end
				if not c then sit(p, fire :: string, rig) continue end
				if c.an.base == "sit" then setBeast(c, p:GetAttribute("Front")) end
				-- de frente para o fogo, de qualquer lado que a câmera olhe
				local d = (f.pos - c.at):Dot(cam.CFrame.RightVector)
				if math.abs(d) > 1 then
					c.an:setMirror(d < 0)
					if c.beast then c.beast.an:setMirror(d < 0) end
				end
				if c.beast then c.beast.an:setBase(if asleep then "sleep" else "idle") end
			end
		end
	end)
end
return M
