--!strict
-- Lembranças (Configs/Keepsakes): a cada poucas vitórias no mapa a pessoa escolhe 1 de 3 poderes, que valem até o próximo Chefe cair.
-- O sorteio fica no save antes de aparecer: sair e voltar mostra as mesmas três. A luta chama S.after; a tela (Controllers/KeepsakeController) só escolhe.
local RS = game:GetService("ReplicatedStorage")
local K = require(RS.Shared.Configs.Keepsakes)
local Well = require(RS.Shared.Configs.Well)
local R = require(RS.Shared.Logic.KeepsakeRules)
local Flags = require(RS.Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Mods = require(Core.ModifierRegistry)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local S = {}
local CALM = 25 -- segundos em que nenhuma criatura persegue quem está escolhendo
local rng = Random.new()
local function rnd(n: number): number return rng:NextInteger(1, n) end

-- O fim de uma luta, para uma pessoa (antes de a derrota entrar em stats.bossLosses). Devolve o que o painel do resultado mostra: { wins, need }, { ready }, { full }, { lost = id } ou { burned = n, gold }
-- own = o Chefe era para esta pessoa. Quem só veio ajudar um amigo num Chefe que ainda não podia enfrentar não gasta nada
function S.after(pl: Player, slot: any, won: boolean, e: any, spec: any, own: boolean?): any?
	if not Flags.isOn("Keepsakes") or spec.tutorial or spec.lesson or spec.daily or spec.trial then return nil end
	local st = slot.keep
	if e.isBoss then
		-- cair diante de um Chefe não apaga nada: é para ele que elas servem. E o vale ajuda: uma escolha na mesa, antes de tentar de novo
		if not won then
			if own ~= false and (slot.stats.bossLosses[e.bossId] or 0) < K.Falls and R.offer(st, rnd) then S.calm(pl) end
			return if #st.offer > 0 then { ready = true } else nil
		end
		local n = if own ~= false then R.burn(st) else 0
		if n == 0 then return nil end
		Data.gold(pl, n * K.BurnGold, "lembranca")
		return { burned = n, gold = n * K.BurnGold }
	end
	if not won then local id = R.lose(st) return if id then { lost = id } else nil end
	if R.full(st) then return { full = true } end
	if R.win(st, rnd) then S.calm(pl) return { ready = true } end
	return if #st.offer > 0 then { ready = true } else { wins = st.wins, need = R.need(st) }
end
-- voltou do Poço: cada W.PerWin andares vencidos valem uma vitória no mapa, até abrir uma escolha. Quem está com as mãos cheias não ganha nada
function S.deep(slot: any, floors: number): any?
	if not Flags.isOn("Keepsakes") then return nil end
	local st = slot.keep
	if R.full(st) then return { full = true } end
	for _ = 1, math.floor(floors / Well.PerWin) do if #st.offer > 0 or R.win(st, rnd) then break end end
	return if #st.offer > 0 then { ready = true } else { wins = st.wins, need = R.need(st) }
end
function S.calm(pl: Player)
	local Spawns = Registry.WorldSpawns
	if Spawns and Spawns.calm then Spawns.calm(pl, CALM) end
end
-- um acontecimento do mapa deu uma escolha (sem luta). false = as mãos estão cheias, ou já há uma na mesa
function S.gift(pl: Player): boolean
	local slot = Data.slot(pl)
	if not Flags.isOn("Keepsakes") or not slot or not R.offer(slot.keep, rnd) then return false end
	S.calm(pl)
	Data.touch(pl)
	Data.push(pl)
	return true
end
function S.pick(pl: Player, id: string): boolean
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") or not R.pick(slot.keep, id) then return false end
	Data.touch(pl)
	Data.push(pl)
	Router.send("KeepsakeGot", pl, { id = id })
	return true
end
function S.init()
	Router.declare("KeepsakeGot")
	-- o que cabe num gancho pronto mora aqui; o resto (Parry, Esquiva, troca, Postura) está na própria luta, com o prefixo k_
	Mods.register("k_gale", "reactionMult", function(_, v) return v * K.Num.gale end)
	Mods.register("k_glass", "damageTaken", function(_, v) return v * K.Num.crack end)
	Router.register("KeepsakePick", {
		limit = { MaxRequests = 3, WindowSeconds = 1 }, flag = "Keepsakes",
		validate = function(_, d) return type(d) == "string" and K.Items[d] ~= nil end,
		handler = function(pl: Player, id: string) S.pick(pl, id) end,
	})
end
return S
