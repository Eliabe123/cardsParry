--!strict
-- Persistência com Session Locking (travamento por sessão), migração, fábrica de cartas e modo de teste local.
-- Onde salva: SaveStore. O que pode gravar por cima do quê: SaveRecord. Apagar e restaurar contas: AccountTools.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Schema = require(RS.Shared.Logic.PlayerSchema)
local Sync = require(RS.Shared.Logic.SyncRate)
local Cards = require(RS.Shared.Configs.Cards)
local B = require(RS.Shared.Configs.BalanceConfig)
local Looks = require(RS.Shared.Configs.Looks)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local RenownRules = require(game:GetService("ReplicatedStorage").Shared.Logic.RenownRules)
local Flags = require(game:GetService("ReplicatedStorage").Shared.Configs.Flags)
local TextOf = require(RS.Shared.Configs.Text).of
local Bus = require(script.Parent.EventBus)
local Router = require(script.Parent.NetworkRouter)
local Store = require(script.Parent.SaveStore)
local Record = require(script.Parent.SaveRecord)
local Tools = require(script.Parent.AccountTools)

export type Profile = {
	key: string, userId: number, sessionId: string, account: Schema.AccountData, slotId: string, dirty: boolean, released: boolean,
	lastSave: number, lastTry: number, saving: boolean?, queued: boolean?,
	leaving: boolean?, -- a gravação de saída está em curso (inclui a espera entre as tentativas): o servidor não pode fechar ainda
	inbox: { Record.Mail }, seen: { [string]: boolean }, -- recados que chegaram; recados já aplicados nesta sessão
}
local function bye(pl: Player, pt: string, en: string): string return if TextOf(pl.LocaleId) == "en" then en else pt end
local D = {}
D.Schema = Schema

local SAVE_GAP = 10 -- segundos entre duas gravações pedidas pelo mesmo jogador (o limite do DataStore é do servidor todo)
local RENEW = 45 -- quem está parado também grava: é o que renova a trava (ela vale 120 s) e busca os recados
local EXIT_WAITS = { 1, 2, 3, 4, 8, 15, 30, 30 } -- saída com o DataStore fora do ar: continua tentando enquanto a trava ainda é nossa
D.MAX_SLOTS = 3
local profiles: { [Player]: Profile } = {}
local scrubbers: { (userId: number) -> () } = {}
local loading: { [Player]: boolean } = {} -- carregando agora
local gone: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- saiu do jogo, talvez no meio do carregamento
local closing = false
local emitLoaded = Bus.claim("PlayerDataLoaded")
local emitCardCreated = Bus.claim("CardCreated")
local emitGold = Bus.claim("GoldFlow")
local emitSlot = Bus.claim("SlotChanged")
local function newId(): string return HttpService:GenerateGUID(false) end
local rng = Random.new()

-- ===== Onde salvar =====
local backend: Store.Backend = Store.mock
-- O modo de teste (nada é salvo) só pode existir no Studio. No jogo publicado uma falha passageira nunca troca o save real por ele.
function D.backendFor(isStudio: boolean, probeOk: boolean): string return if isStudio and not probeOk then "mock" else "datastore" end
local function pickBackend()
	local isStudio = RunService:IsStudio()
	local store: DataStore? = nil
	for attempt = 1, if isStudio then 1 else 5 do
		store = Store.open()
		if store then break end
		task.wait(attempt)
	end
	local probe = store ~= nil and (not isStudio or (pcall(function() (store :: DataStore):GetAsync("__probe") end)))
	if D.backendFor(isStudio, probe) == "mock" then
		backend = Store.mock
		print("[DataService] sem acesso ao DataStore: usando o modo de teste local (nada é salvo de verdade)")
	elseif store then backend = Store.real(store)
	else
		backend = Store.offline
		warn("[DataService] DataStore indisponível: ninguém entra até voltar")
	end
