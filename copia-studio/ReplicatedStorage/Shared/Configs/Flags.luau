--!strict
-- Chaves para desligar cada mecânica sem quebrar o resto.
local RS = game:GetService("ReplicatedStorage")
local defaults: { [string]: boolean } = {
	Combat = true, Capture = true, Fogueira = true, Album = true, Elites = true, FocusTree = true,
	Trainer = true, Contracts = true, Friendship = true, D20 = true, WorldLife = true, Party = true,
	DailyMemory = true, Shop = false, Tutorial = true, ReducedShake = false,
}
local Flags = {}
function Flags.isOn(name: string): boolean
	local o = RS:GetAttribute("Flag_" .. name)
	if typeof(o) == "boolean" then return o end
	return defaults[name] == true
end
function Flags.set(name: string, value: boolean) RS:SetAttribute("Flag_" .. name, value) end
return Flags
