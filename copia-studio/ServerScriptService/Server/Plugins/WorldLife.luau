--!strict
-- #33 Mundo vivo: dia/noite, clima com antecipação (o vento muda antes da chuva) e NPCs com horário.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local W = require(RS.Shared.Configs.World)
local B = require(RS.Shared.Configs.BalanceConfig)
local S = { Flag = "WorldLife" }
local DAY_SECONDS = B.World.DayLengthSeconds -- um dia inteiro dura 10 minutos
local rng = Random.new()
local PathfindingService = game:GetService("PathfindingService")
local Ground = require(script.Parent.Parent.Map.Ground)
local WALK_SPEED = 5 -- studs por segundo
-- lugar de cada um em volta da fogueira da vila, de noite
local SEATS: { [string]: Vector3 } = { mara = Vector3.new(6, 0, 2), tito = Vector3.new(-6, 0, 2), brasa = Vector3.new(1, 0, 7) }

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

local function setWeather(w: string) RS:SetAttribute("Weather", w) end

function S.start()
	Lighting.ClockTime = 9
	setWeather("Clear")
	RS:SetAttribute("Night", false)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.25)
			local now = os.clock()
			Lighting.ClockTime = (Lighting.ClockTime + (now - last) / DAY_SECONDS * 24) % 24
			last = now
			local c = Lighting.ClockTime
			RS:SetAttribute("Night", c >= 19 or c < 5)
			RS:SetAttribute("Clock", math.floor(c * 10) / 10)
		end
	end)
	-- clima: Clear → Wind (aviso) → Rain → (às vezes Storm) → Clear
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(70, 130))
			setWeather("Wind")
			task.wait(rng:NextNumber(18, 28))
			setWeather("Rain")
			task.wait(rng:NextNumber(40, 70))
			if rng:NextNumber() < 0.3 then setWeather("Storm") task.wait(rng:NextNumber(25, 40)) end
			setWeather("Clear")
		end
	end)
	-- NPCs: de noite vão para perto da fogueira da vila; de dia ficam no trabalho
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		local home: { [string]: Vector3 } = {}
		local plan: { [string]: { goal: Vector3, list: { Vector3 }, i: number } } = {}
		local step = 0.2
		while true do
			task.wait(step)
			local night = RS:GetAttribute("Night") == true
			for _, p in CollectionService:GetTagged("NpcSpot") do
				local id = p:GetAttribute("NpcId") :: string
				if not home[id] then p.Position = onGround(p.Position + Vector3.new(0, 6, 0)) home[id] = p.Position end
				local goal = if night then W.Fires.village.pos + (SEATS[id] or Vector3.new(5, 0, 3)) else home[id]
				if Vector2.new(goal.X - p.Position.X, goal.Z - p.Position.Z).Magnitude < 0.3 then plan[id] = nil continue end
				local way = plan[id]
				if not way or way.goal ~= goal then
					way = { goal = goal, list = route(p.Position, goal), i = 1 }
					plan[id] = way
				end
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
			end
		end
	end)
end
return S
