--!strict
-- Desenhos que a Liga e as Provas dividem: a carinha de uma criatura, o brasão (aceso ou por ganhar) e a janela modal com véu.
-- Usado por Controllers/LeagueFolk e Controllers/TrialController.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Gen = require(script.Parent.SpriteGen)
local Pixel = require(script.Parent.Pixel)
local Input = require(script.Parent.Input)
local L = require(RS.Shared.Configs.League)
local Cards = require(RS.Shared.Configs.Cards)
local M = {}
local T = UI.T

function M.face(parent: Instance, species: string, size: number, pos: UDim2, z: number?): Frame
	local col = Cards.Elements[Cards.Species[species].element] or T.dim
	local f = UI.frame(parent, { Name = "Face_" .. species, Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = col:Lerp(T.ink, 0.72), ZIndex = z or 4 })
	UI.px(f, col:Lerp(T.ink, 0.35), 1, (z or 4) + 2)
	local pic = UI.frame(f, { Size = UDim2.fromOffset(size - 4, size - 4), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = (z or 4) + 1 })
	local spec: any = { kind = "creature", species = species }
	Pixel.render(Gen.grid(spec, "stand", "open", 1), Gen.palette(spec), pic)
	return f
end

-- brasão: losango com a chama dentro; por ganhar é só o contorno com cadeado (forma e não só cor)
function M.badge(parent: Instance, id: string, on: boolean, size: number, pos: UDim2, z: number?): Frame
	local b, at = L.Badges[id], z or 4
	local f = UI.frame(parent, { Name = "Badge_" .. id, Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1, ZIndex = at })
	f:SetAttribute("On", on)
	local d = size * 0.68
	local gem = UI.frame(f, { Size = UDim2.fromOffset(d, d), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = if on then b.color else T.bg, ZIndex = at })
	UI.stroke(gem, if on then Color3.fromRGB(255, 232, 168) else T.edge, 2)
	local k = math.floor(size * 0.46)
	Icons.put(f, if on then "brasa" else "lock", k, UDim2.fromOffset((size - k) / 2, (size - k) / 2), at + 1)
	return f
end

export type Window = { gui: ScreenGui, hold: Frame, shut: (boolean?) -> () }
-- janela no meio da tela, com véu; quem abre marca "Dialog" para o resto do jogo calar
function M.window(name: string, w: number, h: number, onShut: () -> ()): Window
	local lp = Players.LocalPlayer
	local gui = UI.gui(name, 46)
	UI.scaleToFit(gui, 820, 400)
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(gui, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.25, { BackgroundTransparency = 0.3 })
	local hold = UI.panel(gui, { Name = "Window", Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, ZIndex = 2 })
	local gone = false
	local function shut(quiet: boolean?)
		if gone then return end
		gone = true
		lp:SetAttribute("Dialog", nil)
		onShut()
		if quiet then gui:Destroy() return end
		UI.leave(hold, 40, nil, "close")
		UI.tween(veil, UI.OUT, { BackgroundTransparency = 1 })
		task.delay(UI.OUT + 0.05, function() gui:Destroy() end)
	end
	local close = UI.button(hold, "X", function() shut() end, { Name = "Close", TextSize = 18, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -48, 0, 4), ZIndex = 6 })
	Input.backs(close, function() shut() end)
	UI.enter(hold, UDim2.fromOffset(0, 40), "open")
	return { gui = gui, hold = hold, shut = shut }
end
return M
