--!strict
-- As contas das Lembranças (Configs/Keepsakes), sem nada do Roblox: servem ao servidor, à tela e à bancada.
-- slot.keep: have = as que a pessoa tem, na ordem em que vieram; offer = as três na mesa (vazia quando não há escolha);
-- wins = vitórias desde a última; picks = quantas já escolheu na vida (a 1ª vem mais cedo).
local K = require(script.Parent.Parent.Configs.Keepsakes)
local R = {}
export type State = { have: { string }, offer: { string }, wins: number, picks: number }
function R.fresh(): State return { have = {}, offer = {}, wins = 0, picks = 0 } end
function R.need(st: State): number return if st.picks == 0 and #st.have == 0 then K.First else K.Every end
function R.full(st: State): boolean return #st.have >= K.Max end
-- três que a pessoa não tem. rnd(n) devolve um inteiro de 1 a n
function R.roll(have: { string }, rnd: (number) -> number): { string }
	local pool, out = {}, {}
	for _, id in K.Order do if not table.find(have, id) then table.insert(pool, id) end end
	while #out < K.Choices and #pool > 0 do table.insert(out, table.remove(pool, rnd(#pool)) :: string) end
	return out
end
-- põe três na mesa agora (prêmio de um acontecimento, ou a conta das vitórias que fechou)
function R.offer(st: State, rnd: (number) -> number): boolean
	if #st.offer > 0 or R.full(st) then return false end
	st.offer = R.roll(st.have, rnd)
	return #st.offer > 0
end
-- uma vitória no mapa. Devolve true quando a escolha abriu
function R.win(st: State, rnd: (number) -> number): boolean
	if #st.offer > 0 or R.full(st) then return false end
	st.wins += 1
	if st.wins < R.need(st) then return false end
	st.wins = 0
	return R.offer(st, rnd)
end
function R.pick(st: State, id: string): boolean
	if not table.find(st.offer, id) or table.find(st.have, id) or R.full(st) then return false end
	table.insert(st.have, id)
	st.offer = {}
	st.picks += 1
	return true
end
-- perdeu uma luta no mapa: a última se apaga
function R.lose(st: State): string? return table.remove(st.have) end
-- o Chefe caiu: todas viram luz na chama dele, e a conta recomeça
function R.burn(st: State): number
	local n = #st.have
	st.have, st.offer, st.wins = {}, {}, 0
	return n
end
return R
