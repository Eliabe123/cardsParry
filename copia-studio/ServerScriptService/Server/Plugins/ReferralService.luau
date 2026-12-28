--!strict
-- Indicação: quem entra pela primeira vez pelo convite de alguém fica ligado a essa pessoa. Quando termina o 1º contrato, os dois ganham.
-- Quem convidou recebe onde estiver: neste servidor, em outro ou quando voltar (recado na conta, ver DataService.sendMail). Limite de 10 amigos.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Fires = require(Core.Fires)
local Flags = require(RS.Shared.Configs.Flags)
local B = require(RS.Shared.Configs.BalanceConfig)
local S = {}
local MAX_CAME = 50 -- quantos convidados esperando o 1º contrato uma conta lembra
local TITLE = "guia"
local working: { [Player]: boolean } = {}

local function count(t: { [string]: boolean }): number local n = 0 for _ in t do n += 1 end return n end
-- chega ao entrar ou no meio de uma luta: espera a pessoa estar no mapa
local function told(pl: Player, remote: string, data: any)
	task.spawn(function()
		local t = os.clock()
		task.wait(1)
		while pl.Parent and pl:GetAttribute("InBattle") and os.clock() - t < 3600 do task.wait(0.5) end
		if pl.Parent then Router.send(remote, pl, data) end
	end)
end
-- os dois lados ganham o mesmo (docs/jogo/9-coop.md): Selos e um gesto
local function pay(pl: Player, slot: any)
	slot.seals += B.Referral.Seals
	Data.giveCosmetic(pl, B.Referral.Emote)
end
function S.finishedContract(account: any): boolean
	for _, s in account.slots do for _, c in s.contracts do if c.state == "done" then return true end end end
	return false
end

-- 1ª entrada da conta: guarda quem convidou (o Roblox é quem diz, não o cliente)
local function arrive(pl: Player, acc: any)
	if acc.analytics.sessions > 1 or acc.referrals.by or acc.referrals.paid or not Flags.isOn("Referral") then return end
	local ok, join = pcall(function() return pl:GetJoinData() end)
	local by = ok and type(join) == "table" and (join :: any).ReferredByPlayerId
	if type(by) ~= "number" or by <= 0 or by == pl.UserId then return end
	-- nasce ao lado de quem convidou, se ele estiver aqui
	local friend = Players:GetPlayerByUserId(by)
	if friend and friend ~= pl then
		local fs = Data.slot(friend)
		task.spawn(Fires.place, pl, if friend:GetAttribute("InBattle") then fs and fs.campfire.lastFire else (Fires.at(friend, math.huge)))
	end
	local sent, why = Data.sendMail(by, { id = "came-" .. pl.UserId, k = "came", user = pl.UserId })
	-- os dois acabaram de chegar juntos: a conta de quem convidou ainda não foi gravada nem uma vez
	if why == "none" and friend and friend.Parent then
		task.wait(20)
		sent, why = Data.sendMail(by, { id = "came-" .. pl.UserId, k = "came", user = pl.UserId })
	end
	if (sent or why == "error") and Data.account(pl) == acc then acc.referrals.by = by Data.save(pl, false) end -- "none" = quem convidou nunca jogou
end
-- terminou o 1º contrato: primeiro o recado para quem convidou, depois o prêmio daqui. Se a rede cair, a próxima mudança tenta de novo.
local function settle(pl: Player, acc: any)
	if working[pl] or not Flags.isOn("Referral") then return end
	working[pl] = true
	local ok, why = Data.sendMail(acc.referrals.by, { id = "ref-" .. pl.UserId, k = "ref", user = pl.UserId })
	local slot = Data.slot(pl)
	if (ok or why == "none" or why == "full") and Data.account(pl) == acc and slot and not acc.referrals.paid then
		acc.referrals.paid = true
		pay(pl, slot)
		Data.save(pl, false) Data.push(pl)
		told(pl, "WorldNotice", { text = { pt = ("1º contrato cumprido! Você e quem te chamou ganharam %d Selos e um gesto novo."):format(B.Referral.Seals), en = ("1st contract done! You and the friend who invited you got %d Seals and a new emote."):format(B.Referral.Seals) } })
	elseif not ok then
		task.wait(30) -- sem insistir a cada gravação
	end
	working[pl] = nil
end

function S.init() Router.declare("TrainerNotice") Router.declare("WorldNotice") end
function S.start()
	Data.onReady(arrive)
	Data.onChange(function(pl)
		local acc = Data.account(pl)
		if acc and acc.referrals.by and not acc.referrals.paid and S.finishedContract(acc) then task.spawn(settle, pl, acc) end
	end)
	Data.onMail("came", function(_, acc, item)
		if item.user and not acc.referrals.given[tostring(item.user)] and count(acc.referrals.came) < MAX_CAME then acc.referrals.came[tostring(item.user)] = true end
		return true
	end)
	Data.onMail("ref", function(pl, acc, item)
		if not Flags.isOn("Referral") then return false end -- desligado: o prêmio espera na caixa
		local r, slot = acc.referrals, Data.slot(pl)
		local k = tostring(item.user)
		if not slot then return false end
		r.came[k] = nil
		if r.given[k] or count(r.given) + r.gone >= B.Referral.Max then return true end
		r.given[k] = true
		pay(pl, slot)
		Data.giveCosmetic(pl, TITLE)
		told(pl, "TrainerNotice", { key = "referral", extra = { seals = B.Referral.Seals, n = count(r.given) + r.gone } })
		return true
	end)
	Players.PlayerRemoving:Connect(function(pl) working[pl] = nil end)
end
return S
