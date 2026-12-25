--!strict
-- Chamar para o grupo chegando perto: quem passa do seu lado ganha a plaquinha "Chamar" (a mesma de falar e lutar).
-- O aviso é só deste aparelho; quem confere tudo é o servidor (PartyInvite), que sempre responde com PartyNotice.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
local Flags = require(RS.Shared.Configs.Flags)
local Text = require(RS.Shared.Configs.Text)
local C = {}
local lp = Players.LocalPlayer
C.RANGE = 8 -- passos
C.AGAIN = 30 -- segundos até poder chamar a mesma pessoa de novo
local prompts: { [Player]: ProximityPrompt } = {}
local called: { [number]: number } = {} -- quando chamei cada um
local last: number? = nil -- quem chamei por último
local size, boss = 1, true -- meu grupo: quantos somos e se eu lidero

-- dá para chamar esta pessoa agora?
function C.can(p: Player, now: number): boolean
	if not Flags.isOn("Party") or p == lp or not boss or size >= B.Coop.MaxPlayers then return false end
	if lp:GetAttribute("InBattle") ~= nil or p:GetAttribute("InBattle") ~= nil then return false end
	-- já tem grupo (o meu ou o de outro)
	if p:GetAttribute("PartyId") ~= nil then return false end
	return now - (called[p.UserId] or -C.AGAIN) >= C.AGAIN
end
local function drop(p: Player)
	local x = prompts[p]
	if x then prompts[p] = nil x:Destroy() end
end
local function make(p: Player, root: BasePart): ProximityPrompt
	local x = Instance.new("ProximityPrompt")
	x.Name = "CallFriend"
	x.Style = Enum.ProximityPromptStyle.Custom
	x.MaxActivationDistance = C.RANGE
	x.HoldDuration = 0
	x.RequiresLineOfSight = false
	-- tecla própria: a pessoa pode estar do lado de um morador, que usa E
	x.KeyboardKeyCode = Enum.KeyCode.G
	x.GamepadKeyCode = Enum.KeyCode.ButtonY
	x.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	x:SetAttribute("Pt", "Chamar")
	x:SetAttribute("En", "Invite")
	x:SetAttribute("Tint", Color3.fromRGB(110, 220, 140))
	x.Triggered:Connect(function()
		if not C.can(p, os.clock()) then return end
		called[p.UserId], last = os.clock(), p.UserId
		x.Enabled = false
		Net.fire("PartyInvite", { userId = p.UserId })
	end)
	x.Parent = root
	return x
end
-- a segunda linha diz com quem e de que nível
local function name(x: ProximityPrompt, p: Player)
	local lv = p:GetAttribute("Level")
	local sub = p.DisplayName .. (if type(lv) == "number" then ("  ·  %s %d"):format(Text.get("lv"), lv) else "")
	if x:GetAttribute("SubPt") ~= sub then
		x:SetAttribute("SubPt", sub)
		x:SetAttribute("SubEn", sub)
	end
end
function C.tick()
	for p in table.clone(prompts) do if not p.Parent then drop(p) end end
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		if p == lp then continue end
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local x = prompts[p]
		if x and x.Parent ~= root then drop(p) x = nil :: any end -- renasceu
		if not root then continue end
		if not x then
			x = make(p, root)
			prompts[p] = x
		end
		name(x, p)
		local on = C.can(p, now)
		if x.Enabled ~= on then x.Enabled = on end
	end
end
function C.start()
	Net.on("PartyState", function(d)
		local list = type(d) == "table" and type(d.members) == "table" and d.members or {}
		size, boss = math.max(1, #list), #list < 2
		for _, m in list do if m.leader and (m.userId == lp.UserId or (m.userId == nil and m.name == lp.DisplayName)) then boss = true end end
	end)
	Net.on("PartyNotice", function(d)
		-- a pessoa estava ocupada: pode tentar de novo logo
		if d.key == "busy" and last and called[last] then called[last] = os.clock() - C.AGAIN + 6 end
	end)
	Players.PlayerRemoving:Connect(function(p) drop(p) called[p.UserId] = nil end)
	while true do
		C.tick()
		task.wait(0.5)
	end
end
return C
