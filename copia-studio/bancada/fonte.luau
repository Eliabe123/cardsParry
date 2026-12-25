--!nocheck
-- Mede larguras de texto direto do arquivo da fonte (hmtx + cmap), sem kerning
local fs = require("@lune/fs")
local F = {}
-- fontes do Roblox instalado neste PC (so leitura)
local DIR = (function() local base = "C:/Users/" .. require("@lune/process").env.USERNAME .. "/AppData/Local/Roblox/Versions/" for _, v in fs.readDir(base) do local p = base .. v .. "/content/fonts/" if fs.isDir(p) then return p end end return base end)()
F.DIR = DIR -- obra D: a página de conferência usa as mesmas fontes
local function u16(b, o) return buffer.readu8(b, o) * 256 + buffer.readu8(b, o + 1) end
local function i16(b, o) local v = u16(b, o) return if v >= 32768 then v - 65536 else v end
local function u32(b, o) return u16(b, o) * 65536 + u16(b, o + 2) end
function F.load(name)
	local b = buffer.fromstring(fs.readFile(DIR .. name))
	local n = u16(b, 4)
	local tab = {}
	for i = 0, n - 1 do local o = 12 + i * 16 tab[buffer.readstring(b, o, 4)] = { u32(b, o + 8), u32(b, o + 12) } end
	local f = { b = b, tab = tab }
	f.upem = u16(b, tab.head[1] + 18)
	f.asc, f.desc, f.gap = i16(b, tab.hhea[1] + 4), i16(b, tab.hhea[1] + 6), i16(b, tab.hhea[1] + 8)
	f.nh = u16(b, tab.hhea[1] + 34)
	local os2 = tab["OS/2"][1]
	f.tAsc, f.tDesc, f.tGap, f.wAsc, f.wDesc = i16(b, os2 + 68), i16(b, os2 + 70), i16(b, os2 + 72), u16(b, os2 + 74), u16(b, os2 + 76)
	-- cmap formato 4
	local c = tab.cmap[1]
	local best
	for i = 0, u16(b, c + 2) - 1 do local o = c + 4 + i * 8 local off = c + u32(b, o + 4) if u16(b, off) == 4 then best = off end end
	f.cmap = best
	return f
end
local function glyph(f, cp)
	local b, o = f.b, f.cmap
	local seg = u16(b, o + 6) // 2
	for i = 0, seg - 1 do
		local e = u16(b, o + 14 + i * 2)
		if cp <= e then
			local s = u16(b, o + 16 + seg * 2 + i * 2)
			if cp < s then return 0 end
			local delta = i16(b, o + 16 + seg * 4 + i * 2)
			local roff = o + 16 + seg * 6 + i * 2
			local r = u16(b, roff)
			if r == 0 then return (cp + delta) % 65536 end
			local g = u16(b, roff + r + (cp - s) * 2)
			return if g == 0 then 0 else (g + delta) % 65536
		end
	end
	return 0
end
-- largura em "em"
function F.em(f, text)
	local w = 0
	for _, cp in utf8.codes(text) do
		local g = glyph(f, cp)
		local i = math.min(g, f.nh - 1)
		w += u16(f.b, f.tab.hmtx[1] + i * 4) / f.upem
	end
	return w
end
return F
