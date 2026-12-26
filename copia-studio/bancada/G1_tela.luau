--!nocheck
-- Obra G1: a vila de cada pessoa nas telas de verdade: casas cinza, a cerimônia de acender, os moradores que voltam, o painel e o Pavio.
-- uso: lune run G1_tela
local X = require("./telas")
local W, V3, K = X.W, require("@lune/roblox").Vector3, X.K
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function run(s) W.run(function() return false end, s) end

local d = X.new({ noIntro = true, players = { { level = 4, deck = { "brasinha" }, past = "cacador" } } })
local me = d.all[1]
local slot = me.slot
local function push() d.G.Data.push(me) end
local J = d.req(d.RS.Shared.Configs.Journey)
local Lume, Hud = d.req(d.top.Controllers.LumeController), d.req(d.top.Controllers.WorldHud)
local C3 = require("@lune/roblox").Color3
-- a vila de mentira: três casas com uma parede e uma janela, os braços, o vidro e o botão
local RED = C3.fromRGB(200, 60, 50)
local houses, arms = {}, {}
local function part(parent, name, pos, color) local p = K.inst("Part") p.Name = name p.Position = pos p.Color = color or RED p.Size = V3.new(2, 2, 2) p.Parent = parent return p end
for n, h in J.Houses do
	local m = K.inst("Model") m.Name = "House" m:SetAttribute("Flame", n)
	local wall, glass = part(m, "Part", h.pos + V3.new(0, 4, 0)), part(m, "Glass", h.pos + V3.new(0, 5, 0), C3.fromRGB(255, 220, 150))
	d.CS:AddTag(glass, "NightLight")
	m.Parent = d.ws d.CS:AddTag(m, "House")
	local tag = K.inst("TextLabel") tag.Text = "?" tag:SetAttribute("Flame", n) tag.Parent = wall d.CS:AddTag(tag, "HousePlate")
	houses[n] = { m = m, wall = wall, glass = glass, tag = tag }
	local cup = part(d.ws, "Arm" .. n, J.Pos + V3.new(n * 3 - 6, 9, 3)) cup:SetAttribute("Flame", n) d.CS:AddTag(cup, "LumeArm")
	arms[n] = cup
end
local varal = K.inst("Model") varal:SetAttribute("Flame", 3) local flag = part(varal, "Flag", V3.new(3, 12, 3)) varal.Parent = d.ws d.CS:AddTag(varal, "LumeGray")
local pane = part(d.ws, "LumeGlass", J.Pos + V3.new(0, 14, 0)) d.CS:AddTag(pane, "LumeGlass")
run(3)
d.go(me, V3.new(0, 3, 30)) run(4)
local function folk() local n = 0 local f = d.ws:FindFirstChild("LumeFolk") if f then for _ in f:GetChildren() do n += 1 end end return n end
local function isRed(n) local c = houses[n].wall.Color return math.abs(c.R - RED.R) < 0.02 and math.abs(c.G - RED.G) < 0.02 end
check("a tela sabe que nada esta aceso", Lume.stage() == 0, Lume.stage())
for n = 1, 3 do
	check("casa " .. n .. " cinza", not isRed(n), houses[n].wall.Color)
	check("placa " .. n .. " sem nome", houses[n].tag.Text == "?", houses[n].tag.Text)
	check("janela " .. n .. " nao acende", houses[n].glass:GetAttribute("Forgot") == true)
	check("braco " .. n .. " apagado", arms[n]:FindFirstChild("PixelFlame") == nil)
