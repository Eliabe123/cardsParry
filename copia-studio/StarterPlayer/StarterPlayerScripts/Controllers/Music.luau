--!strict
-- Música em camadas, tocada por um sequenciador sobre os sons nativos do Roblox (sem áudio de terceiros).
-- Humores: world (calmo), battle (tensão), boss (tensão forte), victory (vinheta). "low" soma coração + dissonância quando a vida cai.
local SoundService = game:GetService("SoundService")
local Sfx = require(script.Parent.Parent.Lib.Sfx)

local M = {}
local out: AudioDeviceOutput? = nil
local mood = "world"
local low = false
local stage = 1 -- fase do Boss: mais rápido e com mais camadas
local running = false

-- Escala menor pentatônica (semitons a partir da tônica) e progressão Am - F - C - G (raízes em semitons)
local PENTA = { 0, 3, 5, 7, 10, 12, 15, 17 }
local ROOTS = { 0, -4, 3, -2 }
local BASE = {
	bass = { id = "rbxasset://sounds/bass.wav", vol = 0.55 },
	lead = { id = "rbxasset://sounds/electronicpingshort.wav", vol = 0.22 },
	hat = { id = "rbxasset://sounds/clickfast.wav", vol = 0.14 },
	kick = { id = "rbxasset://sounds/button.wav", vol = 0.35 },
}
-- tempo por humor (passos de colcheia por segundo)
local STEP = { world = 0.42, battle = 0.27, boss = 0.22, victory = 0.2 }

local function output(): AudioDeviceOutput
	if out and out.Parent then return out end
	local o = Instance.new("AudioDeviceOutput")
	o.Name = "MusicOut"
	o.Parent = SoundService
	out = o
	return o
end

local function note(kind: string, semis: number, vol: number)
	if Sfx.muted or Sfx.music <= 0 then return end
	local b = BASE[kind]
	pcall(function()
		local p = Instance.new("AudioPlayer")
		p.Asset = b.id
		p.Volume = b.vol * vol * Sfx.music
		p.PlaybackSpeed = 2 ^ (semis / 12)
		p.Parent = SoundService
		local w = Instance.new("Wire")
		w.SourceInstance = p
		w.TargetInstance = output()
		w.Parent = p
		p.Ended:Once(function() p:Destroy() end)
		task.delay(5, function() if p.Parent then p:Destroy() end end)
		p:Play()
	end)
end

local rng = Random.new()
local lastLead = 0
local nextChirp = 0

-- Ambiente: pios curtos de passaro (dois a quatro trinados agudos), so no mundo calmo e de dia
local function chirp()
	local n = rng:NextInteger(2, 4)
	local base = rng:NextInteger(30, 38)
	task.spawn(function()
		for k = 1, n do
			note("lead", base + (if k % 2 == 0 then 3 else 0) + rng:NextInteger(-1, 1), 0.5)
			task.wait(rng:NextNumber(0.07, 0.14))
		end
	end)
end

local function step(i: number)
	local bar = math.floor((i - 1) / 16) % #ROOTS + 1
	local root = ROOTS[bar]
	local pos = (i - 1) % 16 -- 0..15 dentro do compasso
	if mood == "world" then
		if os.clock() > nextChirp and game.Lighting.ClockTime > 6 and game.Lighting.ClockTime < 19 then
			nextChirp = os.clock() + rng:NextNumber(7, 16)
			chirp()
		end
		if pos == 0 then note("bass", root - 12, 1) end
		if pos == 8 then note("bass", root - 5, 0.7) end
		if pos % 4 == 2 and rng:NextNumber() < 0.55 then
			local d = PENTA[rng:NextInteger(1, #PENTA)]
			if d == lastLead then d = PENTA[(table.find(PENTA, d) :: number) % #PENTA + 1] end
			lastLead = d
			note("lead", root + d, rng:NextNumber(0.6, 1))
		end
	elseif mood == "battle" or mood == "boss" then
		local drop = if mood == "boss" then -12 else 0
		if pos % 2 == 0 then note("bass", root - 12 + drop, if pos % 8 == 0 then 1 else 0.6) end
		if pos % 2 == 1 then note("hat", 12, rng:NextNumber(0.6, 1)) end
		if pos % 4 == 0 then note("kick", -10, 1) end
		if mood == "boss" and stage >= 2 then
			if pos % 4 == 3 then note("kick", -14, 0.8) end -- contratempo
			if pos == 8 then note("bass", root - 24 + 7, 0.7) end
		end
		if mood == "boss" and stage >= 3 then
			if pos % 8 == 4 then note("lead", root + 18, 0.8) end -- trítono agudo: perigo
			if pos % 2 == 0 then note("hat", 5, 0.8) end
		end
		if pos % 2 == 0 and rng:NextNumber() < 0.7 then
			local d = PENTA[rng:NextInteger(3, #PENTA)]
			note("lead", root + d + (if mood == "boss" and pos % 8 == 6 then 1 else 0), rng:NextNumber(0.7, 1))
		end
	elseif mood == "victory" then
		local arp = { 0, 4, 7, 12, 16, 19, 24 }
		if pos < #arp then note("lead", arp[pos + 1], 1) end
		if pos == 0 then note("bass", -12, 1) end
	end
	if low and mood ~= "victory" then
		-- coração (duas batidas) e um trítono grave por baixo
		if pos == 0 or pos == 2 then note("kick", -16, 1.3) end
		if pos == 0 then note("bass", root - 18 + 6, 0.8) end
	end
end

function M.set(m: string)
	if m == mood then return end
	mood = m
	if m == "victory" then
		task.delay(3.2, function() if mood == "victory" then mood = "world" end end)
	end
end
function M.get(): string return mood end
function M.setStage(n: number) stage = n end
function M.setLife(frac: number)
	low = frac < 0.3 and frac > 0
end

function M.start()
	if running then return end
	running = true
	task.spawn(function()
		local i = 0
		while running do
			i += 1
			if mood == "victory" and i % 16 ~= 1 then
				-- a vinheta começa sempre no início do compasso
			end
			step(i)
			task.wait((STEP[mood] or 0.4) * (if mood == "boss" then 1 - 0.09 * (stage - 1) else 1))
		end
	end)
end

return M
