--!strict
-- Métricas no serviço do Roblox (Creator Hub > Analytics): funil de 8 passos, ouro que entra e sai, luta por Chefe e Talentos.
-- Só escuta os outros serviços. Se o serviço do Roblox falhar, o evento se perde e o jogo segue: nada aqui espera nem repete.
-- Limite do Roblox: 120 + 20 por pessoa a cada minuto, no jogo inteiro. Por isso o ouro vai somado de minuto em minuto e há um teto por servidor.
local Players = game:GetService("Players")
local AnalyticsService = game:GetService("AnalyticsService")
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local Funnel = require(Core.Funnel)
local Flags = require(RS.Shared.Configs.Flags)
local S = {}
local FLUSH = 60 -- segundos
-- entradas que não são luta nem contrato: o nome que o painel do Roblox entende
local KIND: { [string]: string } = { memoria = "TimedReward", selo = "Shop", oleo = "Shop", arma = "Shop", reliquia = "Shop", melhoria = "Shop", comida = "Shop", talento = "Shop", focus = "Shop" }

type Visit = { joined: number, tick: number, fights: number, gold: { [string]: { up: number, down: number } }, fight: { b: any, at: number, boss: string? }? }
local visits: { [Player]: Visit } = {}
local budget, budgetAt = 60, os.clock()

local function on(): boolean return Flags.isOn("Metrics") end
-- fatia deste servidor no limite do jogo: 20 por pessoa por minuto, com uma folga guardada
local function allow(): boolean
	local now, n = os.clock(), math.max(1, #Players:GetPlayers())
	budget = math.min(40 + 20 * n, budget + (now - budgetAt) * (10 + 18 * n) / 60)
	budgetAt = now
	if budget < 1 then return false end
	budget -= 1
	return true
end
local function log(fn: () -> ()) if on() and allow() then pcall(fn) end end
-- campos: no máximo 3, sempre texto
local function custom(pl: Player, name: string, value: number, a: string?, b: string?, c: string?)
	log(function() AnalyticsService:LogCustomEvent(pl, name, value, { CustomField01 = a, CustomField02 = b, CustomField03 = c } :: any) end)
end

-- para os outros serviços: um evento próprio, com até 3 campos
function S.note(pl: Player, name: string, value: number, a: string?, b: string?, c: string?) custom(pl, name, value, a, b, c) end

local function reach(pl: Player, steps: { [number]: boolean })
	local acc = Data.account(pl)
	if not acc or not on() then return end
	local new, send = Funnel.mark(acc.analytics.steps, steps)
	if #new == 0 then return end
	local p = Data.get(pl)
	if p then p.dirty = true end -- a marca vai na próxima gravação; não precisa ir para a tela
	for _, n in new do custom(pl, "Marco", n, Funnel.Steps[n]) end
	for _, n in send do log(function() AnalyticsService:LogOnboardingFunnelStepEvent(pl, n, Funnel.Steps[n]) end) end
end

local function flushGold(pl: Player, v: Visit)
	local slot = Data.slot(pl)
	local sums = v.gold
	v.gold = {}
	if not slot or not on() then return end
	for source, g in sums do
		for _, e in { { g.up, Enum.AnalyticsEconomyFlowType.Source }, { g.down, Enum.AnalyticsEconomyFlowType.Sink } } :: { any } do
			if e[1] > 0 then log(function() AnalyticsService:LogEconomyEvent(pl, e[2], "Ouro", e[1], slot.gold, KIND[source] or "Gameplay", source) end) end
		end
	end
end
local function addTime(pl: Player, v: Visit)
	local now = os.clock()
	local secs = now - v.tick
	v.tick = now
	local acc, slot, p = Data.account(pl), Data.slot(pl), Data.get(pl)
	if not acc or not slot or not p then return end
	acc.analytics.playSeconds += secs
	slot.stats.playSeconds += secs
	p.dirty = true
end

function S.start()
	Data.onReady(function(pl, acc)
		if not pl.Parent then return end
		visits[pl] = { joined = os.time(), tick = os.clock(), fights = 0, gold = {}, fight = nil }
		reach(pl, Funnel.reached(acc, os.time()))
	end)
	Data.onChange(function(pl)
		local v, acc = visits[pl], Data.account(pl)
		if v and acc then reach(pl, Funnel.reached(acc, v.joined)) end
	end)
	Bus.on("GoldFlow", function(pl: Player, delta: number, source: string)
		local v = visits[pl]
		if not v then return end
		local g = v.gold[source] or { up = 0, down = 0 }
		v.gold[source] = g
		if delta > 0 then g.up += delta else g.down -= delta end
	end)
	Bus.on("CombatStarted", function(pl: Player, _: string, _: string)
		local v, Combat = visits[pl], Registry.CombatService
		local b = Combat and Combat.battleOf and Combat.battleOf(pl)
		if not v or not b then return end
		v.fight = { b = b, at = os.clock(), boss = if b.enemy and b.enemy.isBoss and not b.spec.well then b.enemy.bossId else nil }
		if #b.participants > 1 then reach(pl, { [8] = true }) end
	end)
	Bus.on("CombatEnded", function(pl: Player, _: string, result: string)
		local v = visits[pl]
		local f = v and v.fight
		if not v or not f then return end
		v.fight = nil
		v.fights += 1
		if not f.boss then return end -- criatura comum: são muitas, e o que interessa delas já está no ouro e no funil
		local size = tostring(#f.b.participants)
		custom(pl, "ChefeSegundos", math.floor(os.clock() - f.at), f.boss, result, size)
		local me = f.b.byUser and f.b.byUser[pl.UserId]
		local st = me and me.stats
		if st and type(st.parries) == "number" then
			local tried = if type(st.parryTries) == "number" then st.parryTries else st.parries + (st.hitsTaken or 0)
			custom(pl, "ParryCerto", st.parries, f.boss, result, size)
			custom(pl, "ParryTentado", tried, f.boss, result, size)
		end
	end)
	Bus.on("TalentChosen", function(pl: Player, id: string) if visits[pl] then custom(pl, "TalentoEscolhido", 1, id) end end)
	Players.PlayerRemoving:Connect(function(pl)
		local v = visits[pl]
		visits[pl] = nil
		if not v then return end
		addTime(pl, v)
		flushGold(pl, v)
		local slot = Data.slot(pl)
		if slot and v.fights > 0 then for _, id in slot.trainer.talents do custom(pl, "TalentoUsado", v.fights, id) end end
	end)
	task.spawn(function()
		while true do
			task.wait(FLUSH)
			for pl, v in visits do
				addTime(pl, v)
				flushGold(pl, v)
			end
		end
	end)
end
return S
