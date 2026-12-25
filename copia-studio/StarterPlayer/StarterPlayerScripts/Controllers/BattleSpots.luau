--!strict
-- Lutas dos outros no mapa: a criatura de um lado, quem luta do outro, a barra de vida dela e os nomes. O botão "Pedir para entrar"
-- ou "Assistir" é o do Interact. Quem cria a marca é o servidor (Plugins/BattleSocial); aqui só se desenha.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Animator = require(Lib.SpriteAnimator)
local Fx = require(Lib.PixelFx)
local Cards = require(RS.Shared.Configs.Cards)
local T = UI.T
local lp = Players.LocalPlayer
local M = {}
local SEE = 110 -- passos: além disso o desenho dorme
type Spot = { part: BasePart, stand: Part?, stop: (() -> ())?, conns: { RBXScriptConnection } }
local spots: { [Instance]: Spot } = {}

local function mine(part: Instance): boolean
	for id in ((part:GetAttribute("Users") :: string?) or ""):gmatch("%d+") do if tonumber(id) == lp.UserId then return true end end
	return false
end
local function sleep(s: Spot)
	if s.stop then s.stop() end
	s.stop, s.stand = nil, nil
end
-- monta o desenho: criatura, faixa com nomes e vida, e faíscas de vez em quando
local function wake(s: Spot)
	local part = s.part
	local species = part:GetAttribute("Species") :: string?
	local sp = species and Cards.Species[species]
	if s.stop or not sp or mine(part) then return end
	local boss = part:GetAttribute("Boss") == true
	local size = sp.size * (if boss then 2.4 else 1.5)
	local stand = Instance.new("Part")
	stand.Name = "BattleSpotArt" stand.Anchored = true stand.CanCollide = false stand.CanQuery = false stand.CanTouch = false stand.Transparency = 1 stand.Size = Vector3.one * 0.2
	stand.Position = part.Position + Vector3.new(3.4 + size * 0.2, size * 0.5 - 2.6, 0)
	local bb, an = Animator.billboard(stand, { kind = "creature", species = species }, size, 0, true)
	bb.MaxDistance = SEE + 20
	bb.Parent = stand
	an:setBase("windup")
	an:play("windup")
	-- faixa: nome de quem luta e a vida do inimigo
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(9, 1.5) tag.StudsOffsetWorldSpace = Vector3.new(-1.7 - size * 0.1, size * 0.5 + 2.4, 0) tag.LightInfluence = 0 tag.Brightness = 1 tag.MaxDistance = 70
	tag.Adornee = stand tag.Parent = stand
	local names = UI.label(tag, "", { Size = UDim2.fromScale(1, 0.62), Font = T.fontBold, TextScaled = true, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink })
	local back = UI.frame(tag, { Size = UDim2.fromScale(0.6, 0.2), Position = UDim2.fromScale(0.2, 0.72), BackgroundColor3 = T.ink })
	local fill = UI.frame(back, { Size = UDim2.fromScale(1, 0.6), Position = UDim2.fromScale(0, 0.2), BackgroundColor3 = T.bad })
	local function paint()
		names.Text = (part:GetAttribute("Names") :: string?) or ""
		fill.Size = UDim2.fromScale(math.clamp((part:GetAttribute("HpFrac") :: number?) or 1, 0, 1), 0.6)
	end
	paint()
	local alive = true
	local last = part:GetAttribute("HpFrac")
	local conns = {
		part:GetAttributeChangedSignal("Names"):Connect(paint),
		part:GetAttributeChangedSignal("HpFrac"):Connect(function()
			paint()
			-- alguém acertou: ela sente o golpe e solta faíscas da cor do elemento
			local now = part:GetAttribute("HpFrac") :: number?
			if now and last and now < last then
				an:play("hurt") an:flash(0.12)
				Fx.burst(stand.Position, Cards.Elements[part:GetAttribute("Element") :: string] or T.accent, 8, 7)
			end
			last = now
		end),
	}
	stand.Parent = workspace
	s.stand = stand
	-- de tempos em tempos ela ataca, para a luta parecer viva de longe
	task.spawn(function()
		while alive do
			task.wait(2.4 + math.random() * 1.6)
			if alive then an:play("attack") end
		end
	end)
	s.stop = function()
		alive = false
		for _, c in conns do c:Disconnect() end
		an:destroy()
		stand:Destroy()
	end
end
local function add(i: Instance)
	if spots[i] or not i:IsA("BasePart") then return end
	local s: Spot = { part = i, conns = {} }
	spots[i] = s
	-- entrou na luta (ou saiu dela): a marca da própria luta não aparece para quem está nela
	s.conns[1] = i:GetAttributeChangedSignal("Users"):Connect(function() if mine(i) then sleep(s) end end)
end
local function remove(i: Instance)
	local s = spots[i]
	if not s then return end
	spots[i] = nil
	sleep(s)
	for _, c in s.conns do c:Disconnect() end
end
function M.start()
	CollectionService:GetInstanceAddedSignal("BattleSpot"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("BattleSpot"):Connect(remove)
	for _, i in CollectionService:GetTagged("BattleSpot") do add(i) end
	task.spawn(function()
		while true do
			task.wait(0.5)
			if next(spots) then
				local ch = lp.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				local busy = lp:GetAttribute("Arena") ~= nil
				for _, s in spots do
					local near = root ~= nil and not busy and (root.Position - s.part.Position).Magnitude < SEE
					if near then wake(s) elseif s.stop then sleep(s) end
				end
			end
		end
	end)
end
return M
