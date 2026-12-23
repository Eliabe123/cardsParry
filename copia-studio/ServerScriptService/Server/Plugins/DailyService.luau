--!strict
-- #42 Memória do Dia: um Boss conhecido, igual para todos, prêmio fixo na 1ª vitória do dia, placar por tamanho de grupo.
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Enemies = require(RS.Shared.Configs.Enemies)
local Cards = require(RS.Shared.Configs.Cards)
local S = { Flag = "DailyMemory" }
local board: { [string]: { { name: string, turns: number } } } = {}

local function dayKey(): number return math.floor(os.time() / 86400) end
function S.today(): { boss: string, level: number }
	local d = dayKey()
	return { boss = Enemies.BossOrder[d % #Enemies.BossOrder + 1], level = 8 + (d % 3) }
end
local function near(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return false end
	for _, f in CollectionService:GetTagged("Fogueira") do if (f.Position - r.Position).Magnitude <= 16 then return true end end
	return false
end

function S.init() Router.declare("DailyInfo") Router.declare("DailyStart") end
function S.start()
	local function info(pl: Player)
		local slot = Data.slot(pl)
		if not slot then return end
		local t = S.today()
		local key = tostring(dayKey())
		local lists = board[key .. "_" .. (if Registry.PartyService then Registry.PartyService.sizeOf(pl) else 1)] or {}
		Router.send("DailyInfo", pl, { boss = Cards.Species[Enemies.Bosses[t.boss].species].name, level = t.level, claimed = slot.daily.lastClaim == dayKey(), best = slot.daily.scores[key], board = lists })
	end
	Router.register("DailyStart", { limit = { MaxRequests = 2, WindowSeconds = 2 }, validate = function(_, d) return d == true or type(d) == "table" end, handler = function(pl, d)
		if type(d) == "table" and d.info then return info(pl) end
		local slot = Data.slot(pl)
		local Combat = Registry.CombatService
		if not slot or not Combat or pl:GetAttribute("InBattle") then return end
		if not near(pl) then return end
		local t = S.today()
		local group = if Registry.PartyService then Registry.PartyService.group(pl) else { pl }
		local size = #group
		Combat.begin(group, { kind = "boss", bossId = t.boss, level = t.level, daily = true, onEnd = function(result: string, b: any)
			if result ~= "Victory" then return end
			local key = tostring(dayKey())
			for _, m in group do
				local sl = Data.slot(m)
				if sl then
					local turns = b.turn or 0
					local prev = sl.daily.scores[key]
					if not prev or turns < prev.turns then sl.daily.scores[key] = { turns = turns, size = size } end
					if sl.daily.lastClaim ~= dayKey() then
						sl.daily.lastClaim = dayKey()
						sl.gold += 300 sl.seals += 3
					end
					local bk = key .. "_" .. size
					board[bk] = board[bk] or {}
					table.insert(board[bk], { name = m.DisplayName, turns = turns })
					table.sort(board[bk], function(a, c) return a.turns < c.turns end)
					while #board[bk] > 5 do table.remove(board[bk]) end
					Data.save(m, false) Data.push(m)
				end
			end
		end })
	end })
end
return S
