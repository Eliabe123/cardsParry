--!nocheck
-- Toca todas as músicas num relógio falso, com o Controllers/Music de verdade, e confere: nada quebra, o som fica na faixa,
-- o lugar troca de tema no fim do compasso, o tema descansa, a luta usa a música do elemento e as vinhetas voltam para o mundo.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local BASE = "../StarterPlayer/StarterPlayerScripts/"
local now, beats, plays, attrs, light = 100, {}, {}, {}, { ClockTime = 12 }
local made = {} -- toda peça de som criada, para seguir os fios até a saída
local ok, bad = 0, 0
local function check(c, m) if c then ok += 1 else bad += 1 print("FALHOU " .. m) end end
local function inst(class)
	local o = { ClassName = class, Volume = 0, Frequency = 20000 }
	o.Play = function(self) table.insert(plays, { t = now, n = self.Name, v = self.PlaybackSpeed, a = self.Volume }) end
	o.Ended = { Once = function() end } o.Destroy = function() end
	table.insert(made, o)
	return o
end
local rnd = { NextNumber = function(_, a, b) return (a + b) / 2 end, NextInteger = function(_, a, b) return a end }
local services = {
	SoundService = {}, RunService = { Heartbeat = { Connect = function(_, f) table.insert(beats, f) end } },
	Players = { LocalPlayer = { GetAttribute = function(_, k) return attrs[k] end } },
}
local function load(path, env)
	env.game = { GetService = function(_, n) return services[n] end, Lighting = light }
	env.Instance = { new = inst } env.Random = { new = function() return rnd end }
	env.Enum = { AudioFilterType = { Lowpass12dB = 1 }, AudioChannelLayout = { Stereo = 1 } }
	env.os = { clock = function() return now end } env.task = { spawn = function(f) f() end, wait = function() end, delay = function(_, f, ...) if select("#", ...) > 0 then f(...) end end }
	env.warn = function(m) bad += 1 print("aviso: " .. m) end
	return luau.load(luau.compile(fs.readFile(BASE .. path)), { debugName = path, environment = env, injectGlobals = true })()
end
local Songs = load("Lib/Songs.luau", {})
local Sfx = { muted = false, music = 0.5 }
local Mixer = load("Lib/Mixer.luau", {})
local lib = { Sfx = Sfx, Songs = Songs, Mixer = Mixer }
local M = load("Controllers/Music.luau", { script = { Parent = { Parent = { Lib = lib } } }, require = function(x) return x end })
M.start()
-- todo som chega à saída, passando pelo limitador, e nenhum caminho dá volta em si mesmo
local function reach(from)
	local seen, line, out, limit = {}, { from }, false, false
	while #line > 0 do
		local o = table.remove(line)
		if o.ClassName == "AudioDeviceOutput" then out = true end
		if o.ClassName == "AudioLimiter" then limit = true end
		for _, w in made do if w.ClassName == "Wire" and w.SourceInstance == o and not seen[w] then seen[w] = true table.insert(line, w.TargetInstance) end end
	end
	return out and limit
end
local voices = 0
for _, o in table.clone(made) do if o.ClassName == "AudioPlayer" then voices += 1 check(reach(o), "a voz " .. tostring(o.Name) .. " chega à saída pelo limitador") end end
check(voices > 30, "as vozes da música foram criadas")
local RealSfx = load("Lib/Sfx.luau", { script = { Parent = { Mixer = Mixer } }, require = function(x) return x end })
for _, n in { "parry", "perfect", "dodge", "hit", "cue", "hold", "go", "gosp", "special", "fake", "grunt", "roar", "click", "open", "close", "page", "step", "anvil", "break_" } do
	local before = #made
	RealSfx.play(n)
	local got = 0
	for i = before + 1, #made do local o = made[i] if o.ClassName == "AudioPlayer" then got += 1 check(reach(o), "o som " .. n .. " chega à saída pelo limitador") end end
	check(got > 0 and not RealSfx.muted, "o som " .. n .. " toca")
end
local outs = 0
for _, o in made do if o.ClassName == "AudioDeviceOutput" then outs += 1 end end
check(outs == 1, "uma saída só: " .. outs)
table.clear(plays)
local function run(sec) for _ = 1, sec * 40 do now += 0.025 for _, f in beats do f(0.025) end end end
local function since(t, name) local n = 0 for _, p in plays do if p.t >= t and (not name or p.n == name) then n += 1 end end return n end

run(8)
check(M.where() == "village", "começa na vila") check(since(100, "bass") > 5, "a vila toca")
local len = Songs.village.bars * 8 * Songs.village.step
run(len) local t0 = now run(20)
check(since(t0, "bass") == 0, "o tema descansa entre as voltas") run(40) check(since(now - 20, "bass") > 5, "e volta depois")
for _, id in { "pond", "ruins_fire", "hill", "forest", "meadow", "lair", "village" } do
	M.place(id) run(8)
	local want = ({ ruins_fire = "ruins", meadow = "world" })[id] or id
	check(M.where() == want, "lugar " .. id .. " tocou " .. M.where()) check(since(now - 4, "bass") > 0, id .. " não esperou o descanso")
	M.place(nil) run(3) check(M.where() == want, "estrada mantém o tema")
	light.ClockTime = 23 run(12) light.ClockTime = 12
