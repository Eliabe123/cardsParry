--!strict
-- Votação de contrato em grupo: 15 segundos, um voto por pessoa, a maioria decide e o empate vai para o d20 à vista de todos.
-- Quem sai, entra em luta ou vai para longe perde a vez. Ninguém votou: a pergunta continua no ar.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Flags = require(Shared.Configs.Flags)
local Dice = require(Shared.Logic.Dice)
local Box = require(Shared.Logic.VoteBox)
local Router = require(script.Parent.Parent.Core.NetworkRouter)
local V = {}
V.Seconds = 15
V.ReadSeconds = 1.2 -- tempo para todos verem quem ganhou
V.DieSeconds = 3.6 -- o dado do empate na tela
export type Option = { id: string, label: any, short: any } -- label = no botão; short = na frase do empate
export type Session = {
	contract: string, title: any, options: { Option }, box: Box.Box, voters: { Player }, starter: Player, ends: number, open: boolean,
	valid: (Player) -> boolean, roll: () -> number, text: (any, Player) -> string, finish: ({ Player }, string?) -> (),
}
local of: { [Player]: Session } = {}

function V.of(pl: Player): Session? return of[pl] end

local function send(s: Session, done: string?, tie: boolean?)
	local n = Box.count(s.box)
	for _, pl in s.voters do
		local opts = {}
		for _, o in s.options do table.insert(opts, { id = o.id, label = s.text(o.label, pl), n = n[o.id] }) end
		Router.send("StoryVoteState", pl, { contract = s.contract, title = s.text(s.title, pl), options = opts, left = math.max(0, s.ends - os.clock()), total = #s.voters, mine = s.box.votes[pl], done = done, tie = tie == true })
	end
end
-- total 0 fecha a janela de quem saiu da votação
local function close(s: Session, pl: Player)
	of[pl] = nil
	if pl.Parent then Router.send("StoryVoteState", pl, { contract = s.contract, title = s.text(s.title, pl), options = {}, left = 0, total = 0, tie = false }) end
end
function V.leave(pl: Player)
	local s = of[pl]
	if not s then return end
	local i = table.find(s.voters, pl)
	if i then table.remove(s.voters, i) end
	Box.drop(s.box, pl)
	close(s, pl)
	if s.open then send(s) end
end
local function prune(s: Session)
	for _, pl in table.clone(s.voters) do if not pl.Parent or not s.valid(pl) then V.leave(pl) end end
end

local function tieBreak(s: Session, tied: { string }): string
	-- sem o dado, vale o voto de quem abriu a pergunta
	if not Flags.isOn("D20") then
		local own = s.box.votes[s.starter]
		return if own and table.find(tied, own) then own else tied[1]
	end
	local roll, at = 0, nil :: number?
	for _ = 1, 8 do
		roll = s.roll()
		at = Dice.split(roll, #tied)
		if at then break end
	end
	local pick = at or (roll - 1) % #tied + 1
	local ranges = Dice.ranges(#tied)
	for _, pl in s.voters do
		local parts, won = {}, ""
		for i, id in tied do
			local label = ""
			for _, o in s.options do if o.id == id then label = s.text(o.short, pl) end end
			table.insert(parts, ("%d-%d %s"):format(ranges[i][1], ranges[i][2], label))
			if i == pick then won = label end
		end
		Router.send("D20Roll", pl, { roll = roll, need = 0, ok = true, tie = { say = table.concat(parts, "   ·   "), won = won } })
	end
	task.wait(V.DieSeconds)
	return tied[pick]
end

local function conclude(s: Session)
	s.open = false
	local top = Box.top(s.box)
	local pick: string? = nil
	if #top > 0 then
		send(s, top[1], #top > 1)
		task.wait(V.ReadSeconds)
		pick = if #top > 1 then tieBreak(s, top) else top[1]
	end
	prune(s)
	local team = table.clone(s.voters)
	for _, pl in team do close(s, pl) end
	s.finish(team, pick)
end
-- Abre a pergunta. O voto de quem abriu já entra. s: ver Session (open, box e ends são daqui).
function V.open(o: { contract: string, title: any, options: { Option }, voters: { Player }, starter: Player, first: string, valid: (Player) -> boolean, roll: () -> number, text: (any, Player) -> string, finish: ({ Player }, string?) -> () })
	local ids = {}
	for _, x in o.options do table.insert(ids, x.id) end
	local s: Session = {
		contract = o.contract, title = o.title, options = o.options, box = Box.new(ids), voters = o.voters, starter = o.starter, ends = os.clock() + V.Seconds, open = true,
		valid = o.valid, roll = o.roll, text = o.text, finish = o.finish,
	}
	for _, pl in s.voters do of[pl] = s end
	Box.cast(s.box, s.starter, o.first)
	send(s)
	task.spawn(function()
		while os.clock() < s.ends and #s.voters > 0 do
			local _, all = Box.count(s.box)
			if all >= #s.voters then break end
			task.wait(0.25)
			prune(s)
		end
		conclude(s)
	end)
end
function V.cast(pl: Player, contract: string, opt: string): boolean
	local s = of[pl]
	if not s or not s.open or s.contract ~= contract or not Box.cast(s.box, pl, opt) then return false end
	send(s)
	return true
end
return V
