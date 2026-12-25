--!strict
-- Issue #43: protótipo do Parry. Dois blocos, 3 ritmos (normal, atrasado, finta), Parry, Esquiva, som, flash e hitstop.
-- Roda só no aparelho do jogador: sem servidor, save ou arte. Os números vêm do BalanceConfig.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local J = require(RS.Shared.Logic.DefenseJudge)
local B = require(RS.Shared.Configs.BalanceConfig)
local T = UI.T

local Lab = {}
Lab.isOpen = false
Lab.settings = { shake = 1, reducedFlash = false }

type Stat = { tries: number, parry: number, perfect: number, dodge: number, hit: number, early: number }
local order = { "Normal", "Atrasado", "Finta" }
local pt = { Normal = "Normal", Atrasado = "Atrasado", Finta = "Com finta" }
local impactMs = { Normal = 900, Atrasado = 1400, Finta = 1700 }
local stats: { [string]: Stat } = {}
local function resetStats() for _, k in order do stats[k] = { tries = 0, parry = 0, perfect = 0, dodge = 0, hit = 0, early = 0 } end end
resetStats()
local votes = { yes = 0, no = 0 }

-- Quanto do golpe já "carregou" (0 a 1), para o bloco do inimigo avançar. 1 = impacto.
local function progress(r: string, ms: number): number
	if r == "Normal" then return math.clamp(ms / 900, 0, 1) end
	if r == "Atrasado" then
		if ms < 500 then return 0.55 * (ms / 500) end
		if ms < 1100 then return 0.55 end
		return math.clamp(0.55 + 0.45 * ((ms - 1100) / 300), 0, 1)
	end
	-- Finta: avança, recua e só depois ataca de verdade
	if ms < 400 then return 0.5 * (ms / 400) end
	if ms < 750 then return 0.5 * (1 - (ms - 400) / 350) end
	if ms < 1000 then return 0 end
	return math.clamp((ms - 1000) / 700, 0, 1)
end

local gui: ScreenGui? = nil
local conns: { RBXScriptConnection } = {}
function Lab.report(): string
	local lines = { "Protótipo do Parry" }
	for _, k in order do
		local s = stats[k]
		table.insert(lines, ("%s: %d golpes | Parry %d | Esquiva perfeita %d | Esquiva %d | levou %d | cedo demais %d"):format(pt[k], s.tries, s.parry, s.perfect, s.dodge, s.hit, s.early))
	end
	table.insert(lines, ("Quer repetir: sim %d / não %d"):format(votes.yes, votes.no))
	return table.concat(lines, "\n")
end

function Lab.close()
	if not Lab.isOpen then return end
	Lab.isOpen = false
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	if gui then gui:Destroy() gui = nil end
end

