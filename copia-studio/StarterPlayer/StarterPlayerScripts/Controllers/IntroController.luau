--!strict
-- #05 Abertura: título sobre a fogueira da vila, 1ª luta guiada (pulável) e escolha do passado.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local W = require(RS.Shared.Configs.World)
local DataC = require(script.Parent.DataController)
local Looks = require(RS.Shared.Configs.Looks)
local UserInputService = game:GetService("UserInputService")
local T = UI.T
local C = {}
local lp = Players.LocalPlayer

local LORE = {
	"O mundo está sendo esquecido.",
	"Quando alguém é esquecido, sobra um Eco.",
	"As cartas são Ecos presos. Eles confiam em quem lembra deles.",
}

function C.start()
	if RS:GetAttribute("NoIntro") then return end
	local gui = UI.gui("Intro", 50)
	UI.scaleToFit(gui, 820, 400)
	local cover = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 0.15 })
	local title = UI.label(cover, "cardsParry", { Size = UDim2.new(1, 0, 0, 60), Position = UDim2.new(0, 0, 0.12, 0), TextSize = 52, Font = T.fontBold, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center })
	local lore = UI.label(cover, "", { Size = UDim2.new(1, -80, 0, 70), Position = UDim2.new(0, 40, 0.38, 0), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })
	local cam = workspace.CurrentCamera
	local orbit = true
	local orbitTarget: Vector3? = nil
	local conn = RunService.RenderStepped:Connect(function()
		if not orbit then return end
		cam.CameraType = Enum.CameraType.Scriptable
		local a = os.clock() * 0.15
		local c = (orbitTarget or W.Fires.village.pos) + Vector3.new(0, 2, 0)
		cam.CFrame = CFrame.lookAt(c + Vector3.new(math.cos(a) * 16, 6, math.sin(a) * 16), c + Vector3.new(0, 1.5, 0))
	end)
	local function release() orbit = false conn:Disconnect() cam.CameraType = Enum.CameraType.Custom end
	local function close() cover:Destroy() release() end

	local started = false
	local function begin(slot: any)
		if started then return end
		started = true
		if slot.tutorialDone or (RunService:IsStudio() and RS:GetAttribute("DevReturning")) then
			-- jogador que volta: menu simples sobre a cena viva
			lore.Text = "Bem-vindo de volta."
			local menu = UI.frame(cover, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
			local sub = UI.frame(cover, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
			local function back() cover.BackgroundTransparency = 0.15 lore.Visible = true sub.Visible = false menu.Visible = true orbitTarget = nil for _, c in sub:GetChildren() do c:Destroy() end end
			UI.button(menu, "JOGAR", function() close() end, { Size = UDim2.fromOffset(220, 44), Position = UDim2.new(0.5, -110, 0.55, 0), TextSize = 22 })
			UI.button(menu, "VISUAL", function()
				menu.Visible = false sub.Visible = true lore.Visible = false
				local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				orbitTarget = if r then r.Position else nil
				cover.BackgroundTransparency = 0.6 -- para ver o Treinador mudar
				local rows = UI.frame(sub, { Size = UDim2.fromOffset(300, 200), Position = UDim2.new(0, 24, 0.5, -90), BackgroundTransparency = 1 })
				local labels = {}
				local function refresh()
					local a = DataC.slot().trainer.appearance
					for _, k in Looks.Order do labels[k].Text = ("%s  %d/%d"):format(Looks.Names[k].pt, math.min(a[k] or 1, Looks.Max[k]), Looks.Max[k]) end
				end
				local function step(k: string, d: number)
					local a = table.clone(DataC.slot().trainer.appearance)
					a[k] = (math.min(a[k] or 1, Looks.Max[k]) - 1 + d) % Looks.Max[k] + 1
					Net.fire("SetAppearance", a)
				end
				for i, k in Looks.Order do
					local y = (i - 1) * 50
					UI.button(rows, "◀", function() step(k, -1) end, { Size = UDim2.fromOffset(48, 44), Position = UDim2.fromOffset(0, y), TextSize = 16 })
					labels[k] = UI.label(rows, "", { Size = UDim2.fromOffset(180, 44), Position = UDim2.fromOffset(54, y), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center })
					UI.button(rows, "▶", function() step(k, 1) end, { Size = UDim2.fromOffset(48, 44), Position = UDim2.fromOffset(240, y), TextSize = 16 })
				end
				UI.button(sub, "Voltar", back, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -144, 1, -60), TextSize = 16 })
				refresh()
				local stop = DataC.onChange(function() if sub.Visible then pcall(refresh) end end)
				rows.Destroying:Once(stop)
			end, { Size = UDim2.fromOffset(220, 44), Position = UDim2.new(0.5, -110, 0.55, 50), TextSize = 20 })
			UI.button(menu, "CRÉDITOS", function()
				menu.Visible = false sub.Visible = true lore.Visible = false
				local st = DataC.slot().stats
				local bw = 0 for _ in st.bossWins do bw += 1 end
				local lines = table.clone(Story.Credits)
				table.insert(lines, "")
				table.insert(lines, ("Seus recordes: %d vitórias, %d Bosses derrotados, %d Parrys perfeitos"):format(st.wins, bw, st.parries))
				UI.label(sub, table.concat(lines, "\n"), { Size = UDim2.new(1, -80, 0, 190), Position = UDim2.new(0, 40, 0.3, 0), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center })
				UI.button(sub, "Voltar", back, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(0.5, -60, 1, -52), TextSize = 16 })
			end, { Size = UDim2.fromOffset(220, 44), Position = UDim2.new(0.5, -110, 0.55, 100), TextSize = 20 })
			return
		end
		-- primeira vez: sem menu. Abertura curta e luta.
		task.spawn(function()
			for _, line in LORE do
				lore.Text = line
				lore.TextTransparency = 1
				UI.tween(lore, 0.6, { TextTransparency = 0 })
				task.wait(2.6)
			end
			lore.Text = "Você é um Treinador. Proteja-os."
			task.wait(1.6)
			close()
			Net.fire("TutorialStart", true)
		end)
		UI.button(cover, "Pular", function() if started then Net.fire("TutorialStart", { skip = true }) close() end end, { Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, -112, 1, -56), TextSize = 14 })
	end
	local off
	off = DataC.onChange(function(s)
		if s and s.slot then begin(s.slot) if off then off() end end
	end)

	-- dicas durante a luta guiada
	local hint = UI.label(gui, "", { Size = UDim2.fromOffset(560, 44), Position = UDim2.new(0.5, -280, 0, 130), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, TextStrokeTransparency = 0.3, Font = T.fontBold })
	local tutorialOn = false
	Net.on("CombatStarted", function() local s = DataC.slot() if s and not s.tutorialDone then tutorialOn = true hint.Visible = true 		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		hint.Text = "Escolha Mirar e depois Atacar. O inimigo recua, brilha e bate: " .. (if touch then "toque em PARRY na hora do golpe." else "aperte ESPAÇO na hora do golpe.") end end)
	Net.on("CombatEnded", function() hint.Visible = false end)
	Net.on("TutorialDone", function(d)
		hint.Visible = false
		local s = DataC.slot()
		if s and s.trainer.past == "" then
			local f = UI.panel(gui, { Size = UDim2.fromOffset(420, 190), Position = UDim2.new(0.5, -210, 0.5, -95) })
			UI.label(f, "Qual é o seu passado?", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8), TextSize = 20, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center })
			for i, id in Story.PastOrder do
				UI.button(f, Story.Past[id].pt, function() Net.fire("SetPast", { id = id }) f:Destroy() UI.toast("Bem-vindo, Treinador. Siga as trilhas até a vila.", T.good, 5) end, { Size = UDim2.new(1, -40, 0, 44), Position = UDim2.fromOffset(20, 42 + (i - 1) * 48), TextSize = 16 })
			end
		end
	end)
end
return C
