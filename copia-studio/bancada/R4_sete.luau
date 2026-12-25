--!nocheck
-- Revisão R4: os primeiros 7 minutos de quem nunca jogou, do filme ao primeiro contrato, no relógio simulado.
-- O robô lê a 2,2 palavras por segundo (criança de 10 anos), pensa 0,8 s antes de tocar e erra 1 defesa em 3. Imprime cada etapa e os textos novos.
-- uso: lune run R4_sete [en] [quieto] [pula]
local process = require("@lune/process")
local A = require("./D_apoio")
local V3 = require("@lune/roblox").Vector3
local W = A.W
local en, quiet, skip = false, false, false
for _, x in process.args do if x == "en" then en = true elseif x == "quieto" then quiet = true elseif x == "pula" then skip = true end end
math.randomseed(7)
local d = A.new({ intro = true, players = { { level = 1, deck = { "brasinha" }, tutorialDone = false, locale = if en then "en-us" else "pt-br" } } })
local me = d.me
me.slot.trainer.past = "" me.slot.firstCaptureDone = false
if en then me.account.settings.language = "en" end
d.G.Data.push(me)
local seen, words, taps, marks = {}, 0, 0, {}
local function visible(g, o) local q = o while q and q ~= g do if q.Visible == false or q.Name == "Leaving" then return false end q = q.Parent end return g.Enabled end
local IGNORE = { WorldHud = true }
local function read()
	local n = 0
	for _, g in d.pg:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then for _, l in g:GetDescendants() do
		if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and l.Text ~= "" and (l.TextTransparency or 0) < 0.9 and visible(g, l) then
			local key = l.Text:gsub("%d+", "0")
			if not seen[key] then
				seen[key] = true
				local c = 0 for w in l.Text:gmatch("%S+") do if w:find("%a") then c += 1 end end
				if c > 0 then n += c if not quiet then print(("   %6.1f s  [%s] %s"):format(W.clock, g.Name, (l.Text:gsub("\n", " / ")))) end end
			end
		end
	end end end
	words += n
	return n
end
local function run(s, fn) W.run(fn or function() return false end, s) end
local idle, idleFrom = 0, nil
-- lê o que há de novo e pensa
local function think() local n = read() run(0.8 + n / 2.2) end
local function mark(name) table.insert(marks, { name, W.clock, words, taps }) print(("== %6.1f s  %-34s palavras %d, toques %d"):format(W.clock, name, words, taps)) end
local function tap(b) taps += 1 d.click(b) end
local function findNew(pats) for _, p in pats do local b = d.findBtn(p) if b then return b end end end
mark("carregou")
run(20, function() read() return d.pg:FindFirstChild("Intro") ~= nil and d.lp:GetAttribute("Ready") end) mark("cortina abre")
if skip then
	run(2) tap(d.findBtn(if en then "^Skip" else "^Pular")) run(1) think() tap(d.findBtn(if en then "^Learn" else "^Aprender"))
end
run(60, function() read() return me:GetAttribute("InBattle") ~= nil end) mark("luta começou")
local C = d.mod.CombatController
local first = {}
local function once(k, name) if not first[k] then first[k] = true mark(name) end end
local t0, defs, last = W.clock, 0, nil
local modeAt, prev, waits = W.clock, "", {}
while me:GetAttribute("InBattle") ~= nil and W.clock - t0 < 400 do
	local p = C.peek()
	if p.mode ~= prev then waits[prev] = (waits[prev] or 0) + W.clock - modeAt prev, modeAt = p.mode, W.clock end
	local s = p.state
	if p.mode == "player" and s and not s.you.mainDone then
		think()
		p = C.peek() s = p.state
		if p.mode == "player" and s and not s.you.mainDone then
			local coach = d.pg:FindFirstChild("Coach")
			local text = "" if coach then for _, l in coach:GetDescendants() do if l.ClassName == "TextLabel" and l.Parent.Visible then text = l.Text end end end
			taps += 1
			if p.menu == "cards" then d.press("Slot1") once("tec", "1ª técnica escolhida")
			elseif text:find("Selo") or text:find("Seal") then d.press("Seal") once("selo", "usou o Selo")
			elseif text:find("técnica") or text:find("technique") then d.press("Cards")
			else d.press("Attack") once("atq", "1º ataque") end
			run(0.5)
		end
	elseif p.mode == "qte" then once("qte", "1ª barra de tempo") read() run(1.1) taps += 1 d.press("Confirm") run(0.3)
	elseif p.mode == "defense" and p.defense and p.defense ~= last then
		last = p.defense defs += 1
		once("def", "1ª defesa")
		local dd = p.defense
		local dodge = s.wave == 1
		if not dodge then once("wave2", "2º inimigo: Parry") end
		for i, h in dd.hits do
			local miss = defs % 3 == 1 and i == 1
			run(20, function() read() return (os and W.clock - dd.start) * 1000 >= h.ImpactMs - (if miss then 700 else 30) end)
			if C.peek().mode ~= "defense" then break end
			taps += 1 d.press(if dodge then "Dodge" else "Parry")
			if not miss then once(dodge and "esq" or "par", if dodge then "1ª Esquiva certa" else "1º Parry certo") end
			run(0.1)
		end
	else read() run(0.1) end
end
mark("luta acabou") for k, v in waits do print(("      modo %-10s %5.1f s"):format(tostring(k), v)) end
local function go(pats, name, secs) run(secs or 40, function() read() return findNew(pats) ~= nil end) local b = findNew(pats) if not b then print("NAO ACHEI " .. pats[1]) local t = {} for _, x in d.buttons() do table.insert(t, d.textOf(x)) end print("  botoes: " .. table.concat(t, " | ")) return end think() b = findNew(pats) if b then tap(b) end mark(name) end
local PT = not en
go({ if PT then "^Continuar" else "^Continue" }, "fechou a carta nova")
run(3, function() read() return findNew({ if PT then "^Continuar" else "^Continue" }) ~= nil end) if findNew({ if PT then "^Continuar" else "^Continue" }) then go({ if PT then "^Continuar" else "^Continue" }, "fechou o resultado") end
go({ if PT then "^Pronto" else "^Done" }, "nome e visual")
go({ if PT then "^Caçador" else "^Hunter" }, "passado")
run(6, function() read() return me:GetAttribute("Dialog") == nil end)
mark("livre no mapa")
think()
local spot for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "mara" then spot = p end end
local from = d.root(me).CFrame.Position
local dist = (spot.Position - from).Magnitude
for k = 1, 20 do local at = from:Lerp(spot.Position + V3.new(3, 2, 0), k / 20) d.go(me, at) run(dist / 16 / 20) read() end
taps += 1
mark(("chegou na Mara (%d passos)"):format(dist))
d.trigger(spot:FindFirstChildOfClass("ProximityPrompt"))
go({ if PT then "^Vou ouvir essa voz" else "^I.ll listen to that voice" }, "aceitou o 1º contrato")
run(5) read()
for _, e in A.errors(d) do print("ERRO " .. e) end
print(("total: %.0f s, %d palavras, %d toques"):format(W.clock, words, taps))
