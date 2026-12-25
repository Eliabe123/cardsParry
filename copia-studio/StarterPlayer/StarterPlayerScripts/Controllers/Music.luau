--!strict
-- Música do jogo: as partituras estão em Lib/Songs e tocam sobre sons que já vêm com o Roblox, afinados nota por nota.
-- Humores: world (calmo; de noite mais lento e ralo), battle, boss (sobe de tom e de peso a cada fase), victory (vinheta).
-- Na hora de se defender a melodia e o prato param, para o aviso do golpe ficar limpo. Com pouca vida o som abafa e o coração bate.
-- O Rank de Estilo soma camadas: D só o essencial, C o prato, B a segunda voz, A a caixa em dobro, S a oitava de cima, SS o brilho.
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local Sfx = require(Lib.Sfx)
local Songs = require(Lib.Songs)

local M = {}
-- hz: nota de verdade de cada gravação, medida com AudioAnalyzer. Sem isto o baixo e a melodia ficavam meio tom um do outro
local INST: { [string]: { id: string, hz: number, vol: number, wet: boolean, voices: number } } = {
	bass = { id = "rbxasset://sounds/bass.wav", hz = 66.4, vol = 0.42, wet = false, voices = 4 },
	bell = { id = "rbxasset://sounds/electronicpingshort.wav", hz = 919, vol = 0.62, wet = true, voices = 8 },
	pad = { id = "rbxasset://sounds/electronicpingshort.wav", hz = 919, vol = 0.34, wet = true, voices = 9 },
	wood = { id = "rbxasset://sounds/button.wav", hz = 182, vol = 0.2, wet = true, voices = 6 },
	kick = { id = "rbxasset://sounds/button.wav", hz = 182, vol = 0.5, wet = false, voices = 3 },
	snare = { id = "rbxasset://sounds/snap.mp3", hz = 1046, vol = 0.2, wet = false, voices = 3 },
	hat = { id = "rbxasset://sounds/switch.mp3", hz = 1139, vol = 0.3, wet = false, voices = 4 },
}
local mood, low, stage, defending, rank = "world", false, 1, false, 1
local at = 0 -- colcheia da partitura
local running = false
local bus: { fader: AudioFader, filter: AudioFilter, wet: AudioFader, dry: AudioFader }? = nil
local pool: { [string]: { list: { AudioPlayer }, i: number } } = {}
local rng = Random.new()

local function wire(a: Instance, b: Instance) local w = Instance.new("Wire") w.SourceInstance = a w.TargetInstance = b w.Parent = a end
local function build()
	local root = Instance.new("Folder") root.Name = "Music" root.Parent = SoundService
	local function add(class: string, name: string): any local i = Instance.new(class) i.Name = name i.Parent = root return i end
	local wet, dry = add("AudioFader", "Wet"), add("AudioFader", "Dry")
	local reverb = add("AudioReverb", "Room") reverb.DecayTime = 2.2 reverb.WetLevel = -9 reverb.HighCutFrequency = 6000
	local filter = add("AudioFilter", "Muffle") filter.FilterType = Enum.AudioFilterType.Lowpass12dB filter.Frequency = 20000
	local fader = add("AudioFader", "Volume")
	local limit = add("AudioLimiter", "Limit") limit.MaxLevel = -3
	local out = add("AudioDeviceOutput", "MusicOut")
	wire(wet, reverb) wire(reverb, filter) wire(dry, filter) wire(filter, fader) wire(fader, limit) wire(limit, out)
	bus = { fader = fader, filter = filter, wet = wet, dry = dry }
	for name, d in INST do
		local list = {}
		for _ = 1, d.voices do
			local p = Instance.new("AudioPlayer") p.Name = name p.Asset = d.id p.Parent = root
			wire(p, if d.wet then wet else dry)
			table.insert(list, p)
		end
		pool[name] = { list = list, i = 0 }
	end
end
local function note(name: string, midi: number, vol: number)
	local d, p = INST[name], pool[name]
	p.i = p.i % #p.list + 1 -- as vozes se revezam: a mais antiga é a que some
	local a = p.list[p.i]
	a.PlaybackSpeed = 440 * 2 ^ ((midi - 69) / 12) / d.hz
	a.Volume = d.vol * vol * rng:NextNumber(0.9, 1.06)
	a.TimePosition = 0
	a:Play()
end
local function isNight(): boolean local c = game.Lighting.ClockTime return c >= 19 or c < 5.5 end

-- pio de pássaro: dois a quatro trinados agudos, só de dia e no mundo calmo
local nextChirp = 0
local function chirp()
	local n, base = rng:NextInteger(2, 4), rng:NextInteger(94, 101)
	task.spawn(function() for k = 1, n do note("bell", base + (if k % 2 == 0 then 3 else 0), 0.16) task.wait(rng:NextNumber(0.07, 0.14)) end end)
end

