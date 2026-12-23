--!strict
-- Persistência com Session Locking (travamento por sessão), migração, fábrica de cartas e modo de teste local.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Schema = require(RS.Shared.Logic.PlayerSchema)
local Sync = require(RS.Shared.Logic.SyncRate)
local Cards = require(RS.Shared.Configs.Cards)
local B = require(RS.Shared.Configs.BalanceConfig)
local Bus = require(script.Parent.EventBus)
local Router = require(script.Parent.NetworkRouter)

export type Profile = { key: string, userId: number, sessionId: string, account: Schema.AccountData, slotId: string, dirty: boolean, released: boolean, lastSave: number }
local D = {}
D.Schema = Schema

local LOCK_TIMEOUT = 120
local STORE = "cardsParry_Save_v1"
local profiles: { [Player]: Profile } = {}
local scrubbers: { (userId: number) -> () } = {}
local emitLoaded = Bus.claim("PlayerDataLoaded")
local emitCardCreated = Bus.claim("CardCreated")
local rng = Random.new()

-- ===== Backends =====
type Backend = {
	name: string,
	load: (key: string, sessionId: string) -> (any?, string?),
	save: (key: string, data: any, sessionId: string, release: boolean) -> boolean,
	erase: (key: string) -> boolean,
}
local mockStore: { [string]: any } = {}
local mock: Backend = {
	name = "mock",
	load = function(key, sessionId)
		local rec = mockStore[key]
		if rec and rec.lock and rec.lock.id ~= sessionId and os.time() - rec.lock.t < LOCK_TIMEOUT then return nil, "locked" end
		rec = rec or {}
		rec.lock = { id = sessionId, t = os.time() }
		mockStore[key] = rec
		return rec.data and HttpService:JSONDecode(rec.data) or nil, nil
	end,
	save = function(key, data, sessionId, release)
		local rec = mockStore[key]
		if rec and rec.lock and rec.lock.id ~= sessionId then return false end
		mockStore[key] = { data = HttpService:JSONEncode(data), lock = if release then nil else { id = sessionId, t = os.time() } }
		return true
	end,
	erase = function(key) mockStore[key] = nil return true end,
}
local function realBackend(store: DataStore): Backend
	return {
		name = "datastore",
		load = function(key, sessionId)
			local locked = false
			local ok, res = pcall(function()
				return store:UpdateAsync(key, function(old: any)
					if old and old.lock and old.lock.id ~= sessionId and os.time() - old.lock.t < LOCK_TIMEOUT then locked = true return nil end
					local rec = old or {}
					rec.lock = { id = sessionId, t = os.time() }
					return rec
				end)
			end)
			if locked then return nil, "locked" end
			if not ok then return nil, tostring(res) end
			return res and res.data or nil, nil
		end,
		save = function(key, data, sessionId, release)
			local good = true
			local ok = pcall(function()
				store:UpdateAsync(key, function(old: any)
					if old and old.lock and old.lock.id ~= sessionId then good = false return nil end
					return { data = data, lock = if release then nil else { id = sessionId, t = os.time() } }
				end)
			end)
			return ok and good
		end,
		erase = function(key) return (pcall(function() store:RemoveAsync(key) end)) end,
	}
end
local backend: Backend = mock
local function pickBackend()
	local ok, store = pcall(function() return DataStoreService:GetDataStore(STORE) end)
	if ok then
		local probe = pcall(function() store:GetAsync("__probe") end)
		if probe then backend = realBackend(store) return end
	end
	backend = mock
	print("[DataService] sem acesso ao DataStore: usando o modo de teste local (nada é salvo de verdade)")
end
function D.backendName(): string return backend.name end
function D.useMock(on: boolean) if on then backend = mock else pickBackend() end end
function D.mockStore() return mockStore end

