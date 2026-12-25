--!strict
-- Fogueira viva: quem está descansando (atributo Resting, escrito pelo servidor) senta na roda, de frente para o fogo,
-- com a carta da frente do deck ao lado. Todos veem. É só desenho: o corpo de verdade continua onde a pessoa parou.
-- Quem senta vê a roda inteira, de frente. Fechar o menu não levanta: levanta quem anda, conversa ou entra em luta.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local W = require(RS.Shared.Configs.World)
local Cards = require(RS.Shared.Configs.Cards)
local Rules = require(RS.Shared.Logic.WorldRules)
local Net = require(RS.Shared.NetClient)
local HD = require(script.Parent.HD2D)
local WorldCamera = require(script.Parent.WorldCamera)
local M = {}
-- lugares na roda, a partir do fogo (x = direita, z = para a câmera): primeiro os do fundo, depois os da frente, e ninguém
-- na frente de ninguém. O terceiro número é o lado da criatura. Os moradores, de noite, sentam mais longe (World.Npcs, seat).
local SEATS = { { -6.4, -4.8, 1 }, { 6.4, -4.8, -1 }, { -4.6, 4.8, -1 }, { 4.6, 4.8, 1 }, { -10.4, -6, -1 }, { 10.4, -6, 1 }, { -11.6, 4.8, -1 }, { 11.6, 4.8, 1 } }
local REACH = 24 -- o corpo tem de estar perto do fogo
local SEE = 170 -- da câmera: mais longe que isto não desenha
type Beast = { front: string, part: Part, an: any, size: number }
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
	local s = SEATS[(i - 1) % #SEATS + 1]
	local k = 1 + 0.7 * ((i - 1) // #SEATS) -- roda cheia: abre outra atrás
	return W.Fires[fire].pos + Vector3.new(s[1] * k, 0, s[2] * k)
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
	-- ao lado da pessoa: não tapa nem o fogo nem ninguém
	local size = sp.size * 1.5
	local side = SEATS[(c.seat - 1) % #SEATS + 1][3]
	local pos = ground(c.at + Vector3.new(side * (1.6 + size * 0.36), 0, if c.at.Z < W.Fires[c.fire].pos.Z then -1.2 else 0.4))
	local part = spotPart(pos + Vector3.new(0, 1.7, 0))
	local bb, an = Animator.billboard(part, { kind = "creature", species = id, shiny = want ~= id }, size, size * 0.5 - 1.6, true)
	bb.Parent = part
	an:play("appear")
	c.beast = { front = want, part = part, an = an, size = size }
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
	if p == Players.LocalPlayer then Sfx.play("step", 0.1) end
	UI.tween(part, secs, { Position = goal })
	task.delay(secs, function()
		if campers[p] ~= c then return end
		an:setBase("sit")
		an:play("idle")
		setBeast(c, p:GetAttribute("Front"))
	end)
end
-- levantar é o caminho de volta: o boneco anda do banco até onde o corpo está. Em luta, saída ou renascimento é na hora
local RISE = 0.2
local function rise(p: Player)
	local c = campers[p]
	if not c then return end
	campers[p] = nil
	local rig = c.rig
	c.app:Disconnect()
	dropBeast(c)
	local function done()
		c.unplate()
		c.an:untrack()
		c.part:Destroy()
		-- sentou de novo nesse meio tempo: quem manda agora é o desenho novo
		if rig.seat ~= c.an then return end
		rig.seat = nil
		if rig.bb.Parent then rig.bb.Enabled = true end
	end
	local far = if rig.root.Parent then (rig.root.Position - c.part.Position).Magnitude else math.huge
	if not p.Parent or not rig.bb.Parent or p:GetAttribute("InBattle") ~= nil or far > REACH * 1.5 then return done() end
	c.an:setBase("idle")
	c.an:play("walk")
	if p == Players.LocalPlayer then Sfx.play("step", 0.1) end
	local from, t0 = c.part.Position, os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / RISE, 0, 1)
		local there = rig.root.Parent ~= nil and p:GetAttribute("InBattle") == nil
		if there then c.part.Position = from:Lerp(rig.root.Position, k) end -- o corpo pode estar andando
		if k >= 1 or not there then
			conn:Disconnect()
			done()
		end
	end)
end

-- o que tem de caber na tela: o fogo e, de cada um da roda, dos pés ao nome, e a criatura
local function ring(fire: string): { Vector3 }
	local pts = {}
	local cast = {}
	local function box(p: Vector3, half: number, tall: number)
		table.insert(pts, p + Vector3.new(-half, 0, 0)) table.insert(pts, p + Vector3.new(half, 0, 0))
		table.insert(pts, p + Vector3.new(-half, tall, 0)) table.insert(pts, p + Vector3.new(half, tall, 0))
	end
	box(W.Fires[fire].pos, 2.5, 5)
	for _, c in campers do
		if c.fire ~= fire then continue end
		box(c.at, 2.2, 7.2)
		table.insert(cast, c.at + Vector3.new(0, 3, 0))
		if c.beast then box(c.beast.part.Position - Vector3.new(0, 1.7, 0), c.beast.size / 2, c.beast.size) table.insert(cast, c.beast.part.Position) end
	end
	WorldCamera.cast = cast
	return pts
end
-- a câmera de quem está na roda, e a hora de levantar
local asked = 0
local function mine()
	local lp = Players.LocalPlayer
	local c = campers[lp]
	if not c then return WorldCamera.leaveCamp() end
	local busy = lp:GetAttribute("Dialog") or lp:GetAttribute("Cinema") or lp:GetAttribute("Arena")
	if not lp:GetAttribute("MenuOpen") and (busy or c.rig.humanoid.MoveDirection.Magnitude > 0.1) and os.clock() - asked > 0.5 then
		asked = os.clock()
		Net.fire("HubClosed", true)
	end
	if not busy and not WorldCamera.filming() then WorldCamera.camp(W.Fires[c.fire].pos, function() return ring(c.fire) end) end
end

function M.start()
	folder = Instance.new("Folder") folder.Name = "CampCircle" folder.Parent = workspace
	Players.PlayerRemoving:Connect(rise)
	local function look()
		local cam = workspace.CurrentCamera
		if not cam then return end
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
		mine()
	end
	-- a própria pessoa senta e levanta no mesmo instante; os outros, na próxima olhada
	Players.LocalPlayer:GetAttributeChangedSignal("Resting"):Connect(look)
	task.spawn(function() while true do task.wait(0.25) look() end end)
end
return M
