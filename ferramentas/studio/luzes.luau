-- Cola no SERVIDOR, durante o Play, com a pessoa parada no lugar da foto: os 12 casos de luz (4 horas x 3 climas), 7 s cada (a troca leva 4 s).
local RS, Lighting = game.ReplicatedStorage, game.Lighting
local out = {}
for _, w in { "Clear", "Rain", "Storm" } do
	for _, h in { 7, 13, 18.2, 23 } do
		Lighting.ClockTime = h
		RS:SetAttribute("Weather", w)
		task.wait(6.4)
		table.insert(out, ("%s %s %.1f (relógio %.1f, clima %s)"):format(os.date("%X"), w, h, Lighting.ClockTime, tostring(RS:GetAttribute("Weather"))))
		task.wait(0.6)
	end
end
RS:SetAttribute("Weather", "Clear")
return table.concat(out, "\n")
