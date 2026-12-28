--!strict
-- Onde o save mora: DataStore de verdade, memória (testes no Studio) ou fora do ar. Quem decide o que gravar é o SaveRecord.
-- Não depende da rede nem dos plugins: as ferramentas do dono (AccountTools) usam este arquivo com o jogo parado.
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local Rec = require(script.Parent.SaveRecord)

export type Backend = {
	name: string,
	-- conta (ou nil se é nova), motivo se não deu, recados na caixa
	load: (key: string, sessionId: string) -> (any?, string?, { Rec.Mail }?),
	-- gravou?; se não, o motivo ("lock", "gone" ou "error": só "error" vale tentar de novo); recados que ainda não foram lidos
	save: (key: string, data: any, sessionId: string, release: boolean, seen: { [string]: boolean }?) -> (boolean, string?, { Rec.Mail }?),
	erase: (key: string) -> boolean,
	peek: (key: string) -> (boolean, any?), -- conseguiu ler?, conta
	post: (key: string, item: Rec.Mail) -> (boolean, string?), -- entregue?; "none", "again", "full" ou "error"
	edit: (key: string, item: Rec.Mail, fn: (any) -> ()) -> (boolean, string?), -- muda já se a conta está livre; senão deixa o recado
}

local S = {}
S.SAVE = "cardsParry_Save_v1"
-- Placar do dia: um DataStore em ordem por tamanho de grupo, uma linha por conta (a do último dia jogado). As contas estão em DayBoard.
S.BOARD = "cardsParry_Dia_%d"
S.WELL = "cardsParry_Poco_%d" -- quem foi mais fundo no Poço, por tamanho de grupo (Logic/WellRules)
S.MAX_GROUP = 4
function S.key(userId: number): string return "u_" .. userId end
-- o Roblox usa esta lista para achar os dados de quem pede para ser esquecido
local function owners(key: string): { number }
	local id = tonumber(key:match("^u_(%d+)$"))
	return if id then { id } else {}
end

-- ===== Memória (nada é salvo de verdade) =====
S.mem = {} :: { [string]: any }
local mem = S.mem
S.mock = {
	name = "mock",
	load = function(key, sessionId)
		local rec, why = Rec.take(mem[key], sessionId, os.time())
		if not rec then return nil, why end
		mem[key] = rec
		return rec.data and HttpService:JSONDecode(rec.data) or nil, nil, rec.mail and table.clone(rec.mail) or nil
	end,
	save = function(key, data, sessionId, release, seen)
		local rec, why = Rec.write(mem[key], data, sessionId, release, os.time(), seen)
		if why == "done" then return true end
		if not rec then return false, why end
		rec.data = HttpService:JSONEncode(data)
		mem[key] = rec
		return true, nil, rec.mail and table.clone(rec.mail) or nil
	end,
	erase = function(key) mem[key] = nil return true end,
	peek = function(key) local rec = mem[key] return true, rec and rec.data and HttpService:JSONDecode(rec.data) or nil end,
	post = function(key, item)
		local rec, why = Rec.post(mem[key], item)
		if not rec then return why == "again", why end
		mem[key] = rec
		return true
	end,
	edit = function(key, item, fn)
		local rec, why = Rec.edit(mem[key], item, os.time(), function(raw) local data = HttpService:JSONDecode(raw) fn(data) mem[key].data = HttpService:JSONEncode(data) end)
		if not rec then return why == "again", why end
		mem[key] = rec
		return true
	end,
} :: Backend

-- ===== DataStore de verdade =====
function S.real(store: DataStore): Backend
	local function change(key: string, rule: (any) -> (Rec.Rec?, string?)): (boolean, string?)
		local why: string? = nil
		local ok = pcall(function()
			store:UpdateAsync(key, function(old: any): (any, any)
				local rec, w = rule(old)
				why = w
				return rec :: any, owners(key)
			end)
		end)
		if why then return why == "again", why end
		return ok, if ok then nil else "error"
	end
	return {
		name = "datastore",
		load = function(key, sessionId)
			local why: string? = nil
			local ok, res = pcall(function()
				return store:UpdateAsync(key, function(old: any): (any, any)
					local rec, w = Rec.take(old, sessionId, os.time())
					why = w
					return rec :: any, owners(key)
				end)
			end)
			if why then return nil, why end
			if not ok then return nil, tostring(res) end
			return res and res.data or nil, nil, res and res.mail or nil
		end,
		save = function(key, data, sessionId, release, seen)
			local why: string? = nil
			local left: { Rec.Mail }? = nil
			local ok = pcall(function()
				store:UpdateAsync(key, function(old: any): (any, any)
					local rec, w = Rec.write(old, data, sessionId, release, os.time(), seen)
					why, left = w, rec and rec.mail
					return rec :: any, owners(key)
				end)
			end)
			if why == "done" then return true end
			if why then return false, why end
			if not ok then return false, "error" end
			return true, nil, left
		end,
		erase = function(key) return (pcall(function() store:RemoveAsync(key) end)) end,
		peek = function(key)
			local ok, res = pcall(function() return store:GetAsync(key) end)
			return ok, ok and res and (res :: any).data or nil
		end,
		post = function(key, item) return change(key, function(old) return Rec.post(old, item) end) end,
		edit = function(key, item, fn) return change(key, function(old) return Rec.edit(old, item, os.time(), fn) end) end,
	}
end

-- ===== DataStore fora do ar: ninguém entra, nada é apagado =====
S.offline = {
	name = "offline",
	load = function() return nil, "DataStore fora do ar" end,
	save = function() return false, "error" end,
	erase = function() return false end,
	peek = function() return false end,
	post = function() return false, "error" end,
	edit = function() return false, "error" end,
} :: Backend

function S.open(): DataStore? local ok, res = pcall(function() return DataStoreService:GetDataStore(S.SAVE) end) return if ok then res else nil end
function S.board(size: number, name: string?): OrderedDataStore?
	local ok, res = pcall(function() return DataStoreService:GetOrderedDataStore((name or S.BOARD):format(size)) end)
	return if ok then res else nil
end
return S