end
function D.backendName(): string return backend.name end
function D.useMock(on: boolean) if on then backend = Store.mock else pickBackend() end end
function D.mockStore() return Store.mem end
-- Só para testes: troca o armazenamento por um de mentira (ex.: que falha N vezes)
function D.useBackend(b: any?) assert(RunService:IsStudio(), "só no Studio") backend = b or Store.mock end
function D.mockBackend(): any return Store.mock end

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
-- limite da coleção desta pessoa (o passe Mochila+ põe o atributo ExtraCards; quem escreve é o ShopService)
function D.maxCards(player: Player): number
	local extra = player:GetAttribute("ExtraCards")
	return B.Inventory.MaxCards + (if type(extra) == "number" then extra else 0)
end
function D.hasRoom(player: Player): boolean local s = D.slot(player) return s ~= nil and countCards(s) < D.maxCards(player) end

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

-- Escuta quem entrou, inclusive quem já tinha carregado antes deste plugin ligar (no Studio a pessoa costuma chegar primeiro)
function D.onReady(fn: (Player, Schema.AccountData) -> ())
	for pl, p in profiles do if not p.released then task.spawn(fn, pl, p.account) end end
	Bus.on("PlayerDataLoaded", fn)
end
-- Escuta toda mudança do save que vai para a tela (já juntadas de 0,15 em 0,15 s), e a chegada de cada pessoa.
-- Se fn mudar o save, tem de parar sozinha (marcar o que já fez): a mudança dela também passa por aqui.
local changeListeners: { (Player, Schema.SlotData) -> () } = {}
local function changed(player: Player)
	local slot = D.slot(player)
	if not slot then return end
	for _, fn in changeListeners do
		local ok, err = pcall(fn, player, slot)
		if not ok then warn("[DataService] onChange: " .. tostring(err)) end
	end
end
function D.onChange(fn: (Player, Schema.SlotData) -> ())
	table.insert(changeListeners, fn)
	for pl in profiles do local s = D.slot(pl) if s then task.spawn(fn, pl, s) end end
end

-- Visuais desta pessoa: os que ganhou e os que um passe ligado empresta (atributo Pass_<nome>, escrito pelo ShopService)
function D.cosmetics(player: Player): { [string]: boolean }
	local acc = D.account(player)
	local out = if acc then table.clone(acc.cosmetics) else {}
	for id, it in Cosmetics.Items do if it.pass and player:GetAttribute("Pass_" .. it.pass) == true then out[id] = true end end
	return out
end
function D.owns(player: Player, id: string): boolean return Cosmetics.owns({ cosmetics = D.cosmetics(player) }, id) end

local pushScheduled: { [Player]: boolean } = {}
-- Parte do save que o cliente pode ver
function D.snapshot(player: Player): any?
	local p = profiles[player]
	if not p then return nil end
	local acc = p.account
	-- resumo de cada aventura, para a escolha na tela de título
	local list = {}
	for id, s in acc.slots do
		local bosses = 0
		for _, n in s.stats.bossWins do if n > 0 then bosses += 1 end end
		local front = s.vanguard and s.cards[s.vanguard]
		-- a patente e o que falta, para o cartão da aventura no título (Lib/TitlePages)
		local rank, togo = nil, nil
		if Flags.isOn("Renown") and s.tutorialDone and type(s.renown) == "table" then
			local nx = RenownRules.next(s)
			rank, togo = RenownRules.rank(s), if nx then nx.togo else nil
		end
		list[id] = { rank = rank, togo = togo, name = s.name, level = s.trainer.level, past = s.trainer.past, bosses = bosses, front = front and front.species, shiny = front and front.shiny, appearance = s.trainer.appearance, tutorialDone = s.tutorialDone }
	end
	return {
		account = { settings = acc.settings, echoes = acc.echoes, lastSlot = acc.lastSlot, cosmetics = D.cosmetics(player), slots = list, slotId = p.slotId },
		slot = acc.slots[p.slotId],
	}
