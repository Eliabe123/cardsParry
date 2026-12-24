--!strict
-- Partituras do jogo, compostas para ele. Uma nota é "nome:duração em colcheias"; "-" é silêncio. Cada compasso soma 8.
-- O mesmo tema aparece no mundo (calmo, dó maior), na luta (lá menor), no Chefe (mais grave) e na vitória (resolvido).
local S = {}
local NAMES = { C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 }
-- "G#4" -> 68 (número MIDI)
function S.midi(name: string): number
	local l, acc, oct = name:match("^([A-G])([#b]?)(%d)$")
	assert(l, "nota " .. name)
	return NAMES[l :: string] + (if acc == "#" then 1 elseif acc == "b" then -1 else 0) + (tonumber(oct) :: number + 1) * 12
end
export type Song = { step: number, chords: { { number } }, bass: { number }, melody: { [number]: { midi: number, len: number } }, bars: number }
local function chord(txt: string): { number }
	local out = {}
	for n in txt:gmatch("%S+") do table.insert(out, S.midi(n)) end
	return out
end
-- bars: { baixo, "acorde", "melodia" } por compasso
local function song(step: number, bars: { { string } }): Song
	local o: Song = { step = step, chords = {}, bass = {}, melody = {}, bars = #bars }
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
S.battle = song(0.215, {
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "A2", "A3 C4 E4", "D5:2 C5:1 A4:3 G4:2" }, { "F2", "A3 C4 F4", "A4:2 A4:1 C5:1 F5:2 E5:1 D5:1" }, { "G2", "G3 B3 D4", "D5:2 E5:1 D5:1 B4:2 G4:2" },
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "C2", "G3 C4 E4", "G5:2 E5:1 D5:1 C5:2 D5:1 E5:1" }, { "F2", "A3 C4 F4", "F5:2 E5:1 D5:1 C5:2 A4:2" }, { "E2", "G#3 B3 E4", "B4:2 G#4:1 B4:1 E5:4" },
	{ "F2", "A3 C4 F4", "C5:4 A4:2 C5:2" }, { "G2", "G3 B3 D4", "D5:4 B4:2 D5:2" }, { "A2", "A3 C4 E4", "E5:6 D5:1 C5:1" }, { "A2", "A3 C4 E4", "A4:4 E4:2 A4:2" },
	{ "F2", "A3 C4 F4", "A4:2 C5:2 F5:4" }, { "G2", "G3 B3 D4", "G5:2 F5:2 D5:4" }, { "E2", "G#3 B3 E4", "E5:4 G#5:4" }, { "E2", "G#3 B3 D4", "E5:2 D5:2 B4:2 G#4:2" },
})
S.boss = song(0.195, {
	{ "A2", "A3 C4 E4", "E5:3 F5:1 E5:2 C5:2" }, { "A2", "A3 C4 E4", "A4:4 B4:2 C5:2" }, { "Bb2", "Bb3 D4 F4", "D5:3 F5:1 D5:2 Bb4:2" }, { "A2", "A3 C4 E4", "A4:6 -:2" },
	{ "D2", "A3 D4 F4", "F5:3 A5:1 F5:2 D5:2" }, { "A2", "A3 C4 E4", "E5:4 C5:2 A4:2" }, { "Bb2", "Bb3 D4 F4", "Bb4:2 D5:2 F5:4" }, { "E2", "G#3 B3 E4", "E5:4 G#5:4" },
	{ "A2", "A3 C4 E4", "A4:2 A4:1 C5:1 E5:2 D5:1 C5:1" }, { "F2", "A3 C4 F4", "A4:2 A4:1 C5:1 F5:2 E5:1 D5:1" }, { "Bb2", "Bb3 D4 F4", "Bb4:2 Bb4:1 D5:1 F5:2 D5:2" }, { "E2", "G#3 B3 E4", "B4:2 G#4:2 E5:4" },
})
S.victory = song(0.15, {
	{ "C2", "C4 E4 G4", "G4:1 C5:1 E5:1 G5:3 E5:1 G5:1" }, { "F2", "C4 F4 A4", "A5:3 G5:1 F5:2 A5:2" }, { "G2", "B3 D4 G4", "G5:3 F5:1 D5:2 B4:2" }, { "C2", "C4 E4 G4", "C5:8" },
})
return S
