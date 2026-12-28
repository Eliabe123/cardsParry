--!strict
-- A vila que lembra de você (só nesta tela): a cada patente (slot.renown.rank) aparece uma coisa nova com o seu nome, e os moradores
-- comentam. A estátua também vem quando as 8 obras ficam prontas. Quem chama é Controllers/WorksController (M.sync e M.tick).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent
local UI = require(Lib.UI)
local Balloon = require(Lib.Balloon)
local Animator = require(Lib.SpriteAnimator)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local W = require(RS.Shared.Configs.Works)
local R = require(RS.Shared.Logic.WorkRules)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local V = Vector3.new
local rgb = Color3.fromRGB
type T2 = { pt: string, en: string }

M.Spots = { chalk = V(5, 0, 15), paper = V(-17, 0, 5), banner = V(8, 0, 13), mug = V(-3.5, 0, 22), song = V(4, 0, 44) }
local function t(pt: string, en: string): T2 return { pt = pt, en = en } end
-- o que aparece e o que se diz em cada patente
M.Chalk = t("%s esteve aqui (e lembrou)", "%s was here (and remembered)")
M.Paper = t("PROCURA-SE: quem anda lembrando das coisas. Recompensa: um abraço.", "WANTED: whoever keeps remembering things. Reward: a hug.")
M.Mug = t("Dona Cida: O seu chá é este. Ninguém encosta.", "Old Cida: That one's your tea. Nobody touches it.")
M.Song = t("Lia: Lá vem quem lembra, lá vem, lá vai...", "Lia: Here comes the rememberer, here, then gone...")
M.Lanterns = t("Seu Bento: Anotei você passando. Desta vez com orgulho.", "Old Bento: Logged you walking by. With pride, this time.")
-- duas frases por patente, ditas pelos moradores que estiverem por perto: { quem, frase }
M.Lines = {
	[2] = { { "mara", t("Ouvi dizer que você lembra das coisas. Lembra de mim?", "Heard you remember things. Remember me?") }, { "tito", t("Rabisquei seu nome no chão. Foi com carinho. E giz.", "I scribbled your name on the floor. With love. And chalk.") } },
	[3] = { { "brasa", t("Pregaram um cartaz seu. Não fui eu. Fui eu.", "Someone put up a poster of you. Wasn't me. It was me.") }, { "mara", t("Recompensa: um abraço. O meu cheira a peixe.", "Reward: a hug. Mine smells of fish.") } },
	[4] = { { "tito", t("Essa bandeira é da cor da sua carta! Eu que escolhi!", "That banner matches your card! I picked it!") }, { "brasa", t("Costurei a bandeira. Ficou torta. É o estilo.", "I sewed the banner. It's crooked. It's the style.") } },
	[5] = { { "mara", t("Sua caneca já tem lugar na fogueira. Sente.", "Your mug has a spot by the fire. Sit.") }, { "tito", t("Ninguém pode beber na sua caneca. Eu só cheirei.", "Nobody drinks from your mug. I only sniffed it.") } },
	[6] = { { "brasa", t("A música gruda. Já martelei no ritmo sem querer.", "That song sticks. I hammered along by accident.") }, { "tito", t("Fiz um segundo verso. Só rima você com você.", "I wrote a second verse. It only rhymes you with you.") } },
	[7] = { { "mara", t("Seis lampiões. Dá para pescar de noite pensando em você.", "Six lanterns. I can night-fish thinking of you.") }, { "brasa", t("Antes eu vendia para você. Agora eu conto que vendi.", "I used to sell to you. Now I brag that I did.") } },
	[8] = { { "tito", t("Sua estátua está mais alta que você. Só por fora.", "Your statue is taller than you. Only on the outside.") }, { "mara", t("Pus uma flor na estátua. Peixe não quis.", "I left a flower at the statue. Fish wouldn't do.") } },
}

local folder: Folder? = nil
local key = ""
local rank, statue = 0, false
local anims: { any } = {}
local spots: { [string]: BasePart } = {}
local said: { [string]: number } = {}
local nextSay = 0
local turn = 0

local function part(size: Vector3, pos: Vector3, color: Color3, name: string?): Part
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Material = Enum.Material.SmoothPlastic
	p.Size, p.Position, p.Color = size, pos, color
	if name then p.Name = name end
	p.Parent = folder
	return p
