--!strict
-- #33 Mundo vivo: dia/noite, clima com antecipação (o vento muda antes da chuva) e NPCs com horário:
-- de dia no trabalho, no começo da noite na fogueira, de madrugada na porta de casa.
-- Chave WorldLife desligada: a hora para de manhã, com céu limpo, e cada morador fica no trabalho.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local W = require(RS.Shared.Configs.World)
local B = require(RS.Shared.Configs.BalanceConfig)
local Flags = require(RS.Shared.Configs.Flags)
local Rules = require(RS.Shared.Logic.WorldRules)
local Ground = require(script.Parent.Parent.Map.Ground)
local S = {}
local DAY_SECONDS = B.World.DayLengthSeconds -- um dia inteiro dura 10 minutos
local START_CLOCK = 9
local WALK_SPEED = 5 -- studs por segundo
local STOP_NEAR, STOP_MAX = 7, 40 -- a caminho, o morador para quando alguém chega perto, mas não fica preso para sempre
local rng = Random.new()

local function on(): boolean return Flags.isOn("WorldLife") end
-- altura do chão naquele ponto (sobe a escada do morro do Tito em vez de atravessar)
local function onGround(p: Vector3): Vector3 return Vector3.new(p.X, Ground.y(p.X, p.Z, p.Y + 3) + 0.5, p.Z) end
-- caminho que contorna casas e cercas; sem caminho, vai em linha reta
local function route(from: Vector3, to: Vector3): { Vector3 }
	local path = PathfindingService:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false, WaypointSpacing = 4 })
	local ok = pcall(function() path:ComputeAsync(from + Vector3.new(0, 1, 0), to) end)
	if not ok or path.Status ~= Enum.PathStatus.Success then return { to } end
	local list = {}
	for i, w in path:GetWaypoints() do if i > 1 then table.insert(list, w.Position) end end
	table.insert(list, to)
	return list
end
local function someoneNear(pos: Vector3): boolean
	for _, pl in Players:GetPlayers() do
		local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and not pl:GetAttribute("InBattle") and Vector2.new(r.Position.X - pos.X, r.Position.Z - pos.Z).Magnitude < STOP_NEAR then return true end
	end
	return false
end

local function setWeather(w: string) RS:SetAttribute("Weather", w) end
-- espera em pedaços: chave desligada no meio da chuva limpa o céu na hora
local function weather(w: string, secs: number)
	if not on() then return end
	setWeather(w)
	local left = secs
	while left > 0 and on() do left -= task.wait(math.min(left, 1)) end
end

local function setClock(c: number)
	Lighting.ClockTime = c
	RS:SetAttribute("Night", c >= 19 or c < 5)
	RS:SetAttribute("Clock", math.floor(c * 10) / 10)
end

function S.start()
	setClock(START_CLOCK)
	setWeather("Clear")
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.25)
			local now = os.clock()
			setClock(if on() then (Lighting.ClockTime + (now - last) / DAY_SECONDS * 24) % 24 else START_CLOCK)
			last = now
		end
	end)
	-- clima: Clear → Wind (aviso) → Rain → (às vezes Storm) → Clear
	task.spawn(function()
		while true do
			setWeather("Clear")
			task.wait(rng:NextNumber(70, 130))
			weather("Wind", rng:NextNumber(18, 28))
			weather("Rain", rng:NextNumber(40, 70))
			if rng:NextNumber() < 0.3 then weather("Storm", rng:NextNumber(25, 40)) end
		end
	end)
	-- moradores
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		local work: { [string]: Vector3 } = {}
		local plan: { [string]: { goal: Vector3, list: { Vector3 }, i: number, held: number } } = {}
		local step = 0.2
		while true do
			task.wait(step)
			local routine = if on() then Rules.routine(Lighting.ClockTime) else "work"
			for _, p in CollectionService:GetTagged("NpcSpot") do
				local id = p:GetAttribute("NpcId") :: string
				local def = (W.Npcs :: any)[id]
				if not work[id] then p.Position = onGround(p.Position + Vector3.new(0, 6, 0)) work[id] = p.Position end
				if p:GetAttribute("Doing") ~= routine then p:SetAttribute("Doing", routine) end -- as telas leem: trabalho, fogueira ou casa
				local goal = if routine == "fire" and def and def.seat then def.seat elseif routine == "home" and def and def.home then def.home else work[id]
				if Vector2.new(goal.X - p.Position.X, goal.Z - p.Position.Z).Magnitude < 0.3 then plan[id] = nil continue end
				local way = plan[id]
				if not way or way.goal ~= goal then
					way = { goal = goal, list = route(p.Position, goal), i = 1, held = 0 }
					plan[id] = way
				end
				if way.held < STOP_MAX and someoneNear(p.Position) then way.held += step continue end
				local left = WALK_SPEED * step
				while left > 0 and way.i <= #way.list do
					local t = way.list[way.i]
					local to = Vector3.new(t.X - p.Position.X, 0, t.Z - p.Position.Z)
					if to.Magnitude <= left then
						left -= to.Magnitude
						way.i += 1
						p.Position = onGround(Vector3.new(t.X, p.Position.Y, t.Z))
					else
						p.Position = onGround(p.Position + to.Unit * left)
						left = 0
					end
				end
				if way.i > #way.list then plan[id] = nil end
			end
		end
	end)
end
return S
