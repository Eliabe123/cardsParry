--!strict
-- As contas das Provas do Bento: qual está aberta, o time emprestado (um save de mentira: nada do que a luta escreve nele fica) e as estrelas. Sem efeitos.
-- slot.trials = { [prova] = 0..3 }. Usado pelo TrialService, pela luta (CombatService, spec.loan) e pela tela.
local C = require(script.Parent.Parent.Configs.Trials)
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local R = {}

function R.stars(slot: any, id: string): number
	local t = if type(slot) == "table" then slot.trials else nil
	local n = if type(t) == "table" then t[id] else nil
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, 3) else 0
end
function R.total(slot: any): number
	local n = 0
	for _, q in C.List do n += R.stars(slot, q.id) end
	return n
end
-- aberta = dentro das M.Open seguintes à mais alta já vencida
function R.open(slot: any, id: string): (boolean, { pt: string, en: string }?)
	local q = C.ById[id]
	if not q or type(slot) ~= "table" then return false, C.Text.locked end
	if not slot.tutorialDone then return false, C.Text.lockedTutorial end
	if slot.trainer.level < C.MinLevel then return false, { pt = C.Text.lockedLevel.pt:format(C.MinLevel), en = C.Text.lockedLevel.en:format(C.MinLevel) } end
	local top = 0
	for _, o in C.List do if R.stars(slot, o.id) > 0 then top = o.n end end
	if q.n > top + C.Open then return false, C.Text.locked end
	return true, nil
end

-- o time emprestado, com a forma que a luta lê de um save
function R.loan(q: any, flask: number?): any
	local cards, deck = {}, {}
	for i, sp in q.team do
		local uuid = "emprestada" .. i
		cards[uuid] = { uuid = uuid, species = sp, sync = B.SyncRate.StarterCard, affinity = 0, fusion = 0, shiny = false, xp = 0, focusPoints = 0, focusNodes = {}, origin = "bento", paidOrigin = false, obtainedAt = 0 }
		deck[i] = uuid
	end
	return {
		trainer = { level = q.level, xp = 0, talents = {}, talentRolls = {}, talentOffers = {}, weapon = "crossbow", weaponLevels = {}, relics = {}, relicUse = {}, appearance = {} },
		gold = 0, seals = 0, materials = {}, cards = cards, deck = deck, vanguard = deck[1], album = { seen = {}, weakness = {}, captured = {} },
		campfire = { flask = flask or B.Combat.FlaskCharges, oils = if q.oil then { [q.oil] = 99 } else {} }, keep = { have = {} }, firstCaptureDone = true, tutorialDone = true,
		stats = { wins = 1e6, streak = 0, bossWins = {}, bossLosses = {}, parries = 0 }, flags = { usedFlask = true },
	}
end

-- c = { won, turns, parries, hits, fallen, basic, flask, swap, domain, sameElement, breaks, reactions }. Devolve as estrelas e as três condições
function R.grade(q: any, c: any): (number, { boolean })
	local k, n = q.extra.kind, q.extra.n
	local function num(key: string): number return tonumber(c[key]) or 0 end
	local ok = if k == "noFlask" then num("flask") == 0
		elseif k == "parries" then num("parries") >= n
		elseif k == "breaks" then num("breaks") >= n
		elseif k == "swaps" then num("swap") >= n
		elseif k == "noFall" then num("fallen") == 0
		elseif k == "reactions" then num("reactions") >= n
		elseif k == "domain" then num("domain") >= n
		elseif k == "maxHits" then num("hits") <= n
		elseif k == "noHeal" then num("hits") == 0
		elseif k == "noBasic" then num("basic") == 0
		elseif k == "noElement" then num("sameElement") == 0
		else false
	local won = c.won == true
	local list = { won, won and num("turns") <= q.turns, won and ok }
	local stars = 0
	for _, v in list do if v then stars += 1 end end
	return stars, list
end
-- o texto da condição extra
function R.extra(q: any): { pt: string, en: string }
	local k, n = q.extra.kind, q.extra.n
	local x = C.Extra[if k == "maxHits" and n == 0 then "noHit" else k]
	return if string.find(x.pt, "%d", 1, true) then { pt = x.pt:format(n), en = x.en:format(n) } else x
end
return R
