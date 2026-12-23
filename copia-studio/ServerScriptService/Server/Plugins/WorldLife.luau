--!strict
-- #33 Mundo vivo: dia/noite, clima com antecipação (o vento muda antes da chuva) e NPCs com horário.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local W = require(RS.Shared.Configs.World)
local S = { Flag = "WorldLife" }
local DAY_SECONDS = 600 -- um dia inteiro dura 10 minutos
local rng = Random.new()
local WALK_SPEED = 5 -- studs por segundo
-- lugar de cada um em volta da fogueira da vila, de noite
local SEATS: { [string]: Vector3 } = { mara = Vector3.new(6, 0, 2), tito = Vector3.new(-6, 0, 2), brasa = Vector3.new(1, 0, 7) }

-- altura do chão naquele ponto (sobe o morro do Tito em vez de atravessar)
local rp = RaycastParams.new()
rp.RespectCanCollide = true
local function onGround(p: Vector3): Vector3
	local world = workspace:FindFirstChild("World")
	if not world then return p end
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { world }
	local hit = workspace:Raycast(Vector3.new(p.X, 30, p.Z), Vector3.new(0, -40, 0), rp)
	return Vector3.new(p.X, (if hit then hit.Position.Y else 0.4) + 0.5, p.Z)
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
		local step = 0.2
		while true do
			task.wait(step)
			local night = RS:GetAttribute("Night") == true
			for _, p in CollectionService:GetTagged("NpcSpot") do
				local id = p:GetAttribute("NpcId") :: string
				if not home[id] then home[id] = p.Position p.Position = onGround(p.Position) end
				local target = if night then W.Fires.village.pos + (SEATS[id] or Vector3.new(5, 0, 3)) else home[id]
				local to = Vector3.new(target.X - p.Position.X, 0, target.Z - p.Position.Z)
				if to.Magnitude > 0.2 then
					p.Position = onGround(p.Position + to.Unit * math.min(to.Magnitude, WALK_SPEED * step))
				end
			end
		end
	end)
end
return S
