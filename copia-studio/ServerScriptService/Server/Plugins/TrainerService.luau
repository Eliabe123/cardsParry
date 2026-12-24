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
local Story = require(Shared.Configs.Story)

local S = { Flag = "Trainer" }
local rng = Random.new()
local STALL = Vector3.new(24, 0, -14)
local PRICES = B.Economy.Prices
local MEALS = { stew = 30, roast = 30, tea = 20 } -- ouro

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
	if not r then return false end
	if (Vector3.new(r.Position.X, 0, r.Position.Z) - STALL).Magnitude <= 20 then return true end
	-- de noite a Dona Brasa atende perto da fogueira
	for _, p in CollectionService:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "brasa" and (p.Position - r.Position).Magnitude <= 14 then return true end end
	return false
end
local function busy(pl: Player): boolean return pl:GetAttribute("InBattle") ~= nil end

-- quantos Talentos o nível libera: 1 no nível 2, depois 1 a cada 2 níveis, até 20
function S.allowedTalents(level: number): number return math.min(20, math.floor(level / 2)) end

local function registerHooks()
	local T = Mods.register
	-- Talentos
	T("casca_grossa", "maxHP", function(_, v) return v * 1.15 end)
	T("segundo_folego", "flaskHeal", function(_, v) return v * 1.4 end)
	T("gatilho", "aimFirstShot", function(_, v) return v * 1.6 end)
	T("olho_clinico", "aimPosture", function(_, v) return v * 1.5 end)
	T("faisca", "statusTurns", function(_, v) return v + 1 end)
	T("detonar", "reactionMult", function(_, v) return v * 1.25 end)
	T("contragolpe", "counterMult", function(_, v) return v * 1.35 end)
	T("calma", "failedDodgeMult", function(_, v) return math.min(v, 0.35) end)
	T("passo_leve", "perfectDodgePosture", function(_, v) return v * 3 end)
	-- (a Funda prolonga estados pelo statusBonus dela em Configs/Gear; aqui contaria duas vezes)
	-- Passivas de classe das cartas do deck
	T("ThickSkin", "damageTaken", function(_, v) return v * B.Passives.ThickSkin end)
	T("ElementalFocus", "reactionMult", function(_, v) return v * B.Passives.ElementalFocus end)
	-- Relíquias
	T("perola", "flaskHeal", function(_, v) return v * 1.3 end)
	T("selo", "damageTaken", function(_, v) return v * 0.9 end)
	T("lente", "postureDealt", function(_, v) return v * 1.15 end)
	-- Refeições da fogueira
	T("meal_stew", "maxHP", function(_, v) return v * 1.10 end)
	T("meal_roast", "postureDealt", function(_, v) return v * 1.08 end)
	T("meal_tea", "flaskHeal", function(_, v) return v * 1.2 end)
	-- Banquete: a comida rende mais metade
	T("feast_stew", "maxHP", function(_, v) return v * 1.05 end)
	T("feast_roast", "postureDealt", function(_, v) return v * 1.04 end)
	T("feast_tea", "flaskHeal", function(_, v) return v * 1.1 end)
end

local function snapshot(pl: Player) Data.push(pl) end
local function pastAttr(tr: any): string?
	local p = Story.Past[tr.past]
	return p and p.attr
end

-- Descansar: devolve a chave do aviso ou nil
function S.rest(pl: Player): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	if not nearTagged(pl, "Fogueira", 16) then return "far" end
	slot.campfire.flask = B.Combat.FlaskCharges
	local calmed = (slot.stats.streak or 0) > 0
	slot.stats.streak = 0 -- descansar acalma as criaturas: a Sequência recomeça
	slot.campfire.lastFire = os.time()
	Data.save(pl, false)
	snapshot(pl)
	return if calmed then "calmed" else "rested"
end

-- Trocar Talento: devolve a escolha e mostra as mesmas opções daquele nível (docs/jogo/3-cartas.md)
function S.swapTalent(pl: Player, id: string): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	if not nearTagged(pl, "Fogueira", 16) then return "far" end
	local tr = slot.trainer
	if #tr.talentRolls > 0 then return "pending" end
	local i = table.find(tr.talents, id)
	if not i then return nil end
	if slot.gold < B.Economy.TalentSwapPrice then return "poor" end
	slot.gold -= B.Economy.TalentSwapPrice
	table.remove(tr.talents, i)
	tr.talentRolls = Talents.reoffer(rng, tr.talents, id, tr.talentOffers[id], pastAttr(tr), B.Progression.TalentChoices)
	tr.talentOffers[id] = nil
	Data.save(pl, false)
	snapshot(pl)
	return "swapping"
end

-- Cozinhar: devolve a chave do aviso ("cooked", "far", "poor") ou nil se o pedido é inválido
function S.cook(pl: Player, id: string): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	local price = MEALS[id]
	if not price then return nil end
	if not nearTagged(pl, "Fogueira", 16) then return "far" end
	if slot.gold < price then return "poor" end
	slot.gold -= price
	local mins = B.Economy.MealMinutes * (if table.find(slot.trainer.talents, "banquete") then 2 else 1)
	slot.campfire.meal = { id = id, untilTime = os.time() + mins * 60 }
	Data.save(pl, false)
	snapshot(pl)
	return "cooked"
