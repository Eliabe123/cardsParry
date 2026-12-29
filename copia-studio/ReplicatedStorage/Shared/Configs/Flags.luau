--!strict
-- Chaves para desligar cada mecânica sem quebrar o resto. O valor de fábrica está aqui; o servidor pode trocar com o jogo no ar
-- (ConfigService, ver Core/FlagSync) e todos leem o mesmo atributo Flag_<nome> de ReplicatedStorage.
-- Combat e o save não têm chave de verdade: se quebrarem, volta a versão anterior.
local RS = game:GetService("ReplicatedStorage")
local defaults: { [string]: boolean } = {
	Combat = true, Creatures = true, Capture = true, Fogueira = true, Album = true, Elites = true, FocusTree = true, Fusion = true,
	Trainer = true, Contracts = true, Friendship = true, D20 = true, WorldLife = true, Road = true, Party = true, Referral = true,
	DailyMemory = true, Codes = true, Feast = true, Drops = true, Spectate = true, Metrics = true, Tutorial = true, Lume = true, Pavio = true, Keepsakes = true, Finds = true, Happenings = true, Wanted = true, Steps = true, Well = true, Works = true, League = true, Trials = true, Renown = true, Notes = true,
	Supreme = true, -- os momentos grandes da luta: Supremo que passa de luta para luta, golpe final, "na mosca", Por um Fio e a aula nova
	Intents = true, -- o inimigo comum avisa o que vai fazer, e dá para interromper
	Shop = false, ShopLoot2x = false, ShopGains2x = false, ShopBackpack = false, ShopVip = false,
}
local Flags = { Defaults = defaults }
function Flags.isOn(name: string): boolean
	local o = RS:GetAttribute("Flag_" .. name)
	if typeof(o) == "boolean" then return o end
	return defaults[name] == true
end
function Flags.set(name: string, value: boolean?) RS:SetAttribute("Flag_" .. name, value) end
function Flags.onChange(name: string, fn: (boolean) -> ()): RBXScriptConnection
	return RS:GetAttributeChangedSignal("Flag_" .. name):Connect(function() fn(Flags.isOn(name)) end)
end
return Flags
