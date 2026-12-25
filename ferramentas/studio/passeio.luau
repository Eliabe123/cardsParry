-- Cola no CLIENTE, durante o Play: passeia pelos lugares do mapa para fotografar (ferramentas/fotos_studio.ps1 ligado).
-- Devolve a hora em que chegou em cada lugar. Trocar hora e clima antes, no SERVIDOR: Lighting.ClockTime = 21, RS:SetAttribute("Weather", "Rain").
local PARADA = 4.5
local L = {
	{ "vila do sul", 4, 48, 0, 6 }, { "fogueira", 0, 40, 0, 26 }, { "forja da Brasa", 16, 6, 26, -12 }, { "casas do norte", -4, -12, -14, -40 },
	{ "lagoa", -26, 36, -52, 56 }, { "casa da Mara", -20, 22, -34, 8 }, { "morro do Tito", 40, 26, 60, 50 }, { "campina", 14, 78, 32, 122 },
	{ "trilha das ruinas", -20, -62, -30, -100 }, { "ruinas da forja", -26, -110, -40, -140 }, { "fogueira das ruinas", -30, -132, -30, -150 }, { "chefe 1", -35, -180, -35, -215 },
	{ "trilha do leste", 104, 17, 150, 26 }, { "mata funda", 170, 26, 200, 18 }, { "fogueira da mata", 238, 52, 250, 70 }, { "chefe 2", 306, 100, 335, 115 },
	{ "subida do pico", -150, -218, -200, -240 }, { "chefe 3", -262, -258, -290, -270 },
}
local lp, cam = game.Players.LocalPlayer, workspace.CurrentCamera
local out = {}
for _, p in L do
	local at, to = Vector3.new(p[2], 0, p[3]), Vector3.new(p[4], 0, p[5])
	pcall(function() lp:RequestStreamAroundAsync(at, 4) end)
	local hit = workspace:Raycast(at + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
	local y = if hit then hit.Position.Y + 3 else 6
	local dir = (to - at).Unit
	lp.Character:PivotTo(CFrame.lookAt(Vector3.new(p[2], y, p[3]), Vector3.new(p[2], y, p[3]) + dir))
	task.wait(0.2)
	cam.CFrame = CFrame.lookAt(Vector3.new(p[2], y + 13, p[3]) - dir * 27, Vector3.new(p[2], y + 1, p[3]))
	table.insert(out, os.date("%X") .. " " .. p[1])
	task.wait(PARADA)
end
return table.concat(out, "\n")