end

function S.init()
	for _, n in { "CampRest", "EquipWeapon", "EquipRelic", "Buy", "OfferTalents", "ChooseTalent", "SwapTalent", "HubOpen", "SetDeck", "Cook", "TrainerNotice" } do Router.declare(n) end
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
		local r = S.rest(pl)
		if r then notice(pl, r) end
	end)
	-- o botão "Descansar" das fogueiras: descansa e abre a aba da fogueira
	local function wireFire(core: Instance)
		local pp = core:FindFirstChildOfClass("ProximityPrompt")
		if not pp then return end
		pp.Triggered:Connect(function(pl)
			local r = S.rest(pl)
			if r then notice(pl, r) Router.send("HubOpen", pl, { tab = "camp" }) end
		end)
	end
	for _, f in CollectionService:GetTagged("Fogueira") do wireFire(f) end
	CollectionService:GetInstanceAddedSignal("Fogueira"):Connect(wireFire)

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

	local function buy(pl: Player, d: any)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.item) ~= "string" then return end
		if not nearStall(pl) then return notice(pl, "far") end
		local item = d.item
		local price: number
		if item == "seal" then price = PRICES.seal
		elseif item == "oil" then price = PRICES.oil
		elseif item == "sling" or item == "bow" then price = PRICES[item]
		elseif Gear.Relics[item] then price = PRICES.relic
		elseif item == "upgrade" then
			price = Gear.UpgradeCosts[Gear.weaponLevel(slot.trainer, slot.trainer.weapon) + 1]
			if not price then return notice(pl, "maxweapon") end
		else return end
		if slot.gold < price then return notice(pl, "poor") end
		if (item == "sling" or item == "bow") and slot.flags["own_" .. item] then return notice(pl, "owned") end
		if Gear.Relics[item] and slot.flags["relic_" .. item] then return notice(pl, "owned") end
		slot.gold -= price
		if item == "seal" then slot.seals += 1
		elseif item == "oil" then
			local el = d.element
			if type(el) ~= "string" or not Gear.Oils[el] then slot.gold += price return end
			slot.campfire.oils = { [el] = 3 } -- um óleo por vez: o novo troca o antigo
		elseif Gear.Relics[item] then slot.flags["relic_" .. item] = true
		elseif item == "upgrade" then slot.trainer.weaponLevels[slot.trainer.weapon] = Gear.weaponLevel(slot.trainer, slot.trainer.weapon) + 1
		else slot.flags["own_" .. item] = true end
		Data.save(pl, false) snapshot(pl)
		notice(pl, if item == "upgrade" then "upgraded" else "bought", item)
	end
	S.buy = buy -- os cenários de teste compram pela mesma porta que o jogador
	reg("Buy", buy)

	-- Talentos: o servidor sorteia 3 opções; o jogador escolhe 1
	reg("OfferTalents", function(pl, _)
		local slot = Data.slot(pl)
		if not slot or busy(pl) then return end
		local tr = slot.trainer
		if #tr.talents >= S.allowedTalents(tr.level) then return notice(pl, "notalent") end
		if #tr.talentRolls == 0 then tr.talentRolls = Talents.roll(rng, tr.talents, pastAttr(tr), B.Progression.TalentChoices) end
		Data.touch(pl) snapshot(pl)
	end)
	reg("ChooseTalent", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.id) ~= "string" then return end
		local tr = slot.trainer
		if not table.find(tr.talentRolls, d.id) then return end
		if #tr.talents >= S.allowedTalents(tr.level) then return end
		table.insert(tr.talents, d.id)
		tr.talentOffers[d.id] = table.clone(tr.talentRolls)
		tr.talentRolls = {}
		Data.save(pl, false) snapshot(pl)
		notice(pl, "talent", d.id)
	end)
	reg("SwapTalent", function(pl, d)
		if type(d) ~= "table" or type(d.id) ~= "string" then return end
		local r = S.swapTalent(pl, d.id)
		if r then notice(pl, r) end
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
		local ids = Deck.clean(d.deck)
		if not ids then return notice(pl, "baddeck") end
		local res = Deck.validate(ids, slot.cards, slot.trainer.level)
		if not res.ok then return notice(pl, "baddeck", res.reason) end
		if #ids == 0 then return notice(pl, "baddeck") end -- sem carta nenhuma não dá para lutar
		slot.deck = ids
		-- quem entra primeiro: o que o jogador pediu, ou quem já era, ou a primeira do deck
		if type(d.vanguard) == "string" and table.find(ids, d.vanguard) then slot.vanguard = d.vanguard
		elseif not slot.vanguard or not table.find(ids, slot.vanguard) then slot.vanguard = ids[1] end
		Data.touch(pl) snapshot(pl)
	end)
end
return S
