--!strict
-- Issues #44 (Fogueira), #09/#11 (Treinador: armas, relíquias, Talentos, banca). Tudo validado no servidor.
-- Todo ouro sai por Data.gold e toda peça entra por Data.giveGear: nada aqui escreve em slot.gold nem em slot.flags.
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
local Bus = require(Core.EventBus)
local Fires = require(Core.Fires)
local Flags = require(Shared.Configs.Flags)
local Unlocks = require(Shared.Logic.Unlocks)
local Deck = require(Shared.Logic.DeckValidator)
local Pouch = require(Shared.Logic.Pouch)
local Works = require(Shared.Logic.WorkRules) -- descontos e o Pão de Brasa das Obras
local WorkNum = require(Shared.Configs.Works).Num
local Cards = require(Shared.Configs.Cards)
local Story = require(Shared.Configs.Story)

local S = {}
local emitTalent = Bus.claim("TalentChosen")
local rng = Random.new()
local STALL = Vector3.new(24, 0, -14)
local PRICES = B.Economy.Prices
local MEALS = { stew = 30, roast = 30, tea = 20, bread = WorkNum.bread } -- ouro (bread = Cozinha da Praça II)
local OIL_FIGHTS = 3
-- para onde foi o ouro da banca, em uma palavra (métricas)
local SOURCE: { [string]: string } = { seal = "selo", oil = "oleo", sling = "arma", bow = "arma", upgrade = "melhoria" }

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

-- A bolsa ao descansar. Devolve o aviso ("pouchsaved", "pouchlost" ou nil, bolsa vazia) e o que foi guardado.
-- pouchRisk = perdeu a última luta e não tentou de novo: descansar é desistir, e metade fica pelo caminho (Logic/Pouch).
function S.bankPouch(slot: any): (string?, { [string]: number }?)
	local lost = if slot.pouchRisk == true then Pouch.lose(slot) else 0
	if lost == 0 and next(slot.pouch) == nil then slot.pouchRisk = false return nil, nil end
	local kept = Pouch.keep(slot)
	return if lost > 0 then "pouchlost" else "pouchsaved", if next(kept) then kept else nil
end

-- Descansar: devolve a chave do aviso ou nil, e o aviso da bolsa quando houver
function S.rest(pl: Player): (string?, string?, { [string]: number }?)
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	local fire = Fires.at(pl)
	if not fire then return "far" end
	slot.campfire.flask = Works.flask(slot)
	local calmed = (slot.stats.streak or 0) > 0
	slot.stats.streak = 0 -- descansar acalma as criaturas: a Sequência recomeça
	slot.campfire.lastFire = fire
	local pouch, saved = S.bankPouch(slot)
	Data.save(pl, false)
	snapshot(pl)
	return if calmed then "calmed" else "rested", pouch, saved
end

-- Trocar Talento: devolve a escolha e mostra as mesmas opções daquele nível (docs/jogo/3-cartas.md)
function S.swapTalent(pl: Player, id: string): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	if not Fires.near(pl) then return "far" end
	local tr = slot.trainer
	if #tr.talentRolls > 0 then return "pending" end
	local i = table.find(tr.talents, id)
	if not i then return nil end
	if not Data.gold(pl, -Works.talentSwap(slot), "talento") then return "poor" end
	table.remove(tr.talents, i)
	tr.talentRolls = Talents.reoffer(rng, tr.talents, id, tr.talentOffers[id], pastAttr(tr), B.Progression.TalentChoices)
	tr.talentOffers[id] = nil
	Data.save(pl, false)
	snapshot(pl)
	return "swapping"
end

-- Uma refeição serve para todos: quem é do grupo e está na mesma fogueira come junto. Só quem cozinhou paga.
-- Quem já está com outra refeição valendo fica com a sua (ninguém troca o ensopado do amigo por chá).
local function eat(pl: Player, id: string, own: boolean): boolean
	local slot = Data.slot(pl)
	if not slot or not own and busy(pl) then return false end
	local now, meal = os.time(), slot.campfire.meal
	if not own and meal and meal.untilTime > now and meal.id ~= id then return false end
	local mins = B.Economy.MealMinutes * (if table.find(slot.trainer.talents, "banquete") then 2 else 1) * Works.mealMult(slot)
	slot.campfire.meal = { id = id, untilTime = math.max(now + mins * 60, if meal and meal.id == id then meal.untilTime else 0) }
	Data.save(pl, false)
	snapshot(pl)
	return true
end
-- Cozinhar: devolve a chave do aviso ("cooked", "far", "poor") ou nil se o pedido é inválido, e quem mais comeu
function S.cook(pl: Player, id: string): (string?, { Player }?)
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	local price = MEALS[id]
	if not price or id == "bread" and not Works.bread(slot) then return nil end
	if not Fires.near(pl) then return "far" end
	if not Data.gold(pl, -Works.mealPrice(slot, price), "comida") then return "poor" end
	eat(pl, id, true)
	local others = {}
	local party = Registry.PartyService
	for _, m in if party and party.nearParty then party.nearParty(pl, Fires.RANGE * 2) else {} do
		if m ~= pl and Fires.near(m) and eat(m, id, false) then table.insert(others, m) end
	end
	return "cooked", others
