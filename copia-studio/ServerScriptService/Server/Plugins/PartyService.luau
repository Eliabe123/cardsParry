--!strict
-- #46 Grupo de 1 a 4. Convite por proximidade; só entra quem foi convidado e aceitou. Luta do líder leva quem está perto.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Model = require(RS.Shared.Logic.PartyModel)
local S = { Flag = "Party" }
local m = Model.new()

local function broadcast(p: Player)
	local id = m.of[p]
	local g = id and m.parties[id]
	local names = {}
	if g then for _, x in g.members do table.insert(names, { name = x.DisplayName, leader = x == g.leader }) end end
	for _, x in (if g then g.members else { p }) do
		x:SetAttribute("PartyId", if g then id else nil)
		Router.send("PartyState", x, { members = names })
	end
end
local function leave(pl: Player)
	local id = m.of[pl]
	local before = if id and m.parties[id] then table.clone(m.parties[id].members) else { pl }
	Model.leave(m, pl)
	for _, x in before do if x.Parent then broadcast(x) end end
end
local function dist(a: Player, b: Player): number
	local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ra or not rb then return math.huge end
	return (ra.Position - rb.Position).Magnitude
end

function S.group(pl: Player): { Player }
	local out = { pl }
	for _, x in Model.members(m, pl) do
		if x ~= pl and not x:GetAttribute("InBattle") and dist(pl, x) < 45 then table.insert(out, x) end
	end
	return out
end
function S.sizeOf(pl: Player): number return Model.size(m, pl) end
function S.invite(pl: Player, target: Player): boolean
	if not target or pl:GetAttribute("InBattle") or dist(pl, target) > 30 then return false end
	if Model.invite(m, pl, target, os.clock()) then Router.send("PartyInvited", target, { from = pl.DisplayName }) return true end
	return false
end
function S.accept(pl: Player): boolean
	local ok = Model.accept(m, pl, os.clock())
	if ok then broadcast(pl) end
	return ok
end
function S.leave(pl: Player) leave(pl) end

function S.init() for _, n in { "PartyState", "PartyInvited", "PartyInvite", "PartyAccept", "PartyLeave", "PartyDecline" } do Router.declare(n) end end
function S.start()
	local function reg(name: string, v: (Player, any) -> boolean, h: (Player, any) -> ())
		Router.register(name, { limit = { MaxRequests = 3, WindowSeconds = 1 }, validate = v, handler = h })
	end
	reg("PartyInvite", function(_, d) return type(d) == "table" and type(d.userId) == "number" end, function(pl, d)
		local target = Players:GetPlayerByUserId(d.userId)
		if target then S.invite(pl, target) end
	end)
	reg("PartyAccept", function(_, d) return d == true end, function(pl, _) S.accept(pl) end)
	reg("PartyLeave", function(_, d) return d == true end, function(pl, _) leave(pl) end)
	reg("PartyDecline", function(_, d) return d == true end, function(pl, _) Model.decline(m, pl) end)
	Players.PlayerRemoving:Connect(function(pl) leave(pl) Model.forget(m, pl) end)
end
return S
