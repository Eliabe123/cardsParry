--!strict
-- Regras do registro guardado no DataStore, sem Roblox no meio (dá para testar):
--   { data = conta, lock = { id = sessão, t = hora }, by = última sessão que soltou, mail = recados ainda não lidos,
--     read = últimos recados já lidos }: quem mandou e não soube que chegou tenta de novo, e o repetido não pode entrar
-- Só a sessão que está com a trava grava. "mail" é como um servidor deixa algo para uma conta que está em outro (ou fora do jogo).
local R = {}
R.LOCK_TIMEOUT = 120 -- trava sem renovar por este tempo: o servidor caiu, outro pode assumir
R.MAX_MAIL = 60
R.MAX_READ = 30

export type Mail = { id: string, k: string, user: number? }
export type Rec = { data: any?, lock: { id: string, t: number }?, by: string?, mail: { Mail }?, read: { string }? }

-- Entrar: pega a trava. "locked" = outra sessão viva está com o save
function R.take(old: Rec?, sessionId: string, now: number): (Rec?, string?)
	if old and old.lock and old.lock.id ~= sessionId and now - old.lock.t < R.LOCK_TIMEOUT then return nil, "locked" end
	local rec: Rec = old or {}
	rec.lock = { id = sessionId, t = now }
	return rec, nil
end

-- Gravar. Motivos para não gravar: "lock" (outra sessão assumiu), "gone" (a conta foi apagada), "done" (a saída já tinha sido gravada e só a resposta se perdeu)
-- seen = recados que esta sessão já aplicou: saem da caixa na mesma gravação que leva o efeito deles
function R.write(old: Rec?, data: any, sessionId: string, release: boolean, now: number, seen: { [string]: boolean }?): (Rec?, string?)
	if not old then return nil, "gone" end
	if not old.lock then return nil, if release and old.by == sessionId then "done" else "lock" end
	if old.lock.id ~= sessionId then return nil, "lock" end
	local left: { Mail } = {}
	local read = old.read or {} :: { string }
	for _, m in old.mail or {} :: { Mail } do if seen and seen[m.id] then table.insert(read, m.id) else table.insert(left, m) end end
	while #read > R.MAX_READ do table.remove(read, 1) end
	return {
		data = data, lock = if release then nil else { id = sessionId, t = now }, by = if release then sessionId else nil,
		mail = if #left > 0 then left else nil, read = if #read > 0 then read else nil,
	}, nil
end

-- Deixar um recado. Não mexe na conta nem na trava de ninguém. "none" = não existe essa conta
function R.post(old: Rec?, item: Mail): (Rec?, string?)
	if not old or old.data == nil then return nil, "none" end
	if old.read and table.find(old.read, item.id) then return nil, "again" end
	local mail = old.mail or {} :: { Mail }
	for _, m in mail do if m.id == item.id then return nil, "again" end end
	if #mail >= R.MAX_MAIL then return nil, "full" end
	table.insert(mail, item)
	old.mail = mail
	return old, nil
end
-- Tirar uma pessoa da conta de outra: na hora se ninguém está com ela aberta; senão, por recado
function R.edit(old: Rec?, item: Mail, now: number, fn: (any) -> ()): (Rec?, string?)
	if not old or old.data == nil then return nil, "none" end
	if old.lock and now - old.lock.t < R.LOCK_TIMEOUT then return R.post(old, item) end
	fn(old.data)
	local left: { Mail } = {}
	for _, m in old.mail or {} :: { Mail } do if m.user ~= item.user then table.insert(left, m) end end
	old.mail = if #left > 0 then left else nil
	return old, nil
end
return R
