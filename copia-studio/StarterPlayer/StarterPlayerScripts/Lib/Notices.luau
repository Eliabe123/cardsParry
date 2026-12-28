--!strict
-- Texto de cada aviso curto do servidor (TrainerNotice, PartyNotice e CodeResult), nas duas línguas. Quem mostra é o HubController.
local RS = game:GetService("ReplicatedStorage")
local Text = require(RS.Shared.Configs.Text)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Works = require(RS.Shared.Logic.WorkRules)
local N = {}
export type Say = { text: string, bad: boolean, secs: number }
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
-- pt, en, é ruim?
N.Trainer = {
	far = { "Chegue perto da fogueira ou da banca.", "Get close to the campfire or the stall.", true },
	rested = { "Você descansou. Frasco cheio.", "You rested. Flask is full." },
	calmed = { "Você descansou. Frasco cheio, e as criaturas se acalmaram: a Sequência recomeça.", "You rested. Flask is full, and the creatures calmed down: your Streak starts over." },
	locked = { "Você ainda não tem isso.", "You don't have that yet.", true },
	poor = { "Ouro insuficiente.", "Not enough gold.", true },
	cooked = { "Refeição pronta! Dura %d minutos.", "Meal ready! Lasts %d minutes." },
	owned = { "Você já tem isso.", "You already have that.", true },
	bought = { "Comprado!", "Bought!" },
	upgraded = { "Tlim! A arma ficou mais forte.", "Clang! Your weapon is stronger." },
	maxweapon = { "Esta arma já está no máximo.", "This weapon is already maxed.", true },
	notalent = { "Sem Talento novo por enquanto. Suba de nível.", "No new Talent yet. Level up.", true },
	talent = { "Talento aprendido!", "Talent learned!" },
	pending = { "Primeiro escolha o Talento que já está na mesa.", "First pick the Talent already on the table.", true },
	swapping = { "Talento devolvido. Escolha outro.", "Talent returned. Pick another." },
	baddeck = { "Esse deck não vale: confira custo e espécies repetidas.", "Invalid deck: check cost and repeated species.", true },
	focus = { "Focus salvo.", "Focus saved." },
	badfocus = { "Não dá: faltam pontos, Sync ou o galho de baixo.", "Not possible: missing points, Sync or the lower branch.", true },
	fused = { "Cartas fundidas! +1 de Sync.", "Cards fused! +1 Sync." },
	released = { "A carta foi solta.", "The card was set free." },
	nocopy = { "Você precisa de uma repetida fora do deck.", "You need a duplicate outside the deck.", true },
	fusemax = { "Esta carta já fundiu tudo o que podia.", "This card is already fully fused.", true },
	indeck = { "Tire a carta do deck antes.", "Remove it from the deck first.", true },
	unique = { "Esta carta é única. Ela fica com você.", "This card is unique. It stays with you.", true },
	feast = { "O Banquete está servido! 2x a chance de prêmio raro por %d minutos.", "The Feast is served! 2x rare prize chance for %d minutes." },
	feastused = { "O Banquete de hoje já foi. Amanhã tem mais.", "Today's Feast is done. More tomorrow.", true },
	oilmade = { "Óleo pronto! Sua Mira ganhou um elemento por 3 lutas.", "Oil ready! Your Aim has an element for 3 fights." },
	nomat = { "Faltam materiais. São 3 do mesmo elemento.", "Not enough materials. It takes 3 of one element.", true },
	relicset = { "Pronto! A passiva mudou de lugar.", "Done! The passive has moved." },
	relicfull = { "Duas cartas já carregam uma passiva. Tire de uma delas.", "Two cards already carry a passive. Remove one first.", true },
	relicnot = { "Você ainda não aprendeu esta passiva. Vença mais lutas com a relíquia.", "You haven't learned this passive yet. Win more fights with the relic.", true },
	pouchsaved = { "Bolsa guardada!", "Pouch stored!" },
	pouchlost = { "Metade da bolsa ficou para trás. Da próxima vez, vença a revanche antes.", "Half your pouch was left behind. Next time, win the rematch first.", true },
	tracked = { "No rastro! Ela vai aparecer mais perto de você.", "On its trail! It will show up more near you." },
	untracked = { "Você deixou o rastro.", "You left the trail." },
	goal = { "META DO ÁLBUM: %d espécies! O prêmio é seu.", "ALBUM GOAL: %d species! The prize is yours." },
	dailylocked = { "A Memória do Dia abre no nível 6 ou ao vencer o 1º Chefe.", "The Daily Memory opens at level 6 or by beating the 1st Boss.", true },
	titleset = { "Ficou ótimo em você.", "Looks great on you." },
	referral = { "Seu amigo terminou o 1º contrato! Um presente chegou para você.", "Your friend finished their 1st contract! A gift has arrived for you." },
} :: { [string]: { any } }
N.Party = {
	sent = { "Convite enviado para %s.", "Invite sent to %s." },
	busy = { "%s não pode agora. Tente daqui a pouco.", "%s can't right now. Try again soon.", true },
	hasParty = { "%s já tem um grupo.", "%s already has a party.", true },
	notLeader = { "Só o líder do grupo pode fazer isso.", "Only the party leader can do that.", true },
	full = { "O grupo está cheio: são 4 no máximo.", "The party is full: 4 at most.", true },
	removed = { "%s tirou você do grupo.", "%s removed you from the party.", true },
	declined = { "%s disse não desta vez.", "%s said no this time.", true },
	joined = { "%s entrou no grupo!", "%s joined the party!" },
	welcome = { "Você entrou no grupo de %s!", "You joined %s's party!" }, -- o servidor manda "joined"; o HubController troca para quem acabou de entrar
	left = { "%s deixou o grupo.", "%s left the party." },
	expired = { "O convite para %s expirou.", "The invite to %s expired.", true },
	off = { "Os grupos estão em manutenção.", "Parties are under maintenance.", true },
} :: { [string]: { any } }
N.Code = {
	none = { "Esse código não existe. Confira as letras.", "That code doesn't exist. Check the letters." },
	used = { "Você já usou esse código.", "You already used that code." },
	late = { "Esse código já venceu.", "That code has expired." },
	off = { "Códigos em manutenção. Tente mais tarde.", "Codes are under maintenance. Try later." },
} :: { [string]: { any } }

