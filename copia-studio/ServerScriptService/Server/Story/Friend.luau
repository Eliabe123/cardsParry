--!strict
-- #28 Amizade no servidor: oferece a missão do próximo nível, conta o que a pessoa faz e entrega o presente com a cena.
-- As contas e os textos estão em Logic/FriendRules e Configs/Story. Aqui só acontece.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Story = require(Shared.Configs.Story)
local Flags = require(Shared.Configs.Flags)
local Rules = require(Shared.Logic.FriendRules)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Bus = require(Core.EventBus)
local C = require(script.Parent.Common)
local F = {}
type Option = { id: string, label: string }
local emitLevel: ((...any) -> ())? = nil
local CHAT = { pt = "Conversar", en = "Chat" }

function F.on(): boolean return Flags.isOn("Friendship") end
-- contrato terminado também aproxima: cada final vale de 1 a 3 pontos
function F.points(slot: any, npc: string, n: number)
	local f = Rules.state(slot, npc)
	f.points += n
end
-- o botão da amizade na conversa: um só, e ele muda conforme a missão
function F.option(pl: Player, slot: any, npc: string): Option
	local f = slot.friendship[npc]
	local q = Rules.next(slot, npc)
	if not F.on() or not q or Rules.blocked(slot, npc) and not q.soon then return { id = "talk_npc", label = C.text(CHAT, pl) } end
	if type(f) == "table" and f.quest then
		local have, total = Rules.progress(slot, npc, os.time())
		if Rules.ready(slot, npc, os.time()) then return { id = "friend", label = C.text({ pt = "Contar a novidade", en = "Share the news" }, pl) } end
		return { id = "friend", label = C.text({ pt = "Sobre o seu pedido", en = "About your request" }, pl) .. (if total > 1 then ("  %d/%d"):format(have, total) else "") }
	end
	return { id = "friend", label = C.text(q.offer or { pt = "Posso ajudar em algo?", en = "Can I help with something?" }, pl) }
end

local function back(pl: Player): Option return { id = "back", label = C.text({ pt = "Voltar", en = "Back" }, pl) } end
local function chat(pl: Player): Option return { id = "talk_npc", label = C.text({ pt = "Conversar mais", en = "Chat some more" }, pl) } end

-- cumpriu: sobe o nível, entrega o presente e manda a cena
local function deliver(pl: Player, slot: any, npc: string)
	local n = (Story.Npcs :: any)[npc]
	local q = Rules.next(slot, npc)
	local lv = Rules.claim(slot, npc)
	local name = n.name
	local instead = C.give(pl, n.rewards[lv], "friendship:" .. npc, { pt = "Presente de " .. name, en = "A gift from " .. name })
	local gift = C.text(q.give, pl)
	if instead then gift = C.text(q.again or { pt = "Você já tem um igual. Leva %d de ouro no lugar.", en = "You already have one. Take %d gold instead." }, pl):format(instead) end
	local ending: string? = nil
	for _, cid in Story.Order do
		local st = slot.contracts[cid]
		if (Story.Contracts :: any)[cid].npc == npc and st and st.state == "done" then ending = st.ending break end
	end
	C.keep(pl)
	Router.send("StoryScene", pl, { kind = "friend", npc = npc, level = lv, ending = ending, gift = gift })
	if emitLevel then emitLevel(pl, npc, lv) end
end

