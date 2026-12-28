--!strict
-- Provas do Bento no servidor: o posto na vila, a luta com time emprestado (CombatService, spec.loan) e o prêmio só das estrelas novas.
-- Fala com Controllers/TrialController (TrialOpen / TrialStart) e Lib/ExtraResult (rewards.extra). As contas moram em Logic/TrialRules.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Server = script.Parent.Parent
local Registry = require(Server.Core.Registry) :: any
local Router = require(Server.Core.NetworkRouter)
local Data = require(Server.Core.DataService)
local Ground = require(Server.Map.Ground)
local C = require(RS.Shared.Configs.Trials)
local Rules = require(RS.Shared.Logic.TrialRules)
local Cards = require(RS.Shared.Configs.Cards)
local Flags = require(RS.Shared.Configs.Flags)
local S = {}

local post: BasePart? = nil
local recent: { [Player]: number } = {} -- "Outra vez" e "Próxima prova" sem voltar ao posto

local function near(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r and Vector2.new(r.Position.X - C.Pos.X, r.Position.Z - C.Pos.Z).Magnitude <= C.Far then return true end
	return recent[pl] ~= nil and os.clock() - recent[pl] < C.Retry
end
local function say(pl: Player, key: string) Router.send("TrialNo", pl, { key = key }) end

local function grade(result: string, b: any, p: any, _: any): any
	local q = C.ById[b.spec.trial]
	local won = result == "Victory" or result == "Captured"
	local fallen = 0
	for _, c in p.deck do if c.fallen then fallen += 1 end end
	local counts: any = table.clone(b.tw and b.tw.count or {})
	counts.won, counts.turns, counts.parries, counts.hits, counts.fallen = won, b.turn, p.stats.parries, p.stats.hitsTaken, fallen
	local stars, ok = Rules.grade(q, counts)
	local out: any = { kind = "trial", id = q.id, won = won, stars = stars, ok = ok, turns = b.turn, gain = 0 }
	local pl = p.player
	local slot = Data.slot(pl)
	if not slot then return out end
	local old, before = Rules.stars(slot, q.id), Rules.total(slot)
	out.best = math.max(old, stars)
	if stars <= old then return out end
	slot.trials[q.id] = stars -- marca antes de pagar
	local gain, after = stars - old, before + stars - old
	out.gain, out.total = gain, after
	out.gold, out.materials = C.Prize.gold * gain, C.Prize.materials * gain
	out.element = Cards.Species[q.foes[1].species].element
	Data.gold(pl, out.gold, "prova")
	Data.addMaterial(pl, out.element, out.materials)
	local seals = (after // C.EveryStars - before // C.EveryStars) * C.Seals
	if seals > 0 then slot.seals += seals out.seals = seals end
	local titles = {}
	for _, t in C.Titles do
		if after >= t.stars then
			if Data.giveCosmetic(pl, t.id) then table.insert(titles, t.id) end
			if t.frame and Data.giveCosmetic(pl, t.frame) then table.insert(titles, t.frame) end
		end
	end
	if #titles > 0 then out.titles = titles end
	Data.touch(pl)
	Data.save(pl, false)
	Data.push(pl)
	return out
end

-- começa a prova. Devolve a luta ou nil (e avisa o porquê)
function S.begin(pl: Player, id: string): any?
	local q = C.ById[id]
	if not Flags.isOn("Trials") or not q then return nil end
	local slot = Data.slot(pl)
	if not slot then return nil end
	if pl:GetAttribute("InBattle") ~= nil or Registry.CombatService.battleOf(pl) then say(pl, "battle") return nil end
	if not near(pl) then say(pl, "far") return nil end
	if not Rules.open(slot, id) then say(pl, "locked") return nil end
	local b = Registry.CombatService.begin({ pl }, {
		kind = "mob", species = q.foes[1].species, elite = q.foes[1].elite, level = q.level, team = q.foes, hps = q.hp, rule = q.rule,
		twist = q.id, trial = q.id, loan = Rules.loan(q), grade = grade,
		onEnd = function()
			recent[pl] = os.clock()
			if pl.Parent and Registry.WorldSpawns and Registry.WorldSpawns.calm then Registry.WorldSpawns.calm(pl, 10) end
		end,
	})
	if not b then say(pl, "fail") return nil end
	recent[pl] = os.clock()
	return b
end

local function sync()
	if not Flags.isOn("Trials") then
		if post then post:Destroy() post = nil end
		return
	end
	if post then return end
	local p = Instance.new("Part")
	p.Name = "PostoDoBento"
	p.Size = Vector3.new(2, 4, 2)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Position = Ground.near(C.Pos) + Vector3.new(0, 2, 0)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText, pp.ObjectText = C.Text.verb.pt, "Seu Bento"
	pp.MaxActivationDistance = C.Reach
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom
	pp:SetAttribute("Pt", C.Text.verb.pt) pp:SetAttribute("En", C.Text.verb.en)
	pp:SetAttribute("SubPt", "Seu Bento") pp:SetAttribute("SubEn", "Old Bento")
	pp.Parent = p
	pp.Triggered:Connect(function(pl)
		if not Flags.isOn("Trials") or pl:GetAttribute("InBattle") ~= nil or not near(pl) then return end
		Router.send("TrialOpen", pl, {})
	end)
	p.Parent = workspace
	CollectionService:AddTag(p, "TrialPost")
	post = p
end

function S.init() Router.declare("TrialOpen") Router.declare("TrialNo") end
function S.start()
	sync()
	Flags.onChange("Trials", sync)
	Router.register("TrialStart", {
		flag = "Trials",
		limit = { MaxRequests = 3, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.id) == "string" and C.ById[d.id] ~= nil end,
		handler = function(pl, d) S.begin(pl, d.id) end,
	})
	Players.PlayerRemoving:Connect(function(pl) recent[pl] = nil end)
end
return S
