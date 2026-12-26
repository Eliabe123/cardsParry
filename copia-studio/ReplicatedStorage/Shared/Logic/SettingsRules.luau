--!strict
-- Opções que o jogador pode mudar, com tipo e faixa. O servidor só aceita o que está aqui.
local R = {}
R.Order = { "musicVolume", "sfxVolume", "shake", "reducedFlash", "assisted", "textScale", "swapSides", "lowFx", "quietGuide", "language" }
R.Volumes = { 0, 0.25, 0.5, 0.75, 1 }
R.Shakes = { 0, 0.5, 1 } -- desligado, fraco, normal
R.TextScales = { 1, 1.15, 1.3 }
local function oneOf(list: { number }, v: any): boolean
	if type(v) ~= "number" then return false end
	for _, x in list do if math.abs(x - v) < 0.001 then return true end end
	return false
end
function R.clean(key: any, value: any): (boolean, any)
	if key == "reducedFlash" or key == "assisted" or key == "swapSides" or key == "lowFx" or key == "quietGuide" then
		return type(value) == "boolean", value
	elseif key == "shake" then
		return oneOf(R.Shakes, value), value
	elseif key == "textScale" then
		return oneOf(R.TextScales, value), value
	elseif key == "language" then
		return value == "pt" or value == "en", value
	elseif key == "musicVolume" or key == "sfxVolume" then
		if type(value) ~= "number" or value ~= value then return false, nil end
		return true, math.clamp(value, 0, 1)
	end
	return false, nil
end
-- Nome da aventura: 2 a 16 letras, sem < > nem quebra de linha (viram um espaço). nil = curto demais. O filtro do Roblox vem depois, no servidor.
R.NameMin, R.NameMax = 2, 16
function R.name(raw: any): string?
	if type(raw) ~= "string" or utf8.len(raw) == nil then return nil end
	-- os quatro primeiros são letras que ninguém vê (largura zero): sem isto dá para ter um nome "vazio"
	local s = raw:gsub("\226\128[\139-\143]", ""):gsub("\226\129\160", ""):gsub("\239\187\191", ""):gsub("\194\160", " "):gsub("[%s<>]+", " "):gsub("%c", ""):gsub("^ ", ""):gsub(" $", "")
	if utf8.len(s) :: number > R.NameMax then s = s:sub(1, (utf8.offset(s, R.NameMax + 1) :: number) - 1):gsub(" $", "") end
	return if utf8.len(s) :: number >= R.NameMin then s else nil
end
return table.freeze(R)
