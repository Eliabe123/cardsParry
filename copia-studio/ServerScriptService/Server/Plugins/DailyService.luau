--!strict
-- #42 Memória do Dia: um Chefe conhecido com a regra do dia, igual para todos, prêmio fixo na 1ª vitória do dia e placar por tamanho de grupo.
-- O placar é o mesmo em todos os servidores (OrderedDataStore). Se ele falhar, aparece o deste servidor e a tela é avisada (boardAll = false).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Store = require(Core.SaveStore)
local Board = require(Core.DayBoard)
local Fires = require(Core.Fires)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local Flags = require(RS.Shared.Configs.Flags)
local B = require(RS.Shared.Configs.BalanceConfig)
local Enemies = require(RS.Shared.Configs.Enemies)
local Cards = require(RS.Shared.Configs.Cards)
local Rules = require(RS.Shared.Logic.DailyRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local S = {}
local PRIZE = { gold = B.Daily.Gold, seals = B.Daily.Seals }
local emitDay = Bus.claim("DayChanged")

type Cache = { day: number, at: number, all: boolean, rows: { Board.Row }, busy: boolean }
local cache: { [number]: Cache } = {} -- por tamanho de grupo
local mine: { [number]: { Board.Row } } = {} -- marcas feitas neste servidor hoje
local mineDay = 0
local names: { [number]: string } = {}
local sent: { [Player]: { [string]: number } } = {} -- marcas que já estão no placar geral

local function dayKey(): number return math.floor(os.time() / 86400) end
function S.today(): { boss: string, level: number, rule: Rules.Rule, seed: number } return Rules.today(dayKey()) end

-- ===== Placar =====
local function localRows(size: number): { Board.Row }
	if mineDay ~= dayKey() then mineDay = dayKey() table.clear(mine) end
	mine[size] = mine[size] or {}
	return mine[size]
end
-- nomes de quem não está neste servidor: uma consulta para todos, guardada (o placar nunca grava nome)
local function fillNames(rows: { Board.Row })
	local miss = {}
	for _, r in rows do
		local pl = Players:GetPlayerByUserId(r.userId)
		if pl then names[r.userId] = pl.DisplayName elseif not names[r.userId] then table.insert(miss, r.userId) end
	end
	if #miss == 0 then return end
	local ok, list = pcall(function() return UserService:GetUserInfosByUserIdsAsync(miss) end)
	if ok and list then for _, u in list :: { any } do names[u.Id] = u.DisplayName end end
end
-- lê o placar geral no máximo 1 vez a cada RefreshSeconds por tamanho de grupo, não importa quantas pessoas abram a tela
local function refresh(size: number): boolean
	local day = dayKey()
	local c = cache[size]
	if c and (c.busy or c.day == day and os.clock() - c.at < B.Daily.RefreshSeconds) then return false end
	if not c or c.day ~= day then c = { day = day, at = 0, all = false, rows = {}, busy = false } cache[size] = c end
	c.busy = true
	local ok, rows = pcall(function()
		local store = Store.board(size)
		if not store then error("sem placar") end
		local lo, hi = Board.range(day)
		local out: { Board.Row } = {}
		for _, e in (store:GetSortedAsync(true, B.Daily.BoardSize, lo, hi) :: any):GetCurrentPage() do
			local id = tonumber(tostring(e.key):match("^u_(%-?%d+)$"))
			if id then table.insert(out, { userId = id, turns = Board.turns(e.value) }) end
		end
		return out
	end)
	if ok then
		fillNames(rows)
		c.rows, c.all = rows, true
	else
		c.all = #c.rows > 0 and c.all -- caiu agora: o que já foi lido hoje continua valendo
	end
	c.at = os.clock()
	c.busy = false
	return true
end
local function submit(pl: Player, day: number, size: number, turns: number)
	local key = day .. "_" .. size
	for attempt = 1, 4 do
		local ok = pcall(function()
			local store = Store.board(size)
			if not store then error("sem placar") end
			store:UpdateAsync(Store.key(pl.UserId), function(old: any) return Board.better(old, day, turns) end)
		end)
		if ok then if sent[pl] then sent[pl][key] = turns end return end
		if attempt < 4 then task.wait(attempt * 3) end
	end
end
function S.board(size: number): ({ { name: string, turns: number } }, boolean)
	local c = cache[size]
	local fresh = c ~= nil and c.day == dayKey()
	local out = {}
	for _, r in Board.merge({ if fresh then c.rows else {}, localRows(size) }, B.Daily.BoardSize) do
		table.insert(out, { name = r.name or names[r.userId] or "???", turns = r.turns })
	end
	return out, fresh and c.all
end

-- ===== Tela =====
local function sizeNow(pl: Player): number return if Registry.PartyService then #Registry.PartyService.group(pl) else 1 end
local function send(pl: Player)
	local slot = Data.slot(pl)
	if not slot or not pl.Parent then return end
	local t = S.today()
	local day, size = dayKey(), sizeNow(pl)
	local boss = Enemies.Bosses[t.boss]
	local rows, all = S.board(size)
	Router.send("DailyInfo", pl, {
		bossId = t.boss, boss = Cards.Species[boss.species].name, species = boss.species, level = t.level,
		rule = { id = t.rule.id, name = t.rule.name, desc = t.rule.desc },
		claimed = slot.daily.lastClaim == day, locked = if Unlocks.has(slot, "daily") then nil else "level",
		best = slot.daily.scores[day .. "_" .. size], size = size, board = rows, boardAll = all, prize = PRIZE, endsIn = 86400 - os.time() % 86400,
	})
end
local function info(pl: Player)
	send(pl) -- na hora, com o que já se sabe
	local slot = Data.slot(pl)
	if not slot then return end
	local day, size = dayKey(), sizeNow(pl)
	-- marca de hoje que o placar geral ainda não tem (a rede caiu na hora da vitória)
	local best = slot.daily.scores[day .. "_" .. size]
	if best and sent[pl] and sent[pl][day .. "_" .. size] ~= best then task.spawn(submit, pl, day, size, best) end
	if refresh(size) then send(pl) end
end

-- ===== Luta =====
-- Devolve o motivo de não começar: "busy", "far", "dailylocked", "failed" ou nil
function S.begin(pl: Player): string?
	local slot = Data.slot(pl)
	local Combat = Registry.CombatService
	if not slot or not Combat or pl:GetAttribute("InBattle") then return "busy" end
	if not Fires.near(pl) then return "far" end
	if not Unlocks.has(slot, "daily") then return "dailylocked" end
	local t = S.today()
	local group = if Registry.PartyService then Registry.PartyService.group(pl) else { pl }
	local size = #group
	local day = dayKey() -- o dia é o do começo da luta
	-- quem ainda não descobriu a Memória do Dia pode ajudar o amigo, mas sem prêmio nem marca
	local open: { [number]: boolean } = {}
	local prizeFor: { [number]: { gold: number, seals: number } } = {}
	for _, m in group do
		local sl = Data.slot(m)
		open[m.UserId] = Unlocks.has(sl, "daily")
		if sl and open[m.UserId] and sl.daily.lastClaim ~= day then prizeFor[m.UserId] = PRIZE end
	end
	local began = Combat.begin(group, { kind = "boss", bossId = t.boss, level = t.level, daily = true, rule = t.rule, comboSeed = t.seed, prizeFor = prizeFor, onEnd = function(result: string, b: any)
		if result ~= "Victory" then return end
		local turns = math.clamp(b.turn or 0, 1, Board.MAX_TURNS)
		for _, m in group do
			local sl = Data.slot(m)
			-- só quem jogou pelo menos metade das rodadas
			if sl and open[m.UserId] and b.eligible and b.eligible[m.UserId] then
				local key = day .. "_" .. size
				local prev = sl.daily.scores[key]
				if not prev or turns < prev then sl.daily.scores[key] = turns end
				for k in sl.daily.scores do if (tonumber(k:match("^(%d+)_")) or 0) < day - 1 then sl.daily.scores[k] = nil end end
				if sl.daily.lastClaim ~= day then
					sl.daily.lastClaim = day
					sl.seals += PRIZE.seals
					Data.gold(m, PRIZE.gold, "memoria")
				end
				Data.save(m, false) Data.push(m)
				if day == dayKey() then
					local rows = localRows(size)
					mine[size] = Board.merge({ rows, { { userId = m.UserId, turns = turns, name = m.DisplayName } } }, 50)
				end
				if not prev or turns < prev then task.spawn(submit, m, day, size, turns) end
			end
		end
	end })
	return if began then nil else "failed"
end

function S.init() Router.declare("DailyInfo") Router.declare("DailyStart") Router.declare("TrainerNotice") Router.declare("WorldNotice") end
function S.start()
	-- { info = true } responde mesmo com a chave desligada: o placar fica só para leitura
	Router.register("DailyStart", { limit = { MaxRequests = 2, WindowSeconds = 2 }, validate = function(_, d) return d == true or type(d) == "table" end, handler = function(pl, d)
		if type(d) == "table" and d.info then return info(pl) end
		if not Flags.isOn("DailyMemory") then return Router.maintenance(pl) end
		local why = S.begin(pl)
		if why == "far" or why == "dailylocked" then Router.send("TrainerNotice", pl, { key = why })
		elseif why == "failed" then Router.send("WorldNotice", pl, { text = { pt = "Não deu para começar agora. Tente de novo em instantes.", en = "Couldn't start right now. Try again in a moment." } }) end
	end })
	local function came(pl: Player) sent[pl] = sent[pl] or {} end
	Players.PlayerAdded:Connect(came)
	for _, pl in Players:GetPlayers() do came(pl) end
	Players.PlayerRemoving:Connect(function(pl) sent[pl] = nil end)
	-- conta apagada: some também do que este servidor lembra
	Data.registerScrubber(function(userId)
		names[userId] = nil
		for _, c in cache do for i = #c.rows, 1, -1 do if c.rows[i].userId == userId then table.remove(c.rows, i) end end end
		for _, l in mine do for i = #l, 1, -1 do if l[i].userId == userId then table.remove(l, i) end end end
	end)
	-- meia-noite (UTC): dia novo para todos os servidores ao mesmo tempo
	local function nextDay()
		task.delay(86400 - os.time() % 86400 + 1, function()
			if emitDay then emitDay(dayKey()) end
			nextDay()
		end)
	end
	nextDay()
end
return S
