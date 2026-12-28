--!strict
-- Entrada pelo Input Action System: uma ação, vários dispositivos (teclado, controle, botão de toque).
local RS = game:GetService("ReplicatedStorage")
local Text = require(RS.Shared.Configs.Text)
local I = {}
-- nome de tecla como a pessoa conhece, e não como o motor chama
local NAMES: { [string]: { pt: string, en: string } } = {
	Space = { pt = "Espaço", en = "Space" }, LeftShift = { pt = "Shift", en = "Shift" }, Return = { pt = "Enter", en = "Enter" }, Backspace = { pt = "Backspace", en = "Backspace" },
	One = { pt = "1", en = "1" }, Two = { pt = "2", en = "2" }, Three = { pt = "3", en = "3" }, Four = { pt = "4", en = "4" }, Five = { pt = "5", en = "5" }, Six = { pt = "6", en = "6" },
	Square = { pt = "Quadrado", en = "Square" }, Triangle = { pt = "Triângulo", en = "Triangle" }, Circle = { pt = "Bolinha", en = "Circle" }, Cross = { pt = "X", en = "Cross" },
}
local function nice(s: string): string
	local n = NAMES[s]
	return if n then (if Text.lang == "en" then n.en else n.pt) else s
end
local ctx: InputContext? = nil
local actions: { [string]: InputAction } = {}
local keys: { [string]: { Enum.KeyCode } } = {
	Parry = { Enum.KeyCode.Space, Enum.KeyCode.J }, Dodge = { Enum.KeyCode.LeftShift, Enum.KeyCode.K },
	Trap = { Enum.KeyCode.E, Enum.KeyCode.L }, Attack = { Enum.KeyCode.Q }, Aim = { Enum.KeyCode.R }, Tactic = { Enum.KeyCode.T },
	Confirm = { Enum.KeyCode.Return }, Cancel = { Enum.KeyCode.Backspace }, Menu = { Enum.KeyCode.M },
	Cards = { Enum.KeyCode.C }, Flask = { Enum.KeyCode.F }, Seal = { Enum.KeyCode.G }, Overdrive = { Enum.KeyCode.V }, Talk = { Enum.KeyCode.B },
	Slot1 = { Enum.KeyCode.One, Enum.KeyCode.KeypadOne }, Slot2 = { Enum.KeyCode.Two, Enum.KeyCode.KeypadTwo }, Slot3 = { Enum.KeyCode.Three, Enum.KeyCode.KeypadThree },
	Slot4 = { Enum.KeyCode.Four, Enum.KeyCode.KeypadFour }, Slot5 = { Enum.KeyCode.Five, Enum.KeyCode.KeypadFive }, Slot6 = { Enum.KeyCode.Six, Enum.KeyCode.KeypadSix },
}
local pads: { [string]: Enum.KeyCode } = { Parry = Enum.KeyCode.ButtonX, Dodge = Enum.KeyCode.ButtonB, Trap = Enum.KeyCode.ButtonY, Attack = Enum.KeyCode.ButtonR1, Aim = Enum.KeyCode.ButtonL1, Confirm = Enum.KeyCode.ButtonA, Cancel = Enum.KeyCode.ButtonB, Menu = Enum.KeyCode.ButtonSelect }
local UIS = game:GetService("UserInputService")
local STUDIO = game:GetService("RunService"):IsStudio()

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
-- o B do controle (e o Backspace) faz o mesmo que este botão de voltar, enquanto ele existir
function I.backs(b: GuiButton, fn: () -> ())
	local c = I.onPressed("Cancel", function() if not UIS:GetFocusedTextBox() then fn() end end)
	b.Destroying:Once(function() c:Disconnect() end)
end
-- Enter faz o mesmo que este botão de seguir, enquanto ele existir; não no instante em que ele aparece
function I.enters(b: GuiButton, fn: () -> ())
	local from = os.clock() + 0.35
	local c: RBXScriptConnection
	c = I.onPressed("Confirm", function(t)
		if t < from or not b.Parent or UIS:GetFocusedTextBox() then return end
		c:Disconnect()
		fn()
	end)
	b.Destroying:Once(function() c:Disconnect() end)
end
-- com o que a pessoa está jogando agora
function I.mode(): string
	if STUDIO and RS:GetAttribute("DevPad") then return "pad" end -- só para testar sem controle na mão
	local p = UIS.PreferredInput
	return if p == Enum.PreferredInput.Touch then "touch" elseif p == Enum.PreferredInput.Gamepad then "pad" else "keys"
end
function I.onMode(fn: (string) -> ()): RBXScriptConnection
	return UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() fn(I.mode()) end)
end
-- nome do botão no controle da pessoa: X no Xbox, Square no PlayStation
function I.padName(k: Enum.KeyCode): string
	local s = UIS:GetStringForKeyCode(k)
	if s == "" then s = k.Name end
	return nice((s:gsub("^Button", "")))
end
-- botão do controle ligado a esta ação, ou nada
function I.padOf(name: string): Enum.KeyCode? return pads[name] end
-- desenho do botão, que já vem com o motor (o símbolo certo de cada marca de controle)
function I.padImage(k: Enum.KeyCode): string return UIS:GetImageForKeyCode(k) end
-- Texto da tecla (ou do botão do controle) para mostrar na tela
function I.keyLabel(name: string): string
	if I.mode() == "pad" and pads[name] then return I.padName(pads[name]) end
	local k = keys[name]
	return if k then nice(k[1].Name) else ""
end
-- nome da tecla, mesmo com um controle ligado (etiqueta pequena no canto dos botões)
function I.keyName(name: string): string
	local k = keys[name]
	return if k then nice(k[1].Name) else ""
end
-- quem joga no toque não vê nome de tecla
function I.isTouch(): boolean
	return I.mode() == "touch"
end
return I
