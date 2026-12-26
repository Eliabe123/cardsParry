--!strict
-- Música do jogo: as partituras estão em Lib/Songs e tocam sobre sons que já vêm com o Roblox, afinados nota por nota.
-- Humores: world (calmo: cada lugar tem o seu tema, que toca uma vez e descansa; de noite mais lento e ralo), battle (duas músicas, pelo elemento do inimigo),
-- boss (cada Chefe com o seu tom, passo e baixo; sobe de tom e de peso a cada fase, e a fase nova traz uma parte nova), victory e defeat (vinhetas).
-- Na hora de se defender a melodia e o prato param, para o aviso do golpe ficar limpo. Com pouca vida o som abafa e o coração bate;
-- quando a pessoa volta, quatro compassos com a oitava de cima e o prato cheio: a virada.
-- O Rank de Estilo soma camadas: D só o essencial, C o prato, B a segunda voz, A a caixa em dobro, S a oitava de cima, SS o brilho.
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
local Lib = script.Parent.Parent.Lib
local Sfx = require(Lib.Sfx)
local Songs = require(Lib.Songs)
local Mixer = require(Lib.Mixer)

local M = {}
-- hz: nota de verdade de cada gravação, medida com AudioAnalyzer. Sem isto o baixo e a melodia ficavam meio tom um do outro
-- pan: lugar de cada voz, da esquerda (-1) à direita (1). As três notas do acorde se abrem; baixo e bumbo ficam no meio
local INST: { [string]: { id: string, hz: number, vol: number, wet: boolean, voices: number, pan: { number }, echo: boolean? } } = {
	bass = { id = "rbxasset://sounds/bass.wav", hz = 66.4, vol = 0.42, wet = false, voices = 4, pan = { 0 } },
	bell = { id = "rbxasset://sounds/electronicpingshort.wav", hz = 919, vol = 0.62, wet = true, voices = 8, pan = { -0.2 }, echo = true },
	pad = { id = "rbxasset://sounds/electronicpingshort.wav", hz = 919, vol = 0.34, wet = true, voices = 9, pan = { -0.9, 0, 0.9 } },
	wood = { id = "rbxasset://sounds/button.wav", hz = 182, vol = 0.2, wet = true, voices = 6, pan = { -0.7, 0.7 } },
	kick = { id = "rbxasset://sounds/button.wav", hz = 182, vol = 0.5, wet = false, voices = 3, pan = { 0 } },
	snare = { id = "rbxasset://sounds/snap.mp3", hz = 1046, vol = 0.2, wet = false, voices = 3, pan = { 0.2 } },
	hat = { id = "rbxasset://sounds/switch.mp3", hz = 1139, vol = 0.3, wet = false, voices = 4, pan = { 0.55 } },
}
-- tema de cada lugar; onde não há lugar nenhum (estrada) continua o tema do último
local PLACES: { [string]: string } = { village = "village", pond = "pond", ruins_fire = "ruins", hill = "hill", forest = "forest", meadow = "world", lair = "lair" }
local SECOND = { Water = true, Lightning = true, Wind = true } -- elementos que lutam com a segunda música
-- cada Chefe com o seu peso. key = tom, step = passo, drive = desenho do baixo
local BOSS: { [string]: { key: number, step: number, drive: { number } } } = {
	forjao = { key = 0, step = 1, drive = { 0, 0, 12, 0, 7, 0, 12, 7 } }, -- martelo na bigorna
	tocaia = { key = -3, step = 1.12, drive = { 0, 0, 0, 12, 0, 0, 7, 0 } }, -- passos pesados debaixo da terra
	ventania = { key = 2, step = 0.92, drive = { 0, 7, 12, 7, 0, 7, 12, 19 } }, -- vento que não para
}
local mood, low, stage, defending, rank = "world", false, 1, false, 1
local kind = "" -- elemento da criatura ou espécie do Chefe da luta
local here, wanted, since, rest = "village", "village", 0, 0
local at = 0 -- colcheia da partitura
local lume = 0
local lap = 0 -- voltas desde que a fase do Chefe começou: par = a parte da fase, ímpar = o tema
local TURN = 32 -- virada: 4 compassos
local turn = 0 -- colcheias que faltam da virada
local running = false
local bus: { fader: AudioFader, filter: AudioFilter, send: AudioFader, echo: AudioEcho }? = nil
local pool: { [string]: { list: { AudioPlayer }, i: number } } = {}
local rng = Random.new()