-- ===== Fábrica de cartas =====
function D.newCard(species: string, opts: { origin: string?, sync: number?, shiny: boolean?, rng: Random? }?): Schema.CardInstance
	local o = opts or {}
	local r = o.rng or rng
	assert(Cards.Species[species], "espécie desconhecida: " .. species)
	return {
		uuid = HttpService:GenerateGUID(false), species = species,
		sync = o.sync or Sync.roll(r), affinity = 0, fusion = 0,
		shiny = if o.shiny ~= nil then o.shiny else r:NextNumber() < B.Capture.ShinyChance,
		xp = 0, focusPoints = 0, focusNodes = {}, origin = o.origin or "unknown", paidOrigin = false, obtainedAt = os.time(),
	}
end

local function countCards(slot: Schema.SlotData): number local n = 0 for _ in slot.cards do n += 1 end return n end

-- ===== Perfil =====
function D.get(player: Player): Profile? return profiles[player] end
function D.account(player: Player): Schema.AccountData? local p = profiles[player] return p and p.account end
function D.slot(player: Player): Schema.SlotData?
	local p = profiles[player]
	return p and p.account.slots[p.slotId]
end
function D.waitFor(player: Player, timeout: number?): Profile?
	local t = os.clock()
	while player.Parent and not profiles[player] and os.clock() - t < (timeout or 15) do task.wait(0.1) end
	return profiles[player]
end

local pushScheduled: { [Player]: boolean } = {}
-- Parte do save que o cliente pode ver
function D.snapshot(player: Player): any?
	local p = profiles[player]
	if not p then return nil end
	local slot = p.account.slots[p.slotId]
	return { account = { settings = p.account.settings, echoes = p.account.echoes, lastSlot = p.account.lastSlot }, slot = slot }
end
function D.push(player: Player)
	if pushScheduled[player] then return end
	pushScheduled[player] = true
	task.delay(0.15, function()
		pushScheduled[player] = nil
		if player.Parent and profiles[player] then Router.send("DataSnapshot", player, D.snapshot(player)) end
	end)
end
function D.touch(player: Player)
	local p = profiles[player]
	if p then p.dirty = true end
	D.push(player)
end

function D.addCard(player: Player, card: Schema.CardInstance, source: string): boolean
	local slot = D.slot(player)
	if not slot then return false end
	if countCards(slot) >= B.Inventory.MaxCards then return false end
	slot.cards[card.uuid] = card
	slot.album.seen[card.species] = true
	slot.album.captured[card.species] = (slot.album.captured[card.species] or 0) + 1
	if #slot.deck < 1 then table.insert(slot.deck, card.uuid) end
	if not slot.vanguard then slot.vanguard = card.uuid end
	D.touch(player)
	if emitCardCreated then emitCardCreated(player, card, source) end
	return true
end
function D.removeCard(player: Player, uuid: string): boolean
	local slot = D.slot(player)
	if not slot or not slot.cards[uuid] then return false end
	slot.cards[uuid] = nil
	local i = table.find(slot.deck, uuid) if i then table.remove(slot.deck, i) end
	if slot.vanguard == uuid then slot.vanguard = slot.deck[1] end
	D.touch(player)
	return true
end

-- Cria o slot padrão com 1 carta inicial (Sync 75, nasce com UUID)
function D.createSlot(player: Player, slotId: string, name: string): Schema.SlotData?
	local p = profiles[player]
	if not p or p.account.slots[slotId] then return nil end
	local slot = Schema.newSlot(slotId, name, os.time())
	p.account.slots[slotId] = slot
	p.slotId = slotId
	p.account.lastSlot = slotId
	D.addCard(player, D.newCard(Cards.Starter, { origin = "starter", sync = B.SyncRate.StarterCard, shiny = false }), "starter")
	D.touch(player)
	return slot
end
function D.selectSlot(player: Player, slotId: string): boolean
	local p = profiles[player]
	if not p or not p.account.slots[slotId] then return false end
	p.slotId = slotId
	p.account.lastSlot = slotId
	D.touch(player)
	return true
end

-- ===== Carregar e salvar =====
local function keyFor(userId: number): string return "u_" .. userId end

