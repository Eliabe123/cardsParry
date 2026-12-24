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
local Looks = require(RS.Shared.Configs.Looks)
local Bus = require(script.Parent.EventBus)
local Router = require(script.Parent.NetworkRouter)

export type Profile = { key: string, userId: number, sessionId: string, account: Schema.AccountData, slotId: string, dirty: boolean, released: boolean, lastSave: number, saving: boolean?, queued: boolean? }
local TextOf = require(game:GetService("ReplicatedStorage").Shared.Configs.Text).of
local function bye(pl: Player, pt: string, en: string): string return if TextOf(pl.LocaleId) == "en" then en else pt end
local D = {}
D.Schema = Schema

local LOCK_TIMEOUT = 120
local STORE = "cardsParry_Save_v1"
local SAVE_GAP = 10 -- segundos entre duas gravações pedidas pelo mesmo jogador (o limite do DataStore é do servidor todo)
local EXIT_TRIES = 5
local profiles: { [Player]: Profile } = {}
local scrubbers: { (userId: number) -> () } = {}
local emitLoaded = Bus.claim("PlayerDataLoaded")
local emitCardCreated = Bus.claim("CardCreated")
local rng = Random.new()

-- ===== Backends =====
type Backend = {
	name: string,
	load: (key: string, sessionId: string) -> (any?, string?),
	-- devolve se gravou e, se não, o motivo: "lock" (outra sessão assumiu) ou "error" (vale tentar de novo)
	save: (key: string, data: any, sessionId: string, release: boolean) -> (boolean, string?),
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
		if rec and rec.lock and rec.lock.id ~= sessionId then return false, "lock" end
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
			if not ok then return false, "error" end
			if not good then return false, "lock" end
			return true, nil
		end,
		erase = function(key) return (pcall(function() store:RemoveAsync(key) end)) end,
	}
end
local backend: Backend = mock
-- O modo de teste (nada é salvo) só pode existir no Studio. No jogo publicado uma falha passageira nunca troca o save real por ele.
function D.backendFor(isStudio: boolean, probeOk: boolean): string return if isStudio and not probeOk then "mock" else "datastore" end
local offline: Backend = {
	name = "offline",
	load = function() return nil, "DataStore fora do ar" end, -- loadProfile avisa e tira o jogador, sem apagar nada
	save = function() return false, "error" end,
	erase = function() return false end,
}
local function pickBackend()
	local isStudio = RunService:IsStudio()
	local store: any = nil
	for attempt = 1, if isStudio then 1 else 5 do
		local ok, res = pcall(function() return DataStoreService:GetDataStore(STORE) end)
		if ok then store = res break end
		task.wait(attempt)
	end
	local probe = store ~= nil and (not isStudio or (pcall(function() store:GetAsync("__probe") end)))
	if D.backendFor(isStudio, probe) == "mock" then
		backend = mock
		print("[DataService] sem acesso ao DataStore: usando o modo de teste local (nada é salvo de verdade)")
	elseif store then backend = realBackend(store)
	else
		backend = offline
		warn("[DataService] DataStore indisponível: ninguém entra até voltar")
	end
end
function D.backendName(): string return backend.name end
function D.useMock(on: boolean) if on then backend = mock else pickBackend() end end
function D.mockStore() return mockStore end
-- Só para testes: troca o armazenamento por um de mentira (ex.: que falha N vezes)
function D.useBackend(b: any?) assert(RunService:IsStudio(), "só no Studio") backend = b or mock end
function D.mockBackend(): any return mock end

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
function D.hasRoom(player: Player): boolean local s = D.slot(player) return s ~= nil and countCards(s) < B.Inventory.MaxCards end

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

-- force: carta única (Boss, contrato, amizade) entra mesmo com a coleção cheia, para nunca se perder
function D.addCard(player: Player, card: Schema.CardInstance, source: string, force: boolean?): boolean
	local slot = D.slot(player)
	if not slot then return false end
	if not force and countCards(slot) >= B.Inventory.MaxCards then return false end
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
	slot.trainer.appearance = Looks.first(player.UserId) :: any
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
		player:Kick(bye(player, "Não foi possível carregar o seu progresso. Entre de novo em instantes.", "We couldn't load your progress. Please rejoin in a moment."))
		return
	end
	if not player.Parent then backend.save(key, data or Schema.newAccount(os.time()), sessionId, true) return end
	local account: Schema.AccountData
	if data then
		local ok, res = pcall(function() local d = Schema.migrate(data) Schema.fillDefaults(d) return d end)
		if not ok then warn("[DataService] migração falhou: " .. tostring(res)) player:Kick(bye(player, "Seu save precisa de ajuda. Nada foi apagado.", "Your save needs help. Nothing was erased.")) backend.save(key, data, sessionId, true) return end
		account = res
	else
		account = Schema.newAccount(os.time())
		account.settings.language = TextOf(player.LocaleId)
	end
	account.analytics.sessions += 1
	account.analytics.lastJoin = os.time()
	local prof: Profile = { key = key, userId = player.UserId, sessionId = sessionId, account = account, slotId = account.lastSlot or "", dirty = true, released = false, lastSave = os.clock() }
	profiles[player] = prof
	if not account.slots[prof.slotId] then
		D.createSlot(player, "slot1", player.DisplayName)
		-- a pele segue o avatar da pessoa; se o Roblox não responder, fica o tom padrão, e dá para mudar no Visual
		task.spawn(function()
			local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
			local s = D.slot(player)
			if ok and desc and s and s.trainer.appearance.skin == 1 then
				s.trainer.appearance.skin = Looks.skinFor(desc.HeadColor)
				D.push(player)
			end
		end)
	end
	player:SetAttribute("DataReady", true)
	D.push(player)
	if emitLoaded then emitLoaded(player, account) end
