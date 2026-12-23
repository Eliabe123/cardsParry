--!strict
-- Issues #44 (Fogueira), #09/#11 (Treinador: armas, relíquias, Talentos, loja). Tudo validado no servidor.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local Gear = require(Shared.Configs.Gear)
local Talents = require(Shared.Configs.Talents)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Mods = require(Core.ModifierRegistry)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Deck = require(Shared.Logic.DeckValidator)
local Cards = require(Shared.Configs.Cards)

local S = { Flag = "Trainer" }
local rng = Random.new()
local STALL = Vector3.new(24, 0, -14)
local PRICES = { seal = 40, oil = 60, sling = 250, bow = 250 }
local RELIC_PRICE = 180
local MEALS = { stew = 30, roast = 30, tea = 20 } -- ouro
local MEAL_MINUTES = 30

local function nearTagged(pl: Player, tag: string, range: number): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return false end
	for _, i in CollectionService:GetTagged(tag) do
		local p = if i:IsA("BasePart") then i.Position else (i :: Model):GetPivot().Position
		if (p - r.Position).Magnitude <= range then return true end
	end
	return false
end
local function nearStall(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and (Vector3.new(r.Position.X, 0, r.Position.Z) - STALL).Magnitude <= 20
end
local function busy(pl: Player): boolean return pl:GetAttribute("InBattle") ~= nil end

-- quantos Talentos o nível libera: 1 no nível 2, depois 1 a cada 2 níveis, até 20
function S.allowedTalents(level: number): number return math.min(20, math.floor(level / 2)) end

local function registerHooks()
	local T = Mods.register
	-- Talentos
	T("casca_grossa", "maxHP", function(_, v) return v * 1.15 end)
	T("segundo_folego", "flaskHeal", function(_, v) return v * 1.3 end)
	T("gatilho", "aimFirstShot", function(_, v) return v * 1.3 end)
	T("olho_clinico", "aimPosture", function(_, v) return v * 1.5 end)
	T("faisca", "statusTurns", function(_, v) return v + 1 end)
	T("detonar", "reactionMult", function(_, v) return v * 1.2 end)
	T("contragolpe", "counterMult", function(_, v) return v * 1.2 end)
	T("calma", "damageTaken", function(_, v) return v * 0.92 end)
	T("passo_leve", "perfectDodgePosture", function(_, v) return v * 1.4 end)
	-- Armas
	T("weapon_sling", "statusTurns", function(_, v) return v + 1 end)
	-- Relíquias
	T("perola", "flaskHeal", function(_, v) return v * 1.2 end)
	T("selo", "damageTaken", function(_, v) return v * 0.9 end)
	T("lente", "postureDealt", function(_, v) return v * 1.1 end)
	-- Refeições da fogueira
	T("meal_stew", "maxHP", function(_, v) return v * 1.10 end)
	T("meal_roast", "postureDealt", function(_, v) return v * 1.08 end)
	T("meal_tea", "flaskHeal", function(_, v) return v * 1.2 end)
end

local function snapshot(pl: Player) Data.push(pl) end

-- Cozinhar: devolve a chave do aviso ("cooked", "far", "poor") ou nil se o pedido é inválido
function S.cook(pl: Player, id: string): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	local price = MEALS[id]
	if not price then return nil end
	if not nearTagged(pl, "Fogueira", 16) then return "far" end
	if slot.gold < price then return "poor" end
	slot.gold -= price
	local mins = MEAL_MINUTES * (if table.find(slot.trainer.talents, "banquete") then 2 else 1)
	slot.campfire.meal = { id = id, untilTime = os.time() + mins * 60 }
	Data.save(pl, false)
	snapshot(pl)
	return "cooked"
end

function S.init()
	for _, n in { "CampRest", "EquipWeapon", "EquipRelic", "Buy", "OfferTalents", "ChooseTalent", "RerollTalents", "SetDeck", "Cook", "TrainerNotice" } do Router.declare(n) end
end

function S.start()
	registerHooks()
	local function reg(name: string, handler: (Player, any) -> ())
		Router.register(name, {
			limit = { MaxRequests = 6, WindowSeconds = 1 },
			validate = function(_, d) return d == true or type(d) == "table" end,
			handler = handler,
		})
	end
	local function notice(pl: Player, key: string, extra: any?) Router.send("TrainerNotice", pl, { key = key, extra = extra }) end

	reg("CampRest", function(pl, _)
		local slot = Data.slot(pl)
		if not slot or busy(pl) then return end
		if not nearTagged(pl, "Fogueira", 16) then return notice(pl, "far") end
		slot.campfire.flask = B.Combat.FlaskCharges
		slot.campfire.lastFire = os.time()
		for id, c in slot.cards do if c.hurt then c.hurt = nil end end
		Data.save(pl, false)
		snapshot(pl)
		notice(pl, "rested")
	end)

	reg("EquipWeapon", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.id) ~= "string" then return end
		if not Gear.Weapons[d.id] then return end
		if not slot.flags["own_" .. d.id] and d.id ~= "crossbow" then return notice(pl, "locked") end
		slot.trainer.weapon = d.id
		Data.touch(pl) snapshot(pl)
	end)

	reg("EquipRelic", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" then return end
		local id, idx = d.id, d.idx
		if type(idx) ~= "number" or (idx ~= 1 and idx ~= 2) then return end
		if id ~= "" and (type(id) ~= "string" or not Gear.Relics[id] or not slot.flags["relic_" .. id]) then return notice(pl, "locked") end
		for i, r in slot.trainer.relics do if r == id and i ~= idx then slot.trainer.relics[i] = nil end end
		slot.trainer.relics[idx] = if id == "" then nil else id
		-- compacta
		local out = {}
		for i = 1, 2 do if slot.trainer.relics[i] then table.insert(out, slot.trainer.relics[i]) end end
		slot.trainer.relics = out
		Data.touch(pl) snapshot(pl)
	end)

	reg("Buy", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.item) ~= "string" then return end
		if not nearStall(pl) then return notice(pl, "far") end
		local item = d.item
		local price: number
		if item == "seal" then price = PRICES.seal
		elseif item == "oil" then price = PRICES.oil
		elseif item == "sling" or item == "bow" then price = PRICES[item]
		elseif Gear.Relics[item] then price = RELIC_PRICE
		else return end
		if slot.gold < price then return notice(pl, "poor") end
		if (item == "sling" or item == "bow") and slot.flags["own_" .. item] then return notice(pl, "owned") end
		if Gear.Relics[item] and slot.flags["relic_" .. item] then return notice(pl, "owned") end
		slot.gold -= price
		if item == "seal" then slot.seals += 1
		elseif item == "oil" then
			local el = d.element
			if type(el) ~= "string" or not Gear.Oils[el] then slot.gold += price return end
			slot.campfire.oils = slot.campfire.oils or {}
			slot.campfire.oils[el] = 3
		elseif Gear.Relics[item] then slot.flags["relic_" .. item] = true
		else slot.flags["own_" .. item] = true end
		Data.save(pl, false) snapshot(pl)
		notice(pl, "bought", item)
	end)

	-- Talentos: o servidor sorteia 3 opções; o jogador escolhe 1
	reg("OfferTalents", function(pl, _)
		local slot = Data.slot(pl)
		if not slot or busy(pl) then return end
		local tr = slot.trainer
		if #tr.talents >= S.allowedTalents(tr.level) then return notice(pl, "notalent") end
		if #tr.talentRolls == 0 then tr.talentRolls = Talents.roll(rng, tr.talents, if tr.past ~= "" then tr.past else nil, 3) end
		Data.touch(pl) snapshot(pl)
	end)
	reg("ChooseTalent", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.id) ~= "string" then return end
		local tr = slot.trainer
		if not table.find(tr.talentRolls, d.id) then return end
		if #tr.talents >= S.allowedTalents(tr.level) then return end
		table.insert(tr.talents, d.id)
		tr.talentRolls = {}
		Data.save(pl, false) snapshot(pl)
		notice(pl, "talent", d.id)
	end)
	reg("RerollTalents", function(pl, _)
		local slot = Data.slot(pl)
		if not slot or busy(pl) then return end
		local tr = slot.trainer
		if #tr.talentRolls == 0 then return end
		local cost = 80
		if slot.gold < cost then return notice(pl, "poor") end
		slot.gold -= cost
		tr.talentRolls = Talents.roll(rng, tr.talents, if tr.past ~= "" then tr.past else nil, 3)
		Data.touch(pl) snapshot(pl)
	end)

	-- Refeição: perto da fogueira, paga ouro, dura 30 min (Banquete: o dobro)
	reg("Cook", function(pl, d)
		if type(d) ~= "table" or type(d.id) ~= "string" then return end
		local r = S.cook(pl, d.id)
		if r then notice(pl, r, if r == "cooked" then d.id else nil) end
	end)

	reg("SetDeck", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.deck) ~= "table" then return end
		if not nearTagged(pl, "Fogueira", 16) then return notice(pl, "far") end
		local ids = {}
		for i, u in d.deck do if type(u) == "string" then ids[i] = u end end
		local res = Deck.validate(ids, slot.cards, slot.trainer.level)
		if not res.ok then return notice(pl, "baddeck", res.reason) end
		slot.deck = ids
		if slot.vanguard and not table.find(ids, slot.vanguard) then slot.vanguard = ids[1] end
		Data.touch(pl) snapshot(pl)
	end)
end
return S
