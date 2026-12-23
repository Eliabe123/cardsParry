--!strict
-- Entrada pelo Input Action System: uma ação, vários dispositivos (teclado, controle, botão de toque).
local RS = game:GetService("ReplicatedStorage")
local I = {}
local ctx: InputContext? = nil
local actions: { [string]: InputAction } = {}
local keys: { [string]: { Enum.KeyCode } } = {
	Parry = { Enum.KeyCode.Space, Enum.KeyCode.J }, Dodge = { Enum.KeyCode.LeftShift, Enum.KeyCode.K },
	Trap = { Enum.KeyCode.E, Enum.KeyCode.L }, Attack = { Enum.KeyCode.Q }, Aim = { Enum.KeyCode.R }, Tactic = { Enum.KeyCode.T },
	Confirm = { Enum.KeyCode.Return }, Cancel = { Enum.KeyCode.Backspace }, Menu = { Enum.KeyCode.M },
}
local pads: { [string]: Enum.KeyCode } = { Parry = Enum.KeyCode.ButtonX, Dodge = Enum.KeyCode.ButtonB, Trap = Enum.KeyCode.ButtonY, Attack = Enum.KeyCode.ButtonR1, Aim = Enum.KeyCode.ButtonL1, Confirm = Enum.KeyCode.ButtonA }

function I.init()
	if ctx then return end
	local c = Instance.new("InputContext")
	c.Name = "CardsParryInput"
	c.Enabled = true
	c.Parent = RS
	ctx = c
	for name, list in keys do
		local a = Instance.new("InputAction")
		a.Name = name
		a.Type = Enum.InputActionType.Bool
		a.Parent = c
		for _, k in list do
			local b = Instance.new("InputBinding")
			b.KeyCode = k
			b.Parent = a
		end
		if pads[name] then
			local b = Instance.new("InputBinding")
			b.KeyCode = pads[name]
			b.Parent = a
		end
		actions[name] = a
	end
end
function I.action(name: string): InputAction I.init() return actions[name] end
-- Liga um botão de tela (toque ou mouse) a uma ação
function I.bindButton(name: string, button: GuiButton): InputBinding
	I.init()
	local b = Instance.new("InputBinding")
	b.UIButton = button
	b.Parent = actions[name]
	return b
end
function I.onPressed(name: string, fn: (t: number) -> ()): RBXScriptConnection
	I.init()
	return actions[name].Pressed:Connect(function() fn(os.clock()) end)
end
-- Texto da tecla para mostrar na tela
function I.keyLabel(name: string): string
	local k = keys[name]
	return if k then k[1].Name else ""
end
-- quem joga no toque não vê nome de tecla
function I.isTouch(): boolean
	local U = game:GetService("UserInputService")
	local ok, v = pcall(function() return (U :: any).PreferredInput == (Enum :: any).PreferredInput.Touch end)
	return if ok then v else U.TouchEnabled and not U.KeyboardEnabled
end
return I
