--!strict
-- Ferramentas do dono para UMA conta: apagar (pedido de privacidade), ver as versões guardadas e voltar para uma delas.
-- Uso no Studio, com o jogo parado, na barra de comando (passo a passo em OPERACAO.md):
--   print(require(game.ServerScriptService.Server.Core.AccountTools).apagar(123456))
--   print(require(game.ServerScriptService.Server.Core.AccountTools).versoes(123456))
--   print(require(game.ServerScriptService.Server.Core.AccountTools).restaurar(123456, 2))
local RunService = game:GetService("RunService")
local Store = require(script.Parent.SaveStore)
local T = {}

-- Tira uma pessoa do perfil de outra. O número de amigos já premiados continua contando (senão o limite recomeçaria).
function T.forget(account: any, userId: number)
	local r = account.referrals
	if type(r) ~= "table" then return end
	local k = tostring(userId)
	if r.by == userId then r.by = nil r.paid = true end
	if type(r.given) == "table" and r.given[k] then r.given[k] = nil r.gone = (r.gone or 0) + 1 end
	if type(r.came) == "table" then r.came[k] = nil end
end
-- Contas em que esta pessoa aparece: quem a trouxe e quem ela trouxe
function T.links(account: any): { number }
	local out, has = {}, {}
	local function put(v: any) local id = tonumber(v) if id and not has[id] then has[id] = true table.insert(out, id) end end
	local r = type(account) == "table" and account.referrals
	if type(r) ~= "table" then return out end
	put(r.by)
	for _, list in { r.given, r.came } do if type(list) == "table" then for k in list do put(k) end end end
	return out
end

local function retry(fn: () -> boolean): boolean
	for attempt = 1, 3 do
		if fn() then return true end
		if attempt < 3 then task.wait(attempt) end
	end
	return false
end

-- Apaga a conta, o nome dela nos perfis de outros e as linhas dela nos placares.
-- A conta só some depois que os outros perfis foram limpos: se a rede cair no meio, dá para repetir sem perder o rastro.
function T.erase(backend: Store.Backend, userId: number): (boolean, { others: number, boards: number })
	local key = Store.key(userId)
	local done = { others = 0, boards = 0 }
	local account: any = nil
	if not retry(function() local ok, acc = backend.peek(key) account = acc return ok end) then return false, done end
	for _, id in T.links(account) do
		local item = { id = "forget-" .. userId, k = "forget", user = userId }
		local gone = retry(function()
			local ok, why = backend.edit(Store.key(id), item, function(data) T.forget(data, userId) end)
			return ok or why == "none"
		end)
		if not gone then return false, done end
		done.others += 1
	end
	if not retry(function() return backend.erase(key) end) then return false, done end
	local ok = true
	if backend.name ~= "mock" then
		for i = 1, Store.MAX_GROUP * 2 do
			local board = Store.board((i - 1) % Store.MAX_GROUP + 1, if i > Store.MAX_GROUP then Store.WELL else nil)
			if board and retry(function() return (pcall(function() board:RemoveAsync(key) end)) end) then done.boards += 1 else ok = false end
		end
	end
	return ok, done
end

local function open(userId: any): (DataStore?, string)
	assert(RunService:IsStudio(), "só no Studio")
	if type(userId) ~= "number" or userId < 1 or userId ~= math.floor(userId) then return nil, "Use o número da conta (UserId), sem aspas." end
	local store = Store.open()
	if not store then return nil, "Sem DataStore. O lugar precisa estar publicado, com 'Enable Studio Access to API Services' ligado em Game Settings (ou Experience Settings) > Security." end
	local ok, err = pcall(function() (store :: DataStore):GetAsync("__probe") end)
	if not ok then return nil, "O DataStore recusou: " .. tostring(err) end
	return store, ""
end
local function when(ms: number): string return os.date("!%d/%m/%Y %H:%M", math.floor(ms / 1000)) .. " UTC" end
local function listVersions(store: DataStore, key: string): { any }
	local pages = store:ListVersionsAsync(key, Enum.SortDirection.Descending, nil, nil, 30)
	return pages:GetCurrentPage()
end
local function resume(data: any): string
	local n, lv, gold = 0, 0, 0
	for _, s in data and data.slots or {} do n += 1 lv = math.max(lv, s.trainer and s.trainer.level or 0) gold = math.max(gold, s.gold or 0) end
	return ("%d aventura(s), maior nível %d, mais ouro %d"):format(n, lv, gold)
end

function T.apagar(userId: number): string
	local store, why = open(userId)
	if not store then return why end
	local ok, done = T.erase(Store.real(store), userId)
	return if ok then ("Conta %d apagada. Perfis de outras pessoas limpos: %d. Placares limpos: %d."):format(userId, done.others, done.boards)
		else ("NÃO terminou (perfis limpos: %d, placares limpos: %d). Rode de novo em um minuto: repetir não estraga nada."):format(done.others, done.boards)
end
-- As 30 últimas cópias: o Roblox guarda uma por hora de jogo, por 30 dias
function T.versoes(userId: number): string
	local store, why = open(userId)
	if not store then return why end
	local ok, res = pcall(function()
		local out = {}
		for i, v in listVersions(store, Store.key(userId)) do
			local line = "apagada"
			if not v.IsDeleted then
				local rec: any = store:GetVersionAsync(Store.key(userId), v.Version)
				line = resume(rec and rec.data)
			end
			table.insert(out, ("%d) %s: %s"):format(i, when(v.CreatedTime), line))
		end
		return if #out > 0 then table.concat(out, "\n") else "Nenhuma cópia guardada para esta conta."
	end)
	return if ok then res else "Não deu: " .. tostring(res)
end
-- numero: o da lista de versoes(). Se a pessoa estiver jogando, o servidor dela é avisado na gravação seguinte e a tira do jogo; ao voltar, entra na cópia.
function T.restaurar(userId: number, numero: number): string
	local store, why = open(userId)
	if not store then return why end
	local ok, res = pcall(function()
		local key = Store.key(userId)
		local v = listVersions(store, key)[numero]
		if not v then return "Esse número não está na lista de versoes(" .. userId .. ")." end
		if v.IsDeleted then return "Essa linha é o momento em que a conta foi apagada. Escolha uma mais antiga." end
		local rec: any = store:GetVersionAsync(key, v.Version)
		if not rec or not rec.data then return "Essa cópia está vazia. Escolha outra." end
		store:UpdateAsync(key, function(): (any, any) return { data = rec.data }, { userId } end)
		return ("Conta %d voltou para %s: %s."):format(userId, when(v.CreatedTime), resume(rec.data))
	end)
	return if ok then res else "Não deu: " .. tostring(res)
end
return T