end
function D.push(player: Player)
	if pushScheduled[player] then return end
	pushScheduled[player] = true
	task.delay(0.15, function()
		pushScheduled[player] = nil
		if not player.Parent or not profiles[player] then return end
		changed(player)
		Router.send("DataSnapshot", player, D.snapshot(player))
	end)
end
function D.touch(player: Player)
	local p = profiles[player]
	if p then p.dirty = true end
	D.push(player)
end

-- Ouro: todo ganho e todo gasto passa por aqui (as métricas escutam GoldFlow). Devolve false se não tem o bastante.
-- source: de onde veio ou para onde foi, em uma palavra ("luta", "contrato", "selo", "oleo", "arma"...)
function D.gold(player: Player, delta: number, source: string): boolean
	local slot = D.slot(player)
	if not slot or delta ~= delta or math.abs(delta) == math.huge then return false end
	delta = math.floor(delta)
	if slot.gold + delta < 0 then return false end
	slot.gold += delta
	D.touch(player)
	if emitGold and delta ~= 0 then emitGold(player, delta, source) end
	return true
end
-- Arma ou relíquia: cada peça nasce com UUID; a marca em flags é só a consulta rápida. Devolve false se já tinha.
function D.giveGear(player: Player, kind: string, id: string, origin: string): boolean
	local slot = D.slot(player)
	if not slot then return false end
	local flag = (if kind == "relic" then "relic_" else "own_") .. id
	if slot.flags[flag] then return false end
	slot.flags[flag] = true
	slot.gear[newId()] = { id = id, kind = kind, obtainedAt = os.time(), origin = origin }
	D.touch(player)
	return true
end
-- Visual ganho (Configs/Cosmetics): vale para a conta toda. Devolve false se já tinha.
function D.giveCosmetic(player: Player, id: string): boolean
	local acc = D.account(player)
	if not acc or acc.cosmetics[id] then return false end
	acc.cosmetics[id] = true
	D.touch(player)
	return true
end
-- Material vai para a bolsa; só descansar na fogueira guarda
function D.addMaterial(player: Player, element: string, n: number)
	local slot = D.slot(player)
	if not slot or n <= 0 then return end
	slot.pouch[element] = math.min(B.Inventory.MaxMaterials, (slot.pouch[element] or 0) + n)
	D.touch(player)
end

-- force: carta única (Boss, contrato, amizade) entra mesmo com a coleção cheia, para nunca se perder
function D.addCard(player: Player, card: Schema.CardInstance, source: string, force: boolean?): boolean
	local slot = D.slot(player)
	if not slot then return false end
	if not force and countCards(slot) >= D.maxCards(player) then return false end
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

-- a pele da aventura nova segue o avatar da pessoa; se o Roblox não responder, fica o tom padrão, e dá para mudar no Visual
local function skinFromAvatar(player: Player, slot: Schema.SlotData)
	local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
	if ok and desc and slot.trainer.appearance.skin == 1 then
		slot.trainer.appearance.skin = Looks.skinFor(desc.HeadColor)
		D.touch(player)
	end
end
-- Cria uma aventura ("slot1".."slot3") com 1 carta inicial (Sync 75, nasce com UUID) e entra nela
function D.createSlot(player: Player, slotId: string, name: string): Schema.SlotData?
	local p = profiles[player]
	if not p or p.account.slots[slotId] then return nil end
	local n = 0
	for _ in p.account.slots do n += 1 end
	if n >= D.MAX_SLOTS then return nil end
	local slot = Schema.newSlot(slotId, name, os.time())
	slot.trainer.appearance = Looks.first(player.UserId) :: any
	slot.gear[newId()] = { id = "crossbow", kind = "weapon", obtainedAt = os.time(), origin = "starter" }
	p.account.slots[slotId] = slot
	p.slotId = slotId
	p.account.lastSlot = slotId
	D.addCard(player, D.newCard(Cards.Starter, { origin = "starter", sync = B.SyncRate.StarterCard, shiny = false }), "starter")
	D.touch(player)
	task.spawn(skinFromAvatar, player, slot)
	return slot
