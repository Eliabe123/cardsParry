--!strict
-- Partituras do jogo, compostas para ele. Uma nota é "nome:duração em colcheias"; "-" é silêncio. Cada compasso soma 8.
-- O mesmo tema aparece no mundo (calmo, dó maior), na luta (lá menor), no Chefe (mais grave), no covil dele (devagar, antes da luta) e na vitória (resolvido).
local S = {}
local NAMES = { C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 }
-- "G#4" -> 68 (número MIDI)
function S.midi(name: string): number
	local l, acc, oct = name:match("^([A-G])([#b]?)(%d)$")
	assert(l, "nota " .. name)
	return NAMES[l :: string] + (if acc == "#" then 1 elseif acc == "b" then -1 else 0) + (tonumber(oct) :: number + 1) * 12
end
-- jeito de tocar um tema calmo: quem canta a melodia e em que oitava; força do arpejo, do acorde e do baixo; fifth = baixo responde no meio do compasso;
-- anvil = martelo ao longe; inside = não muda de noite
export type Style = { lead: string, shift: number, arp: number, pad: number, low: number, fifth: boolean?, anvil: boolean?, inside: boolean? }
export type Song = { step: number, chords: { { number } }, bass: { number }, melody: { [number]: { midi: number, len: number } }, bars: number, style: Style }
local PLAIN: Style = { lead = "bell", shift = 0, arp = 0.6, pad = 0.9, low = 0.75, fifth = true }
local function chord(txt: string): { number }
	local out = {}
	for n in txt:gmatch("%S+") do table.insert(out, S.midi(n)) end
	return out
