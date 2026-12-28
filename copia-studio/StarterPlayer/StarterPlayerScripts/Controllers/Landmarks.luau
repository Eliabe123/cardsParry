--!strict
-- Mexe os marcos das trilhas (peças de Server/Map/Landmarks, etiqueta "Mover"): cata-ventos e pipa seguem o vento do clima,
-- as pedras do pico flutuam, e quem mora na árvore-avó fecha os olhos quando alguém chega perto.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local World = require(RS.Shared.Configs.World)
local M = {}
-- os cinco cata-ventos da subida (StepWorld decide): "still" = quebrado, só treme; "free" = consertado, gira forte; nada = como sempre foi
M.vanes = {} :: { [number]: string }
M.kicks = {} :: { [number]: number } -- empurrão de agora em cada um, em voltas por segundo: some aos poucos
local lp = Players.LocalPlayer
local WIND = { Clear = 1, Wind = 2.1, Rain = 1.4, Storm = 3 }
local FAR = 150 -- além disso ninguém vê mexer
local SHY = 18 -- a esta distância os olhos fecham
type Mark = { kind: string, hub: CFrame, rate: number, phase: number, shut: boolean?, no: number?, at: number, turn: number, speed: number }

-- onde o conjunto está; t anda mais depressa com vento
local POSE: { [string]: (Mark, number) -> CFrame } = {
	Vane = function(k, t) return k.hub * CFrame.Angles(0, 0, (if k.no then k.turn + (t - k.at) * k.speed else t * 1.5 * k.rate) + k.phase) end,
	Float = function(k, t) return k.hub * CFrame.new(0, math.sin(t * 0.7 + k.phase) * 1.2, 0) * CFrame.Angles(0, t * 0.1, math.sin(t * 0.5 + k.phase) * 0.08) end,
	Kite = function(k, t)
		return k.hub * CFrame.new(math.sin(t * 0.55) * 4.5, math.sin(t * 1.1) * 1.5 + math.cos(t * 0.37) * 0.8, math.cos(t * 0.45) * 1.5) * CFrame.Angles(0, 0, -math.cos(t * 0.55) * 0.34 + math.sin(t * 2.3) * 0.06)
	end,
}
M.POSE = POSE

local function peek(m: Instance, k: Mark, now: number)
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local shut = (now + k.phase) % 4.3 < 0.16 or (root ~= nil and (root.Position - k.hub.Position).Magnitude < SHY)
	if shut == k.shut then return end
	k.shut = shut
	for _, p in m:GetChildren() do if p:IsA("BasePart") then p.LocalTransparencyModifier = if shut then 1 else 0 end end
end

-- quanto o cata-vento virou desde a última conferida: ganha velocidade aos poucos e, quebrado, só range no lugar
local function spin(k: Mark, t: number, step: number)
	local how, kick = M.vanes[k.no :: number], M.kicks[k.no :: number] or 0
	k.turn += k.speed * (t - k.at)
	k.at = t
	local goal = if how == "still" then math.cos(t * 0.8) * 0.05 elseif how == "free" then 2.6 * k.rate else 1.5 * k.rate
	k.speed += (goal + kick * math.pi * 2 - k.speed) * math.min(1, step * (if kick > 0.05 then 6 else 1.4))
	M.kicks[k.no :: number] = if kick > 0.05 then kick * math.max(0, 1 - step * 2) else nil
end

function M.start()
	local marks: { [Instance]: Mark } = {}
	local function add(m: Instance)
		local hub = m:GetAttribute("Hub")
		if typeof(hub) ~= "CFrame" then return end
		marks[m] = { kind = m.Name, hub = hub, rate = tonumber(m:GetAttribute("Rate")) or 1, phase = hub.X * 0.37 + hub.Z * 0.11, at = 0, turn = 0, speed = 0 }
		if m.Name == "Vane" then for i = 1, 5 do if (World.Marks["vane" .. i].pos - Vector3.new(hub.X, 0, hub.Z)).Magnitude < 4 then marks[m].no = i end end end
	end
	for _, m in CollectionService:GetTagged("Mover") do add(m) end
	CollectionService:GetInstanceAddedSignal("Mover"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Mover"):Connect(function(m) marks[m] = nil end)
	local t, acc = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 / 30 then return end
		local step = acc
		acc = 0
		t += step * (WIND[RS:GetAttribute("Weather") or "Clear"] or 1)
		local cam = workspace.CurrentCamera
		if not cam or lp:GetAttribute("Arena") then return end
		local eye = cam.CFrame.Position
		local ps, cfs = {}, {}
		for m, k in marks do
			if (k.hub.Position - eye).Magnitude > FAR then continue end
			if k.kind == "Peek" then peek(m, k, os.clock()) continue end
			local pose = POSE[k.kind]
			if not pose then continue end
			if k.no then spin(k, t, step) end
			local here = pose(k, t)
			for _, p in m:GetChildren() do
				local off = p:GetAttribute("Off")
				if typeof(off) ~= "CFrame" then continue end
				local lag = p:GetAttribute("Lag")
				table.insert(ps, p :: BasePart)
				table.insert(cfs, (if type(lag) == "number" then pose(k, t - lag) else here) * off)
			end
		end
		if #ps > 0 then workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end
return M