function Lab.open()
	if Lab.isOpen then return end
	Lab.isOpen = true
	local g = UI.gui("ParryLab", 20)
	gui = g
	local root = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg })
	local stage = UI.frame(root, { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(26, 24, 40) })
	UI.new("UIGradient", stage, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(40, 34, 64), Color3.fromRGB(16, 14, 26)) })
	local floor = UI.frame(stage, { Size = UDim2.new(1, 0, 0.3, 0), Position = UDim2.fromScale(0, 0.7), BackgroundColor3 = Color3.fromRGB(14, 12, 22) })

	local playerBlock = UI.frame(stage, { Size = UDim2.fromOffset(70, 90), Position = UDim2.fromScale(0.2, 0.42), BackgroundColor3 = Color3.fromRGB(80, 150, 255) })
	UI.corner(playerBlock, 8) UI.stroke(playerBlock, Color3.new(1, 1, 1), 2)
	UI.label(playerBlock, "VOCÊ", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 14 })
	local enemyBase = UDim2.fromScale(0.72, 0.42)
	local enemyBlock = UI.frame(stage, { Size = UDim2.fromOffset(90, 110), Position = enemyBase, BackgroundColor3 = Color3.fromRGB(220, 70, 80) })
	UI.corner(enemyBlock, 8) UI.stroke(enemyBlock, Color3.new(1, 1, 1), 2)
	local enemyLabel = UI.label(enemyBlock, "INIMIGO", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 14 })

	local flash = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50 })
	local banner = UI.label(root, "Prepare-se", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 10), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 26 })
	local rhythmLabel = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 52), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.dim, TextSize = 14 })
	local help = UI.label(root, ("Parry: %s | Esquiva: %s (ou os botões)"):format(Input.keyLabel("Parry"), Input.keyLabel("Dodge")), { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -24), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.dim, TextSize = 13 })
	local statBox = UI.panel(root, { Size = UDim2.fromOffset(300, 84), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 0.15 })
	local statText = UI.label(statBox, "", { Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), TextSize = 11, TextYAlignment = Enum.TextYAlignment.Top })

	local function refreshStats()
		local lines = {}
		for _, k in order do
			local s = stats[k]
			table.insert(lines, ("%s: %d | Parry %d | Esq %d | levou %d"):format(pt[k], s.tries, s.parry, s.perfect + s.dodge, s.hit))
		end
		statText.Text = table.concat(lines, "\n")
	end
	refreshStats()

	local parryBtn = UI.button(root, "PARRY", nil, { Size = UDim2.fromOffset(150, 64), Position = UDim2.new(0.5, -165, 1, -100), BackgroundColor3 = Color3.fromRGB(30, 90, 120), TextSize = 22 })
	local dodgeBtn = UI.button(root, "ESQUIVA", nil, { Size = UDim2.fromOffset(150, 64), Position = UDim2.new(0.5, 15, 1, -100), BackgroundColor3 = Color3.fromRGB(110, 90, 30), TextSize = 22 })
	Input.bindButton("Parry", parryBtn)
	Input.bindButton("Dodge", dodgeBtn)
	local closeBtn = UI.button(root, "Sair", function() Lab.close() end, { Size = UDim2.fromOffset(70, 36), Position = UDim2.new(1, -80, 0, 8) })
	local yes = UI.button(root, "Quero repetir", function() votes.yes += 1 UI.toast("Anotado: quer repetir", T.good) end, { Size = UDim2.fromOffset(120, 34), Position = UDim2.new(1, -130, 0, 50), TextSize = 13 })
	local no = UI.button(root, "Enjoei", function() votes.no += 1 UI.toast("Anotado: não quer repetir", T.dim) end, { Size = UDim2.fromOffset(120, 34), Position = UDim2.new(1, -130, 0, 90), TextSize = 13 })

	-- Efeitos
	local freezeUntil = 0
	local function doFlash(color: Color3, alpha: number)
		if Lab.settings.reducedFlash then alpha *= 0.3 end
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 1 - alpha
		UI.tween(flash, 0.22, { BackgroundTransparency = 1 })
	end
	local function shake(strength: number)
		strength *= Lab.settings.shake
		if strength <= 0 then return end
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 0.18 do
				local k = (1 - (os.clock() - t0) / 0.18) * strength
				stage.Position = UDim2.fromOffset(math.random(-k, k), math.random(-k, k))
				task.wait()
			end
			stage.Position = UDim2.fromOffset(0, 0)
		end)
	end
	local function hitstop(ms: number) freezeUntil = os.clock() + ms / 1000 end

	-- Estado da rodada
	local state = "idle" -- idle | winding | done
	local rhythm = "Normal"
	local attackStart = 0
	local pressed = false
	local resultText = ""
	local nextAt = os.clock() + 1.0
	local lastWasFake = false

	local win = B.Defense.Presets.Standard
	local windows = { ParryWindowMs = win.ParryWindowMs, DodgeWindowMs = win.DodgeWindowMs, LateGraceMs = B.Defense.LateGraceMs, TriesPerHit = 1 }

	local function finish(result: string)
		local s = stats[rhythm]
		s.tries += 1
		state = "done"
		pressed = true
		if result == "Parry" then
			s.parry += 1 Sfx.play("parry") doFlash(T.parry, 0.55) hitstop(70) shake(5) banner.Text = "PARRY! +1 AP" banner.TextColor3 = T.parry
			UI.tween(enemyBlock, 0.12, { Position = UDim2.fromScale(0.82, 0.42) })
		elseif result == "PerfectDodge" then
			s.perfect += 1 Sfx.play("dodge") Sfx.play("perfect") doFlash(T.dodge, 0.3) hitstop(40) banner.Text = "ESQUIVA PERFEITA" banner.TextColor3 = T.dodge
		elseif result == "Dodge" then
			s.dodge += 1 Sfx.play("dodge") banner.Text = "Esquiva" banner.TextColor3 = T.dodge
		elseif result == "TooEarly" then
			s.early += 1 s.hit += 1 Sfx.play("hit") doFlash(T.bad, 0.5) shake(8) banner.Text = "Cedo demais! Levou o golpe" banner.TextColor3 = T.bad
		else
			s.hit += 1 Sfx.play("hit") doFlash(T.bad, 0.5) hitstop(80) shake(9) banner.Text = "Levou o golpe" banner.TextColor3 = T.bad
		end
		refreshStats()
		nextAt = os.clock() + 1.3
	end

	local function onPress(action: string, t: number)
		if state ~= "winding" or pressed then return end
		local ms = (t - attackStart) * 1000
		local hit: J.Hit = { ImpactMs = impactMs[rhythm], Telegraph = "Standard" }
		local r = J.judgePress(hit, { AtMs = ms, Action = action :: any }, windows, true)
		pressed = true
		finish(r)
	end
	table.insert(conns, Input.onPressed("Parry", function(t) onPress("Parry", t) end))
	table.insert(conns, Input.onPressed("Dodge", function(t) onPress("Dodge", t) end))

	table.insert(conns, RunService.RenderStepped:Connect(function()
		if not Lab.isOpen then return end
		local now = os.clock()
		if now < freezeUntil then return end
		if state == "winding" then
			local ms = (now - attackStart) * 1000
			local p = progress(rhythm, ms)
			enemyBlock.Position = UDim2.fromScale(0.72 - 0.34 * p, 0.42)
			-- avisa o golpe, mas sem entregar o tempo exato: cor sobe e pulsa
			enemyBlock.BackgroundColor3 = Color3.fromRGB(220, 70, 80):Lerp(Color3.fromRGB(255, 240, 120), p * p)
			if rhythm == "Finta" and ms > 380 and ms < 420 and not lastWasFake then lastWasFake = true Sfx.play("fake") end
			if ms >= impactMs[rhythm] + windows.LateGraceMs and not pressed then
				pressed = true
				finish("Hit")
			end
		elseif state == "done" then
			if now >= nextAt then
				state = "idle"
				enemyBlock.Position = enemyBase
				enemyBlock.BackgroundColor3 = Color3.fromRGB(220, 70, 80)
				banner.Text = "Prepare-se"
				banner.TextColor3 = T.text
				nextAt = now + 0.7
			end
		elseif state == "idle" and now >= nextAt then
			rhythm = order[math.random(1, #order)]
			rhythmLabel.Text = "" -- o ritmo não é anunciado: aprender a ler é o jogo
			attackStart = now
			pressed = false
			lastWasFake = false
			state = "winding"
			Sfx.play("cue")
		end
	end))
end

function Lab.start() end
return Lab
