--!strict
-- Régua: 4 horários e 3 climas, cada um com clima emocional próprio. Só cor e brilho; nada de peso para o celular.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local M = {}

-- cada humor: cor ambiente, cor externa, tom da tela, brilho, cor da neblina
local HOURS = {
	dawn = { amb = Color3.fromRGB(150, 120, 140), out = Color3.fromRGB(170, 140, 150), tint = Color3.fromRGB(255, 226, 205), bright = 1.5, haze = Color3.fromRGB(255, 190, 160) },
	day = { amb = Color3.fromRGB(110, 120, 140), out = Color3.fromRGB(140, 150, 160), tint = Color3.fromRGB(255, 248, 238), bright = 1.85, haze = Color3.fromRGB(190, 215, 240) },
	dusk = { amb = Color3.fromRGB(125, 105, 125), out = Color3.fromRGB(150, 120, 125), tint = Color3.fromRGB(255, 222, 195), bright = 1.55, haze = Color3.fromRGB(235, 160, 130) },
	night = { amb = Color3.fromRGB(82, 92, 162), out = Color3.fromRGB(92, 104, 172), tint = Color3.fromRGB(204, 200, 255), bright = 1.1, haze = Color3.fromRGB(55, 70, 125), sat = -0.2 },
}
-- clima: multiplica brilho e saturação, esfria o tom
local WEATHER = {
	Clear = { bright = 1.0, sat = 0.0, cool = 0.0, cover = 0.35, cloud = 0.45, fog = 0.30, grey = 0.0 },
	Wind = { bright = 0.95, sat = -0.03, cool = 0.05, cover = 0.55, cloud = 0.6, fog = 0.33, grey = 0.15 },
	Rain = { bright = 0.7, sat = -0.18, cool = 0.25, cover = 0.9, cloud = 0.85, fog = 0.45, grey = 0.55 },
	Storm = { bright = 0.5, sat = -0.28, cool = 0.4, cover = 1.0, cloud = 1.0, fog = 0.6, grey = 0.85 },
}
local function hourKey(clock: number): string
	if clock >= 5 and clock < 8 then return "dawn" end
	if clock >= 8 and clock < 16 then return "day" end
	if clock >= 16 and clock < 17.9 then return "dusk" end
	return "night"
end
local function mix(a: Color3, b: Color3, t: number): Color3 return a:Lerp(b, t) end

function M.start()
	local color = Lighting:FindFirstChild("HD2D_Color") :: ColorCorrectionEffect?
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local clouds = terrain and (terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", terrain))
	local last = ""
	local function apply()
		local clock = RS:GetAttribute("Clock")
		if type(clock) ~= "number" then return end
		local hk = hourKey(clock)
		local wk = RS:GetAttribute("Weather")
		local w = WEATHER[if type(wk) == "string" then wk else "Clear"] or WEATHER.Clear
		local key = hk .. "/" .. tostring(wk)
		if key == last then return end
		last = key
		local h = HOURS[hk]
		local grey = Color3.fromRGB(150, 160, 175)
		local info = TweenInfo.new(4, Enum.EasingStyle.Sine)
		TweenService:Create(Lighting, info, {
			Ambient = mix(h.amb, grey, w.cool * 0.6),
			OutdoorAmbient = mix(h.out, grey, w.cool * 0.6),
			Brightness = h.bright * w.bright,
		}):Play()
		if color then
			TweenService:Create(color, info, { TintColor = mix(h.tint, Color3.fromRGB(190, 205, 230), w.cool), Saturation = 0.18 + w.sat + ((h :: any).sat or 0) }):Play()
		end
		if atmo then
			local hz = mix(h.haze, Color3.fromRGB(120, 128, 140), w.grey)
			TweenService:Create(atmo, info, { Color = hz, Decay = mix(hz, Color3.new(0.2, 0.2, 0.3), 0.5), Density = w.fog }):Play()
		end
		if clouds then
			TweenService:Create(clouds, info, { Cover = w.cover, Density = w.cloud, Color = mix(Color3.new(1, 1, 1), Color3.fromRGB(95, 100, 112), w.grey) }):Play()
		end
	end
	RS:GetAttributeChangedSignal("Clock"):Connect(apply)
	RS:GetAttributeChangedSignal("Weather"):Connect(apply)
	apply()
end
return M