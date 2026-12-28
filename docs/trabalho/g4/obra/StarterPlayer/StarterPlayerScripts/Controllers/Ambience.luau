--!strict
-- Som do lugar: vento que muda com o clima, chuva, água da lagoa e do poço, estalo de fogueira e grilo de noite.
-- Os marcos das trilhas também soam: a pedra furada assobia, os cata-ventos estalam e, de noite, alguém martela perto do ferreiro de pedra.
-- Só sons que vêm com o Roblox. Em luta e em cena tudo baixa, para o aviso do golpe ficar limpo.
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.Configs.World)
local Sfx = require(script.Parent.Parent.Lib.Sfx)
local Mixer = require(script.Parent.Parent.Lib.Mixer)
local Marks = require(script.Parent.Landmarks)
local lp = Players.LocalPlayer
local A = {}
local POND = Vector3.new(-48, 0, 52)
-- volume do vento e da chuva em cada clima
local AIR = { Clear = 0.35, Wind = 1.1, Rain = 0.6, Storm = 1.6 }
local RAIN = { Rain = 1, Storm = 1.7 }
A.level = {} :: { [string]: number } -- o que está soando agora (os testes leem)

local wire = Mixer.wire
function A.start()
	local root = Instance.new("Folder") root.Name = "Ambience" root.Parent = SoundService
	local master = Instance.new("AudioFader") master.Name = "Volume" master.Volume = 0 master.Parent = root
	wire(master, Mixer.bus("Place"))
	-- um laço contínuo com filtro próprio
	local function loop(name: string, asset: string, speed: number, kind: Enum.AudioFilterType, freq: number, x: number?): (AudioFader, AudioFilter)
		local p = Instance.new("AudioPlayer") p.Name = name p.Asset = asset p.PlaybackSpeed = speed p.Looping = true p.Volume = 3 p.Parent = root
		local f = Instance.new("AudioFilter") f.FilterType = kind f.Frequency = freq f.Parent = p
		local v = Instance.new("AudioFader") v.Name = "Gain" v.Volume = 0 v.Parent = p
		wire(p, f) wire(f, v) wire(v, Mixer.pan("lugar", x or 0, master))
		p:Play()
		return v, f
	end
	-- dois ventos quase iguais, um de cada lado: o ar fica largo
	local wind, windTone = loop("Wind", "rbxasset://sounds/action_falling.ogg", 0.9, Enum.AudioFilterType.Lowpass12dB, 900, -0.8)
	local wind2, windTone2 = loop("Wind2", "rbxasset://sounds/action_falling.ogg", 0.83, Enum.AudioFilterType.Lowpass12dB, 900, 0.8)
	local rain = loop("Rain", "rbxasset://sounds/action_falling.ogg", 3.4, Enum.AudioFilterType.Highpass12dB, 1500)
	local water = loop("Water", "rbxasset://sounds/action_swim.mp3", 0.62, Enum.AudioFilterType.Lowpass12dB, 1800)
	local whistle, whistleTone = loop("Whistle", "rbxasset://sounds/action_falling.ogg", 1.7, Enum.AudioFilterType.Bandpass, 1100)
	whistleTone.Q = 7
	-- sons soltos: estalo e grilo
	local function shot(asset: string): AudioPlayer
		local p = Instance.new("AudioPlayer") p.Asset = asset p.Parent = root
		wire(p, master)
		return p
	end
	local crack = { shot("rbxasset://sounds/clickfast.wav"), shot("rbxasset://sounds/snap.mp3") }
	local cricket = { shot("rbxasset://sounds/electronicpingshort.wav"), shot("rbxasset://sounds/electronicpingshort.wav") }
	local rng = Random.new()
	local clack, anvil = shot("rbxasset://sounds/clickfast.wav"), shot("rbxasset://sounds/metal.mp3")
	local vanes = {}
	for i = 1, 5 do vanes[i] = W.Marks["vane" .. i].pos end
	local nextCrack, nextCricket, turn, nextClack, nextClang = 0, 0, 0, 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock()
		local k = math.min(1, dt * 1.6)
		local cam = workspace.CurrentCamera
		local root0 = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if root0 then root0.Position elseif cam then cam.CFrame.Position else Vector3.zero
		local inFight = lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil
		local vol = if Sfx.muted then 0 else Sfx.volume * (if inFight then 0.25 elseif lp:GetAttribute("Cinema") then 0.5 else 1)
		master.Volume += (vol - master.Volume) * k
		local weather = RS:GetAttribute("Weather") or "Clear"
		-- rajadas: o vento respira em vez de ser um chiado parado
		local gust = 0.7 + 0.3 * math.sin(t * 0.31) + 0.25 * math.noise(t * 0.4, 7)
		local high = math.clamp(at.Y / 40, 0, 0.6) -- no alto do morro venta mais
		local air = math.clamp(((AIR :: any)[weather] or 0.35) * gust + high * 0.5, 0, 3) * 0.75
		wind.Volume += (air - wind.Volume) * k
		wind2.Volume += (air * (1 + 0.35 * math.sin(t * 0.23)) - wind2.Volume) * k -- a rajada passa de um lado para o outro
		windTone.Frequency = 500 + 700 * math.clamp(gust, 0, 1.4)
		windTone2.Frequency = windTone.Frequency * 0.88
		rain.Volume += (((RAIN :: any)[weather] or 0) - rain.Volume) * k
		local pond = Vector2.new(at.X - POND.X, at.Z - POND.Z).Magnitude
		water.Volume += (1.2 * (1 - math.clamp((pond - 14) / 34, 0, 1)) - water.Volume) * k
		-- de 0 (longe) a 1 (perto)
		local function near(p: Vector3, from: number, to: number): number return 1 - math.clamp((Vector2.new(at.X - p.X, at.Z - p.Z).Magnitude - from) / (to - from), 0, 1) end
		whistle.Volume += (near(W.Marks.rock.pos, 10, 46) * math.clamp(gust * ((AIR :: any)[weather] or 0.35) * 5, 0.9, 4) - whistle.Volume) * k
		whistleTone.Frequency = 760 + 620 * math.clamp(gust, 0, 1.4)
		A.level = { vento = wind.Volume, chuva = rain.Volume, agua = water.Volume, assobio = whistle.Volume, geral = master.Volume }
		if inFight or vol <= 0 then return end
		if t > nextCrack then
			nextCrack = t + rng:NextNumber(0.12, 0.7)
			local near = math.huge
			for _, f in CollectionService:GetTagged("Fogueira") do if f:IsA("BasePart") then near = math.min(near, (f.Position - at).Magnitude) end end
			local v = 1 - math.clamp((near - 6) / 26, 0, 1)
			if v > 0 then
				local p = crack[rng:NextInteger(1, 2)]
				p.PlaybackSpeed = rng:NextNumber(0.35, 0.9) p.Volume = v * rng:NextNumber(0.05, 0.2) p.TimePosition = 0 p:Play()
			end
		end
		if t > nextClack then
			local v, fast, broken = 0, 1, false
			for i, p in vanes do local n = near(p, 5, 26) if n > v then v, fast, broken = n, 0.8 + i * 0.4, Marks.vanes[i] == "still" end end
			nextClack = t + 1.05 / (fast * (if weather == "Storm" then 3 elseif weather == "Wind" then 2.1 else 1)) -- uma pá por estalo
			if broken then nextClack = t + rng:NextNumber(1.8, 3.6) end -- quebrado: um rangido grave de vez em quando
			if v > 0 then clack.PlaybackSpeed = if broken then rng:NextNumber(0.2, 0.26) else rng:NextNumber(0.5, 0.58) clack.Volume = v * (if broken then 0.2 else 0.12) clack.TimePosition = 0 clack:Play() end
		end
		local clock = game.Lighting.ClockTime
		if t > nextClang and (clock >= 19.5 or clock < 5) then
			local v = near(W.Marks.smith.pos, 14, 62)
			nextClang = t + (if v > 0 then rng:NextNumber(12, 30) else 2)
			if v > 0 and rng:NextNumber() < 0.7 then
				task.spawn(function() for i = 1, 2 do anvil.PlaybackSpeed = 0.5 - i * 0.02 anvil.Volume = v * 0.4 / i anvil.TimePosition = 0 anvil:Play() task.wait(0.62) end end)
			end
		end
		if t > nextCricket and (clock >= 19.5 or clock < 5) and weather ~= "Rain" and weather ~= "Storm" then
			nextCricket = t + rng:NextNumber(0.9, 2.4)
			turn = turn % 2 + 1
			local p, high0, v = cricket[turn], rng:NextNumber(4.4, 4.9), rng:NextNumber(0.03, 0.08)
			task.spawn(function() for _ = 1, 3 do p.PlaybackSpeed = high0 p.Volume = v p.TimePosition = 0 p:Play() task.wait(0.07) end end)
		end
	end)
end
return A
