--!strict
-- As três aventuras da conta: entrar, criar e dar nome. Uma aventura nunca toca na outra; opções, visuais e códigos valem para todas.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Fires = require(Core.Fires)
local Rules = require(RS.Shared.Logic.SettingsRules)
local S = {}
local IDS: { [string]: boolean } = { slot1 = true, slot2 = true, slot3 = true }
local NAME_GAP = 60 -- o filtro do Roblox aceita um texto por pessoa por minuto
local entered: { [Player]: boolean } = {} -- já escolheu uma aventura nesta visita
local lastName: { [Player]: number } = {}

-- why: "busy" (lutando ou ainda carregando), "missing" (não existe), "full" (já há uma aventura ali)
function S.select(pl: Player, id: string, create: boolean): (boolean, string?)
	local acc, prof = Data.account(pl), Data.get(pl)
	if not acc or not prof or pl:GetAttribute("InBattle") then return false, "busy" end
	local before = prof.slotId
	local slot = acc.slots[id]
	if create and slot then
		-- tocar duas vezes em "Nova aventura" não é erro: a primeira já criou e a pessoa ainda nem começou
		if not (before == id and not slot.tutorialDone) then return false, "full" end
	elseif create then
		if not Data.createSlot(pl, id, pl.DisplayName) then return false, "full" end
	elseif not slot then return false, "missing" end
	if before ~= id then Data.selectSlot(pl, id) end
	-- quem volta aparece na última fogueira em que descansou. Quem nunca descansou e só entrou no jogo fica onde nasceu
	-- (pode ser ao lado do amigo que o convidou, ver ReferralService)
	local now = Data.slot(pl)
	local fire = now and now.campfire.lastFire
	if before ~= id or not entered[pl] and fire then task.spawn(Fires.place, pl, fire) end
	entered[pl] = true
	if before ~= id then Data.save(pl, false) end
	return true, nil
end

-- why: "short" (menos de 2 letras), "filter" (o Roblox recusou), "later" (espere um pouco)
function S.rename(pl: Player, raw: string): (boolean, string?, string?)
	local acc, prof = Data.account(pl), Data.get(pl)
	if not acc or not prof then return false, "later" end
	local name = Rules.name(raw)
	if not name then return false, "short" end
	local slotId = prof.slotId -- a resposta do filtro demora: o nome é da aventura que pediu
	if acc.slots[slotId].name == name then return true, nil, name end
	if os.clock() - (lastName[pl] or -NAME_GAP) < NAME_GAP then return false, "later" end
	lastName[pl] = os.clock()
	local ok, clean = pcall(function() return (TextService:FilterStringAsync(name, pl.UserId) :: any):GetNonChatStringForBroadcastAsync() end)
	if not ok then lastName[pl] = os.clock() - NAME_GAP + 5 return false, "later" end -- o serviço caiu: pode tentar logo
	if clean ~= name then return false, "filter" end
	local slot = acc.slots[slotId]
	if not slot or Data.account(pl) ~= acc then return false, "later" end
	slot.name = name
	Data.touch(pl)
	return true, nil, name
end

function S.init() for _, n in { "RequestSelectSlot", "SlotResult", "SetName", "NameResult" } do Router.declare(n) end end
function S.start()
	Router.register("RequestSelectSlot", {
		limit = { MaxRequests = 3, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.id) == "string" and IDS[d.id] == true and (d.create == nil or type(d.create) == "boolean") end,
		handler = function(pl, d)
			local ok, why = S.select(pl, d.id, d.create == true)
			local slot = Data.slot(pl)
			if ok then Router.send("DataSnapshot", pl, Data.snapshot(pl)) end -- antes da resposta: a tela que recebe SlotResult já tem a aventura certa
			Router.send("SlotResult", pl, { ok = ok, why = why, id = d.id, fresh = ok and slot ~= nil and not slot.tutorialDone })
		end,
	})
	Router.register("SetName", {
		limit = { MaxRequests = 3, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.name) == "string" and #d.name <= 200 end,
		handler = function(pl, d)
			local ok, why, name = S.rename(pl, d.name)
			Router.send("NameResult", pl, { ok = ok, why = why, name = name })
		end,
	})
	Players.PlayerRemoving:Connect(function(pl) entered[pl] = nil lastName[pl] = nil end)
end
return S
