--!strict
-- O papel de Procurado do Seu Bento, desenhado por código: o retrato (em cores na janela, em tinta marrom no mural do mapa) e o carimbo.
-- Usado pela janela, pelo mural de madeira e pelo momento da captura (Controllers/WantedController).
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Pixel = require(script.Parent.Pixel)
local Gen = require(script.Parent.SpriteGen)
local W = require(RS.Shared.Configs.Wanted)
local M = require(RS.Shared.Configs.WantedBoard)
local Text = require(RS.Shared.Configs.Text)
local P = {}
local rgb = Color3.fromRGB
P.CREAM, P.BACK, P.INK, P.FADE, P.RED = rgb(238, 222, 184), rgb(176, 150, 112), rgb(58, 38, 28), rgb(112, 84, 60), rgb(186, 38, 38)
P.SERIF = Enum.Font.Merriweather
local SEPIA = { ["1"] = rgb(62, 40, 30), ["2"] = rgb(126, 92, 62), ["3"] = rgb(178, 142, 98), ["4"] = rgb(222, 196, 150) }

-- a mesma arte em quatro tons de tinta: menos peças na tela, e lê de longe como papel impresso
local inked: { [string]: Pixel.Grid } = {}
local function ink(key: string, grid: Pixel.Grid, pal: { [string]: Color3 }): Pixel.Grid
	if inked[key] then return inked[key] end
	local tone: { [string]: string } = { ["."] = "." }
	for ch, c in pal do
		local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
		tone[ch] = if l < 0.26 then "1" elseif l < 0.5 then "2" elseif l < 0.74 then "3" else "4"
	end
	local out = {}
	for y, row in grid do out[y] = row:gsub(".", function(ch) return tone[ch] or "." end) end
	inked[key] = out
	return out
end
-- retrato de um cartaz dentro de um quadro quadrado. app = aparência da pessoa (é a dela no cartaz "Você?")
function P.portrait(parent: Instance, id: string, app: any, print: boolean?, z: number?)
	local w = W.Posters[id]
	local spec: any = if id == "voce" then { kind = "trainer", appearance = app or {} } else { kind = "creature", species = w.species }
	local grid, pal = Gen.grid(spec, "stand", "open", 1), Gen.palette(spec)
	if print then grid, pal = ink(id .. (if id == "voce" then tostring(app and app.hair) .. tostring(app and app.prop) .. tostring(app and app.hairColor) .. tostring(app and app.outfit) else ""), grid, pal), SEPIA end
	local function one(size: number, x: number, y: number, mirror: boolean)
		local f = UI.frame(parent, { Name = "Face", Size = UDim2.fromScale(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), BackgroundTransparency = 1, ZIndex = z or 3 })
		Pixel.render(grid, pal, f, mirror)
	end
	if id == "gemeas" then one(0.72, 0.3, 0.46, false) one(0.72, 0.7, 0.58, true)
	elseif id == "espelho" then
		one(0.66, 0.27, 0.52, false) one(0.66, 0.73, 0.52, true)
		UI.frame(parent, { Size = UDim2.fromScale(0.03, 0.86), Position = UDim2.fromScale(0.485, 0.07), BackgroundColor3 = P.FADE, ZIndex = z or 3 })
	else one(1, 0.5, 0.5, false) end
end
-- carimbo vermelho torto. w, h em pixels de tela
function P.stamp(parent: Instance, w: number, h: number, pos: UDim2, z: number): Frame
	local f = UI.frame(parent, { Name = "Stamp", Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Rotation = -14, BackgroundColor3 = P.CREAM, BackgroundTransparency = 0.2, ZIndex = z })
	UI.stroke(f, P.RED, math.max(2, h / 11))
	local l = UI.label(f, Text.pick(M.Stamp), { Own = true, Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromOffset(3, 2), Font = Enum.Font.GothamBold, TextScaled = true, TextWrapped = false, TextColor3 = P.RED, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z })
	UI.new("UITextSizeConstraint", l, { MinTextSize = 11, MaxTextSize = math.max(11, math.floor(h * 0.75)) })
	return f
end
return P
