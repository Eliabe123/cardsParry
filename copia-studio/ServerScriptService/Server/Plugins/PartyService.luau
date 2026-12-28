--!strict
-- #46 Grupo de 1 a 4. Convite para qualquer pessoa do servidor, sempre com resposta; só entra quem foi convidado e aceitou.
-- Quem aceita de longe aparece na fogueira do líder. Lutas e votos usam quem está perto (group, nearParty).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Fires = require(Core.Fires)
local Flags = require(RS.Shared.Configs.Flags)
local Model = require(RS.Shared.Logic.PartyModel)
local S = {}
local NEAR = 45 -- passos: quem entra junto na luta
local m = Model.new()
local emitChanged = Bus.claim("PartyChanged")
local links: { [Player]: { RBXScriptConnection } } = {}

local function notice(pl: Player, key: string, name: string?) if pl.Parent then Router.send("PartyNotice", pl, { key = key, name = name }) end end
local function busy(pl: Player): boolean return pl:GetAttribute("InBattle") ~= nil end

local function sendState(p: Player)
	local id = m.of[p]
	local g = id and m.parties[id]
	local names = {}
	if g then
		for _, x in g.members do
			local slot = Data.slot(x)
			table.insert(names, { name = x.DisplayName, userId = x.UserId, leader = x == g.leader, level = if slot then slot.trainer.level else 1, inBattle = busy(x) })
		end
	end
	local state = { members = names, leader = if g then g.leader.UserId else nil }
	for _, x in (if g then g.members else { p }) do
		if x:GetAttribute("PartyId") ~= id then x:SetAttribute("PartyId", id) end
		if x.Parent then Router.send("PartyState", x, state) end
	end
end
local pending: { [any]: boolean } = {}
-- nível subiu ou alguém entrou em luta: junta as mudanças de 0,2 s em um aviso só
local function refreshSoon(p: Player)
	local id = m.of[p]
	if not id or pending[id] then return end
	pending[id] = true
	task.delay(0.2, function()
		pending[id] = nil
		local g = m.parties[id]
		if g then sendState(g.members[1]) end
	end)
end
-- avisa o grupo como ficou, e quem saiu dele
local function after(before: { Player })
	local told: { [any]: boolean } = {}
	for _, x in before do
		local id = m.of[x]
		if not id or not told[id] then sendState(x) end
		if id then told[id] = true end
		if emitChanged and x.Parent then emitChanged(x, Model.size(m, x)) end
	end
end
local function leave(pl: Player, how: string?)
	local before = Model.members(m, pl)
	if #before < 2 then return end
	Model.leave(m, pl)
	after(before)
	for _, x in before do if x ~= pl then notice(x, "left", pl.DisplayName) end end
	if how then notice(pl, how) end
end

-- quem entra na luta com esta pessoa: ela, e os do grupo que estão perto, livres e com o save carregado
function S.group(pl: Player): { Player }
	local out = { pl }
	if not Flags.isOn("Party") then return out end
	for _, x in Model.members(m, pl) do
		if x ~= pl and x.Parent and not busy(x) and Data.slot(x) and Fires.dist(pl, x) < NEAR then table.insert(out, x) end
	end
	return out
end
-- os do grupo a até "range" passos, contando a própria pessoa (mesmo quem está lutando)
function S.nearParty(pl: Player, range: number): { Player }
	local out = { pl }
	if not Flags.isOn("Party") then return out end
	for _, x in Model.members(m, pl) do if x ~= pl and x.Parent and Fires.dist(pl, x) <= range then table.insert(out, x) end end
	return out
end
function S.sizeOf(pl: Player): number return if Flags.isOn("Party") then Model.size(m, pl) else 1 end
function S.leader(pl: Player): Player return Model.leader(m, pl) end

-- devolve se o convite saiu e a chave do aviso para quem convidou
function S.invite(pl: Player, target: Player): (boolean, string?)
	if not target or not target.Parent or target == pl then return false, nil end
	if not Flags.isOn("Party") then return false, "off" end
	if busy(pl) or busy(target) or not Data.slot(target) then return false, "busy" end
	local ok, why = Model.invite(m, pl, target, os.clock())
	if not ok then return false, why end
	Router.send("PartyInvited", target, { from = pl.DisplayName, userId = pl.UserId, seconds = Model.INVITE_SECONDS })
	local inv = m.invites[target]
	task.delay(Model.INVITE_SECONDS + 1, function()
		if Model.expire(m, target, inv) then notice(pl, "expired", target.DisplayName) end
	end)
	return true, "sent"
