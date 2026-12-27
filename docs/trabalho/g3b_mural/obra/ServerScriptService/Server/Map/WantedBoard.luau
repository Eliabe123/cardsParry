--!strict
-- O mural de Procurados do Seu Bento: dois postes, um quadro de madeira com telhadinho e o balde de cola. Os papéis quem prende é a tela de
-- cada pessoa (Controllers/WantedController), que procura a etiqueta "WantedBoard" na tábua e pendura por cima dela.
local CollectionService = game:GetService("CollectionService")
local M = require(game.ReplicatedStorage.Shared.Configs.WantedBoard)
local K = require(script.Parent.Kit)
local C, box, shade = K.C, K.box, K.shade
local B = {}
local rgb = Color3.fromRGB

function B.build(root: Instance): Model
	local m = K.model(root, "WantedBoard")
	local at = CFrame.new(M.Pos)
	for _, x in { -4.9, 4.9 } do
		box(m, at * CFrame.new(x, 0.9, 0), 1.5, 1.4, 1.5, C.stone, { solid = true })
		box(m, at * CFrame.new(x, 4, 0), 0.8, 7, 0.8, C.woodDark, { solid = true })
	end
	-- a tábua: três ripas com frestas, e a moldura
	for i = 0, 2 do box(m, at * CFrame.new(0, 2.3 + i * 1.8, -0.05), 9.2, 1.7, 0.4, if i % 2 == 0 then C.woodLight else shade(C.woodLight, -0.1), { solid = i == 1 }) end
	local face = box(m, at * CFrame.new(0, 4.1, 0.18), 9, 5.2, 0.06, shade(C.wood, 0.06), { shadow = false, name = "WantedFace" })
	for _, y in { 1.35, 6.85 } do box(m, at * CFrame.new(0, y, 0.1), 10.2, 0.45, 0.7, C.woodDark) end
	-- telhadinho vermelho em dois degraus e a placa com o nome, que se vê da praça
	for i = 0, 2 do box(m, at * CFrame.new(0, 7.6 + i * 0.4, 0.35 - i * 0.18), 11.6 - i * 1.2, 0.45, 3 - i * 0.8, shade(rgb(196, 78, 66), i * 0.08)) end
	local sign = box(m, at * CFrame.new(0, 7.15, 1.45), 5.6, 1.1, 0.3, C.cream)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back g.PixelsPerStud = 32 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 140 g.LightInfluence = 0.25 g.Parent = sign
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.94, 0.8) l.Position = UDim2.fromScale(0.03, 0.1) l.Text = M.Title.pt l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = rgb(150, 40, 38)
	l:SetAttribute("Wanted", true) -- a tela de cada um troca o idioma
	l.Parent = g
	-- lampião de um lado, para o mural se achar de noite; do outro, o balde de cola com a brocha
	box(m, at * CFrame.new(5.9, 6.4, 0.4), 1.6, 0.25, 0.25, C.iron)
	local lamp = box(m, at * CFrame.new(6.5, 5.6, 0.4), 0.8, 1.1, 0.8, C.warm, { tag = "NightLight", name = "Glass" })
	box(m, at * CFrame.new(6.5, 6.25, 0.4), 1.05, 0.25, 1.05, C.iron)
	K.light(lamp, C.warm, 16, 1.1)
	box(m, at * CFrame.new(-3.6, 0.95, 1.7), 1.2, 1.1, 1.2, C.iron)
	box(m, at * CFrame.new(-3.6, 1.52, 1.7), 0.95, 0.1, 0.95, C.cream, { shadow = false })
	box(m, at * CFrame.new(-3.35, 2, 1.7) * CFrame.Angles(0, 0, -0.35), 0.18, 1.6, 0.18, C.woodLight, { shadow = false })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = M.Read.pt pp.ObjectText = M.ReadSub.pt pp.MaxActivationDistance = M.Reach pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp:SetAttribute("Pt", M.Read.pt) pp:SetAttribute("En", M.Read.en) pp:SetAttribute("SubPt", M.ReadSub.pt) pp:SetAttribute("SubEn", M.ReadSub.en)
	pp:SetAttribute("At", M.Pos + Vector3.new(0, 2.4, 1))
	pp.Parent = face
	CollectionService:AddTag(face, "WantedBoard")
	return m
end
return B