local DRIVE = { 0, 0, 12, 0, 7, 0, 12, 7 } -- baixo da luta, uma nota por colcheia
local function play(song: any, i: number)
	local bar, pos = math.floor(i / 8) % song.bars + 1, i % 8
	local chord, root = song.chords[bar], song.bass[bar]
	local mel = song.melody[i % (song.bars * 8)]
	if mood == "world" then
		local night = isNight()
		if pos == 0 then for _, n in chord do note("pad", n, if night then 0.75 else 0.9) end note("bass", root, 0.75) end
		if pos == 4 and not night then note("bass", root + 7, 0.5) end
		if mel then note("bell", mel.midi + (if night then 12 else 0), if night then 0.42 else 0.85) end
		-- arpejo de madeira: some de noite e não disputa com a melodia
		if not night and (pos % 2 == 1 or song.melody[(bar - 1) * 8] == nil) then note("wood", chord[(pos * 2 + bar) % 3 + 1] + 12, if mel then 0.35 else 0.6) end
		if not night and os.clock() > nextChirp then nextChirp = os.clock() + rng:NextNumber(7, 16) chirp() end
	elseif mood == "battle" or mood == "boss" then
		local boss = mood == "boss"
		local up = if boss then (stage - 1) * 2 else 0 -- cada fase do Chefe sobe um tom
		if pos == 0 then for _, n in chord do note("pad", n + up, 0.8) end end
		local b = root + DRIVE[pos + 1] + up
		if boss or not defending or pos % 2 == 0 then note("bass", b, if pos % 4 == 0 then 1 else 0.6) end
		if pos == 0 or pos == 4 or (pos == 3 and not defending) or (boss and stage >= 2 and pos == 7) then note("kick", 42, 1) end
		if pos == 2 or pos == 6 then note("snare", 78, if defending then 0.55 else 1) end
		if boss and stage >= 3 and pos % 4 == 3 then note("kick", 47, 0.7) end -- última fase: o tambor corre
		-- o prato usa o mesmo clique do aviso de golpe: na defesa ele se cala
		if not defending and (if rank >= 5 then true elseif rank >= 2 then pos % 2 == 1 else pos % 4 == 3) then note("hat", 92, rng:NextNumber(0.5, 0.9) * (if pos % 2 == 1 then 1 else 0.5)) end
		if rank >= 4 and not defending and (pos == 3 or pos == 7) then note("snare", 78, if pos == 7 then 0.6 else 0.35) end
		if mel and not defending then
			note("bell", mel.midi + up, 0.95)
			note("wood", mel.midi + up - (if boss then 12 else 0), 0.8)
			if rank >= 3 then
				-- segunda voz: a nota do acorde logo abaixo da melodia
				local under = nil
				for _, n in chord do for _, oct in { 0, 12, 24 } do local v = n + oct if v < mel.midi - 1 and (not under or v > under) then under = v end end end
				if under then note("wood", under + up, 0.7) end
			end
			if rank >= 5 then note("bell", mel.midi + up + 12, 0.4) end
		end
		if rank >= 6 and not defending and pos % 2 == 1 then note("bell", chord[(pos + bar) % 3 + 1] + up + 24, 0.28) end
	elseif mood == "victory" then
		if pos == 0 then for _, n in chord do note("pad", n, 1) end note("bass", root, 1) end
		if mel then note("bell", mel.midi, 1.1) note("wood", mel.midi, 0.7) end
	end
	-- coração
	if low and mood ~= "victory" and (pos == 0 or pos == 1) and bar % 2 == 1 then note("kick", 34, 1.5) end
end

function M.set(m: string)
	if m == mood then return end
	mood = m
	at = 0 -- cada humor começa do começo da frase
	defending = false
	rank = 1
end
function M.get(): string return mood end
function M.setStage(n: number) stage = n end
function M.setRank(n: number) rank = n end -- 1 = D ... 6 = SS
function M.setLife(frac: number) low = frac < 0.3 and frac > 0 end
-- hora da defesa: só baixo e bateria
function M.setDefense(on: boolean) defending = on end

function M.start()
	if running then return end
	running = true
	local ok, err = pcall(build)
	if not ok then warn("[Music] sem áudio: " .. tostring(err)) return end
	local b = bus :: any
	local due = os.clock() + 0.5
	RunService.Heartbeat:Connect(function(dt: number)
		-- volume e abafado mudam aos poucos, nunca de estalo
		local k = math.min(1, dt * 5)
		local vol = if Sfx.muted then 0 else Sfx.music
		b.fader.Volume += (vol - b.fader.Volume) * k
		local cut = if low and mood ~= "victory" then 1400 else 20000
		b.filter.Frequency += (cut - b.filter.Frequency) * k
		local t = os.clock()
		if t < due then return end
		local song = (Songs :: any)[mood]
		local step = song.step
		if mood == "boss" then step *= 1 - 0.06 * (stage - 1) elseif mood == "world" and isNight() then step *= 1.25 end
		due = if t - due > 0.25 then t + step else due + step -- relógio absoluto: o ritmo não atrasa com a tela lenta
		if mood == "victory" and at >= song.bars * 8 then mood = "world" at = 0 return end
		if vol > 0 then play(song, at) end
		at += 1
	end)
end
return M