end
local function ghost(name: string, pos: Vector3): BasePart
	local p = part(V(1, 1, 1), pos, rgb(0, 0, 0), name)
	p.Transparency = 1
	spots[name] = p
	return p
end
local function write(p: BasePart, face: Enum.NormalId, text: string, color: Color3, back: Color3?)
	local g = Instance.new("SurfaceGui") g.Face = face g.PixelsPerStud = 40 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 90 g.LightInfluence = 0.3 g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(0.94, 0.9) l.Position = UDim2.fromScale(0.03, 0.05) l.BackgroundTransparency = if back then 0 else 1 l.BackgroundColor3 = back or color
	l.Text = text l.TextScaled = true l.TextWrapped = true l.Font = Enum.Font.GothamBold l.TextColor3 = color l.Parent = g
end
local function name(): string return lp.DisplayName end

local function frontCard(s: any): (string?, Color3)
	local c = s.vanguard and s.cards[s.vanguard]
	local sp = c and Cards.Species[c.species]
	return if c then c.species else nil, if sp then Cards.Elements[sp.element] else T.accent
end

-- pedestal de três degraus, a pessoa e a carta da frente em tom de pedra, e a placa
local function buildStatue(s: any)
	local at = W.Statue
	for i, q in { { 3.6, 0.6 }, { 2.8, 0.6 }, { 2.2, 0.7 } } do part(V(q[1], q[2], q[1]), at + V(0, (i - 1) * 0.6 + q[2] / 2, 0), if i == 3 then rgb(190, 186, 200) else rgb(146, 142, 158), "Pedestal") end
	local plaque = part(V(2.4, 0.9, 0.15), at + V(0, 0.95, 1.85), rgb(246, 200, 92), "Plaque")
	write(plaque, Enum.NormalId.Back, Text.pick(W.Plaque):format(name()), rgb(58, 36, 34))
	local function stone(dx: number, spec: any, size: number)
		local p = ghost("Statue" .. dx, at + V(dx, 1.9 + size / 2, 0))
		local bb, an = Animator.billboard(p, spec, size, 0.1)
		bb.Parent = p
		an:untrack()
		table.insert(anims, an)
		-- o sprite vira pedra clara: cada pedaço perde a cor e fica só a luz
		for _, f in an.holder:GetDescendants() do
			if f:IsA("Frame") then local c = f.BackgroundColor3 local g = 0.28 + 0.62 * (c.R * 0.3 + c.G * 0.59 + c.B * 0.11) f.BackgroundColor3 = Color3.new(g, g * 0.97, g * 0.92) end
		end
	end
	stone(-0.4, { kind = "trainer", appearance = s.trainer.appearance }, 4.2)
	local species = frontCard(s)
	if species then stone(1.2, { kind = "creature", species = species }, 2.4) end
end

