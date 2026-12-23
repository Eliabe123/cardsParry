--!strict
-- Gera os sprites 16x16 de cartas e do Treinador por código. A criatura do mapa e a carta usam o mesmo desenho.
local RS = game:GetService("ReplicatedStorage")
local Cards = require(RS.Shared.Configs.Cards)
local Pixel = require(script.Parent.Pixel)
local G = {}
local S = 16

local classShape: { [string]: { rx: number, ry: number } } = {
	Tank = { rx = 6.2, ry = 4.8 }, Duelist = { rx = 4.6, ry = 5.4 }, Mage = { rx = 4.4, ry = 5.2 },
	Support = { rx = 5.2, ry = 5.0 }, Trapper = { rx = 5.0, ry = 4.6 },
}
local function shade(c: Color3, k: number): Color3 return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1)) end

function G.palette(species: Cards.Species, shiny: boolean?, hurt: boolean?): { [string]: Color3 }
	local base = species.color
	if shiny then base = Color3.fromRGB(255, 215, 120):Lerp(base, 0.25) end
	local accent = shade(base, 0.7):Lerp(Color3.fromRGB(255, 255, 255), 0.15)
	if shiny then accent = Color3.fromRGB(190, 120, 255) end
	local p: { [string]: Color3 } = {
		b = base, o = shade(base, 0.38), l = base:Lerp(Color3.new(1, 1, 1), 0.45), a = accent, A = accent:Lerp(Color3.new(1, 1, 1), 0.5),
		e = Color3.new(1, 1, 1), k = Color3.fromRGB(20, 16, 28), f = shade(base, 0.45), m = Color3.fromRGB(120, 30, 40),
		S = Color3.fromRGB(110, 220, 255), W = Color3.new(1, 1, 1), x = Color3.fromRGB(235, 70, 70), y = Color3.fromRGB(255, 220, 120),
	}
	if hurt then for _, k in { "b", "l", "a", "A" } do p[k] = p[k]:Lerp(Color3.new(1, 1, 1), 0.75) end end
	return p
end