local function loadProfile(player: Player)
	local key = keyFor(player.UserId)
	local sessionId = HttpService:GenerateGUID(false)
	local data: any, err: string?
	for attempt = 1, 6 do
		data, err = backend.load(key, sessionId)
		if err == nil then break end
		if not player.Parent then return end
		task.wait(2 + attempt)
	end
	if err ~= nil then
		warn("[DataService] não consegui carregar " .. player.Name .. ": " .. err)
		player:Kick("Não foi possível carregar o seu progresso. Entre de novo em instantes.")
		return
	end
	if not player.Parent then backend.save(key, data or Schema.newAccount(os.time()), sessionId, true) return end
	local account: Schema.AccountData
	if data then
		local ok, res = pcall(function() local d = Schema.migrate(data) Schema.fillDefaults(d) return d end)
		if not ok then warn("[DataService] migração falhou: " .. tostring(res)) player:Kick("Seu save precisa de ajuda. Nada foi apagado.") backend.save(key, data, sessionId, true) return end
		account = res
	else
		account = Schema.newAccount(os.time())
	end
	account.analytics.sessions += 1
	account.analytics.lastJoin = os.time()
	local prof: Profile = { key = key, userId = player.UserId, sessionId = sessionId, account = account, slotId = account.lastSlot or "", dirty = true, released = false, lastSave = os.clock() }
	profiles[player] = prof
	if not account.slots[prof.slotId] then
		D.createSlot(player, "slot1", player.DisplayName)
	end
	player:SetAttribute("DataReady", true)
	D.push(player)
	if emitLoaded then emitLoaded(player, account) end
end

function D.save(player: Player, release: boolean): boolean
	local p = profiles[player]
	if not p or p.released then return false end
	local ok = backend.save(p.key, p.account, p.sessionId, release)
	if ok then p.dirty = false p.lastSave = os.clock() end
	if release then p.released = true end
	return ok
end

-- Simula sair e voltar (só Studio): salva, solta o travamento e carrega de novo
function D.reload(player: Player): boolean
	assert(RunService:IsStudio(), "só no Studio")
	D.save(player, true)
	profiles[player] = nil
	loadProfile(player)
	return profiles[player] ~= nil
end

function D.registerScrubber(fn: (userId: number) -> ()) table.insert(scrubbers, fn) end
-- Apaga os dados de um UserId, inclusive onde ele aparece nos perfis de outros (pedido de privacidade)
function D.eraseUser(userId: number): boolean
	for pl, p in profiles do if p.userId == userId then p.released = true profiles[pl] = nil pl:Kick("Dados apagados.") end end
	local ok = backend.erase(keyFor(userId))
	for _, fn in scrubbers do pcall(fn, userId) end
	return ok
end
-- Restaura um perfil de teste do zero (só Studio)
function D.restoreTestProfile(player: Player)
	assert(RunService:IsStudio(), "só no Studio")
	local p = profiles[player]
	if not p then return end
	p.account = Schema.newAccount(os.time())
	p.slotId = ""
	D.createSlot(player, "slot1", player.DisplayName)
end

function D.start()
	pickBackend()
	Router.declare("DataSnapshot")
	Players.PlayerAdded:Connect(function(pl) task.spawn(loadProfile, pl) end)
	for _, pl in Players:GetPlayers() do task.spawn(loadProfile, pl) end
	Players.PlayerRemoving:Connect(function(pl)
		D.save(pl, true)
		profiles[pl] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for pl, p in profiles do if p.dirty then task.spawn(D.save, pl, false) end end
		end
	end)
	game:BindToClose(function()
		for pl, p in profiles do if not p.released then D.save(pl, true) end end
	end)
	Router.register("RequestSnapshot", { validate = function() return true end, handler = function(pl) D.push(pl) end })
	Router.register("RequestSelectSlot", {
		validate = function(_, d) return type(d) == "string" and #d < 20 end,
		handler = function(pl, d) D.selectSlot(pl, d :: string) end,
	})
end
return D
