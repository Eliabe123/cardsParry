--!strict
-- Painel de teste: só aparece no Studio. Cada Issue acrescenta o seu botão com TestPanel.add.
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local T = UI.T
local P = {}
local entries: { { name: string, fn: () -> () } } = {}
local list: Frame? = nil
local function rebuild()
	if not list then return end
	for _, c in list:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	for _, e in entries do
		UI.button(list, e.name, e.fn, { Size = UDim2.new(1, -8, 0, 32), TextSize = 12 })
	end
end
function P.add(name: string, fn: () -> ())
	for i, e in entries do if e.name == name then entries[i].fn = fn rebuild() return end end
	table.insert(entries, { name = name, fn = fn })
	rebuild()
end
function P.start()
	if not RunService:IsStudio() then return end
	local g = UI.gui("TestPanel", 90)
	local toggle = UI.button(g, "TESTE", nil, { Size = UDim2.fromOffset(60, 26), Position = UDim2.new(0, 4, 1, -32), TextSize = 12, ZIndex = 90 })
	local box = UI.panel(g, { Size = UDim2.fromOffset(190, 240), Position = UDim2.new(0, 4, 1, -276), Visible = false, ZIndex = 90 })
	local scroll = UI.new("ScrollingFrame", box, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4 })
	UI.new("UIListLayout", scroll, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", scroll, { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) })
	list = scroll :: any
	toggle.Activated:Connect(function() box.Visible = not box.Visible end)
	-- Comando de fora (testes automáticos): LocalPlayer:SetAttribute("DevCmd", "nome do botão")
	local lp = game:GetService("Players").LocalPlayer
	lp:GetAttributeChangedSignal("DevCmd"):Connect(function()
		local n = lp:GetAttribute("DevCmd")
		if type(n) ~= "string" or n == "" then return end
		lp:SetAttribute("DevCmd", "")
		for _, e in entries do if e.name == n then task.spawn(e.fn) lp:SetAttribute("DevAck", n) return end end
		lp:SetAttribute("DevAck", "?" .. n)
	end)
	rebuild()
	-- atalho para abrir o painel pelos testes automáticos
	P.gui = g
end
return P