end

-- Banquete do Caçador: grátis, 1 vez por dia (dia do mundo, igual para todos). É o caminho sem pagar para o mesmo efeito do Saque 2x.
function S.feast(pl: Player): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	if not Fires.near(pl) then return "far" end
	local now = os.time()
	local day = math.floor(now / 86400)
	if slot.campfire.feastDay == day or (slot.campfire.feastUntil or 0) > now then return "feastused" end
	slot.campfire.feastDay = day
	slot.campfire.feastUntil = now + B.Feast.Minutes * 60
	Data.save(pl, false)
	snapshot(pl)
	return "feast"
end
-- Quanto a chance do prêmio raro sobe: (2, false) com o Banquete, (2, true) com o passe Saque 2x, (1, false) sem nada. Nunca somam.
-- Com os dois valendo conta o grátis: a chance é a mesma e a carta não sai marcada como comprada.
function S.dropBoost(pl: Player): (number, boolean)
	local slot = Data.slot(pl)
	if slot and Flags.isOn("Feast") and (slot.campfire.feastUntil or 0) > os.time() then return 2, false end
	local shop = Registry.ShopService
	if shop and shop.lootMult(pl) >= 2 then return 2, true end
	return 1, false
end

-- Óleo feito na fogueira com 3 materiais do elemento, já guardados (os da bolsa ainda não contam: descansar primeiro)
function S.makeOil(pl: Player, el: string): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) or not Gear.Oils[el] then return nil end
	if not Fires.near(pl) then return "far" end
	local have = slot.materials[el] or 0
	local cost = Works.oilCost(slot)
	if have < cost then return "nomat" end
	slot.materials[el] = if have > cost then have - cost else nil
	slot.campfire.oils = { [el] = Works.oilFights(slot, OIL_FIGHTS) } -- um óleo por vez: o novo troca o antigo
	Data.save(pl, false)
	snapshot(pl)
	return "oilmade"
end

-- Passiva de relíquia que vive numa carta: precisa de B.Relics.LearnWins vitórias com ela no corpo; no máximo B.Relics.MaxLearned cartas
-- por aventura; cada relíquia em uma carta só (pôr em outra tira da primeira). relic = nil tira.
function S.setRelicPassive(pl: Player, uuid: string, relic: string?): string?
	local slot = Data.slot(pl)
	if not slot or busy(pl) then return nil end
	local card = slot.cards[uuid]
	if not card then return nil end
	if not Fires.near(pl) then return "far" end
	if relic then
		if not Gear.Relics[relic] or (slot.trainer.relicUse[relic] or 0) < B.Relics.LearnWins then return "relicnot" end
		local n = 0
		for u, c in slot.cards do if u ~= uuid and c.relic and c.relic ~= relic then n += 1 end end
		if n >= B.Relics.MaxLearned then return "relicfull" end
		for _, c in slot.cards do if c.relic == relic then c.relic = nil end end
	end
	card.relic = relic
	Data.save(pl, false)
	snapshot(pl)
	return "relicset"
end

function S.init()
	for _, n in { "CampRest", "EquipWeapon", "EquipRelic", "Buy", "OfferTalents", "ChooseTalent", "SwapTalent", "HubOpen", "SetDeck", "Cook", "MakeOil", "SetRelicPassive", "TrainerNotice" } do Router.declare(n) end
end