-- Resposta aos botões da amizade. Devolve a fala e os botões, ou nil quando a janela deve fechar (a cena vai começar).
function F.answer(pl: Player, slot: any, npc: string, opt: string): (string?, { Option }?, string?)
	local n = (Story.Npcs :: any)[npc]
	local f = Rules.state(slot, npc)
	if opt == "talk_npc" then
		if f.lastTalk == 0 then f.points += 1 end -- a primeira conversa aproxima; as outras são só conversa
		f.lastTalk = os.time()
		f.talks = (f.talks or 0) + 1
		local p = (Story.Past :: any)[slot.trainer.past]
		local list = Rules.chats(slot, npc)
		-- a primeira reconhece quem tem o mesmo ofício; depois elas se revezam
		local line = if f.talks == 1 and p and p.who == n.name then n.known else list[(f.talks - 1) % #list + 1]
		Data.touch(pl)
		return C.text(line, pl), { chat(pl), back(pl) }
	end
	if not F.on() then return C.text(n.off.friendship, pl), { chat(pl), back(pl) } end
	local q = Rules.next(slot, npc)
	if not q then return C.text(n.greet, pl), { chat(pl), back(pl) } end
	local goal = C.text(q.task, pl)
	if opt == "friend_yes" then
		if Rules.start(slot, npc) then Data.touch(pl) C.say(pl, goal, C.text({ pt = "Pedido: " .. n.name, en = "Request: " .. n.name }, pl)) end
	elseif opt ~= "friend" then return nil, nil end
	local why = Rules.blocked(slot, npc)
	if why then return if why == "level" and q.soonLevel then C.text(q.soonLevel, pl):format(q.level) else C.text(q.soon or n.greet, pl), { chat(pl), back(pl) } end
	if not f.quest then
		return C.text(q.ask, pl), { { id = "friend_yes", label = C.text({ pt = "Pode deixar", en = "Leave it to me" }, pl) .. "\n" .. goal }, back(pl) }, nil
	end
	if Rules.ready(slot, npc, os.time()) then
		if opt == "friend_yes" then return C.text(q.wait, pl), { F.option(pl, slot, npc), back(pl) }, goal end
		deliver(pl, slot, npc)
		return nil, nil
	end
	local have, total = Rules.progress(slot, npc, os.time())
	return C.text(q.wait, pl), { chat(pl), back(pl) }, goal .. (if total > 1 then ("  %d/%d"):format(have, total) else "")
end

-- a pessoa fez alguma coisa: os três moradores olham se era o que tinham pedido
local function count(pl: Player, what: any)
	local slot = Data.slot(pl)
	if not slot or not F.on() then return end
	for npc, n in Story.Npcs do
		if Rules.count(slot, npc, what) then
			local have, total = Rules.progress(slot, npc, os.time())
			if have < total then C.say(pl, ("%d/%d"):format(have, total) .. "  ·  " .. C.text((Rules.next(slot, npc)).task, pl), C.text({ pt = "Pedido: " .. n.name, en = "Request: " .. n.name }, pl)) end
			Data.touch(pl)
		end
	end
end
-- uma vez por segundo, por pessoa: chegou ao lugar pedido? alguma missão acabou de ficar pronta?
function F.tick(pl: Player, slot: any)
	if not F.on() then return end
	for npc, n in Story.Npcs do
		local f = slot.friendship[npc]
		if type(f) ~= "table" or not f.quest then continue end
		local q = Rules.next(slot, npc)
		if not q then f.quest = nil continue end
		local need = q.need
		if need.kind == "visit" and (f.quest.n or 0) < 1 and (not need.night or RS:GetAttribute("Night") == true) and not pl:GetAttribute("InBattle") and C.near(pl, need.pos, need.radius) then count(pl, { kind = "visit" }) end
		-- avisa uma vez só, na hora em que fica pronta
		if not f.quest.told and Rules.ready(slot, npc, os.time()) then
			f.quest.told = true
			local tail = C.text({ pt = "Conte para " .. n.name .. ".", en = "Go tell " .. n.name .. "." }, pl)
			C.say(pl, if q.got then C.text(q.got, pl) else C.text(q.task, pl) .. ": " .. C.text({ pt = "feito. ", en = "done. " }, pl) .. tail, C.text({ pt = "Pedido: " .. n.name, en = "Request: " .. n.name }, pl))
			Data.touch(pl)
		end
	end
end

function F.start()
	emitLevel = Bus.claim("FriendLevel")
	Bus.on("CombatEnded", function(pl: Player, battleId: string, result: string)
		if result ~= "Victory" and result ~= "Captured" then return end
		local all = Registry.CombatService and Registry.CombatService.all()
		local b = all and all[battleId]
		if b and not b.spec.well then count(pl, { kind = "win", element = b.enemy.element, elite = b.enemy.elite }) end
	end)
	Bus.on("CardCaptured", function(pl: Player, _: any, species: string) count(pl, { kind = "capture", species = species }) end)
end
return F