end
attrs.Cinema = true run(6) check(M.where() == "camp", "filme toca a fogueira") attrs.Cinema = nil run(6) check(M.where() == "village", "e volta ao lugar")
local function bass(mood, who, stage)
	M.set(mood, who) M.setStage(stage or 1) M.setRank(6) M.setLife(0.2) run(1) local t = now run(if mood == "boss" then 22 else 6) local s, n, deep = 0, 0, 99
	for _, p in plays do if p.t >= t and p.n == "bass" then s += p.v n += 1 deep = math.min(deep, p.v) end end
	M.setDefense(true) run(3) M.setDefense(false) M.setLife(1) M.set("world")
	return s / n, n, deep -- a nota mais grave da volta inteira: as partes têm acordes diferentes, a média não serve para comparar o tom
end
local fire, water = bass("battle", "Fire"), bass("battle", "Water")
check(math.abs(fire - water) > 0.02, "duas músicas de luta")
local last = 0
for _, who in { "tocaia", "forjao", "ventania" } do
	local _, n1, p1 = bass("boss", who, 1) local _, _, p3 = bass("boss", who, 3)
	check(p3 > p1 * 1.15, who .. " sobe na última fase") check(p1 > last, who .. " tem tom próprio") last = p1
	print(("%s: baixo %.2f, %d notas em 22 s; fase 3 %.2f"):format(who, p1, n1, p3))
end
-- a parte da fase entra no começo e reveza com o tema. A melodia de cada parte é outra: compara os sinos com a partitura
do
	local BARS = { [1] = { "boss", "boss" }, [2] = { "boss2", "boss" }, [3] = { "boss3", "boss" } }
	local function first(name, stage) -- as 6 primeiras notas da partitura, no tom do Forjão
		local out, s = {}, Songs[name]
		for i = 0, s.bars * 8 - 1 do local m = s.melody[i] if m and #out < 6 then table.insert(out, m.midi + (stage - 1) * 2) end end
		return table.concat(out, " ")
	end
	local function heard(t) -- a melodia sai em dupla no mesmo instante: sino e madeira. Só os sinos com madeira junto
		local out = {}
		for i, p in plays do if p.t > t and p.n == "bell" and #out < 6 then table.insert(out, math.floor(69 + 12 * math.log(p.v * 919 / 440, 2) + 0.5)) end end
		return table.concat(out, " ")
	end
	M.set("boss", "forjao") M.setStage(1) M.setRank(1) M.setLife(1) run(3)
	for stage = 2, 3 do
		local s = Songs["boss" .. stage]
		local t = now M.setStage(stage) run(5)
		check(heard(t) == first(BARS[stage][1], stage), ("fase %d não começou com a parte dela: %s"):format(stage, heard(t)))
		local lap = s.bars * 8 * s.step * (1 - 0.06 * (stage - 1))
		run(lap - 5 + 0.3) t = now - 0.35 run(5)
		check(heard(t) == first(BARS[stage][2], stage), ("fase %d: a volta seguinte devia ser o tema: %s"):format(stage, heard(t)))
	end
	M.set("world") M.setStage(1)
	-- virada: sair da vida baixa traz a oitava de cima por 4 compassos, e só uma vez
	local function count(sec) local t = now run(sec) return since(t, "bell") end
	M.set("battle", "Fire") M.setLife(0.2) run(1) M.setLife(0.25) local quiet = count(4) M.setLife(0.5) local loud = count(4) run(4) M.setLife(0.6) local after = count(4)
	check(loud > quiet * 1.4 and after < loud, ("virada: %d sinos antes, %d nela, %d depois"):format(quiet, loud, after))
	M.set("world") M.set("battle", "Fire") after = count(6.88)
	M.setLife(0.2) M.setLife(0) M.setLife(1) M.set("world") M.set("battle", "Fire") check(count(6.88) == after, "cair e começar outra luta não é virada")
	M.set("world")
end
for _, v in { "victory", "defeat" } do M.set(v) run(Songs[v].bars * 8 * Songs[v].step + 1) check(M.get() == "world", v .. " volta para o mundo") end
local lo, hi = {}, {}
for _, p in plays do lo[p.n] = math.min(lo[p.n] or 99, p.v) hi[p.n] = math.max(hi[p.n] or 0, p.v) check(p.v > 0.05 and p.v < 8 and p.a >= 0 and p.a <= 1.2, p.n .. " fora da faixa: " .. p.v .. " vol " .. p.a) end
for n in lo do print(("%s velocidade %.2f a %.2f"):format(n, lo[n], hi[n])) end
print(("musica: %d conferidos, %d falhas"):format(ok, bad))