end
-- leva para a fogueira mais perto do líder (se ele estiver lutando, a última em que descansou)
local function bring(pl: Player, leader: Player)
	local t = os.clock()
	while pl.Parent and busy(pl) and os.clock() - t < 3600 do task.wait(1) end -- aceitou no meio de uma luta, ou no fundo do Poço: vai quando acabar
	if not pl.Parent or not leader.Parent or m.of[pl] == nil or m.of[pl] ~= m.of[leader] then return end
	if not busy(leader) and Fires.dist(pl, leader) < NEAR then return end
	local slot = Data.slot(leader)
	Fires.place(pl, if busy(leader) then slot and slot.campfire.lastFire else (Fires.at(leader, math.huge)))
end
function S.accept(pl: Player): boolean
	if not Flags.isOn("Party") then notice(pl, "off") return false end
	local inv = m.invites[pl]
	local ok, _, why = Model.accept(m, pl, os.clock())
	if not ok then notice(pl, why or "expired", if inv then inv.from.DisplayName else nil) return false end
	local all = Model.members(m, pl)
	after(all)
	for _, x in all do if x ~= pl then notice(x, "joined", pl.DisplayName) end end
	notice(pl, "joined", Model.leader(m, pl).DisplayName)
	task.spawn(bring, pl, Model.leader(m, pl))
	return true
end
function S.leave(pl: Player) leave(pl) end
function S.remove(pl: Player, target: Player): boolean
	if busy(pl) or busy(target) then notice(pl, "busy", target.DisplayName) return false end
	local before = Model.members(m, pl)
	local ok, why = Model.kick(m, pl, target)
	if not ok then if why then notice(pl, why) end return false end
	after(before)
	for _, x in before do if x ~= target then notice(x, "left", target.DisplayName) end end
	notice(target, "removed", pl.DisplayName)
	return true
end

function S.init()
	for _, n in { "PartyState", "PartyInvited", "PartyNotice", "PartyInvite", "PartyAccept", "PartyLeave", "PartyDecline", "PartyRemove" } do Router.declare(n) end
end
function S.start()
	local function reg(name: string, v: (Player, any) -> boolean, h: (Player, any) -> ())
		Router.register(name, { limit = { MaxRequests = 3, WindowSeconds = 1 }, validate = v, handler = h })
	end
	local function someone(_: Player, d: any): boolean return type(d) == "table" and type(d.userId) == "number" and d.userId == math.floor(d.userId) end
	reg("PartyInvite", someone, function(pl, d)
		local target = Players:GetPlayerByUserId(d.userId)
		if not target then return end
		local _, key = S.invite(pl, target)
		if key then notice(pl, key, target.DisplayName) end
	end)
	reg("PartyAccept", function(_, d) return d == true end, function(pl, _) S.accept(pl) end)
	reg("PartyLeave", function(_, d) return d == true end, function(pl, _) leave(pl) end)
	reg("PartyDecline", function(_, d) return d == true end, function(pl, _)
		local from = Model.decline(m, pl, os.clock())
		if from then notice(from, "declined", pl.DisplayName) end
	end)
	reg("PartyRemove", someone, function(pl, d)
		local target = Players:GetPlayerByUserId(d.userId)
		if target then S.remove(pl, target) end
	end)
	local function watch(pl: Player)
		if links[pl] then return end
		links[pl] = {}
		for _, a in { "InBattle", "Level" } do table.insert(links[pl], pl:GetAttributeChangedSignal(a):Connect(function() refreshSoon(pl) end)) end
	end
	Players.PlayerAdded:Connect(watch)
	for _, pl in Players:GetPlayers() do watch(pl) end
	Players.PlayerRemoving:Connect(function(pl)
		leave(pl)
		Model.forget(m, pl)
		for _, c in links[pl] or {} do c:Disconnect() end
		links[pl] = nil
	end)
end
return S
