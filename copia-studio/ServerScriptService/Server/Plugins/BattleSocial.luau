--!strict
-- O que as outras pessoas veem de uma luta: a marca no mapa, "Pedir para entrar", "Assistir" e os avisos rápidos de quem luta junto
-- (docs/jogo/9-coop.md e 2-combate.md). O CombatService avisa quando a luta abre, muda e fecha; sem este módulo, a luta é igual.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local Cards = require(Shared.Configs.Cards)
local Flags = require(Shared.Configs.Flags)
local Talk = require(Shared.Configs.QuickTalk)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)

local S = {}
local ASK_SECONDS = 12 -- o pedido espera a resposta de quem começou
local REACH = 40 -- passos entre a pessoa e a marca
local MAX_WATCHERS = 8
type Ask = { player: Player, untilAt: number, no: boolean? } -- no = já ouviu "não" nesta luta: não pergunta de novo
type Spot = { battle: any, part: Part, prompt: ProximityPrompt, asks: { [number]: Ask } }
local spots: { [string]: Spot } = {}
local talkedAt: { [Player]: number } = {}
local root: Folder? = nil

local function near(pl: Player, spot: Spot): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and (r.Position - spot.part.Position).Magnitude <= REACH
end
local function free(pl: Player): boolean return pl.Parent ~= nil and pl:GetAttribute("InBattle") == nil end
local function answer(pl: Player, ok: boolean, why: string, name: string?) Router.send("JoinResult", pl, { ok = ok, why = why, name = name }) end

-- ===== marca no mapa =====
local function paint(s: Spot)
	local Combat = Registry.CombatService
	local b, part, prompt = s.battle, s.part, s.prompt
	local names, ids = {}, {}
	for _, p in b.participants do if not p.gone then table.insert(names, p.player.DisplayName) table.insert(ids, tostring(p.userId)) end end
	local open = Combat.canJoin(b)
	part:SetAttribute("Names", table.concat(names, ", "))
	part:SetAttribute("Users", table.concat(ids, ","))
	part:SetAttribute("HpFrac", math.floor(b.enemy.hp / b.enemy.maxHp * 100 + 0.5) / 100)
	part:SetAttribute("Turn", b.turn)
	part:SetAttribute("Open", open)
	local on = open or Flags.isOn("Spectate")
	local verb = if open then "Pedir para entrar" else "Assistir"
	-- mudou o que o botão faz: ele some e volta, para a plaquinha ser escrita de novo
	if prompt:GetAttribute("Pt") ~= verb and prompt.Enabled then prompt.Enabled = false task.delay(0.2, function() if prompt.Parent then prompt.Enabled = on end end)
	elseif prompt:GetAttribute("Pt") == verb then prompt.Enabled = on end
	prompt:SetAttribute("Pt", verb)
	prompt:SetAttribute("En", if open then "Ask to join" else "Watch")
	prompt:SetAttribute("SubPt", ("%s contra %s"):format(names[1] or "?", b.enemy.name.pt))
	prompt:SetAttribute("SubEn", ("%s vs %s"):format(names[1] or "?", b.enemy.name.en))
	-- a 1ª rodada acabou: quem ainda esperava resposta fica sabendo
	if not open then
		for id, a in s.asks do s.asks[id] = nil if a.player.Parent and not a.no then answer(a.player, false, "late") end end
	end
