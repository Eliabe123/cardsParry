--!strict
-- #33 Mundo vivo: dia/noite, clima com antecipação (o vento muda antes da chuva) e NPCs com horário.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local W = require(RS.Shared.Configs.World)
local S = { Flag = "WorldLife" }
local DAY_SECONDS = 600 -- um dia inteiro dura 10 minutos
local rng = Random.new()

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
		local home: { [string]: Vector3 } = {}
		while true do
			task.wait(3)
			local night = RS:GetAttribute("Night") == true
			for _, p in CollectionService:GetTagged("NpcSpot") do
				local id = p:GetAttribute("NpcId") :: string
				home[id] = home[id] or p.Position
				local target = if night then W.Fires.village.pos + Vector3.new(3 + #id % 3, 1, 3) else home[id]
				p.Position = p.Position:Lerp(target, 0.35)
			end
		end
	end)
end
return S