end
-- bars: { baixo, "acorde", "melodia" } por compasso
local function song(step: number, bars: { { string } }, style: Style?): Song
	local o: Song = { step = step, chords = {}, bass = {}, melody = {}, bars = #bars, style = style or PLAIN }
	for i, b in bars do
		o.bass[i] = S.midi(b[1])
		o.chords[i] = chord(b[2])
		local at = 0
		for tok in b[3]:gmatch("%S+") do
			local n, len = tok:match("^(.-):(%d+)$")
			assert(n and len, "trecho " .. tok)
			if n ~= "-" then o.melody[(i - 1) * 8 + at] = { midi = S.midi(n :: string), len = tonumber(len) :: number } end
			at += tonumber(len) :: number
		end
		assert(at == 8, ("compasso %d soma %d"):format(i, at))
	end
	return o
end
S.world = song(0.34, {
	{ "F2", "A3 C4 E4", "A4:2 C5:2 E5:3 D5:1" }, { "G2", "G3 B3 D4", "D5:3 B4:1 G4:4" }, { "E2", "G3 B3 D4", "G4:2 B4:2 D5:3 C5:1" }, { "A2", "A3 C4 E4", "C5:3 B4:1 A4:4" },
	{ "F2", "A3 C4 E4", "A4:2 C5:2 E5:2 G5:2" }, { "G2", "G3 B3 F4", "G5:3 F5:1 D5:4" }, { "C2", "G3 C4 E4", "E5:3 D5:1 C5:2 D5:2" }, { "C2", "G3 B3 E4", "C5:6 -:2" },
	-- respiro: só o acompanhamento
	{ "F2", "A3 C4 E4", "-:8" }, { "G2", "G3 B3 D4", "-:8" }, { "E2", "G3 B3 D4", "-:8" }, { "A2", "A3 C4 E4", "-:4 E5:2 G5:2" },
	{ "D2", "A3 C4 F4", "F5:2 E5:1 D5:1 A4:4" }, { "G2", "G3 B3 D4", "G4:2 B4:2 D5:4" }, { "C2", "G3 C4 E4", "E5:2 D5:1 C5:1 G4:4" }, { "A2", "A3 C4 E4", "A4:2 C5:2 E5:4" },
	{ "D2", "A3 C4 F4", "F5:3 E5:1 F5:2 A5:2" }, { "G2", "G3 B3 F4", "G5:3 F5:1 D5:4" }, { "E2", "G#3 B3 D4", "E5:3 D5:1 B4:2 G#4:2" }, { "A2", "A3 C4 E4", "A4:6 -:2" },
	{ "F2", "A3 C4 E4", "-:8" }, { "C2", "G3 C4 E4", "-:8" }, { "D2", "A3 C4 F4", "-:8" }, { "G2", "G3 C4 D4", "-:4 G4:2 G4:2" },
})
-- Cada lugar tem o seu tema. Ele toca uma vez, descansa e volta: entre uma volta e outra fica só o som do lugar.
S.village = song(0.3, {
	{ "C2", "G3 C4 E4", "E5:2 D5:1 C5:1 G4:4" }, { "F2", "A3 C4 F4", "A4:2 C5:2 A4:4" }, { "C2", "G3 C4 E4", "G4:2 C5:2 E5:3 D5:1" }, { "G2", "G3 B3 D4", "D5:6 -:2" },
	{ "C2", "G3 C4 E4", "E5:2 D5:1 C5:1 G4:4" }, { "F2", "A3 C4 F4", "A4:2 C5:2 F5:3 E5:1" }, { "G2", "G3 B3 D4", "D5:2 E5:1 D5:1 B4:2 G4:2" }, { "C2", "G3 C4 E4", "C5:6 -:2" },
	{ "A2", "A3 C4 E4", "E5:3 D5:1 C5:2 A4:2" }, { "E2", "G3 B3 E4", "B4:2 D5:2 B4:4" }, { "F2", "A3 C4 F4", "A4:2 C5:2 F5:2 A5:2" }, { "C2", "G3 C4 E4", "G5:4 E5:4" },
	{ "D2", "A3 D4 F4", "F5:3 E5:1 D5:2 F5:2" }, { "C2", "G3 C4 E4", "E5:3 D5:1 C5:2 E5:2" }, { "G2", "B3 D4 F4", "D5:2 B4:2 G4:2 B4:2" }, { "C2", "G3 C4 E4", "C5:6 -:2" },
}, { lead = "bell", shift = 0, arp = 0.55, pad = 0.8, low = 0.75, fifth = true })
-- gotas: a nota cai no meio do compasso, bem alta
S.pond = song(0.42, {
	{ "F2", "A3 C4 E4", "-:2 E5:2 C5:4" }, { "F2", "A3 C4 E4", "-:2 G5:2 E5:4" }, { "D2", "A3 C4 F4", "-:2 F5:2 C5:4" }, { "G2", "G3 B3 D4", "-:2 D5:2 B4:4" },
	{ "E2", "G3 B3 D4", "-:2 G5:2 D5:4" }, { "A2", "A3 C4 E4", "-:2 E5:2 C5:4" }, { "D2", "A3 C4 F4", "A4:4 F5:4" }, { "G2", "B3 D4 F4", "D5:4 B4:4" },
	{ "F2", "A3 C4 E4", "C5:2 E5:2 A5:4" }, { "G2", "G3 B3 D4", "G5:2 D5:2 B4:4" }, { "C2", "G3 C4 E4", "E5:2 G5:2 E5:4" }, { "F2", "A3 C4 E4", "C5:6 -:2" },
}, { lead = "bell", shift = 12, arp = 0, pad = 1, low = 0.6 })
-- a forja apagada: madeira grave e um martelo que ninguém mais bate
S.ruins = song(0.34, {
	{ "A2", "A3 C4 E4", "A4:3 B4:1 C5:4" }, { "F2", "A3 C4 F4", "A4:2 C5:2 F5:4" }, { "E2", "G#3 B3 E4", "E5:3 D5:1 B4:4" }, { "A2", "A3 C4 E4", "C5:3 B4:1 A4:4" },
	{ "D2", "A3 D4 F4", "D5:3 E5:1 F5:4" }, { "Bb2", "Bb3 D4 F4", "F5:2 D5:2 Bb4:4" }, { "E2", "G#3 B3 D4", "B4:2 D5:2 E5:4" }, { "A2", "A3 C4 E4", "A4:8" },
	{ "F2", "A3 C4 F4", "C5:4 F5:4" }, { "C2", "G3 C4 E4", "E5:3 D5:1 C5:4" }, { "Bb2", "Bb3 D4 F4", "D5:2 C5:2 Bb4:4" }, { "E2", "G#3 B3 E4", "B4:4 G#4:4" },
}, { lead = "wood", shift = 0, arp = 0, pad = 0.9, low = 0.9, anvil = true })
S.hill = song(0.27, {
	{ "G2", "G3 B3 D4", "D5:2 G5:2 F5:2 D5:2" }, { "F2", "A3 C4 F4", "C5:2 F5:2 E5:1 F5:1 C5:2" }, { "C2", "G3 C4 E4", "E5:2 G5:2 E5:2 C5:2" }, { "G2", "G3 B3 D4", "D5:4 B4:4" },
	{ "G2", "G3 B3 D4", "D5:2 G5:2 A5:2 G5:2" }, { "F2", "A3 C4 F4", "F5:2 A5:2 G5:1 F5:1 C5:2" }, { "C2", "G3 C4 E4", "G5:3 E5:1 C5:2 D5:2" }, { "G2", "G3 B3 D4", "G4:6 -:2" },
	{ "A2", "A3 C4 E4", "-:8" }, { "E2", "G3 B3 D4", "-:8" }, { "F2", "A3 C4 F4", "-:4 C5:2 F5:2" }, { "D2", "A3 D4 F4", "A5:4 F5:2 D5:2" },
	{ "C2", "G3 C4 E4", "E5:2 G5:2 C5:4" }, { "F2", "A3 C4 F4", "F5:3 E5:1 C5:4" }, { "D2", "A3 D4 F4", "D5:2 F5:2 A5:2 F5:2" }, { "G2", "G3 B3 D4", "G5:6 -:2" },
}, { lead = "bell", shift = 0, arp = 0.7, pad = 0.6, low = 0.6, fifth = true })
S.forest = song(0.38, {
	{ "D2", "A3 D4 F4", "D5:3 E5:1 F5:4" }, { "C2", "G3 C4 E4", "E5:2 C5:2 G4:4" }, { "D2", "A3 D4 F4", "A4:2 D5:2 F5:4" }, { "G2", "G3 B3 D4", "D5:2 B4:2 G4:4" },
	{ "D2", "A3 D4 F4", "-:4 A4:2 D5:2" }, { "A2", "A3 C4 E4", "E5:3 D5:1 C5:4" }, { "F2", "A3 C4 F4", "C5:2 A4:2 F5:4" }, { "G2", "G3 B3 D4", "D5:6 -:2" },
	{ "Bb2", "Bb3 D4 F4", "F5:3 D5:1 Bb4:4" }, { "F2", "A3 C4 F4", "C5:3 A4:1 F5:4" }, { "E2", "G3 B3 E4", "E5:2 B4:2 G4:4" }, { "D2", "A3 D4 F4", "D5:6 -:2" },
}, { lead = "wood", shift = -12, arp = 0, pad = 0.85, low = 0.8 })
-- fogueira: tela de abertura, cenas de conversa e filme
S.camp = song(0.46, {
	{ "F2", "A3 C4 E4", "E5:4 C5:4" }, { "C2", "G3 C4 E4", "G4:4 C5:4" }, { "D2", "A3 C4 F4", "F5:4 C5:4" }, { "A2", "A3 C4 E4", "E5:3 D5:1 E5:4" },
	{ "F2", "A3 C4 E4", "A4:4 C5:4" }, { "C2", "G3 C4 E4", "E5:4 G5:4" }, { "G2", "G3 B3 D4", "D5:4 B4:4" }, { "C2", "G3 B3 E4", "D5:3 B4:1 C5:4" },
	{ "D2", "A3 C4 F4", "A4:4 F5:4" }, { "A2", "A3 C4 E4", "E5:4 C5:4" }, { "F2", "A3 C4 F4", "C5:4 A4:4" }, { "C2", "G3 C4 E4", "E5:2 D5:2 G4:4" },
}, { lead = "bell", shift = 0, arp = 0, pad = 0.9, low = 0.55, inside = true })
-- covil: o tema do Chefe, devagar, para quem chega perto demais
S.lair = song(0.44, {
	{ "A2", "A3 C4 E4", "E5:3 F5:1 E5:4" }, { "Bb2", "Bb3 D4 F4", "D5:4 Bb4:4" }, { "A2", "A3 C4 E4", "A4:4 B4:2 C5:2" }, { "E2", "G#3 B3 E4", "B4:4 G#4:4" },
	{ "D2", "A3 D4 F4", "F5:3 A5:1 F5:4" }, { "A2", "A3 C4 E4", "E5:4 C5:4" }, { "Bb2", "Bb3 D4 F4", "D5:2 F5:2 D5:4" }, { "E2", "G#3 B3 D4", "E5:8" },
}, { lead = "wood", shift = -12, arp = 0, pad = 1, low = 1, inside = true })
S.battle = song(0.215, {
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "A2", "A3 C4 E4", "D5:2 C5:1 A4:3 G4:2" }, { "F2", "A3 C4 F4", "A4:2 A4:1 C5:1 F5:2 E5:1 D5:1" }, { "G2", "G3 B3 D4", "D5:2 E5:1 D5:1 B4:2 G4:2" },
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "C2", "G3 C4 E4", "G5:2 E5:1 D5:1 C5:2 D5:1 E5:1" }, { "F2", "A3 C4 F4", "F5:2 E5:1 D5:1 C5:2 A4:2" }, { "E2", "G#3 B3 E4", "B4:2 G#4:1 B4:1 E5:4" },
	{ "F2", "A3 C4 F4", "C5:4 A4:2 C5:2" }, { "G2", "G3 B3 D4", "D5:4 B4:2 D5:2" }, { "A2", "A3 C4 E4", "E5:6 D5:1 C5:1" }, { "A2", "A3 C4 E4", "A4:4 E4:2 A4:2" },
	{ "F2", "A3 C4 F4", "A4:2 C5:2 F5:4" }, { "G2", "G3 B3 D4", "G5:2 F5:2 D5:4" }, { "E2", "G#3 B3 E4", "E5:4 G#5:4" }, { "E2", "G#3 B3 D4", "E5:2 D5:2 B4:2 G#4:2" },
})
-- segunda música de luta (mi menor): água, vento e raio. A primeira fica com fogo e terra
S.battle2 = song(0.205, {
	{ "E2", "G3 B3 E4", "E5:1 E5:1 G5:2 F#5:1 E5:1 D5:2" }, { "C2", "G3 C4 E4", "E5:3 D5:1 C5:2 B4:2" }, { "D2", "A3 D4 F#4", "D5:1 D5:1 F#5:2 E5:1 D5:1 A4:2" }, { "E2", "G3 B3 E4", "B4:4 -:1 B4:1 D5:1 E5:1" },
	{ "E2", "G3 B3 E4", "E5:1 E5:1 G5:2 F#5:1 G5:1 A5:2" }, { "C2", "G3 C4 E4", "G5:3 F#5:1 E5:2 C5:2" }, { "A2", "A3 C4 E4", "C5:2 B4:1 A4:1 E5:2 C5:2" }, { "B2", "F#3 B3 D#4", "B4:2 D#5:2 F#5:4" },
	{ "G2", "G3 B3 D4", "D5:2 B4:1 D5:1 G5:4" }, { "D2", "A3 D4 F#4", "F#5:2 E5:1 D5:1 A4:4" }, { "C2", "G3 C4 E4", "E5:2 C5:1 E5:1 G5:4" }, { "B2", "F#3 B3 D#4", "F#5:3 E5:1 D#5:2 B4:2" },
	{ "E2", "G3 B3 E4", "G5:1 F#5:1 E5:2 B4:2 E5:2" }, { "C2", "G3 C4 E4", "E5:1 D5:1 C5:2 G4:2 C5:2" }, { "A2", "A3 C4 E4", "A4:1 B4:1 C5:2 E5:2 A5:2" }, { "B2", "F#3 B3 D#4", "B5:2 A5:1 F#5:1 D#5:2 B4:2" },
})
S.boss = song(0.195, {
	{ "A2", "A3 C4 E4", "E5:3 F5:1 E5:2 C5:2" }, { "A2", "A3 C4 E4", "A4:4 B4:2 C5:2" }, { "Bb2", "Bb3 D4 F4", "D5:3 F5:1 D5:2 Bb4:2" }, { "A2", "A3 C4 E4", "A4:6 -:2" },
	{ "D2", "A3 D4 F4", "F5:3 A5:1 F5:2 D5:2" }, { "A2", "A3 C4 E4", "E5:4 C5:2 A4:2" }, { "Bb2", "Bb3 D4 F4", "Bb4:2 D5:2 F5:4" }, { "E2", "G#3 B3 E4", "E5:4 G#5:4" },
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "F2", "A3 C4 F4", "A4:2 A4:1 C5:1 F5:2 E5:1 D5:1" }, { "Bb2", "Bb3 D4 F4", "Bb4:2 Bb4:1 D5:1 F5:2 D5:2" }, { "E2", "G#3 B3 E4", "B4:2 G#4:2 E5:4" },
})
-- Chefe, 2ª fase: o mesmo motivo (mi, fá, mi) quebra e tropeça. Cada fase alterna a sua parte com o tema
S.boss2 = song(0.195, {
	{ "A2", "A3 C4 E4", "E5:1 F5:1 E5:1 -:1 E5:1 F5:1 E5:2" }, { "Bb2", "Bb3 D4 F4", "D5:1 F5:1 D5:1 -:1 Bb4:2 D5:2" }, { "F2", "A3 C4 F4", "C5:1 F5:1 A5:2 F5:2 C5:2" }, { "E2", "G#3 B3 E4", "B4:1 E5:1 G#5:2 E5:4" },
	{ "D2", "A3 D4 F4", "F5:1 A5:1 F5:1 -:1 D5:2 F5:2" }, { "A2", "A3 C4 E4", "E5:1 C5:1 E5:1 -:1 A4:2 C5:2" }, { "Bb2", "Bb3 D4 F4", "Bb4:1 D5:1 F5:2 D5:2 F5:2" }, { "E2", "G#3 B3 D4", "E5:2 D5:1 B4:1 G#4:4" },
})
-- Chefe, 3ª fase: a melodia sobe e segura, e o tambor corre embaixo
S.boss3 = song(0.195, {
	{ "A2", "A3 C4 E4", "A5:6 G5:2" }, { "F2", "A3 C4 F4", "F5:6 E5:2" }, { "Bb2", "Bb3 D4 F4", "D5:2 F5:2 A5:4" }, { "E2", "G#3 B3 E4", "G#5:6 E5:2" },
	{ "D2", "A3 D4 F4", "A5:4 F5:2 D5:2" }, { "A2", "A3 C4 E4", "E5:4 C5:2 A4:2" }, { "Bb2", "Bb3 D4 F4", "F5:2 E5:1 F5:1 D5:4" }, { "E2", "G#3 B3 D4", "E5:2 G#5:2 B5:4" },
})
S.victory = song(0.15, {
	{ "C2", "C4 E4 G4", "G4:1 C5:1 E5:1 G5:3 E5:1 G5:1" }, { "F2", "C4 F4 A4", "A5:3 G5:1 F5:2 A5:2" }, { "G2", "B3 D4 G4", "G5:3 F5:1 D5:2 B4:2" }, { "C2", "C4 E4 G4", "C5:8" },
})
-- derrota: triste, mas termina olhando para cima
S.defeat = song(0.3, {
	{ "A2", "A3 C4 E4", "E5:3 D5:1 C5:4" }, { "F2", "A3 C4 F4", "C5:3 B4:1 A4:4" }, { "D2", "A3 D4 F4", "F5:2 E5:2 D5:4" }, { "A2", "A3 C4 E4", "E5:3 B4:1 C5:4" },
})
S.All = { "world", "village", "pond", "ruins", "hill", "forest", "camp", "lair", "battle", "battle2", "boss", "boss2", "boss3", "victory", "defeat" }
return S