end
function S.opened(b: any)
	local first = b.participants[1]
	local at = first and b.returns and b.returns[first.userId] :: CFrame?
	if not root or not at or b.spec.tutorial or b.spec.lesson then return end
	local part = Instance.new("Part")
	part.Name = "BattleSpot"
	part.Anchored = true part.CanCollide = false part.CanQuery = false part.CanTouch = false
	part.Transparency = 1 part.Size = Vector3.one part.Position = at.Position
	part:SetAttribute("BattleId", b.id)
	part:SetAttribute("Species", b.enemy.species)
	part:SetAttribute("Element", b.enemy.element)
	part:SetAttribute("Boss", b.enemy.isBoss == true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Battle"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0
	prompt.Enabled = false
	prompt:SetAttribute("Tint", Cards.Elements[b.enemy.element])
	prompt.Parent = part
	local s: Spot = { battle = b, part = part, prompt = prompt, asks = {} }
	prompt.Triggered:Connect(function(pl) S.touched(pl, b.id) end)
	spots[b.id] = s
	paint(s)
	prompt.Enabled = true
	CollectionService:AddTag(part, "BattleSpot")
	part.Parent = root
end
function S.changed(b: any) local s = spots[b.id] if s then paint(s) end end
function S.closed(b: any)
	local s = spots[b.id]
	if not s then return end
	spots[b.id] = nil
	for _, a in s.asks do if a.player.Parent and not a.no then answer(a.player, false, "late") end end
	s.part:Destroy()
end

-- ===== assistir =====
function S.watch(pl: Player, id: string): boolean
	local s = spots[id]
	local Combat = Registry.CombatService
	if not s or not Flags.isOn("Spectate") or not free(pl) or not near(pl, s) then return false end
	local n = 0
	for _ in s.battle.watchers do n += 1 end
	if n >= MAX_WATCHERS then answer(pl, false, "crowd") return false end
	return Combat.watch(pl, s.battle)
end

-- ===== pedir para entrar =====
function S.ask(pl: Player, id: string): boolean
	local s = spots[id]
	local Combat = Registry.CombatService
	if not s or not free(pl) or not near(pl, s) or not Combat.canJoin(s.battle) then return false end
	local owner = Combat.leader(s.battle)
	local slot = Data.slot(pl)
	if not owner or not slot then return false end
	local old = s.asks[pl.UserId]
	if old and old.no then answer(pl, false, "no", owner.DisplayName) return false end
	if old and old.untilAt > os.clock() then answer(pl, false, "wait", owner.DisplayName) return false end
	s.asks[pl.UserId] = { player = pl, untilAt = os.clock() + ASK_SECONDS }
	Router.send("JoinAsk", owner, { battleId = id, userId = pl.UserId, name = pl.DisplayName, level = slot.trainer.level, secs = ASK_SECONDS })
	answer(pl, false, "asked", owner.DisplayName)
	return true
end
function S.reply(owner: Player, userId: number, ok: boolean): boolean
	local Combat = Registry.CombatService
	local b = Combat.battleOf(owner)
	local s = b and spots[b.id]
	local a = s and s.asks[userId]
	if not s or not a or a.no or Combat.leader(b) ~= owner then return false end
	if ok then s.asks[userId] = nil else a.no = true end
	if not a.player.Parent then return false end
	if not ok then answer(a.player, false, "no", owner.DisplayName) return false end
	if a.untilAt < os.clock() or not free(a.player) or not near(a.player, s) or not Combat.join(a.player, b) then answer(a.player, false, "late") return false end
	answer(a.player, true, "in", owner.DisplayName)
	return true
end
-- um toque na marca: enquanto dá para entrar, pede; depois, assiste
function S.touched(pl: Player, id: string)
	local s = spots[id]
	if not s then return end
	if Registry.CombatService.canJoin(s.battle) then S.ask(pl, id) else S.watch(pl, id) end
end
function S.spots(): { [string]: Spot } return spots end

-- ===== avisos rápidos =====
function S.say(pl: Player, i: number): boolean
	local Combat = Registry.CombatService
	local b = Combat.battleOf(pl)
	if not b or not Talk[i] or Combat.present(b) < 2 then return false end
	if os.clock() - (talkedAt[pl] or -math.huge) < B.Coop.QuickMessageCooldownSeconds then return false end
	talkedAt[pl] = os.clock()
	Combat.tell(b, { type = "say", userId = pl.UserId, i = i })
	return true
end

function S.init()
	for _, n in { "JoinAsk", "JoinResult" } do Router.declare(n) end
end
function S.start()
	local old = workspace:FindFirstChild("BattleSpots")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "BattleSpots"
	f.Parent = workspace
	root = f
	local slow = { MaxRequests = 3, WindowSeconds = 1 }
	Router.register("QuickMessage", { limit = slow, validate = function(_, d) return type(d) == "table" and type(d.i) == "number" and d.i % 1 == 0 end, handler = function(pl, d) S.say(pl, d.i) end })
	Router.register("JoinAnswer", { limit = slow, validate = function(_, d) return type(d) == "table" and type(d.userId) == "number" and type(d.ok) == "boolean" end, handler = function(pl, d) S.reply(pl, d.userId, d.ok) end })
	Router.register("JoinRequest", { limit = slow, validate = function(_, d) return type(d) == "table" and type(d.battleId) == "string" end, handler = function(pl, d) S.ask(pl, d.battleId) end })
	Router.register("SpectateStart", { limit = slow, flag = "Spectate", validate = function(_, d) return type(d) == "table" and type(d.battleId) == "string" end, handler = function(pl, d) S.watch(pl, d.battleId) end })
	Router.register("SpectateStop", { limit = slow, validate = function(_, d) return d == true end, handler = function(pl) Registry.CombatService.unwatch(pl) end })
	Players.PlayerRemoving:Connect(function(pl)
		talkedAt[pl] = nil
		for _, s in spots do s.asks[pl.UserId] = nil end
	end)
end
return S
