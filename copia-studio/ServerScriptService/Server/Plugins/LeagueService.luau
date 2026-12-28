--!strict
-- Liga do Vale no servidor: põe os treinadores no mapa, confere quem pode desafiar, começa o duelo (CombatService) e paga o prêmio da 1ª vitória.
-- Fala com Controllers/LeagueFolk (LeagueOpen / LeagueFight) e Lib/ExtraResult (rewards.extra). As contas moram em Logic/LeagueRules.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Server = script.Parent.Parent
local Registry = require(Server.Core.Registry) :: any
local Router = require(Server.Core.NetworkRouter)
local Data = require(Server.Core.DataService)
local Ground = require(Server.Map.Ground)
local L = require(RS.Shared.Configs.League)
local Rules = require(RS.Shared.Logic.LeagueRules)
local Cards = require(RS.Shared.Configs.Cards)
local Flags = require(RS.Shared.Configs.Flags)
local S = {}

local parts: { [string]: BasePart } = {}
local recent: { [Player]: { npc: string, at: number } } = {} -- para "Revanche" sem voltar andando

local function rootPos(pl: Player): Vector3?
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function near(pl: Player, npc: string): boolean
	local p, at = rootPos(pl), L.person(npc).pos
	if p and Vector2.new(p.X - at.X, p.Z - at.Z).Magnitude <= L.Far then return true end
	local r = recent[pl]
	return r ~= nil and r.npc == npc and os.clock() - r.at < L.Retry
end
local function say(pl: Player, key: string) Router.send("LeagueNo", pl, { key = key }) end

-- quem vence: marca antes de pagar; a 2ª vez paga só o que a luta comum já paga
local function grade(result: string, b: any, p: any, info: any): any
	local duel = b.spec.duel
	local fid, golden = duel.id, duel.golden == true
	local won = result == "Victory" or result == "Captured"
	local out: any = { kind = "league", fid = fid, npc = duel.npc, golden = golden, won = won }
	local pl = p.player
	local slot = Data.slot(pl)
	if not won or not slot or info.eligible == false then return out end
	local key = (if golden then "ouro_" else "") .. fid
	local prize = Rules.prize(slot, fid, golden)
	local lg = slot.league
	lg.beaten[key] = Rules.wins(slot, key) + 1
	if fid == "alzira" and not golden then lg.champion += 1 end
	if prize then
		if prize.gold > 0 then Data.gold(pl, prize.gold, "liga") end
		slot.seals += prize.seals
		if prize.materials > 0 then Data.addMaterial(pl, Cards.Species[b.spec.team[1].species].element, prize.materials) end
		if prize.xp > 0 then
			local lv, ups, got = Registry.CombatService.giveXP(pl, prize.xp)
			info.level, info.levelUps, info.xp = lv, (info.levelUps or 0) + ups, (info.xp or 0) + got
		end
		out.prize = prize
	end
	-- o brasão sai quando o último dos três cai
	local r = L.Rivals[fid]
	if r and not golden and not lg.badges[r.badge] then
		local all = true
		for _, id in L.Order do if L.Rivals[id].badge == r.badge and Rules.wins(slot, id) == 0 then all = false end end
		if all then lg.badges[r.badge] = true out.badge = r.badge end
	end
	local titles = {}
	local function give(id: string) if Data.giveCosmetic(pl, id) then table.insert(titles, id) end end
	if fid == "alzira" and not golden then give(L.Champion.title) give(L.Champion.frame) end
	if fid == "caio3" then give(L.Caio.acts[3].title :: string) end
	if golden and Rules.goldCount(slot) >= #L.Order + 1 then give(L.Golden.title) give(L.Golden.frame) end
	if #titles > 0 then out.titles = titles end
	Data.touch(pl)
	Data.save(pl, false)
	Data.push(pl)
	return out
end

-- começa o duelo. Devolve a luta ou nil (e avisa o porquê)
function S.challenge(pl: Player, npc: string, golden: boolean?): any?
	if not Flags.isOn("League") or not L.person(npc) then return nil end
	local slot = Data.slot(pl)
	if not slot then return nil end
	if pl:GetAttribute("InBattle") ~= nil or Registry.CombatService.battleOf(pl) then say(pl, "battle") return nil end
	if not near(pl, npc) then say(pl, "far") return nil end
	local f = Rules.fight(slot, npc, golden)
	if not f then say(pl, "locked") return nil end
	-- o grupo que está junto entra; cada um recebe o prêmio conforme o que já venceu
	local crew = if Registry.WorldSpawns and Registry.WorldSpawns.team then Registry.WorldSpawns.team(pl) else { pl }
	local ready = {}
	for _, o in crew do if Data.slot(o) and not Registry.CombatService.battleOf(o) then table.insert(ready, o) end end
	local b = Registry.CombatService.begin(ready, {
		kind = "mob", species = f.team[1].species, level = f.level, team = f.team, hps = f.hps, rule = f.rule, manias = f.manias,
		twist = f.fid, duel = { id = f.fid, npc = npc, golden = f.golden }, grade = grade,
		onEnd = function(_: string, battle: any)
			for _, q in battle.participants do
				local o = q.player
				if o.Parent then
					local r = recent[o]
					if r then r.at = os.clock() end
					if Registry.WorldSpawns and Registry.WorldSpawns.calm then Registry.WorldSpawns.calm(o, 10) end
				end
			end
		end,
	})
	if not b then say(pl, "fail") return nil end
	for _, o in ready do recent[o] = { npc = npc, at = os.clock() } end
	return b
end

local function build(npc: string)
	local who = L.person(npc)
	local p = Instance.new("Part")
	p.Name = "Liga_" .. npc
	p.Size = Vector3.new(2, 4, 2)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Position = Ground.near(who.pos) + Vector3.new(0, 2, 0)
	p:SetAttribute("Npc", npc)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText, pp.ObjectText = L.Text.verb.pt, who.name.pt
	pp.MaxActivationDistance = L.Reach
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp:SetAttribute("Pt", L.Text.verb.pt) pp:SetAttribute("En", L.Text.verb.en)
	pp:SetAttribute("SubPt", who.name.pt) pp:SetAttribute("SubEn", who.name.en)
	pp.Parent = p
	pp.Triggered:Connect(function(pl)
		if not Flags.isOn("League") or pl:GetAttribute("InBattle") ~= nil or not near(pl, npc) then return end
		Router.send("LeagueOpen", pl, { npc = npc })
	end)
	p.Parent = workspace
	CollectionService:AddTag(p, "LeagueNpc")
	parts[npc] = p
end
local function sync()
	if Flags.isOn("League") then
		for _, npc in L.Npcs do if not parts[npc] then build(npc) end end
	else
		for npc, p in parts do p:Destroy() parts[npc] = nil end
	end
end

function S.init() Router.declare("LeagueOpen") Router.declare("LeagueNo") end
function S.start()
	sync()
	Flags.onChange("League", sync)
	Router.register("LeagueFight", {
		flag = "League",
		limit = { MaxRequests = 3, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.npc) == "string" and L.person(d.npc) ~= nil and (d.golden == nil or type(d.golden) == "boolean") end,
		handler = function(pl, d) S.challenge(pl, d.npc, d.golden == true) end,
	})
	Players.PlayerRemoving:Connect(function(pl) recent[pl] = nil end)
end
return S
