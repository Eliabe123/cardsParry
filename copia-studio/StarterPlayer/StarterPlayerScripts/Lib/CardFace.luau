--!strict
-- A carta como objeto: frente (moldura do elemento, janela com a criatura, estrelas, Sync) e verso.
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Animator = require(script.Parent.SpriteAnimator)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local F = {}
F.RATIO = 1.4
local STARS: { [string]: number } = { Common = 1, Rare = 2, Epic = 3, Mythic = 4 }
local GOLD = Color3.fromRGB(255, 214, 90)
local INK = Color3.fromRGB(24, 16, 34)

function F.stars(rarity: string): string return string.rep("★", STARS[rarity] or 1) end

-- info: species, shiny?, sync? (com sync mostra a barra). w = largura em pixels de projeto
function F.front(parent: Instance, info: any, w: number, props: { [string]: any }?): (Frame, any, any)
	local sp = Cards.Species[info.species]
	local col: Color3 = sp.color
	local h = math.floor(w * F.RATIO)
	local card = UI.frame(parent, { Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1) })
	if props then for k, v in props do (card :: any)[k] = v end end
	UI.px(card, if info.shiny then GOLD else col:Lerp(Color3.new(1, 1, 1), 0.35), 3)
	UI.stroke(card, INK, 2)
	UI.new("UIGradient", card, { Rotation = 90, Color = ColorSequence.new(col:Lerp(INK, 0.35), col:Lerp(INK, 0.82)) })
	local k = w / 150
	UI.label(card, Text.pick(sp.name), { Size = UDim2.new(1, -16, 0, 22 * k), Position = UDim2.fromOffset(8, 5 * k), Font = T.fontBold, TextSize = 16 * k, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
	-- janela: céu claro do elemento e uma faixa de chão, para a criatura ter onde pisar
	local win = UI.frame(card, { Size = UDim2.new(1, -16, 0, 104 * k), Position = UDim2.fromOffset(8, 29 * k), BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.55), ClipsDescendants = true })
	UI.px(win, INK, 2, 6)
	UI.frame(win, { Size = UDim2.new(1, 0, 0.26, 0), Position = UDim2.fromScale(0, 0.74), BackgroundColor3 = col:Lerp(INK, 0.35) })
	UI.frame(win, { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.fromScale(0, 0.74), BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.2) })
	local side = 84 * k
	local hold = UI.frame(win, { Size = UDim2.fromOffset(side, side), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.93, 0), BackgroundTransparency = 1, ZIndex = 2 })
	local an = Animator.new(hold, { kind = "creature", species = info.species, shiny = info.shiny }):track()
	UI.label(card, F.stars(sp.rarity), { Size = UDim2.new(1, -16, 0, 16 * k), Position = UDim2.fromOffset(8, 135 * k), TextSize = 14 * k, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	UI.label(card, Text.get(sp.element) .. "  ·  " .. Text.get(sp.class), { Size = UDim2.new(1, -12, 0, 15 * k), Position = UDim2.fromOffset(6, 152 * k), TextSize = 12 * k, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 3 })
	local bar
	if info.sync then
		bar = UI.bar(card, T.parry, { Position = UDim2.new(0, 10, 1, -28 * k), Size = UDim2.new(1, -20, 0, 16 * k), ZIndex = 3 })
		bar.set(info.sync / 100, false)
		bar.text("Sync " .. info.sync .. "%")
	end
	return card, an, bar
end

function F.back(parent: Instance, w: number, props: { [string]: any }?): Frame
	local card = UI.frame(parent, { Size = UDim2.fromOffset(w, math.floor(w * F.RATIO)), BackgroundColor3 = Color3.fromRGB(44, 30, 72), ClipsDescendants = true })
	if props then for k, v in props do (card :: any)[k] = v end end
	UI.px(card, T.accent, 3)
	UI.stroke(card, INK, 2)
	for i, d in { { 0.62, Color3.fromRGB(72, 50, 112) }, { 0.44, T.accent }, { 0.36, Color3.fromRGB(44, 30, 72) }, { 0.16, T.accent } } do
		local s = w * (d[1] :: number)
		UI.frame(card, { Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = d[2], ZIndex = i + 1 })
	end
	return card
end
return F