local function rebuild(s: any)
	for _, an in anims do an:untrack() end
	table.clear(anims) table.clear(spots)
	if folder then folder:Destroy() folder = nil end
	if rank < 2 and not statue then return end
	local f = Instance.new("Folder") f.Name = "Fame" f.Parent = workspace
	folder = f
	if rank >= 2 then
		local p = part(V(7, 0.05, 2.6), M.Spots.chalk + V(0, 0.62, 0), rgb(120, 116, 128), "Chalk")
		p.Transparency = 1
		write(p, Enum.NormalId.Top, Text.pick(M.Chalk):format(name()), rgb(250, 250, 240))
	end
	if rank >= 3 then
		part(V(0.3, 2.4, 0.3), M.Spots.paper + V(0, 1.2, 0), rgb(84, 56, 48))
		local p = part(V(2.6, 2, 0.2), M.Spots.paper + V(0, 3, 0), rgb(246, 236, 212), "Paper")
		write(p, Enum.NormalId.Back, Text.pick(M.Paper), rgb(70, 40, 34))
	end
	if rank >= 4 then
		local _, tone = frontCard(s)
		part(V(0.35, 8, 0.35), M.Spots.banner + V(-1.2, 4, 0), rgb(84, 56, 48))
		part(V(2.4, 0.3, 0.3), M.Spots.banner + V(0, 7.8, 0), rgb(84, 56, 48))
		local p = part(V(2, 5, 0.15), M.Spots.banner + V(0, 5.1, 0), tone, "Banner")
		write(p, Enum.NormalId.Back, name(), rgb(255, 255, 255))
		part(V(0.8, 0.8, 0.18), M.Spots.banner + V(0, 4.2, 0.05), rgb(246, 200, 92))
	end
	if rank >= 5 then
		part(V(0.9, 0.9, 0.9), M.Spots.mug + V(0, 1.05, 0), rgb(206, 78, 70), "Mug")
		part(V(0.25, 0.55, 0.25), M.Spots.mug + V(0.6, 1.05, 0), rgb(206, 78, 70))
		local tag = part(V(2.2, 0.7, 0.15), M.Spots.mug + V(0, 0.55, 0.55), rgb(246, 236, 212), "MugTag")
		write(tag, Enum.NormalId.Back, name(), rgb(70, 40, 34))
		ghost("mug", M.Spots.mug + V(0, 1.6, 0))
	end
	if rank >= 6 then ghost("song", M.Spots.song + V(0, 4, 0)) end
	if rank >= 7 then
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + math.pi / 6
			local at = V(math.cos(a) * 6, 0, -5 + math.sin(a) * 6)
			part(V(0.3, 2.2, 0.3), at + V(0, 1.1, 0), rgb(74, 74, 92))
			local glow = part(V(0.8, 0.9, 0.8), at + V(0, 2.65, 0), rgb(255, 214, 130), "Lantern")
			glow.Material = Enum.Material.Neon
			part(V(1, 0.2, 1), at + V(0, 3.2, 0), rgb(74, 74, 92))
		end
		ghost("lanterns", V(0, 5, 1))
	end
	if statue then buildStatue(s) end
end

local function of(s: any): (number, boolean)
	if not s or not R.on() then return 0, false end
	local r = type(s.renown) == "table" and s.renown.rank
	local n = if type(r) == "number" and r == r then math.clamp(math.floor(r), 0, 8) else 0
	return n, n >= 8 or R.total(s) >= R.Max
end
-- o save mudou: monta de novo só se o que aparece mudou
function M.sync(s: any)
	local n, st = of(s)
	local sp = s and s.vanguard and s.cards[s.vanguard]
	local k = ("%d|%s|%s|%s"):format(n, tostring(st), if sp and (n >= 4 or st) then sp.species else "", Text.lang)
	if k == key then return end
	key, rank, statue = k, n, st
	if n < 2 and not st and not folder then return end
	rebuild(s)
end

local function voice(id: string): BasePart?
	local p = workspace:FindFirstChild("Npc_" .. id)
	return if p and p:IsA("BasePart") then p else nil
end
local NAMES = { mara = "Mara", tito = "Tito", brasa = "Dona Brasa" } :: { [string]: string }
-- chamado a cada quarto de segundo com onde a pessoa está: no máximo um balão a cada 20 s
function M.tick(me: Vector3, quiet: boolean)
	if quiet or not folder or os.clock() < nextSay then return end
	local function near(at: Vector3, d: number): boolean return (V(at.X, 0, at.Z) - V(me.X, 0, me.Z)).Magnitude < d end
	-- as coisas falam quando se chega perto delas, uma vez por visita
	for _, q in { { "mug", M.Mug, 8 }, { "song", M.Song, 14 }, { "lanterns", M.Lanterns, 9 } } :: { { any } } do
		local p = spots[q[1]]
		if p and not said[q[1]] and near(p.Position, q[3]) then
			said[q[1]] = 1
			nextSay = os.clock() + 20
			Balloon.say(p, Text.pick(q[2]), { lift = 1.5, pitch = 1.2 })
			return
		end
	end
	local lines = M.Lines[math.min(rank, 8)]
	if not lines then return end
	turn += 1
	for i = 1, #lines do
		local l = lines[(turn + i) % #lines + 1]
		local p = voice(l[1])
		if p and near(p.Position, 16) and not Balloon.busy(p) then
			nextSay = os.clock() + 20
			Balloon.say(p, NAMES[l[1]] .. ": " .. Text.pick(l[2]), { lift = 3.4, pitch = 1.1 })
			return
		end
	end
end
return M
