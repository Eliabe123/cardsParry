--!strict
-- O desenho do Poço da praça: as lembranças que passam na queda, o "z" do ronco, o saco de ouro, as bolhas de luz e a escrita da plaquinha.
-- Só monta e posiciona; quem dá vida é Controllers/WellWorld (na vila) e Lib/WellFall (na queda).
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Pixel = require(script.Parent.Pixel)
local W = require(RS.Shared.Configs.Well)
local Text = require(RS.Shared.Configs.Text)
local A = {}
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
-- o poço no mapa: mesmo lugar e giro de Server/Map/Village
A.At = CFrame.new(W.Pos) * CFrame.Angles(0, math.rad(20), 0)

-- ===== desenhos em pixel =====
local PAL: { [string]: Color3 } = {
	k = rgb(26, 18, 40), w = rgb(250, 246, 236), g = rgb(168, 172, 196), G = rgb(104, 106, 138), y = rgb(255, 208, 92), o = rgb(226, 142, 54),
	r = rgb(232, 78, 82), R = rgb(160, 42, 62), b = rgb(76, 130, 222), c = rgb(140, 218, 250), n = rgb(112, 204, 128), t = rgb(170, 112, 72), T = rgb(112, 68, 52), s = rgb(238, 222, 184), S = rgb(190, 164, 122),
}
local G: { [string]: { string } } = {
	shoe = { "............", "..kkkkk.....", "..krrrwk....", "..krrrrk....", "..krrrwk....", "..krrrrkk...", "..krrrrwrkk.", "..krrrrrrrrk", "..kRRRrrrrrk", "..kwwwwwwwwk", "..kkkkkkkkkk", "............" },
	kite = { ".....kk.....", "....kyrk....", "...kyyrrk...", "..kyyyrrrk..", ".kyyyyrrrrk.", ".kbbbbnnnnk.", "..kbbbnnnk..", "...kbbnnk...", "....kbnk....", ".....kk.....", "......k.kr..", ".......kkrr." },
	sock = { "....kkkkkk..", "....kwwwwk..", "....kbbbbk..", "....kwwwwk..", "....kbbbbk..", "....kwwwwk..", "...kkbbbbk..", ".kkwwwwwwk..", "kbbwwwwwwk..", "kbbbwwwwk...", ".kbbkkkk....", "..kk........" },
	duck = { "kkkkkkkkkkkk", "ksrrsrrsrrsk", "ksssssssssSk", "ksssskkksssk", "kssskyykossk", "kssskyyyoosk", "kskskyyksssk", "kskykyyyykSk", "kskyyyyyykSk", "ksskkkkkkssk", "kSrrrsrrrrSk", "kkkkkkkkkkkk" },
	pail = { "...kkkkkk...", "..kg....gk..", ".kg......gk.", ".kkkkkkkkkk.", ".kTTTTTTTTk.", ".kttttttttk.", ".kggggggggk.", "..kttttttk..", "..kttttttk..", "..kggggggk..", "..kTttttTk..", "..kkkkkkkk.." },
	sack = { "...kk..kk...", "...kskksk...", "....kssk....", "....kRRk....", "...ksssskk..", "..ksssssssk.", ".kssskyksssk", ".ksskyyyksSk", ".kssskyksSSk", ".kSsssssSSSk", "..kSSSSSSSk.", "...kkkkkkk.." },
	zee = { "............", "..kkkkkkkk..", "..kwwwwwwk..", "..kwwwwwwk..", "..kkkkwwkk..", "...kkwwkk...", "..kkwwkk....", "..kwwkkkkk..", "..kwwwwwwk..", "..kwwwwwwk..", "..kkkkkkkk..", "............" },
	well = { "..kkkkkkkk..", ".kbbbbbbbbk.", "kbbbbbbbbbbk", "kkkkkkkkkkkk", "..kt....tk..", "..kt....tk..", "..kt....tk..", ".kggggggggk.", ".kGccccccGk.", ".kggGgggGgk.", ".kgGgggGggk.", ".kkkkkkkkkk." },
}
for name, g in G do assert(#g == 12, name) for i, r in g do assert(#r == 12, name .. i) end end
A.Memories = { "shoe", "kite", "sock", "duck", "pail" }
-- um quadro transparente do tamanho pedido, com o desenho dentro
function A.pic(parent: Instance, name: string, size: UDim2, pos: UDim2, z: number?): Frame
	local f = UI.frame(parent, { Name = "Pic_" .. name, Size = size, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = z or 2 })
	Pixel.render(G[name], PAL, f)
	return f
end

-- ===== o ar em cima da boca: "z" enquanto ronca, bolhas de luz com letras soltas depois que acorda =====
-- um letreiro só, com tudo dentro. A boca fica no pé dele
type Mote = { f: GuiObject, x: number, t: number, rate: number, size: number, sway: number }
export type Air = { bb: BillboardGui, motes: { Mote }, zees: { { f: Frame, t: number, size: number, dir: number } } }
A.AirHigh = 13
local LETTERS = { "o", "i", "?", "e", "c" }
function A.air(at: BasePart): Air
	local bb = Instance.new("BillboardGui")
	bb.Name = "WellAir" bb.Size = UDim2.fromScale(11, A.AirHigh) bb.StudsOffsetWorldSpace = Vector3.new(0, A.AirHigh / 2, 0) bb.LightInfluence = 0 bb.Brightness = 1.3 bb.MaxDistance = 150 bb.Adornee = at
	bb.Parent = at
	return { bb = bb, motes = {}, zees = {} }
end
function A.awake(a: Air, color: Color3, less: boolean)
	for _, m in a.motes do m.f:Destroy() end
	a.motes = {}
	for i = 1, if less then 5 else 13 do
		local letter = i % 3 == 0
		local tone = if i % 4 == 0 then WHITE else color:Lerp(WHITE, (i % 3) * 0.2)
		local f: GuiObject
		if letter then
			f = UI.new("TextLabel", a.bb, { Name = "Letter", BackgroundTransparency = 1, Text = LETTERS[(i // 3 - 1) % #LETTERS + 1], Font = Enum.Font.Arcade, TextScaled = true, TextColor3 = tone, TextStrokeTransparency = 0.5, AnchorPoint = Vector2.new(0.5, 0.5) })
		else f = UI.frame(a.bb, { Name = "Mote", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = tone }) end
		table.insert(a.motes, { f = f, x = 0.36 + (i * 0.37 % 1) * 0.28, t = i / 13 + (i * 0.61 % 1) * 0.2, rate = 0.16 + (i * 0.43 % 1) * 0.14, size = if letter then 0.085 else 0.02 + (i % 3) * 0.011, sway = i * 1.7 })
	end
end
function A.asleep(a: Air) for _, m in a.motes do m.f:Destroy() end a.motes = {} end
function A.zee(a: Air, i: number)
	local f = A.pic(a.bb, "zee", UDim2.fromScale(0, 0), UDim2.fromScale(0.5, 0.8), 4)
	table.insert(a.zees, { f = f, t = -(i - 1) * 0.42, size = 0.08 + i * 0.045, dir = i })
end
local function snap(v: number): number return math.floor(v * 64 + 0.5) / 64 end
-- boost = quanto elas correm (há gente lá embaixo, ou ele acabou de acordar)
function A.airStep(a: Air, dt: number, now: number, boost: number)
	for _, m in a.motes do
		m.t = (m.t + dt * m.rate * boost) % 1
		local k = m.t
		-- nasce pequena na água, abre para os lados ao passar do telhado e some no alto
		local s = m.size * math.clamp(k * 6, 0, 1) * math.clamp((1 - k) * 4, 0, 1)
		local out = 1 + math.max(0, k - 0.12) * 4.2
		m.f.Position = UDim2.fromScale(snap(0.5 + (m.x - 0.5) * out + math.sin(now * 1.3 + m.sway) * 0.025), snap(0.98 - k * 0.94))
		m.f.Size = UDim2.fromScale(s, s * 11 / A.AirHigh)
	end
	for i = #a.zees, 1, -1 do
		local z = a.zees[i]
		z.t += dt * 0.62
		if z.t >= 1 then z.f:Destroy() table.remove(a.zees, i)
		else
			local k = math.max(0, z.t)
			local s = z.size * math.clamp(k * 5, 0, 1) * math.clamp((1 - k) * 5, 0, 1)
			z.f.Position = UDim2.fromScale(snap(0.62 + k * 0.24 + math.sin(k * 9) * 0.03), snap(0.72 - k * 0.6))
			z.f.Rotation = math.sin(k * 7 + z.dir) * 12
			z.f.Size = UDim2.fromScale(s, s * 11 / A.AirHigh)
		end
	end
end

-- ===== a plaquinha QUEM FOI MAIS FUNDO =====
export type Row = { name: string, n: number }
export type Board = { gui: SurfaceGui, key: string, fill: (Data) -> () }
export type Data = { rows: { Row }, mine: { n: number, place: number? }, here: boolean, known: boolean, live: string?, best: number? } -- mine.n = o da semana; best = o de sempre
local CREAM, GOLD, DARK = rgb(255, 238, 204), rgb(255, 208, 92), rgb(44, 28, 26)
local EMPTY = { pt = "Ninguém desceu esta semana. O poço finge que não liga.", en = "Nobody has gone down this week. The well pretends not to care." }
local WET = { pt = "A tinta ainda está molhada. Como tudo aqui.", en = "The ink is still wet. Like everything here." }
local NOBODY = { pt = "Fundo: ninguém achou ainda", en = "Bottom: nobody has found it yet" }
local ME = { pt = "Você", en = "You" }
local NEVER = { pt = "Você ainda não desceu", en = "You haven't gone down yet" }
local PPS, WIDE = 50, 320 -- 6,4 passos de largura
function A.board(face: BasePart): Board
	local old = face:FindFirstChild("WellWrite") if old then old:Destroy() end
	local g = Instance.new("SurfaceGui")
	g.Name = "WellWrite" g.Face = Enum.NormalId.Back g.PixelsPerStud = PPS g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 90 g.LightInfluence = 0.2
	g.Parent = face
	-- a letra daqui é do mundo, como a das outras placas: o tamanho da letra das Opções não mexe nela
	local function text(parent: Instance, s: string, x: number, y: number, w: number, h: number, size: number, color: Color3, o: { [string]: any }?): TextLabel
		local l = UI.label(parent, s, { Own = true, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), TextSize = size, Font = Enum.Font.GothamBold, TextColor3 = color, TextStrokeColor3 = DARK, TextStrokeTransparency = 0.2, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		if o then for k, v in o do (l :: any)[k] = v end end
		return l
	end
	local CENTER = Enum.TextXAlignment.Center
	local b: Board = { gui = g, key = "", fill = nil :: any }
	function b.fill(d)
		local key = Text.lang .. tostring(d.here) .. tostring(d.known) .. (d.live or "") .. d.mine.n .. "/" .. (d.mine.place or 0) .. "/" .. (d.best or 0)
		for _, r in d.rows do key ..= r.name .. r.n end
		if key == b.key then return end
		b.key = key
		g:ClearAllChildren()
		text(g, Text.pick(W.Board.title), 8, 4, WIDE - 16, 34, 25, GOLD, { TextXAlignment = CENTER, TextScaled = true })
		text(g, Text.pick(if d.here then W.Board.here else W.Board.week), 8, 38, WIDE - 16, 20, 16, CREAM, { Name = "Which", TextXAlignment = CENTER })
		local n = math.min(#d.rows, W.Board.size)
		if n == 0 then text(g, Text.pick(if d.known then EMPTY else WET), 26, 76, WIDE - 52, 130, 23, CREAM, { Name = "Empty", TextXAlignment = CENTER, TextWrapped = true, TextTruncate = Enum.TextTruncate.None }) end
		for i = 1, n do
			local r, y, me = d.rows[i], 60 + (i - 1) * 34, d.mine.place == i
			if me then -- além da cor, a sua linha tem a setinha
				UI.frame(g, { Name = "MyRow", Size = UDim2.fromOffset(WIDE - 8, 32), Position = UDim2.fromOffset(4, y), BackgroundColor3 = GOLD, BackgroundTransparency = 0.72 })
				UI.frame(g, { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(9, y + 11), Rotation = 45, BackgroundColor3 = GOLD })
			else text(g, tostring(i), 8, y, 22, 32, 20, CREAM:Lerp(DARK, 0.3)) end
			text(g, r.name, 32, y, 216, 32, 24, if i == 1 then GOLD else CREAM, { Name = "Row" .. i })
			text(g, tostring(r.n), 250, y, 60, 32, 26, if i == 1 then GOLD else CREAM, { TextXAlignment = Enum.TextXAlignment.Right })
		end
		-- a sua linha: sempre lá, dentro ou fora dos cinco
		UI.frame(g, { Size = UDim2.fromOffset(WIDE - 24, 2), Position = UDim2.fromOffset(12, 232), BackgroundColor3 = CREAM, BackgroundTransparency = 0.5 })
		if d.mine.n > 0 then
			text(g, Text.pick(ME) .. (if d.mine.place then "  #" .. d.mine.place else ""), 32, 235, 216, 30, 22, GOLD, { Name = "Mine" })
			text(g, tostring(d.mine.n), 250, 235, 60, 30, 26, GOLD, { TextXAlignment = Enum.TextXAlignment.Right })
		else text(g, if (d.best or 0) > 0 then Text.pick(W.Goal.line):format(d.best) else Text.pick(NEVER), 8, 235, WIDE - 16, 30, 19, GOLD, { Name = "Mine", TextXAlignment = CENTER }) end
		text(g, d.live or Text.pick(NOBODY), 6, 266, WIDE - 12, 26, 17, if d.live then rgb(150, 224, 255) else CREAM:Lerp(DARK, 0.25), { Name = "Live", TextXAlignment = CENTER, TextScaled = d.live ~= nil })
	end
	return b
end
return A