local wire = Mixer.wire
local function build()
	local root = Instance.new("Folder") root.Name = "Music" root.Parent = SoundService
	local function add(class: string, name: string): any local i = Instance.new(class) i.Name = name i.Parent = root return i end
	local wet, dry = add("AudioFader", "Wet"), add("AudioFader", "Dry")
	local reverb = add("AudioReverb", "Room") reverb.DecayTime = 2.2 reverb.WetLevel = -9 reverb.HighCutFrequency = 6000
	local filter = add("AudioFilter", "Muffle") filter.FilterType = Enum.AudioFilterType.Lowpass12dB filter.Frequency = 20000
	local fader = add("AudioFader", "Volume")
	-- o eco responde à melodia do outro lado, no compasso da música, e enche o vazio entre as notas
	local send, echo = add("AudioFader", "Send"), add("AudioEcho", "Echo")
	send.Volume = 0 echo.DryLevel = -80 echo.WetLevel = 0 echo.Feedback = 0.34 echo.DelayTime = 0.9
	wire(send, echo) wire(echo, Mixer.pan("eco", 0.55, wet))
	wire(wet, reverb) wire(reverb, filter) wire(dry, filter) wire(filter, fader) wire(fader, Mixer.bus("Music"))
	bus = { fader = fader, filter = filter, send = send, echo = echo }
	for name, d in INST do
		local list = {}
		for i = 1, d.voices do
			local p = Instance.new("AudioPlayer") p.Name = name p.Asset = d.id p.Parent = root
			wire(p, Mixer.pan(if d.wet then "sala" else "seco", d.pan[(i - 1) % #d.pan + 1], if d.wet then wet else dry))
			if d.echo then wire(p, send) end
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

local function boss_(): any return BOSS[kind] or BOSS.forjao end
local function songNow(): any
	if mood == "world" then return (Songs :: any)[here] end
	if mood == "battle" and SECOND[kind] then return Songs.battle2 end
	if mood == "boss" and stage > 1 and lap % 2 == 0 then return (Songs :: any)["boss" .. stage] or Songs.boss end
	return (Songs :: any)[mood]
end
local function play(song: any, i: number)
	local bar, pos = math.floor(i / 8) % song.bars + 1, i % 8
	local chord, root = song.chords[bar], song.bass[bar]
	local mel = song.melody[i % (song.bars * 8)]
	if mood == "world" then
		local st: Songs.Style = song.style
		local night = not st.inside and isNight()
		if pos == 0 then for _, n in chord do note("pad", n, st.pad * (if night then 0.83 else 1)) end note("bass", root, st.low) end
		if pos == 4 and st.fifth and not night then note("bass", root + 7, st.low * 0.66) end
		if mel then
			if st.lead == "bell" then note("bell", mel.midi + st.shift + (if night and st.shift < 12 then 12 else 0), (if night then 0.42 else 0.85) * (if st.shift >= 12 then 0.6 else 1))
			else note("wood", mel.midi + st.shift, 1.3) note("bell", mel.midi + st.shift, if night then 0.2 else 0.32) end
		end
		-- arpejo de madeira: some de noite e não disputa com a melodia
		if st.arp > 0 and not night and (pos % 2 == 1 or song.melody[(bar - 1) * 8] == nil) then note("wood", chord[(pos * 2 + bar) % 3 + 1] + 12, st.arp * (if mel then 0.6 else 1)) end
		-- a música da vila cresce com o Lume: 1 chama = passos de gente na rua, 2 = alguém canta junto, 3 = o sino responde lá em cima
		if here == "village" and not night then
			if lume >= 1 then if pos == 0 or pos == 5 then note("kick", 45, 0.3) elseif pos == 2 or pos == 6 then note("hat", 88, 0.22) end end
			if lume >= 2 and mel then
				local under = nil
				for _, n in chord do for _, oct in { 0, 12, 24 } do local v = n + oct if v < mel.midi - 2 and (not under or v > under) then under = v end end end
				if under then note("wood", under + st.shift, 0.6) end
			end
			if lume >= 3 and (pos == 3 or pos == 7) then note("bell", chord[(bar + pos) % 3 + 1] + 24, 0.2) end
		end
		if st.anvil and bar % 2 == 1 and (pos == 0 or pos == 3) then note("hat", 80, 0.35) note("bell", 97, 0.08) end
	elseif mood == "battle" or mood == "boss" then
		local boss = mood == "boss"
		local who = boss_()
		local up = if boss then who.key + (stage - 1) * 2 else 0 -- cada fase do Chefe sobe um tom
		if pos == 0 then for _, n in chord do note("pad", n + up, 0.8) end end
		local b = root + (if boss then who else BOSS.forjao).drive[pos + 1] + up
		if boss or not defending or pos % 2 == 0 then note("bass", b, if pos % 4 == 0 then 1 else 0.6) end
		if pos == 0 or pos == 4 or (pos == 3 and not defending) or (boss and stage >= 2 and pos == 7) then note("kick", 42, 1) end
		if pos == 2 or pos == 6 then note("snare", 78, if defending then 0.55 else 1) end
		if boss and stage >= 3 and pos % 4 == 3 then note("kick", 47, 0.7) end -- última fase: o tambor corre
		-- o prato usa o mesmo clique do aviso de golpe: na defesa ele se cala
		if not defending and (if rank >= 5 or turn > 0 then true elseif rank >= 2 then pos % 2 == 1 else pos % 4 == 3) then note("hat", 92, rng:NextNumber(0.5, 0.9) * (if pos % 2 == 1 then 1 else 0.5)) end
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
			if rank >= 5 or turn > 0 then note("bell", mel.midi + up + 12, if turn > 0 then 0.55 else 0.4) end
		end
		if rank >= 6 and not defending and pos % 2 == 1 then note("bell", chord[(pos + bar) % 3 + 1] + up + 24, 0.28) end
	elseif mood == "victory" or mood == "defeat" then
		local v = if mood == "victory" then 1 else 0.75
		if pos == 0 then for _, n in chord do note("pad", n, v) end note("bass", root, v) end
		if mel then note("bell", mel.midi, 1.1 * v) note("wood", mel.midi, 0.7 * v) end
	end
	-- coração
	if low and mood ~= "victory" and mood ~= "defeat" and (pos == 0 or pos == 1) and bar % 2 == 1 then note("kick", 34, 1.5) end
end

-- who = de quem é a luta: o elemento da criatura ou a espécie do Chefe
function M.set(m: string, who: string?)
	kind = who or ""
	if m == mood then return end
	if m == "world" then rest = os.clock() + 1 end
	mood = m
	at, lap, turn = 0, 0, 0 -- cada humor começa do começo da frase
	defending = false
	rank = 1
end
function M.get(): string return mood end
-- lugar em que a pessoa está (World.Zones, "village" ou "lair")
function M.place(id: string?)
	local to = PLACES[id or ""]
	if to and to ~= wanted then wanted = to since = os.clock() end
end
function M.where(): string return here end
function M.setLume(n: number) lume = n end -- quantas chamas a pessoa acendeu (LumeController)
function M.setStage(n: number)
	if n ~= stage and mood == "boss" then at, lap = 0, 0 end -- a parte nova entra junto com o rugido
	stage = n
end
function M.setRank(n: number) rank = n end -- 1 = D ... 6 = SS
function M.setLife(frac: number)
	if low and frac >= 0.3 then turn = TURN end
	low = frac < 0.3 and frac > 0
	if low then turn = 0 end
end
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
		local cut = if low and mood ~= "victory" and mood ~= "defeat" then 1400 else 20000
		b.filter.Frequency += (cut - b.filter.Frequency) * k
		-- eco: largo no mundo calmo, curto na luta, nenhum na hora de se defender
		local reply = if mood == "world" then 0.34 elseif defending or low then 0 else 0.16
		b.send.Volume += (reply - b.send.Volume) * k
		local t = os.clock()
		if t < due then return end
		if mood == "world" then
			-- pássaro de dia, também enquanto a trilha descansa
			if vol > 0 and t > nextChirp and not isNight() then nextChirp = t + rng:NextNumber(7, 16) chirp() end
			-- lugar novo: precisa durar um pouco, e a troca espera o fim do compasso. Filme e conversa tocam o tema da fogueira
			local to = if lp:GetAttribute("Cinema") then "camp" else wanted
			if to ~= here and (to == "camp" or here == "camp" or t - since > 2.5) and (at % 8 == 0 or t < rest) then here = to at = 0 rest = math.min(rest, t) end
			if t < rest then due = t + 0.2 return end
		end
		local song = songNow()
		local step = song.step
		if mood == "boss" then step *= boss_().step * (1 - 0.06 * (stage - 1)) elseif mood == "world" and not song.style.inside and isNight() then step *= 1.25 end
		due = if t - due > 0.25 then t + step else due + step -- relógio absoluto: o ritmo não atrasa com a tela lenta
		if at >= song.bars * 8 then
			at = 0
			lap += 1
			if mood == "victory" or mood == "defeat" then mood = "world" rest = t + 7 return end
			-- o tema do lugar descansa entre uma volta e outra: o som do lugar também é música
			if mood == "world" and here ~= "camp" then rest = t + rng:NextNumber(30, 55) * (if isNight() then 1.3 else 1) return end
			song = songNow() -- no Chefe, a volta seguinte pode ser outra parte
		end
		if at == 0 then b.echo.DelayTime = step * 3 end
		if vol > 0 then play(song, at) end
		at += 1
		turn = math.max(0, turn - 1)
	end)
end
return M