function S.start()
	registerHooks()
	-- flag: desligar a mecânica tira só o que é dela. Descansar não tem chave: é o que devolve o Frasco e salva
	local function reg(name: string, flag: string?, handler: (Player, any) -> ())
		Router.register(name, {
			limit = { MaxRequests = 6, WindowSeconds = 1 }, flag = flag,
			validate = function(_, d) return d == true or type(d) == "table" end,
			handler = handler,
		})
	end
	local function notice(pl: Player, key: string, extra: any?) Router.send("TrainerNotice", pl, { key = key, extra = extra }) end

	-- descansa, avisa e senta a pessoa na fogueira (o menu está ou vai ficar aberto). Devolve se descansou
	local function rest(pl: Player): boolean
		local key, pouch, saved = S.rest(pl)
		if not key then return false end
		notice(pl, key)
		if pouch then notice(pl, pouch, saved) end
		if key ~= "far" and Registry.PresenceService then Registry.PresenceService.rest(pl) end
		return true
	end
	reg("CampRest", nil, function(pl, _) rest(pl) end)
	-- o botão "Descansar" das fogueiras: descansa e abre a aba da fogueira
	local function wireFire(core: Instance)
		local pp = core:FindFirstChildOfClass("ProximityPrompt")
		if not pp then return end
		pp.Triggered:Connect(function(pl) if rest(pl) then Router.send("HubOpen", pl, { tab = "camp" }) end end)
	end
	for _, f in CollectionService:GetTagged("Fogueira") do wireFire(f) end
	CollectionService:GetInstanceAddedSignal("Fogueira"):Connect(wireFire)

	reg("EquipWeapon", "Trainer", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.id) ~= "string" then return end
		if not Gear.Weapons[d.id] then return end
		if not slot.flags["own_" .. d.id] and d.id ~= "crossbow" then return notice(pl, "locked") end
		slot.trainer.weapon = d.id
		Data.touch(pl) snapshot(pl)
	end)

	reg("EquipRelic", "Trainer", function(pl, d)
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
		price = Works.price(slot, if Gear.Relics[item] then "relic" else item, price)
		if item == "oil" and (type(d.element) ~= "string" or not Gear.Oils[d.element]) then return end
		if (item == "sling" or item == "bow") and slot.flags["own_" .. item] then return notice(pl, "owned") end
		if Gear.Relics[item] then
			if slot.flags["relic_" .. item] then return notice(pl, "owned") end
			if not Unlocks.has(slot, "relics") then return notice(pl, "locked") end
		end
		if not Data.gold(pl, -price, SOURCE[item] or "reliquia") then return notice(pl, "poor") end
		if item == "seal" then slot.seals += 1
		elseif item == "oil" then slot.campfire.oils = { [d.element] = Works.oilFights(slot, OIL_FIGHTS) } -- um óleo por vez: o novo troca o antigo
		elseif item == "upgrade" then slot.trainer.weaponLevels[slot.trainer.weapon] = Gear.weaponLevel(slot.trainer, slot.trainer.weapon) + 1
		else Data.giveGear(pl, if Gear.Relics[item] then "relic" else "weapon", item, "banca") end
		Data.save(pl, false) snapshot(pl)
		notice(pl, if item == "upgrade" then "upgraded" else "bought", item)
	end
	S.buy = buy -- os cenários de teste compram pela mesma porta que o jogador
	reg("Buy", "Trainer", buy)

	-- Talentos: o servidor sorteia 3 opções; o jogador escolhe 1
	reg("OfferTalents", "Trainer", function(pl, _)
		local slot = Data.slot(pl)
		if not slot or busy(pl) then return end
		local tr = slot.trainer
		if #tr.talents >= S.allowedTalents(tr.level) then return notice(pl, "notalent") end
		if #tr.talentRolls == 0 then tr.talentRolls = Talents.roll(rng, tr.talents, pastAttr(tr), B.Progression.TalentChoices) end
		Data.touch(pl) snapshot(pl)
	end)
	reg("ChooseTalent", "Trainer", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.id) ~= "string" then return end
		local tr = slot.trainer
		if not table.find(tr.talentRolls, d.id) then return end
		if #tr.talents >= S.allowedTalents(tr.level) then return end
		table.insert(tr.talents, d.id)
		tr.talentOffers[d.id] = table.clone(tr.talentRolls)
		tr.talentRolls = {}
		Data.save(pl, false) snapshot(pl)
		if emitTalent then emitTalent(pl, d.id) end
		notice(pl, "talent", d.id)
	end)
	reg("SwapTalent", "Trainer", function(pl, d)
		if type(d) ~= "table" or type(d.id) ~= "string" then return end
		local r = S.swapTalent(pl, d.id)
		if r then notice(pl, r) end
	end)

	-- Cozinha: refeição paga com ouro (30 min; com o Talento Banquete, o dobro), óleo com materiais e o Banquete do Caçador
	reg("Cook", "Fogueira", function(pl, d)
		if type(d) ~= "table" or type(d.id) ~= "string" then return end
		if not Unlocks.has(Data.slot(pl), "meals") then return notice(pl, "locked") end
		if d.id == "feast" then
			if not Flags.isOn("Feast") then return Router.maintenance(pl) end
			local r = S.feast(pl)
			if r then notice(pl, r) end
			return
		end
		local r, others = S.cook(pl, d.id)
		if r then notice(pl, r, if r == "cooked" then d.id else nil) end
		for _, m in others or {} do notice(m, "cooked", d.id) end
	end)
	reg("MakeOil", "Fogueira", function(pl, d)
		if type(d) ~= "table" or type(d.element) ~= "string" then return end
		if not Unlocks.has(Data.slot(pl), "meals") then return notice(pl, "locked") end
		local r = S.makeOil(pl, d.element)
		if r then notice(pl, r, d.element) end
	end)
	reg("SetRelicPassive", "Trainer", function(pl, d)
		if type(d) ~= "table" or type(d.uuid) ~= "string" or not (d.relic == false or type(d.relic) == "string") then return end
		local r = S.setRelicPassive(pl, d.uuid, if d.relic == false then nil else d.relic)
		if r then notice(pl, r, d.relic) end
	end)

	reg("SetDeck", "Fogueira", function(pl, d)
		local slot = Data.slot(pl)
		if not slot or busy(pl) or type(d) ~= "table" or type(d.deck) ~= "table" then return end
		if not Fires.near(pl) then return notice(pl, "far") end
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
