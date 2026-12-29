--!strict
-- Régua: 4 horários e 3 climas, cada um com clima emocional próprio. Só cor e brilho; nada de peso para o celular.
-- "Menos efeitos" (Opções): desliga o desfoque, apaga metade das luzes do mapa e tira a sombra das que ficam, na hora.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Sense = require(script.Parent.Parent.Lib.WorldSense)
local M = {}

-- cada humor: cor ambiente, cor externa, tom da tela, brilho, cor da neblina; sun = a cor que o sol põe no lado iluminado de cada peça
-- a tarde tem dois tempos: às 16h o ouro (luz forte, amarela, sombra comprida) e perto das 17h a brasa (o sol baixou: rosa, vinho, lampiões acendendo)
local HOURS = {
	dawn = { amb = Color3.fromRGB(150, 120, 140), out = Color3.fromRGB(170, 140, 150), tint = Color3.fromRGB(255, 226, 205), bright = 1.5, haze = Color3.fromRGB(255, 190, 160) },
	day = { amb = Color3.fromRGB(110, 120, 140), out = Color3.fromRGB(113, 127, 144), tint = Color3.fromRGB(255, 248, 238), bright = 1.85, haze = Color3.fromRGB(190, 215, 240) },
	gold = { amb = Color3.fromRGB(128, 112, 104), out = Color3.fromRGB(172, 144, 112), tint = Color3.fromRGB(255, 232, 186), bright = 2.05, haze = Color3.fromRGB(255, 206, 128), sat = 0.06, sun = Color3.fromRGB(56, 30, 0) },
	dusk = { amb = Color3.fromRGB(128, 98, 138), out = Color3.fromRGB(150, 108, 142), tint = Color3.fromRGB(255, 208, 192), bright = 1.35, haze = Color3.fromRGB(226, 116, 118), sat = 0.03, sun = Color3.fromRGB(60, 14, 4) },
	-- o escuro da noite vem da luz ambiente, não do tom da tela: assim o fogo, os lampiões e as pessoas continuam acesos
	night = { amb = Color3.fromRGB(96, 112, 196), out = Color3.fromRGB(116, 136, 218), tint = Color3.fromRGB(232, 230, 255), bright = 1.1, haze = Color3.fromRGB(55, 70, 125), sat = -0.18 },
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
	if clock >= 8 and clock < 15.7 then return "day" end
	if clock >= 15.7 and clock < 16.9 then return "gold" end
	if clock >= 16.9 and clock < 18 then return "dusk" end
	return "night"
end
-- o que foi desligado, para voltar igual quando a pessoa trocar de ideia
local blurred: { [Instance]: boolean } = {}
local shaded: { [Light]: boolean } = {}
local dimmed: { [Light]: boolean } = {}
local known: { [Light]: boolean } = {} -- luz que já entrou na conta (uma sim, uma não)
local turn = 0
local function lighten()
	for _, e in Lighting:GetDescendants() do
		if (e:IsA("DepthOfFieldEffect") or e:IsA("BlurEffect")) and (e :: any).Enabled then blurred[e] = true (e :: any).Enabled = false end
	end
	local world = workspace:FindFirstChild("World")
	if not world then return end
	for _, l in world:GetDescendants() do
		if not l:IsA("PointLight") then continue end
		if known[l] then
			-- a luz que sai do aparelho e volta vem acesa do servidor
			if l.Shadows then shaded[l] = true l.Shadows = false end
			if dimmed[l] and l.Enabled then l.Enabled = false end
			continue
		end
		known[l] = true
		if l.Shadows then shaded[l] = true l.Shadows = false end
		-- a fogueira nunca apaga: é o ponto de encontro
		if l.Parent and CollectionService:HasTag(l.Parent, "Fogueira") then continue end
		turn += 1
		if turn % 2 == 0 then dimmed[l] = true l:SetAttribute("Dim", true) l.Enabled = false end
	end
end
local function restore()
	for e in blurred do (e :: any).Enabled = true end
	for l in shaded do l.Shadows = true end
	for l in dimmed do
		l:SetAttribute("Dim", nil)
		-- lampião só acende de noite; as outras luzes ficam sempre acesas
		l.Enabled = not (l.Parent and CollectionService:HasTag(l.Parent, "NightLight")) or Sense.lamps()
	end
	table.clear(blurred) table.clear(shaded) table.clear(dimmed) table.clear(known)
	turn = 0
end
local function mix(a: Color3, b: Color3, t: number): Color3 return a:Lerp(b, t) end

function M.start()
	local color = Lighting:FindFirstChild("HD2D_Color") :: ColorCorrectionEffect?
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local clouds = terrain and (terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", terrain))
	local shift0 = Lighting.ColorShift_Top -- o que o mapa já usa fora da tarde
	local last, lastHour = "", ""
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
		-- a hora muda devagar (8 s, um terço de hora do vale); o clima, em 4 s
		local info = TweenInfo.new(if hk ~= lastHour and lastHour ~= "" then 8 else 4, Enum.EasingStyle.Sine)
		lastHour = hk
		local sun = (h :: any).sun
		TweenService:Create(Lighting, info, {
			Ambient = mix(h.amb, grey, w.cool * 0.6),
			OutdoorAmbient = mix(h.out, grey, w.cool * 0.6),
			Brightness = h.bright * w.bright,
			ColorShift_Top = if sun then mix(sun, Color3.new(), w.grey) else shift0, -- com nuvem não há sol para dourar nada
		}):Play()
		if color then
			TweenService:Create(color, info, { TintColor = mix(h.tint, Color3.fromRGB(190, 205, 230), w.cool), Contrast = 0.12, Saturation = -0.24 + w.sat + ((h :: any).sat or 0) }):Play()
		end
		if atmo then
			local hz = mix(h.haze, Color3.fromRGB(120, 128, 140), w.grey)
			TweenService:Create(atmo, info, { Color = hz, Decay = mix(hz, Color3.new(0.2, 0.2, 0.3), 0.5), Density = math.min(0.52, w.fog + 0.065) }):Play()
		end
		if clouds then
			TweenService:Create(clouds, info, { Cover = w.cover, Density = w.cloud, Color = mix(Color3.new(1, 1, 1), Color3.fromRGB(95, 100, 112), w.grey) }):Play()
		end
	end
	Sense.onLess(function(less) if less then lighten() else restore() end end)
	-- o mapa chega aos poucos: as luzes que ainda não existiam entram na conta depois
	task.spawn(function()
		while true do
			task.wait(8)
			if Sense.less() then lighten() end
		end
	end)
	RS:GetAttributeChangedSignal("Clock"):Connect(apply)
	RS:GetAttributeChangedSignal("Weather"):Connect(apply)
	apply()
end
return M