--!strict
-- O fim da história: a aventura inteira num cartão, com as três chamas acesas em cima. Aparece depois da última cena (Controllers/LumeController).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fire = require(Lib.PixelFlame)
local Input = require(Lib.Input)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local J = require(RS.Shared.Configs.Journey)
local Flags = require(RS.Shared.Configs.Flags)
local Well = require(RS.Shared.Configs.Well)
local RR = require(RS.Shared.Logic.RenownRules)
local PavioArt = require(Lib.PavioArt)
local WellArt = require(Lib.WellArt)
local M = {}
local T = UI.T
local SERIF = Enum.Font.Merriweather
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
-- 3900 -> "1 h 05"; menos de uma hora -> "42 min"
function M.clock(sec: number): string
	local m = math.floor(math.max(0, sec) / 60)
	return if m >= 60 then ("%d h %02d"):format(m // 60, m % 60) else m .. " min"
end
function M.lines(slot: any): { { value: number, label: string, show: (number) -> string } }
	local seen, all = 0, #Cards.Order
	for _, id in Cards.Order do if (slot.album.captured[id] or 0) > 0 then seen += 1 end end
	local function plain(n: number): string return tostring(math.floor(n)) end
	return {
		{ value = slot.stats.playSeconds, label = L("no vale", "in the vale"), show = M.clock },
		{ value = slot.stats.wins, label = L("lutas vencidas", "fights won"), show = plain },
		{ value = slot.stats.parries, label = "Parries", show = plain },
		{ value = seen, label = L("criaturas na turma", "creatures befriended"), show = function(n) return math.floor(n) .. "/" .. all end },
	}
end
-- volta quando a pessoa fecha
function M.show(slot: any)
	local lp = Players.LocalPlayer
	local gui = UI.gui("EndCard", 70)
	UI.scaleToFit(gui, 820, 400)
	lp:SetAttribute("Cinema", true)
	local veil = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 })
	UI.tween(veil, 0.35, { BackgroundTransparency = 0.45 })
	local box = UI.panel(gui, { Size = UDim2.fromOffset(560, 286), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1.6, 0), BackgroundColor3 = T.bg })
	UI.px(box, T.accent)
	UI.tween(box, 0.35, { Position = UDim2.new(0.5, 0, 0.5, 26) }, Enum.EasingStyle.Back)
	UI.label(box, Text.pick(J.End.name), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 28), Font = SERIF, TextSize = 28, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	local who = if slot.name ~= "" then slot.name else L("quem o Lume chamou", "the one the Lume called")
	UI.label(box, L("Uma história de ", "A story of ") .. who .. L(" e do Pavio", " and Wick"), { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 64), Font = SERIF, TextSize = 15, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	Sfx.play("open")
	-- as três chamas, uma de cada vez
	for i, f in J.Flames do
		task.delay(0.35 + i * 0.28, function()
			if not box.Parent then return end
			Fire.ui(box, UDim2.fromOffset(42, 58), UDim2.new(0.5, (i - 2) * 72 - 21, 0, -40), f.colors, 5)
			Sfx.play("reveal", 0.02, 0.9, 0.85 + i * 0.15)
		end)
	end
	-- os números sobem até o que a pessoa fez
	for i, e in M.lines(slot) do
		local b = UI.frame(box, { Size = UDim2.fromOffset(124, 70), Position = UDim2.fromOffset(20 + (i - 1) * 132, 96), BackgroundColor3 = T.panel })
		UI.px(b, T.line)
		local n = UI.label(b, e.show(0), { Size = UDim2.new(1, -8, 0, 32), Position = UDim2.fromOffset(4, 8), Font = T.fontBold, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		UI.label(b, e.label, { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 43), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		task.delay(1.2 + i * 0.25, function()
			local t0 = os.clock()
			while n.Parent do
				local k = math.min(1, (os.clock() - t0) / 0.8)
				n.Text = e.show(e.value * (1 - (1 - k) ^ 2))
				if k >= 1 then break end
				task.wait()
			end
			Sfx.play("page")
		end)
	end
	local thanks = L("O vale lembra de todo mundo. Obrigado por ter vindo.", "The vale remembers everyone. Thank you for coming.")
	-- a história acabou; o nome ainda não: a patente diz o quanto falta
	if Flags.isOn("Renown") and RR.next(slot) then
		local name = Text.pick(RR.name(RR.rank(slot)))
		thanks = L("O vale já chama você de %s. E quer ouvir mais.", "The vale calls you %s now. It wants to hear more."):format(name)
	end
	UI.label(box, thanks, { Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 182), Font = SERIF, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	-- o convite do fim: o Pavio na borda do poço, olhando para baixo
	local deep = Flags.isOn("Well")
	if deep then
		local nook = UI.frame(box, { Name = "Deep", Size = UDim2.fromOffset(272, 66), Position = UDim2.fromOffset(20, 211), BackgroundTransparency = 1 })
		WellArt.pic(nook, "well", UDim2.fromOffset(58, 58), UDim2.fromOffset(34, 35), 3)
		local wick = UI.frame(nook, { Name = "Wick", Size = UDim2.fromOffset(25, 36), Position = UDim2.fromOffset(56, 6), BackgroundTransparency = 1, ZIndex = 5 })
		local lean, eyes = PavioArt.draw(wick, #J.Flames, 5)
		for i, e in eyes do e.Position = UDim2.fromScale(PavioArt.EYES[i] - 0.08, PavioArt.LOOK + 0.12) end
		UI.label(nook, Text.pick(Well.Goal.title), { Size = UDim2.fromOffset(182, 62), Position = UDim2.fromOffset(90, 2), Font = SERIF, TextSize = 15, TextColor3 = T.accent })
		task.spawn(function() -- respira, e de vez em quando se debruça mais um pouco
			while lean.Parent and gui.Parent do
				local now = os.clock()
				lean.Rotation = -24 + math.sin(now * 1.9) * 5 - math.max(0, math.sin(now * 0.8)) ^ 6 * 16
				task.wait()
			end
		end)
	end
	local closed = false
	local go = UI.button(box, L("Ficar mais um pouco", "Stay a little longer"), function() closed = true end, { Size = UDim2.fromOffset(230, 48), Position = if deep then UDim2.fromOffset(308, 220) else UDim2.new(0.5, -115, 0, 220), BackgroundColor3 = T.accent, TextColor3 = T.bg })
	go:SetAttribute("PadFirst", true)
	Input.enters(go, function() closed = true end)
	local gone = false
	gui.Destroying:Once(function() gone = true end)
	while not closed and not gone do task.wait(0.05) end
	if not gone then
		Sfx.play("close")
		UI.tween(veil, 0.25, { BackgroundTransparency = 1 })
		UI.tween(box, 0.25, { Position = UDim2.new(0.5, 0, 1.6, 0) })
		task.wait(0.26)
		gui:Destroy()
	end
	lp:SetAttribute("Cinema", nil)
end
return M