local function accentFor(cells: { { string } }, element: string, cx: number, top: number)
	local function set(x: number, y: number, ch: string) if y >= 1 and y <= S and x >= 1 and x <= S and cells[y][x] == "." then cells[y][x] = ch end end
	local c = math.floor(cx)
	if element == "Fire" then
		for dy, w in { 1, 1, 3, 3 } do for dx = -(w // 2), w // 2 do set(c + dx, top - 4 + dy, if dy < 3 then "A" else "a") end end
	elseif element == "Water" then
		set(c, top - 3, "A") set(c, top - 2, "a") set(c - 1, top - 1, "a") set(c, top - 1, "a") set(c + 1, top - 1, "a")
	elseif element == "Lightning" then
		set(c + 1, top - 4, "A") set(c, top - 3, "A") set(c - 1, top - 2, "a") set(c, top - 2, "a") set(c + 1, top - 1, "a")
	elseif element == "Wind" then
		set(c - 3, top - 1, "A") set(c - 2, top - 2, "a") set(c + 2, top - 2, "a") set(c + 3, top - 1, "A") set(c - 1, top - 1, "a") set(c + 1, top - 1, "a")
	else
		set(c - 2, top - 1, "a") set(c - 1, top - 2, "A") set(c, top - 1, "a") set(c + 1, top - 2, "A") set(c + 2, top - 1, "a")
	end
end

-- pose: idle | walk | attack | parry | hurt ; frame começa em 1
function G.creature(speciesId: string, pose: string, frame: number): Pixel.Grid
	local sp = Cards.Species[speciesId]
	local shape = classShape[sp.class]
	local cells = Pixel.blank(S, S)
	local cx, cy = 8.0, 9.6
	local dx, dy = 0, 0
	local feet = 0
	local mouth = false
	if pose == "idle" then dy = if frame % 2 == 0 then -1 else 0
	elseif pose == "walk" then dy = if frame % 2 == 0 then -1 else 0 feet = (frame - 1) % 4
	elseif pose == "attack" then dx = ({ 0, 1, 3, 2 })[(frame - 1) % 4 + 1] mouth = frame >= 2
	elseif pose == "parry" then dx = -1
	elseif pose == "hurt" then dx = -1 dy = 1 end
	local ccx, ccy = cx + dx, cy + dy
	local function set(x: number, y: number, ch: string) if x >= 1 and x <= S and y >= 1 and y <= S then cells[y][x] = ch end end
	-- corpo
	local top = 99
	for y = 1, S do
		for x = 1, S do
			local nx, ny = (x - ccx) / shape.rx, (y - ccy) / shape.ry
			if nx * nx + ny * ny <= 1 then
				cells[y][x] = "b"
				if y < top then top = y end
			end
		end
	end
	-- barriga
	for y = 1, S do for x = 1, S do
		if cells[y][x] == "b" then
			local nx, ny = (x - ccx) / (shape.rx * 0.6), (y - (ccy + 1.6)) / (shape.ry * 0.55)
			if nx * nx + ny * ny <= 1 then cells[y][x] = "l" end
		end
	end end
	-- contorno
	local outline: { { number } } = {}
	for y = 1, S do for x = 1, S do
		if cells[y][x] == "." then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local yy, xx = y + d[2], x + d[1]
				if yy >= 1 and yy <= S and xx >= 1 and xx <= S and (cells[yy][xx] == "b" or cells[yy][xx] == "l") then table.insert(outline, { x, y }) break end
			end
		end
	end end
	for _, o in outline do cells[o[2]][o[1]] = "o" end
	-- olhos
	local ey = math.floor(ccy - 1.2)
	local ex1, ex2 = math.floor(ccx - 2), math.floor(ccx + 1)
	if pose == "hurt" then
		set(ex1, ey, "x") set(ex2 + 1, ey, "x") set(ex1 + 1, ey + 1, "x") set(ex2, ey + 1, "x")
	else
		set(ex1, ey, "e") set(ex1 + 1, ey, "e") set(ex1, ey + 1, "k") set(ex1 + 1, ey + 1, "e")
		set(ex2, ey, "e") set(ex2 + 1, ey, "e") set(ex2, ey + 1, "e") set(ex2 + 1, ey + 1, "k")
	end
	if mouth then set(math.floor(ccx), ey + 3, "m") set(math.floor(ccx) + 1, ey + 3, "m") end
	-- acento do elemento (em cima) e traço da classe
	accentFor(cells, sp.element, ccx, top)
	local c = math.floor(ccx)
	if sp.class == "Tank" then for x = c - 4, c + 4, 2 do set(x, math.floor(ccy) + 2, "f") end
	elseif sp.class == "Duelist" then set(c + 5, math.floor(ccy), "W") set(c + 5, math.floor(ccy) - 1, "W") set(c + 5, math.floor(ccy) - 2, "W") set(c + 5, math.floor(ccy) + 1, "y")
	elseif sp.class == "Mage" then set(c + 4, math.floor(ccy) + 1, "A") set(c + 5, math.floor(ccy), "A") set(c + 4, math.floor(ccy) - 1, "A") set(c + 3, math.floor(ccy), "a")
	elseif sp.class == "Support" then set(c - 1, top - 5, "y") set(c, top - 5, "y") set(c + 1, top - 5, "y") set(c - 1, top - 4, "y") set(c + 1, top - 4, "y")
	else set(c - 5, math.floor(ccy) + 2, "a") set(c - 6, math.floor(ccy) + 3, "a") set(c - 5, math.floor(ccy) + 4, "A") end
	-- pés
	local fy = math.min(S - 1, math.floor(ccy + shape.ry) + 1)
	local fl, fr = c - 2, c + 1
	if pose == "walk" then
		if feet == 0 or feet == 2 then fl -= 1 fr += 1 end
	end
	set(fl, fy + 1, "f") set(fl + 1, fy + 1, "f") set(fr, fy + 1, "f") set(fr + 1, fy + 1, "f")
	-- escudo do Parry
	if pose == "parry" then
		for y = 4, 13 do set(15, y, "S") end
		for y = 4, 13 do set(14, y, "W") end
		set(16, 6, "S") set(16, 11, "S")
	end
	return Pixel.toGrid(cells)
end

-- ===== Treinador em camadas: corpo, cabelo, roupa, arma =====
local skinTones = { Color3.fromRGB(255, 220, 185), Color3.fromRGB(235, 185, 140), Color3.fromRGB(190, 135, 95), Color3.fromRGB(120, 80, 55), Color3.fromRGB(245, 205, 205) }
local hairColors = { Color3.fromRGB(40, 28, 24), Color3.fromRGB(225, 190, 90), Color3.fromRGB(190, 70, 50), Color3.fromRGB(60, 90, 180), Color3.fromRGB(235, 235, 240), Color3.fromRGB(150, 60, 190) }
local outfitColors = { Color3.fromRGB(70, 110, 170), Color3.fromRGB(170, 70, 80), Color3.fromRGB(70, 140, 90), Color3.fromRGB(150, 110, 60), Color3.fromRGB(110, 80, 150) }
G.Customize = { skins = #skinTones, hairColors = #hairColors, outfits = #outfitColors, hairStyles = 2, bodies = 1 }

function G.trainerPalette(app: { body: number, hair: number, outfit: number, skin: number, hairColor: number }?, hurt: boolean?): { [string]: Color3 }
	local a = app or { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }
	local skin = skinTones[((a.skin - 1) % #skinTones) + 1]
	local hair = hairColors[((a.hairColor - 1) % #hairColors) + 1]
	local outfit = outfitColors[((a.outfit - 1) % #outfitColors) + 1]
	local p: { [string]: Color3 } = {
		s = skin, r = hair, c = outfit, d = shade(outfit, 0.6), p = Color3.fromRGB(58, 52, 74), o = Color3.fromRGB(20, 16, 28),
		e = Color3.new(1, 1, 1), k = Color3.fromRGB(20, 16, 28), w = Color3.fromRGB(150, 110, 70), t = Color3.fromRGB(200, 200, 215),
		S = Color3.fromRGB(110, 220, 255), W = Color3.new(1, 1, 1), x = Color3.fromRGB(235, 70, 70), b = Color3.fromRGB(80, 60, 50),
	}
	if hurt then for k, v in p do p[k] = v:Lerp(Color3.new(1, 1, 1), 0.7) end end
	return p
end
function G.trainer(app: { body: number, hair: number, outfit: number, skin: number, hairColor: number }?, pose: string, frame: number): Pixel.Grid
	local a = app or { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 }
	local cells = Pixel.blank(S, S)
	local function set(x: number, y: number, ch: string) if x >= 1 and x <= S and y >= 1 and y <= S then cells[y][x] = ch end end
	local dy = 0
	local dx = 0
	local legPhase = 0
	if pose == "idle" then dy = if frame % 2 == 0 then 1 else 0
	elseif pose == "walk" then dy = if frame % 2 == 0 then 1 else 0 legPhase = (frame - 1) % 4
	elseif pose == "attack" then dx = ({ 0, 1, 2, 1 })[(frame - 1) % 4 + 1]
	elseif pose == "parry" then dx = -1
	elseif pose == "hurt" then dx = -1 dy = 1 end
	local x0 = 6 + dx
	local y0 = 2 + dy
	-- cabelo
	local style = ((a.hair - 1) % 2) + 1
	for x = x0, x0 + 3 do set(x, y0, "r") set(x, y0 + 1, "r") end
	set(x0 - 1, y0 + 1, "r") set(x0 + 4, y0 + 1, "r")
	if style == 2 then set(x0 - 1, y0 + 2, "r") set(x0 - 1, y0 + 3, "r") set(x0 + 4, y0 + 2, "r") end
	-- rosto
	for x = x0, x0 + 3 do set(x, y0 + 2, "s") set(x, y0 + 3, "s") end
	if pose == "hurt" then set(x0, y0 + 2, "x") set(x0 + 3, y0 + 2, "x") else set(x0, y0 + 2, "k") set(x0 + 3, y0 + 2, "k") end
	-- torso (roupa)
	for y = y0 + 4, y0 + 8 do for x = x0 - 1, x0 + 4 do set(x, y, "c") end end
	for x = x0 - 1, x0 + 4 do set(x, y0 + 8, "d") end
	set(x0 + 1, y0 + 5, "d") set(x0 + 2, y0 + 5, "d")
	-- braços
	set(x0 - 2, y0 + 5, "s") set(x0 - 2, y0 + 6, "s")
	set(x0 + 5, y0 + 5, "s") set(x0 + 5, y0 + 6, "s")
	-- pernas
	local ly = y0 + 9
	local lo = if legPhase == 0 or legPhase == 2 then 1 else 0
	for y = ly, 14 do set(x0, y, "p") set(x0 + 1, y, "p") set(x0 + 2 + lo, y, "p") set(x0 + 3 + lo, y, "p") end
	set(x0 - 1, 15, "b") set(x0, 15, "b") set(x0 + 1, 15, "b") set(x0 + 2 + lo, 15, "b") set(x0 + 3 + lo, 15, "b") set(x0 + 4 + lo, 15, "b")
	-- besta (arma do Treinador)
	local wy = y0 + 5
	for x = x0 + 6, x0 + 9 do set(x, wy, "w") end
	set(x0 + 8, wy - 1, "t") set(x0 + 8, wy + 1, "t") set(x0 + 9, wy - 1, "t") set(x0 + 9, wy + 1, "t")
	if pose == "attack" and frame >= 2 then set(x0 + 10, wy, "W") set(x0 + 11, wy, "W") end
	if pose == "parry" then for y = 3, 13 do set(14, y, "S") set(13, y, "W") end end
	-- contorno simples
	local out = {}
	for y = 1, S do for x = 1, S do
		if cells[y][x] == "." then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local yy, xx = y + d[2], x + d[1]
				if yy >= 1 and yy <= S and xx >= 1 and xx <= S and cells[yy][xx] ~= "." and cells[yy][xx] ~= "o" then table.insert(out, { x, y }) break end
			end
		end
	end end
	for _, o in out do cells[o[2]][o[1]] = "o" end
	return Pixel.toGrid(cells)
end

G.poses = { idle = { frames = 2, fps = 2.5, loop = true }, walk = { frames = 4, fps = 8, loop = true }, attack = { frames = 4, fps = 12, loop = false }, parry = { frames = 2, fps = 10, loop = false }, hurt = { frames = 2, fps = 8, loop = false } }
return G
