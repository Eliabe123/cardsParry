--!nocheck
-- Obra G5 (Vila): fotografa o Poço em cima do mapa de verdade (G3_vista), a queda e o cartão do fim. Só grava as páginas; quem tira a foto é G5_vila_foto.sh.
-- uso: G5_vila_foto <pasta de saída> [cena]
local out, only = require("@lune/process").args[1], require("@lune/process").args[2]
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFlame") table.insert(A.Real, "Controllers/HD2D")
local d
A.K.onNew(function(o) local under = o.IsDescendantOf rawset(o, "IsDescendantOf", function(q, a) if type(a) == "table" and rawget(a, "GetService") then return d == nil or under(q, d.ws) or under(q, d.pg) end return under(q, a) end) end)
local V = require("./G3_vista")
local X, W = A.X, A.W
local V3, CF = require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
local function run(s) W.run(function() return false end, s) end
local map
local PLACA, POCO = { V3.new(12.5, 5, 1), V3.new(2, 7, 20) }, { V3.new(9, 5, 3), V3.new(2, 9, 21) }
local ROWS = { { name = "Bia", n = 22 }, { name = "Lia", n = 14 }, { name = "Zeca da Silva", n = 9 }, { name = "MuitoCompridoEsseNome", n = 6 }, { name = "Tom", n = 3 } }
local scenes = {
	{ "dorme", 0, POCO, 3.3 }, { "aberto", 1, POCO, 2 }, { "noite", 3, { V3.new(9, 6, 3), V3.new(6, 16, 44) }, 2, night = true },
	{ "perto", 1, { V3.new(15.8, 4.8, 0), V3.new(0, 1, 9) }, 1, rows = ROWS, mine = { n = 14, place = 2 } }, { "placa", 1, PLACA, 1, rows = ROWS, mine = { n = 14, place = 2 } }, { "vazia", 1, PLACA, 1, rows = {}, mine = { n = 0 }, en = true },
	{ "balde", 1, POCO, 1.9, back = "rope" }, { "jato", 1, POCO, 1.75, back = "fell" }, { "sentada", 1, POCO, 2.9, back = "fell" }, { "saco", 1, POCO, 2.4, refund = true },
	{ "pulo", 1, POCO, 0.45, jump = true }, { "queda1", 1, nil, 0.95, jump = true }, { "queda2", 1, nil, 1.45, jump = true, two = true }, { "agua", 1, nil, 2.4, jump = true },
	{ "fim", 3, nil, 5, card = true }, { "fim_en13", 3, nil, 5, card = true, en = true, big = true },
}
for _, s in scenes do
	if only and only ~= s[1] then continue end
	math.randomseed(3)
	d = A.new({ players = { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, { level = 9 } }, w = if s[3] then 900 else 666, h = if s[3] then 500 else 374, touch = true })
	local me = d.me
	for _, k in { "Creatures", "Road", "Happenings", "Wanted", "Steps" } do X.flags.set(k, false) end
	X.flags.set("Well", true)
	local slot = me.slot
	slot.tutorialDone, slot.stats.bossWins, slot.lume, slot.well = true, {}, s[2], { best = 14 }
	for b = 1, s[2] do slot.stats.bossWins["boss" .. b] = 1 end
	if s.en then me.account.settings.language = "en" end if s.big then me.account.settings.textScale = 1.3 end
	d.go(me, V3.new(11, 3, 11)) d.go(d.all[2], V3.new(60, 3, 60))
	local board = W.Instance.new("Part") board.Name = "WellFace" board.Size = V3.new(6.4, 5.9, 0.06) board.Color = require("@lune/roblox").Color3.fromRGB(66, 44, 38) board.CFrame = CF.new(15.9, 0, -0.6) * CF.Angles(0, math.rad(-7), 0) * CF.new(0, 4.5, 0.25) board.Position = board.CFrame.Position board.Parent = d.ws
	d.CS:AddTag(board, "WellBoard")
	d.RS:SetAttribute("Clock", if s.night then 21 else 12)
	d.G.Data.push(me)
	if s[3] then d.cam.CFrame = CF.lookAt(s[3][1] + s[3][2], s[3][1]) end
	run(1.6)
	if s.rows then me.hear("Well", { s = "board", rows = s.rows, mine = s.mine, here = s.en == true }) d.all[2]:SetAttribute("InWell", 9) end
	local WW = d.mod.WellWorld
	if s.back then WW.back(s.back, { n = 9 }) end
	if s.refund then me.hear("Well", { s = "refund", paid = 340 }) end
	if s.jump then me.hear("Well", { s = "jump", who = if s.two then { me.UserId, d.all[2].UserId } else { me.UserId }, leader = me.UserId }) end
	if s.card then A.K.spawn(function() d.req(d.top.Lib.EndCard).show(slot) end) end
	run(s[4])
	local file = out .. "/G5_" .. s[1] .. ".html"
	A.Tela.layout(d)
	if s[3] then
		map = map or V.map(11, 2, 48)
		local function sync(o) for _, c in o:GetChildren() do if c.ClassName == "Part" and c.CFrame and c.Name ~= "HumanoidRootPart" then c.Position = c.CFrame.Position end sync(c) end end
		sync(d.ws:FindFirstChild("WellWorld"))
		V.save(d, file, map, { eye = s[3][1] + s[3][2], at = s[3][1], night = s.night })
	else A.save(d, file, "#223") end
	for _, e in A.errors(d) do print("ERRO", s[1], e:sub(1, 400)) end table.clear(A.K.errors)
	print("feita", s[1])
end
