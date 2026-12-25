--!nocheck
-- Obra D: monta um aparelho com as telas de verdade (sprites, ícones e fonte inclusive) e um servidor que responde às mensagens novas do contrato.
local X = require("./telas")
local Tela = require("./D_tela")
local fs = require("@lune/fs")
local K, W, L = X.K, X.W, X.L
local A = { X = X, Tela = Tela, W = W, K = K }
K.services = { TextService = Tela.TextService }
A.Real = { "Controllers/DataController", "Controllers/WorldCamera", "Lib/CardReveal", "Lib/SpriteAnimator", "Lib/Icons", "Lib/Pixel", "Lib/Logo" }

-- o que a obra C responde, segundo a seção 4 do contrato. calls = pedidos que chegaram; mute[nome] = servidor que não responde
function A.server(G, D, srv)
	local h = G.handlers
	A.calls, A.mute = {}, {}
	local Rules = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Logic.DailyRules)
	local Schema = G.Schema
	local function on(name, fn) h[name] = function(pl, data) table.insert(A.calls, { n = name, d = data }) if A.mute[name] then return end fn(pl, data) end end
	A.on = on
	local function say(pl, key, extra) pl.hear("TrainerNotice", { key = key, extra = extra }) end
	A.say = say
	on("MarkSeen", function(pl, d) pl.slot.novelty[d.key] = true D.push(pl) end)
	on("TrackSpecies", function(pl, d) pl.slot.album.tracked = d.id or nil say(pl, if d.id then "tracked" else "untracked") D.push(pl) end)
	on("SetName", function(pl, d) if #d.name < 2 then return pl.hear("NameResult", { ok = false, why = "short" }) end if d.name:find("feio") then return pl.hear("NameResult", { ok = false, why = "filter" }) end pl.slot.name = d.name pl.hear("NameResult", { ok = true, name = d.name }) D.push(pl) end)
	on("RedeemCode", function(pl, d) if d.code == "ECO" then pl.hear("CodeResult", { ok = true, seals = 5 }) else pl.hear("CodeResult", { ok = false, why = "none" }) end end)
	on("SetLook", function(pl, d) for k, v in d do pl.slot.look[k] = v or nil end say(pl, "titleset") D.push(pl) end)
	on("Emote", function(pl, d) pl.n = (pl.n or 0) + 1 pl:SetAttribute("Emote", d.id .. ":" .. pl.n) end)
	on("MakeOil", function(pl, d) local m = pl.slot.materials if (m[d.element] or 0) < 3 then return say(pl, "nomat") end m[d.element] -= 3 pl.slot.campfire.oils = { [d.element] = 3 } say(pl, "oilmade") D.push(pl) end)
	on("SetRelicPassive", function(pl, d) local c = pl.slot.cards[d.uuid] c.relic = d.relic or nil say(pl, "relicset") D.push(pl) end)
	on("HubClosed", function() end)
	on("RequestSelectSlot", function(pl, d)
		local a = pl.account
		if d.create and not a.slots[d.id] then local s = Schema.newSlot(d.id, "Treinador", 0) local c = D.newCard("brasinha", { sync = 75 }) s.cards[c.uuid] = c s.deck = { c.uuid } s.vanguard = c.uuid a.slots[d.id] = s end
		if not a.slots[d.id] then return pl.hear("SlotResult", { ok = false, why = "missing", id = d.id }) end
		pl.slot = a.slots[d.id]
		pl.hear("SlotResult", { ok = true, id = d.id, fresh = not pl.slot.tutorialDone }) D.push(pl)
	end)
	local cook = h.Cook
	on("Cook", function(pl, d) if d.id == "feast" then pl.slot.campfire.feastUntil = os.time() + 3600 pl.slot.campfire.feastDay = os.time() // 86400 say(pl, "feast") D.push(pl) elseif cook then cook(pl, d) end end)
	on("PartyRemove", function(pl) pl.hear("PartyNotice", { key = "removed", name = "Bia" }) end)
	on("DailyStart", function(pl, d)
		if type(d) == "table" and d.info then
			local t = Rules.today(20812)
			local n = "Ventania"
			pl.hear("DailyInfo", A.daily or { bossId = "boss1", boss = { pt = "Forjão Ancestral", en = "Ancient Forgehorn" }, species = "forjao", level = t.level, rule = { id = t.rule.id, name = t.rule.name, desc = t.rule.desc }, claimed = false, best = 9, size = 1, board = { { name = "Lia", turns = 7 }, { name = "Davi", turns = 8 }, { name = n, turns = 9 }, { name = "MariaClara2015", turns = 11 }, { name = "Theo", turns = 12 } }, boardAll = true, prize = { gold = 300, seals = 3 }, endsIn = 19400 })
		else A.started = true end
	end)
end
-- d = aparelho. o: { players, w, h, touch, intro = true para começar na abertura }
function A.new(o)
	o = o or {}
	o.players = o.players or { { level = 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" } }
	o.w, o.h, o.touch = o.w or 667, o.h or 375, if o.touch == nil then true else o.touch
	o.noIntro = not o.intro
	o.real = A.Real
	local d = X.new(o)
	-- depois dos plugins: as respostas novas entram no lugar das antigas
	A.server(d.G, d.G.Data)
	if o.more then o.more(d.G, d.G.Data) end
	d.me = d.all[1]
	return d
end
function A.wait(secs) W.run(function() return false end, secs) end
-- grava a página; quem fotografa é o navegador (ver D_foto.sh)
function A.save(d, path, back) fs.writeFile(path, Tela.html(d, back)) end
function A.tap(d, pat) local b = d.findBtn(pat) if not b then local t = {} for _, x in d.buttons() do table.insert(t, d.textOf(x)) end error("não achei o botão " .. pat .. " entre: " .. table.concat(t, " | ")) end d.click(b) return b end
function A.errors(d) local out = {} for _, e in K.errors do table.insert(out, tostring(e.err) .. "\n" .. tostring(e.tb)) end for _, w in d.warns do table.insert(out, "warn: " .. w) end return out end
return A