end
local function flagRed() return math.abs(flag.Color.R - RED.R) < 0.02 and math.abs(flag.Color.G - RED.G) < 0.02 end
check("varal cinza", not flagRed(), flag.Color)
check("ninguem voltou ainda", folk() == 0, folk())
-- o Pavio
local pavio = d.ws:FindFirstChild("Pavio")
check("Pavio existe e aparece", pavio ~= nil and pavio:FindFirstChild("PavioFace") ~= nil and pavio.PavioFace.Enabled == true)
run(3)
local function root() return me.Character.HumanoidRootPart.Position end
check("Pavio anda perto da pessoa", pavio and (pavio.Position - root()).Magnitude < 9, pavio and (pavio.Position - root()).Magnitude)
-- o painel
local function find(o, name, out) out = out or {} for _, c in o:GetChildren() do if c.ClassName == name then table.insert(out, c) end find(c, name, out) end return out end
local function said(txt) for _, l in find(d.gui and d.gui() or d.pg or me.PlayerGui, "TextLabel") do if type(l.Text) == "string" and l.Text:find(txt, 1, true) then return true end end return false end
check("o painel diz o capitulo", said("CAPÍTULO 1"))
-- venceu o Chefe 1: a chama na mao
slot.stats.bossWins.boss1 = 1 push() run(2)
local t, _, at = Hud.goal(slot, root())
check("o objetivo vira levar a chama", t == "Leve a chama para casa" and at == J.Pos, t)
check("a vila ainda nao mudou", not isRed(1) and folk() == 0)
-- o botao fica preso na propria pessoa: um morador que passa nao fica mais perto do que isso
local function ask() local r = me.Character.HumanoidRootPart for _, c in r:GetChildren() do if c.ClassName == "ProximityPrompt" and c:GetAttribute("Pt") == "Acender" then return c end end return nil end
check("longe do Lume nao ha botao", ask() == nil)
d.go(me, J.Pos + V3.new(3, 3, 10)) run(1)
check("perto do Lume, o botao esta na pessoa e aparece na coluna", ask() ~= nil and ask():GetAttribute("SubPt") == J.Flames[1].name.pt and ask():GetAttribute("At") ~= nil)
d.go(me, V3.new(0, 3, 40)) run(1)
check("foi embora, o botao some", ask() == nil)
d.go(me, J.Pos + V3.new(3, 3, 10)) run(1)
-- um balao aberto some quando a cena comeca
local Balloon = d.req(d.top.Lib.Balloon)
Balloon.say(flag, "oi") run(0.3)
check("o balao abre", Balloon.busy(flag))
-- acende
slot.lume = 1 push() run(0.3) me.hear("LumeLit", { flame = 1 })
run(1)
check("cena na tela, balao fora", me:GetAttribute("Dialog") == true and not Balloon.busy(flag), me:GetAttribute("Dialog"))
run(39)
local function lit(n) local k = 0 for _, c in arms[n]:GetChildren() do if c.ClassName == "PointLight" then k += 1 end end return k end -- a chama em pixel tem prova propria (R2_streaming)
check("braco 1 aceso uma vez so, os outros nao", lit(1) == 1 and lit(2) == 0 and lit(3) == 0, lit(1) .. " " .. lit(2))
check("sem chama na mao, sem botao", ask() == nil)
check("a cena acabou e devolveu a tela", me:GetAttribute("Dialog") == nil)
check("a casa 1 tem a cor de antes", isRed(1), houses[1].wall.Color)
check("a janela 1 volta a acender", houses[1].glass:GetAttribute("Forgot") == nil)
check("a placa diz de quem e a casa", houses[1].tag.Text == J.Houses[1].name.pt and houses[2].tag.Text == "?", houses[1].tag.Text)
check("as outras casas seguem cinza", not isRed(2) and not isRed(3))
check("Dona Cida e Seu Bento voltaram", folk() == 2, folk())
check("capitulo 2 no painel", said("CAPÍTULO 2"))
-- sem a cena (perdida na rede), a vila muda sozinha
slot.stats.bossWins.boss2 = 1 slot.lume = 2 push() run(8)
check("sem noticia da cena, a vila muda assim mesmo", Lume.stage() == 2 and isRed(2) and folk() == 5, Lume.stage() .. " " .. folk())
-- o final
slot.stats.bossWins.boss3 = 1 push() run(1)
slot.lume = 3 push() run(0.3) me.hear("LumeLit", { flame = 3 })
run(75)
check("tres chamas: tudo de volta", Lume.stage() == 3 and isRed(3) and folk() == 8 and lit(3) == 1, Lume.stage() .. " " .. folk())
check("o varal voltou a ter cor", flagRed(), flag.Color)
check("todas as placas com nome", houses[2].tag.Text == J.Houses[2].name.pt and houses[3].tag.Text == J.Houses[3].name.pt)
-- o cartao do fim: os numeros da pessoa, e fecha
check("o cartao do fim aparece com a conta de lutas", said("lutas vencidas") and said("O Lume aceso") and me:GetAttribute("Cinema") == true)
local go = d.findBtn("Ficar mais um pouco")
check("tem botao para voltar ao jogo", go ~= nil and go.Size.Y.Offset >= 44)
if go then d.click(go) end
run(2)
check("fecha e devolve a tela", me:GetAttribute("Cinema") == nil and not said("lutas vencidas"), me:GetAttribute("Cinema"))
-- sair e voltar para perto: a peca nasce de novo sem cor e o nome certo entra sozinho
local again = K.inst("TextLabel") again.Text = "?" again:SetAttribute("Flame", 1) again.Parent = d.ws d.CS:AddTag(again, "HousePlate") run(0.5)
check("placa que volta a carregar ja vem com o nome", again.Text == J.Houses[1].name.pt, again.Text)
check("o lampiao acende", pane.Material == K.Enum.Material.Neon, pane.Material)
if #K.errors > 0 then bad += 1 for i = 1, math.min(6, #K.errors) do local e = K.errors[i] local s = if type(e) == "table" then "" else tostring(e) if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end end print("erro: " .. s:sub(1, 330)) end end
print(("G1_tela: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