end

local function write(p: Profile, release: boolean): (boolean, string?)
	p.saving = true
	p.dirty = false -- antes de gravar: o que mudar durante a espera volta a marcar
	local ran, ok, why = pcall(backend.save, p.key, p.account, p.sessionId, release)
	p.saving = false
	if not ran then ok, why = false, "error" end
	if ok then p.lastSave = os.clock() else p.dirty = true end
	return ok, why
end
-- release = false: pedido de gravação. Sai na hora se a última já faz SAVE_GAP segundos; senão, uma só fica agendada.
-- release = true: saída. Espera a gravação em curso, solta o travamento e tenta de novo se o DataStore falhar.
function D.save(player: Player, release: boolean): boolean
	local p = profiles[player]
	if not p or p.released then return false end
	if release then
		p.released = true
		local t = os.clock()
		while p.saving and os.clock() - t < 10 do task.wait(0.05) end
		for attempt = 1, EXIT_TRIES do
			local ok, why = write(p, true)
			if ok then return true end
			if why == "lock" then warn("[DataService] outra sessão assumiu o save " .. p.key) return false end
			if attempt < EXIT_TRIES then task.wait(attempt) end
		end
		warn("[DataService] não consegui gravar a saída de " .. p.key)
		return false
	end
	p.dirty = true
	local left = SAVE_GAP - (os.clock() - p.lastSave)
	if p.saving or left > 0 then
		if not p.queued then
			p.queued = true
			task.delay(math.max(left, 1), function()
				p.queued = false
				if profiles[player] == p and not p.released and p.dirty then D.save(player, false) end
			end)
		end
		return true
	end
	local ok, why = write(p, false)
	if why == "lock" and not p.released then
		p.released = true -- o save já é de outra sessão: parar aqui é melhor do que jogar sem salvar
		player:Kick(bye(player, "Seu jogo foi aberto em outro lugar. O progresso de lá é o que vale.", "Your game was opened somewhere else. That progress is the one that counts."))
	end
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

function D.anySaving(): boolean for _, p in profiles do if p.saving then return true end end return false end

function D.registerScrubber(fn: (userId: number) -> ()) table.insert(scrubbers, fn) end
-- Apaga os dados de um UserId, inclusive onde ele aparece nos perfis de outros (pedido de privacidade)
function D.eraseUser(userId: number): boolean
	for pl, p in profiles do if p.userId == userId then p.released = true profiles[pl] = nil pl:Kick(bye(pl, "Dados apagados.", "Data erased.")) end end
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
	p.account.settings.language = TextOf(player.LocaleId)
	p.slotId = ""
	D.createSlot(player, "slot1", player.DisplayName)
end

function D.start()
	pickBackend()
	Router.declare("DataSnapshot")
	Players.PlayerAdded:Connect(function(pl) task.spawn(loadProfile, pl) end)
	for _, pl in Players:GetPlayers() do task.spawn(loadProfile, pl) end
	Players.PlayerRemoving:Connect(function(pl)
		local p = profiles[pl]
		D.save(pl, true)
		if profiles[pl] == p then profiles[pl] = nil end
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for pl, p in profiles do if p.dirty then task.spawn(D.save, pl, false) end end
		end
	end)
	game:BindToClose(function()
		-- todos ao mesmo tempo: o Roblox dá só 30 s para fechar
		local left = 0
		for pl, p in profiles do
			if not p.released then left += 1 task.spawn(function() D.save(pl, true) left -= 1 end) end
		end
		local t = os.clock()
		while (left > 0 or next(profiles) ~= nil and D.anySaving()) and os.clock() - t < 25 do task.wait(0.1) end
	end)
	Router.register("RequestSnapshot", { validate = function() return true end, handler = function(pl) D.push(pl) end })
	Router.register("RequestSelectSlot", {
		validate = function(_, d) return type(d) == "string" and #d < 20 end,
		handler = function(pl, d) D.selectSlot(pl, d :: string) end,
	})
end
return D
