--!strict
-- O Lume: o lampião no meio da praça, em cima de três degraus, com três braços vazios. Uma chama por Chefe.
-- Aqui nasce apagado. Quem acende é a tela de cada pessoa, pelo save dela (Controllers/LumeController):
--   etiqueta "LumeArm" + atributo Flame = a taça de cada chama · "LumeGlass" = os vidros do lampião · "Lume" = a peça com o botão
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local J = require(RS.Shared.Configs.Journey)
local K = require(script.Parent.Kit)
local C, box, shade = K.C, K.box, K.shade
local L = {}
local rgb = Color3.fromRGB
-- da esquerda para a direita de quem olha da fogueira
local ARMS = { { flame = 1, yaw = -90 }, { flame = 2, yaw = 0 }, { flame = 3, yaw = 90 } }

function L.build(root: Instance): Model
	local m = K.model(root, "Lume")
	local at = CFrame.new(J.Pos)
	local iron, dark = shade(C.iron, 0.06), shade(C.iron, -0.12)
	-- três degraus: cada um é um quadrado e outro virado, que juntos parecem redondos
	for i, s in { 8.6, 6.6, 4.6 } do
		for t = 0, 1 do box(m, at * CFrame.new(0, 0.55 + i * 0.7 + t * 0.02, 0) * CFrame.Angles(0, t * math.pi / 4, 0), s, 0.7, s, shade(C.stone, (i - 2) * 0.09 + t * 0.03), { solid = true }) end
	end
	-- coluna com três cintas de ferro
	box(m, at * CFrame.new(0, 7.2, 0), 1.7, 8.8, 1.7, C.stone, { solid = true })
	box(m, at * CFrame.new(0, 3.5, 0), 2.5, 1.2, 2.5, shade(C.stone, -0.1), { solid = true })
	for _, y in { 5, 8.4, 11.2 } do box(m, at * CFrame.new(0, y, 0), 2.05, 0.45, 2.05, iron) end
	-- os braços: barra, gancho e taça
	for _, a in ARMS do
		local B = at * CFrame.Angles(0, math.rad(a.yaw), 0)
		box(m, B * CFrame.new(0, 8.4, 1.9), 0.45, 0.45, 2.8, iron)
		box(m, B * CFrame.new(0, 7.5, 1.4) * CFrame.Angles(math.rad(-42), 0, 0), 0.32, 0.32, 1.9, dark)
		box(m, B * CFrame.new(0, 8.75, 3.2), 1.15, 0.4, 1.15, dark)
		local cup = box(m, B * CFrame.new(0, 9.1, 3.2), 1.75, 0.45, 1.75, iron, { name = "Arm" .. a.flame })
		cup:SetAttribute("Flame", a.flame)
		CollectionService:AddTag(cup, "LumeArm")
	end
	-- o lampião: base, quatro colunas, vidros apagados, telhado em degrau e a ponta dourada
	box(m, at * CFrame.new(0, 11.9, 0), 3.9, 0.7, 3.9, iron)
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do box(m, at * CFrame.new(x * 1.65, 14.1, z * 1.65), 0.45, 3.8, 0.45, iron) end end
	for i = 0, 3 do
		local g = box(m, at * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 14.1, 1.62), 2.9, 3.7, 0.16, rgb(74, 78, 112), { shadow = false, name = "LumeGlass" })
		CollectionService:AddTag(g, "LumeGlass")
	end
	for i, s in { 4.5, 3.3, 2.1, 1 } do box(m, at * CFrame.new(0, 15.75 + i * 0.6, 0), s, 0.62, s, if i % 2 == 0 then shade(iron, 0.1) else iron) end
	box(m, at * CFrame.new(0, 18.7, 0) * CFrame.Angles(0, math.pi / 4, 0), 0.7, 0.9, 0.7, C.gold)
	-- a peça do botão "Acender": invisível, no meio da coluna, para o aviso não tapar o rosto de quem chega. A tela só mostra para quem traz uma chama
	local core = box(m, at * CFrame.new(0, 7.6, 1), 1, 1, 1, C.stone, { alpha = 1, shadow = false, name = "LumeCore" })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Acender" pp.ObjectText = "Lume"
	pp.MaxActivationDistance = J.Near - 2 pp.RequiresLineOfSight = false pp.HoldDuration = 0
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp:SetAttribute("Pt", "Acender") pp:SetAttribute("En", "Light it")
	pp.Enabled = false
	pp.Parent = core
	CollectionService:AddTag(core, "Lume")
	return m
end
return L
