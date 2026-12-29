--!strict
-- Cria o mapa por código ao iniciar o servidor. Nada depende de peça montada à mão.
-- As peças ficam em Server/Map/Kit; a vila em Server/Map/Village; o resto do vale em Server/Map/Wilds.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.Configs.World)
local Map = script.Parent.Parent.Map
local K = require(Map.Kit)
local Village = require(Map.Village)
local Wilds = require(Map.Wilds)
local Landmarks = require(Map.Landmarks)
local Lume = require(Map.Lume)
local WantedBoard = require(Map.WantedBoard)
local M = {}
local C, box = K.C, K.box

local function campfire(root: Instance, id: string, pos: Vector3)
	local m = K.model(root, "Campfire_" .. id)
	local ring = K.prop("Campfire", m, CFrame.new(pos), 2)
	for i = 1, if ring then 0 else 8 do
		local a = math.rad(i * 45)
		box(m, CFrame.new(pos + Vector3.new(math.cos(a) * 3.4, 0.9, math.sin(a) * 3.4)) * CFrame.Angles(0, -a, 0), 1.3, 1.1 + (i % 3) * 0.25, 1.8, K.shade(C.stone, (i % 3) * 0.08 - 0.08), { solid = true })
	end
	if not ring then box(m, CFrame.new(pos + Vector3.new(0, 0.7, 0)), 5, 0.3, 5, Color3.fromRGB(64, 52, 60), { shadow = false }) end
	for i = 0, if ring then -1 else 2 do box(m, CFrame.new(pos + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, i * 1.05, 0.2), 4.6, 0.8, 0.8, if i == 1 then C.woodDark else C.wood) end
	local core = box(m, CFrame.new(pos + Vector3.new(0, 1.8, 0)), 1.2, 0.9, 1.2, Color3.fromRGB(255, 96, 26), { neon = true, name = "Flame", alpha = if ring then 1 else 0 })
	K.light(core, Color3.fromRGB(255, 170, 90), 26, 1.2, true)
	local pp = Instance.new("ProximityPrompt") pp.ActionText = "Descansar" pp.ObjectText = W.Fires[id].name.pt pp.HoldDuration = 0 pp.MaxActivationDistance = 12 pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom pp.Parent = core
	core:SetAttribute("FireId", id)
	CollectionService:AddTag(core, "Fogueira")
end

local function build()
	local old = workspace:FindFirstChild("World")
	if old then old:Destroy() end
	local root = Instance.new("Folder") root.Name = "World" root.Parent = workspace
	-- primeiro o que o jogador vê ao entrar; o resto do vale chega nos segundos seguintes
	K.reset()
	Wilds.ground(root)
	for id, f in W.Fires do campfire(root, id, f.pos) end
	Village.build(root)
	K.flush() -- o chão é terreno: tem de existir antes de alguém pisar
	Lume.build(root)
	WantedBoard.build(root)
	for id, b in W.Bosses do
		local m = box(root, CFrame.new(b.pos + Vector3.new(0, 1, 0)), 2, 1, 2, C.stone, { alpha = 1, shadow = false, name = "BossSpot_" .. id })
		m:SetAttribute("BossId", id)
		CollectionService:AddTag(m, "BossSpot")
	end
	for id, n in W.Npcs do
		local m = box(root, CFrame.new(n.pos + Vector3.new(0, 1, 0)), 2, 1, 2, C.stone, { alpha = 1, shadow = false, name = "NpcSpot_" .. id })
		m:SetAttribute("NpcId", id)
		CollectionService:AddTag(m, "NpcSpot")
	end
	Wilds.ruins(root) task.wait()
	Wilds.meadow(root) task.wait()
	Wilds.cliffs(root) task.wait()
	Wilds.forest(root) task.wait()
	Wilds.burrow(root) task.wait()
	Wilds.peak(root) task.wait()
	Landmarks.build(root)
	K.flush()
	root:SetAttribute("Built", true)
end
M.build = build
function M.start() task.spawn(build) end
return M