end
-- Entra numa aventura que existe e avisa quem escuta SlotChanged
function D.selectSlot(player: Player, slotId: string): boolean
	local p = profiles[player]
	if not p or not p.account.slots[slotId] then return false end
	p.slotId = slotId
	p.account.lastSlot = slotId
	D.touch(player)
	if emitSlot then emitSlot(player, slotId) end
	return true
end

-- ===== Recados entre servidores =====
-- Um recado chega com a gravação seguinte (até 50 s) ou quando a pessoa entra. O efeito e a retirada da caixa vão na MESMA gravação:
-- se o servidor cair no meio, o recado continua lá e nada foi dado; se gravou, ele não volta. Por isso nunca vale duas vezes.
local mailHandlers: { [string]: (Player, Schema.AccountData, Record.Mail) -> boolean } = {}
local function readMail(player: Player, p: Profile)
	local left = {}
	for _, item in p.inbox do
		local h = mailHandlers[item.k]
		local done = false
		if p.seen[item.id] then done = true
		elseif h then
			local ok, res = pcall(h, player, p.account, item)
			if not ok then warn("[DataService] recado " .. item.k .. ": " .. tostring(res)) end
			done = ok and res == true
			if done then p.seen[item.id] = true p.dirty = true D.push(player) end
		end
		if not done then table.insert(left, item) end
	end
	p.inbox = left
end
-- fn(jogador, conta, recado) aplica e devolve true; false deixa o recado na caixa para depois
function D.onMail(kind: string, fn: (Player, Schema.AccountData, Record.Mail) -> boolean)
	mailHandlers[kind] = fn
	for pl, p in profiles do if not p.released then readMail(pl, p) end end
end
-- Espera a rede. id: o mesmo recado mandado duas vezes chega uma só. Devolve false e o motivo ("none" = conta não existe)
function D.sendMail(userId: number, item: Record.Mail): (boolean, string?)
	for attempt = 1, 3 do
		local ok, why = backend.post(Store.key(userId), item)
		if ok or why ~= "error" then return ok, why end
		task.wait(attempt)
	end
	return false, "error"
end
D.onMail("forget", function(_, account, item)
	if item.user then Tools.forget(account, item.user) end
	return true
end)

-- ===== Carregar e salvar =====
local function left(player: Player): boolean return closing or gone[player] == true or not player.Parent end
-- solta a trava de um save que não chegou a ser usado
local function giveBack(key: string, data: any, sessionId: string)
	for attempt = 1, 4 do
		local ok, why = backend.save(key, data, sessionId, true)
		if ok or why ~= "error" then return end
		task.wait(attempt)
	end
end
local function freshAccount(locale: string): Schema.AccountData
	local acc = Schema.newAccount(os.time())
	acc.settings.language = TextOf(locale) :: string
	return acc
end

