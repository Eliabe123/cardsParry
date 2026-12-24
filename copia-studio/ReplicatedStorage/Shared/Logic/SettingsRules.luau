--!strict
-- Opções que o jogador pode mudar, com tipo e faixa. O servidor só aceita o que está aqui.
local R = {}
R.Order = { "musicVolume", "sfxVolume", "reducedShake", "reducedFlash", "assisted", "language" }
R.Volumes = { 0, 0.25, 0.5, 0.75, 1 }
function R.clean(key: any, value: any): (boolean, any)
	if key == "reducedShake" or key == "reducedFlash" or key == "assisted" then
		return type(value) == "boolean", value
	elseif key == "language" then
		return value == "pt" or value == "en", value
	elseif key == "musicVolume" or key == "sfxVolume" then
		if type(value) ~= "number" or value ~= value then return false, nil end
		return true, math.clamp(value, 0, 1)
	end
	return false, nil
end
return table.freeze(R)
