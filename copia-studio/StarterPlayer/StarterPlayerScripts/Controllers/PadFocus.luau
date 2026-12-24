--!strict
-- Controle (Xbox, PlayStation): em luta, conversa e menus, um botão da tela fica sempre selecionado com moldura dourada;
-- o direcional anda entre eles e o botão A confirma. Andando pelo mundo nada fica selecionado.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Interact = require(script.Parent.Interact)
local P = {}
local SKIP = { Interact = true, TestPanel = true, Toasts = true, ParryLab = true, SpriteGallery = true } -- estes nunca pegam o foco

-- visível de verdade: ele, os pais, e dentro da área que rola
function P.usable(b: GuiObject): boolean
	if not b:IsA("GuiButton") or not b.Selectable or not b.Active or b.AbsoluteSize.X < 20 then return false end
	local at: Instance? = b
	while at and not at:IsA("LayerCollector") do
		if at:IsA("GuiObject") and not at.Visible then return false end
		at = at.Parent
	end
	return at ~= nil and (at :: ScreenGui).Enabled
end
-- botão mais perto de onde o foco estava; na primeira vez, o marcado como primeiro ou o mais alto
function P.pick(g: Instance, near: Vector2?): GuiObject?
	local best, score = nil :: GuiObject?, math.huge
	for _, b in g:GetDescendants() do
		if b:IsA("GuiButton") and P.usable(b) then
			local c = b.AbsolutePosition + b.AbsoluteSize / 2
			local s = if near then (c - near).Magnitude elseif b:GetAttribute("PadFirst") then -1 else c.Y * 4 + c.X
			if s < score then best, score = b, s end
		end
	end
	return best
end

function P.start()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	pcall(function() GuiService.AutoSelectGuiEnabled = false end) -- o botão View abre o nosso Menu
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1 ring.Size = UDim2.new(1, 6, 1, 6) ring.Position = UDim2.fromOffset(-3, -3)
	UI.corner(ring, 10)
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 226, 120) st.Thickness = 4 st.Parent = ring
	pg.SelectionImageObject = ring
	local lastGui: Instance? = nil
	local last: Vector2? = nil
	while true do
		task.wait(0.1)
		local cur = GuiService.SelectedObject
		if Input.mode() ~= "pad" or not Interact.blocked() then
			if cur then GuiService.SelectedObject = nil end
			lastGui, last = nil, nil
			continue
		end
		-- a janela da frente que tem algum botão
		local top: ScreenGui? = nil
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and not SKIP[g.Name] and (not top or g.DisplayOrder > top.DisplayOrder) and P.pick(g) then top = g end
		end
		if not top then
			if cur then GuiService.SelectedObject = nil end
			continue
		end
		if top ~= lastGui then lastGui, last = top, nil end
		if cur and cur:IsDescendantOf(top) and P.usable(cur) then last = cur.AbsolutePosition + cur.AbsoluteSize / 2
		else GuiService.SelectedObject = P.pick(top, if top.Name == "Combat" then nil else last) end -- na luta volta sempre ao Atacar, nunca ao Selo
	end
end
return P