local function load(player: Player)
	local key, locale = Store.key(player.UserId), player.LocaleId
	local sessionId = newId()
	local data: any, err: string?, mail: { Record.Mail }?
	for attempt = 1, 6 do
		data, err, mail = backend.load(key, sessionId)
		if err == nil then break end
		if left(player) then return end
		task.wait(2 + attempt)
	end
	if err ~= nil then
		warn("[DataService] não consegui carregar " .. key .. ": " .. err)
		player:Kick(bye(player, "Não foi possível carregar o seu progresso. Entre de novo em instantes.", "We couldn't load your progress. Please rejoin in a moment."))
		return
	end
	if left(player) then return giveBack(key, data or freshAccount(locale), sessionId) end
	local account: Schema.AccountData
	if data then
		-- a migração trabalha numa cópia: se falhar no meio, o que volta para o DataStore é o save como estava
		local ok, res = pcall(function() local d = Schema.migrate(Schema.copy(data), newId) Schema.fillDefaults(d, newId) return d end)
		if not ok then
			warn("[DataService] migração falhou: " .. tostring(res))
			player:Kick(bye(player, "Seu save precisa de ajuda. Nada foi apagado.", "Your save needs help. Nothing was erased."))
			return giveBack(key, data, sessionId)
		end
		account = res
	else
		account = freshAccount(locale)
	end
	account.analytics.sessions += 1
	local prof: Profile = {
		key = key, userId = player.UserId, sessionId = sessionId, account = account, slotId = account.lastSlot or "", dirty = true, released = false,
		lastSave = os.clock(), lastTry = os.clock(), inbox = mail or {}, seen = {},
	}
	profiles[player] = prof
	if not account.slots[prof.slotId] then
		-- aventura marcada que não existe (nunca visto, mas não custa): entra em outra antes de criar
		local other: string? = nil
		for i = 1, D.MAX_SLOTS do if account.slots["slot" .. i] then other = "slot" .. i break end end
		if not other then other = next(account.slots) end
		if other then prof.slotId = other account.lastSlot = other
		else D.createSlot(player, "slot1", player.DisplayName) end
	end
	readMail(player, prof)
	player:SetAttribute("DataReady", true)
	D.push(player)
	if emitLoaded then emitLoaded(player, account) end
	-- depois do aviso: quem mede "voltou no dia seguinte" ainda vê a visita anterior
	account.analytics.lastJoin = os.time()
	if not data then D.save(player, false) end -- conta nova: não espera os 45 s para existir no DataStore
end
local function loadProfile(player: Player)
	if loading[player] or profiles[player] then return end
	loading[player] = true
	local ok, err = pcall(load, player)
	loading[player] = nil
	if not ok then warn("[DataService] carregar: " .. tostring(err)) end
end

local function write(p: Profile, release: boolean): (boolean, string?)
	p.saving = true
	p.dirty = false -- antes de gravar: o que mudar durante a espera volta a marcar
	p.lastTry = os.clock()
	local ran, ok, why, inbox = pcall(backend.save, p.key, p.account, p.sessionId, release, p.seen)
	p.saving = false
	if not ran then ok, why = false, "error" end
	if ok then p.lastSave = os.clock() p.inbox = inbox or {} else p.dirty = true end
	return ok, why
end
local function exitSave(p: Profile): boolean
	local t = os.clock()
	while p.saving and os.clock() - t < 10 do task.wait(0.05) end
	for attempt = 1, #EXIT_WAITS + 1 do
		local ok, why = write(p, true)
		if ok then return true end
		if why == "lock" then warn("[DataService] outra sessão assumiu o save " .. p.key) return false end
		if why == "gone" then return false end -- a conta foi apagada: não pode voltar por aqui
		if EXIT_WAITS[attempt] then task.wait(EXIT_WAITS[attempt]) end
	end
	warn("[DataService] não consegui gravar a saída de " .. p.key)
	return false