N.Name = {
	short = { "Use de 2 a 16 letras.", "Use 2 to 16 letters." },
	filter = { "Esse nome não pode. Tente outro.", "That name isn't allowed. Try another." },
	later = { "Espere um minuto e tente de novo.", "Wait a minute and try again." },
} :: { [string]: { any } }
function N.name(why: string?): string local n = N.Name[why or "later"] or N.Name.later return L(n[1], n[2]) end

function N.trainer(key: string, extra: any, slot: any): Say?
	local n = N.Trainer[key]
	if not n then return nil end
	local text = L(n[1], n[2])
	if key == "cooked" then
		local double = slot ~= nil and table.find(slot.trainer.talents, "banquete") ~= nil
		text = text:format(B.Economy.MealMinutes * (if double then 2 else 1) * (if slot then Works.mealMult(slot) else 1))
	elseif key == "nomat" and slot and Works.oilCost(slot) ~= B.Materials.OilCost then text = L(("Faltam materiais. São %d do mesmo elemento."):format(Works.oilCost(slot)), ("Not enough materials. It takes %d of one element."):format(Works.oilCost(slot)))
	elseif key == "oilmade" and slot and Works.oilFights(slot, 3) ~= 3 then text = L(("Óleo pronto! Sua Mira ganhou um elemento por %d lutas."):format(Works.oilFights(slot, 3)), ("Oil ready! Your Aim has an element for %d fights."):format(Works.oilFights(slot, 3)))
	elseif key == "feast" then text = text:format(B.Feast.Minutes)
	elseif key == "goal" then text = text:format(if type(extra) == "number" then extra else 0)
	elseif key == "pouchsaved" and type(extra) == "table" then
		-- "Bolsa guardada: 3 Fogo, 2 Água."
		local parts = {}
		for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth" } do if (extra[el] or 0) > 0 then table.insert(parts, ("%d %s"):format(extra[el], Text.get(el))) end end
		if #parts > 0 then text = L("Bolsa guardada: ", "Pouch stored: ") .. table.concat(parts, ", ") .. "." end
	end
	return { text = text, bad = n[3] == true, secs = if #text > 60 then 3.4 else 2.4 }
end
function N.party(key: string, name: string?): Say?
	local n = N.Party[key]
	if not n then return nil end
	-- troca simples: "%" no nome de alguém não pode derrubar o aviso
	local text = (L(n[1], n[2]):gsub("%%s", function() return name or L("Essa pessoa", "That player") end))
	return { text = text, bad = n[3] == true, secs = 2.6 }
end
function N.code(d: any): (string, boolean)
	if d.ok then
		local it = d.cosmetic and Cosmetics.Items[d.cosmetic]
		local got = {}
		if (d.seals or 0) > 0 then table.insert(got, L(("%d Selos"):format(d.seals), ("%d Seals"):format(d.seals))) end
		if it then table.insert(got, Text.pick(it.name)) end
		return L("Funcionou! ", "It worked! ") .. (if #got > 0 then L("Você ganhou: ", "You got: ") .. table.concat(got, L(" e ", " and ")) .. "." else L("Presente recebido.", "Gift received.")), true
	end
	local n = N.Code[d.why or "none"] or N.Code.none
	return L(n[1], n[2]), false
end
return N