end
-- release = false: pedido de gravação. Sai na hora se a última já faz SAVE_GAP segundos; senão, uma só fica agendada.
-- Nunca espera a rede: quem pede (um prêmio em grupo, uma compra) segue na mesma hora, mesmo com o DataStore lento.
-- release = true: saída. Espera a gravação em curso, solta o travamento e tenta de novo se o DataStore falhar.
function D.save(player: Player, release: boolean): boolean
	local p = profiles[player]
	if not p or p.released then return false end
	if release then
		p.released = true
		p.leaving = true
		local ran, ok = pcall(exitSave, p)
		p.leaving = false
		if not ran then warn("[DataService] saída: " .. tostring(ok)) end
		return ran and ok
	end
	p.dirty = true
	local rest = SAVE_GAP - (os.clock() - math.max(p.lastSave, p.lastTry))
	if p.saving or rest > 0 then
		if not p.queued then
			p.queued = true
			task.delay(math.max(rest, 1), function()
				p.queued = false
				if profiles[player] == p and not p.released and p.dirty then D.save(player, false) end
			end)
		end
		return true
	end
	task.spawn(function()
		local ok, why = write(p, false)
		if ok then
			if #p.inbox > 0 and not p.released then readMail(player, p) end
		elseif (why == "lock" or why == "gone") and not p.released then
			p.released = true -- o save já é de outra sessão ou foi apagado: parar aqui é melhor do que jogar sem salvar
			player:Kick(if why == "gone" then bye(player, "Seus dados foram apagados a pedido. Entrar de novo começa do zero.", "Your data was erased on request. Joining again starts fresh.")
				else bye(player, "Seu jogo foi aberto em outro lugar. O progresso de lá é o que vale.", "Your game was opened somewhere else. That progress is the one that counts."))
		end
	end)
	return true
end

-- Simula sair e voltar (só Studio): salva, solta o travamento e carrega de novo
function D.reload(player: Player): boolean
	assert(RunService:IsStudio(), "só no Studio")
	D.save(player, true)
	profiles[player] = nil
	loadProfile(player)
	return profiles[player] ~= nil
end

-- Alguma gravação que o servidor precisa esperar antes de fechar
function D.anySaving(): boolean
	for _, p in profiles do if p.saving or p.leaving then return true end end
	return next(loading) ~= nil
end

function D.registerScrubber(fn: (userId: number) -> ()) table.insert(scrubbers, fn) end
-- Apaga os dados de um UserId, inclusive onde ele aparece nos perfis de outros e nos placares (pedido de privacidade).
-- Se a pessoa estiver em outro servidor, a gravação seguinte de lá encontra a conta apagada, não grava nada e a tira do jogo.
function D.eraseUser(userId: number): boolean
	for pl, p in profiles do
		if p.userId == userId then p.released = true profiles[pl] = nil pl:Kick(bye(pl, "Dados apagados.", "Data erased.")) end
	end
	local ok = Tools.erase(backend, userId)
	for _, fn in scrubbers do pcall(fn, userId) end
	return ok
end
-- Restaura um perfil de teste do zero (só Studio)
function D.restoreTestProfile(player: Player)
	assert(RunService:IsStudio(), "só no Studio")
	local p = profiles[player]
	if not p then return end
	p.account = freshAccount(player.LocaleId)
	p.slotId = ""
	D.createSlot(player, "slot1", player.DisplayName)
	if emitSlot then emitSlot(player, "slot1") end
end

function D.start()
	pickBackend()
	Router.declare("DataSnapshot")
	Players.PlayerAdded:Connect(function(pl) task.spawn(loadProfile, pl) end)
	for _, pl in Players:GetPlayers() do task.spawn(loadProfile, pl) end
	Players.PlayerRemoving:Connect(function(pl)
		gone[pl] = true
		local p = profiles[pl]
		D.save(pl, true)
		if profiles[pl] == p then profiles[pl] = nil end
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			-- cada um no seu tempo, a partir da última gravação dele: nunca a sala toda no mesmo segundo
			for pl, p in profiles do if not p.released and os.clock() - p.lastSave >= RENEW then task.spawn(D.save, pl, false) end end
		end
	end)
	game:BindToClose(function()
		-- todos ao mesmo tempo: o Roblox dá só 30 s para fechar
		closing = true
		for pl, p in profiles do if not p.released then task.spawn(D.save, pl, true) end end
		local t = os.clock()
		repeat task.wait(0.1) until not D.anySaving() or os.clock() - t >= 27
	end)
	Router.register("RequestSnapshot", { validate = function() return true end, handler = function(pl) D.push(pl) end })
end
return D
