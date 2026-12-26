--!strict
-- Avisos de interação (falar, lutar, descansar, investigar). O aviso pronto do Roblox usa AlwaysOnTop, que não é desenhado
-- neste jogo: sem isto ninguém descobre que dá para conversar. Aqui ele vira um botão da nossa interface, embaixo do alvo.
local PPS = game:GetService("ProximityPromptService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Input = require(Lib.Input)
local Sense = require(Lib.WorldSense)
local Text = require(RS.Shared.Configs.Text)
local Story = require(RS.Shared.Configs.Story)
local W = require(RS.Shared.Configs.World)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local Data = require(script.Parent.DataController)
local WorldCamera = require(script.Parent.WorldCamera)
local T = UI.T
local lp = Players.LocalPlayer
local M = {}
local HEIGHT, TALL = 48, 66 -- TALL = plaquinha com a dica da Elite
local TextService = game:GetService("TextService")
local gui: ScreenGui
type Entry = { w: number, h: number, btn: TextButton, fill: Frame, pop: UIScale, part: BasePart, at: Vector3? }
local shown: { [ProximityPrompt]: Entry } = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- o que está ocupando o jogador: nessas horas nenhum aviso aparece
function M.blocked(): boolean
	if lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") or lp:GetAttribute("Dialog") or lp:GetAttribute("MenuOpen") then return true end
	local cam = workspace.CurrentCamera
	return cam ~= nil and cam.CameraType == Enum.CameraType.Scriptable
end

-- verbo, segunda linha, cor e, nas Elites, a dica do que ela faz
local function describe(p: ProximityPrompt): (string, string, Color3, string?)
	-- aviso descrito em atributos do próprio ProximityPrompt (para qualquer sistema novo): Pt/En = verbo, SubPt/SubEn = segunda linha, Tint = cor;
	-- At = lugar do mapa em que o aviso aparece, quando não é na peça dele
	local pt = p:GetAttribute("Pt") :: string?
	if pt then
		local sub = (p:GetAttribute("SubPt") :: string?) or ""
		return L(pt, (p:GetAttribute("En") :: string?) or pt), L(sub, (p:GetAttribute("SubEn") :: string?) or sub), (p:GetAttribute("Tint") :: Color3?) or T.accent
	end
	local part = p.Parent :: Instance
	local npc = part:GetAttribute("NpcId") :: string?
	if npc and Story.Npcs[npc] then return L("Falar", "Talk"), Story.Npcs[npc].name .. "  ·  " .. Text.pick(W.Npcs[npc].role), T.accent end
	if part:GetAttribute("ClueIndex") then return L("Investigar", "Investigate"), L("segure", "hold"), T.trap end
	local fire = part:GetAttribute("FireId") :: string?
	if fire and W.Fires[fire] then return L("Descansar", "Rest"), Text.pick(W.Fires[fire].name), T.break_ end
	local species = part:GetAttribute("Species") :: string?
	local sp = species and Cards.Species[species]
	if sp then
		local me = Data.slot()
		local lv = Enemies.wildLevel((part:GetAttribute("Level") :: number?) or 1, part:GetAttribute("Top") :: number?, if me then me.trainer.level else 1)
		local elite = part:GetAttribute("Elite") :: string?
		local boss = part:GetAttribute("Boss") :: string?
		if boss then
			local s = Data.slot()
			local def = Enemies.Bosses[boss]
			if s then
				local ok, why = Enemies.canFace(boss, s.trainer.level, s.stats.bossWins)
				if not ok then return L("Ainda não", "Not yet"), if why == "level" then L("pede nível ", "needs level ") .. def.needLevel else L("vença o Chefe anterior", "beat the previous Boss"), T.dim end
			end
			return L("Desafiar", "Challenge"), Text.pick((def :: any).name or sp.name) .. "  " .. Text.get("lv") .. " " .. lv, T.bad
		end
		local name = Text.pick(sp.name) .. "  " .. Text.get("lv") .. " " .. lv
		local el = elite and Enemies.Elites[elite]
		if elite and el then return L("Lutar", "Fight"), Sense.eliteName(elite) .. "  ·  " .. name, el.color, Text.pick(el.tip) end
		return L("Lutar", "Fight"), name, sp.color
	end
	return p.ActionText, p.ObjectText, T.accent
end

local function keyText(p: ProximityPrompt): string?
	local pref = UserInputService.PreferredInput
	if pref == Enum.PreferredInput.Touch then return nil end
	if pref == Enum.PreferredInput.Gamepad then return Input.padName(p.GamepadKeyCode) end
	return p.KeyboardKeyCode.Name
end

local function hide(p: ProximityPrompt)
	local e = shown[p]
	if not e then return end
	shown[p] = nil
	local b = e.btn
	b.Active = false
	UI.tween(e.pop, 0.12, { Scale = 0.5 })
	task.delay(0.12, function() b:Destroy() end)
end

local function show(p: ProximityPrompt)
	if shown[p] or not p.Parent or not p.Parent:IsA("BasePart") then return end
	local verb, what, color, tip = describe(p)
	local h = if tip then TALL else HEIGHT
	-- a largura acompanha o texto: nenhum nome cortado
	local function wide(t: string, size: number, font: Enum.Font): number return TextService:GetTextSize(t, size, font, Vector2.new(1000, 100)).X end
	local key = keyText(p)
	local w = math.clamp((if key then 48 else 12) + math.max(wide(verb, 17, T.fontBold), wide(what, 12, T.font), if tip then wide(tip, 11, T.font) else 0) + 18, 130, 330)
	local btn = UI.button(gui, "", nil, { Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.bg, BackgroundTransparency = 0.08, ClipsDescendants = false, Position = UDim2.fromOffset(-500, 0) })
	btn:SetAttribute("Edge", color)
	local pop = UI.new("UIScale", btn, { Scale = 0.6 }) :: UIScale
	local fill = UI.frame(btn, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BackgroundTransparency = 0.55 })
	UI.corner(fill, 8)
	local x = 12
	if key then
		local cap = UI.frame(btn, { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(8, (h - 32) / 2), BackgroundColor3 = color, ZIndex = 2 })
		UI.corner(cap, 3)
		local img = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then Input.padImage(p.GamepadKeyCode) else ""
		if img ~= "" then
			cap.BackgroundTransparency = 1
			UI.new("ImageLabel", cap, { Image = img, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
		else UI.label(cap, key, { Size = UDim2.fromScale(1, 1), TextColor3 = T.bg, Font = T.fontBold, TextSize = if #key > 2 then 10 else 18, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }) end
		x = 48
	end
	UI.label(btn, verb, { Size = UDim2.new(1, -x - 8, 0, 22), Position = UDim2.fromOffset(x, 4), Font = T.fontBold, TextSize = 17, ZIndex = 2, TextWrapped = false })
	UI.label(btn, what, { Size = UDim2.new(1, -x - 8, 0, 16), Position = UDim2.fromOffset(x, 26), TextSize = 12, TextColor3 = if tip then color else T.dim, ZIndex = 2, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	if tip then UI.label(btn, tip, { Size = UDim2.new(1, -x - 8, 0, 14), Position = UDim2.fromOffset(x, 45), TextSize = 11, TextColor3 = T.dim, ZIndex = 2, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd }) end
	btn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then p:InputHoldBegin() end end)
	btn.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then p:InputHoldEnd() end end)
	shown[p] = { w = w, h = h, btn = btn, fill = fill, pop = pop, part = p.Parent :: BasePart, at = p:GetAttribute("At") :: Vector3? }
	UI.tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	Sfx.play("hover", 0.05, 1.6)
end

local function place()
	local cam = workspace.CurrentCamera
	local sc = gui:FindFirstChildOfClass("UIScale")
	local k = if sc then sc.Scale else 1
	local view = cam.ViewportSize / k
	local list = {}
	table.clear(WorldCamera.near)
	for p, e in shown do
		if not e.part.Parent then hide(p) continue end
		local pos = e.at or e.part.Position
		table.insert(WorldCamera.near, pos)
		local v = cam:WorldToViewportPoint(pos - Vector3.new(0, 1.6, 0))
		e.btn.Visible = v.Z > 0
		table.insert(list, { e = e, x = math.clamp(v.X / k, e.w / 2 + 8, view.X - e.w / 2 - 8), y = math.clamp(v.Y / k + 6, 70, view.Y - e.h - 10) })
	end
	-- dois alvos juntos: um embaixo do outro, nunca por cima
	table.sort(list, function(a, b) return a.y < b.y end)
	for i = 2, #list do
		for j = 1, i - 1 do
			local gap = (list[i].e.w + list[j].e.w) / 2 + 6
			if math.abs(list[i].x - list[j].x) < gap and list[i].y - list[j].y < list[j].e.h + 6 then
				if list[j].y + list[j].e.h + list[i].e.h + 16 < view.Y then list[i].y = list[j].y + list[j].e.h + 6
				else list[i].x = if list[j].x + gap + list[i].e.w / 2 + 8 < view.X then list[j].x + gap else list[j].x - gap end
			end
		end
	end
	for _, o in list do o.e.btn.Position = UDim2.fromOffset(o.x, o.y) end
end

function M.start()
	gui = UI.gui("Interact", 12)
	UI.scaleToFit(gui, 820, 400)
	PPS.PromptShown:Connect(show)
	PPS.PromptHidden:Connect(hide)
	PPS.PromptButtonHoldBegan:Connect(function(p) local e = shown[p] if e and p.HoldDuration > 0 then UI.tween(e.fill, p.HoldDuration, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Linear) end end)
	PPS.PromptButtonHoldEnded:Connect(function(p) local e = shown[p] if e then UI.tween(e.fill, 0.12, { Size = UDim2.fromScale(0, 1) }) end end)
	PPS.PromptTriggered:Connect(function(p) local e = shown[p] if e then e.pop.Scale = 1.15 UI.tween(e.pop, 0.2, { Scale = 1 }) Sfx.play("click", 0.05) end end)
	-- trocou teclado por toque ou controle: redesenha com a dica certa
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		local list = {}
		for p in shown do table.insert(list, p) end
		for _, p in list do hide(p) show(p) end
	end)
	RunService.RenderStepped:Connect(function()
		local on = not M.blocked()
		if PPS.Enabled ~= on then PPS.Enabled = on end
		-- o direcional e o pulo na tela não têm uso na luta, no filme nem no Menu
		local pad = not (lp:GetAttribute("Arena") or lp:GetAttribute("Cinema") or lp:GetAttribute("MenuOpen") or lp:GetAttribute("Dialog"))
		if GuiService.TouchControlsEnabled ~= pad then GuiService.TouchControlsEnabled = pad end
		if next(shown) then place() elseif #WorldCamera.near > 0 then table.clear(WorldCamera.near) end
	end)
	-- pista só existe para quem está com o contrato aberto e ainda não a achou
	task.spawn(function()
		while true do
			local s = Data.slot()
			for _, c in CollectionService:GetTagged("Clue") do
				local pp = c:FindFirstChildOfClass("ProximityPrompt")
				if pp then
					local st = s and s.contracts[c:GetAttribute("ContractId") :: string]
					pp.Enabled = st ~= nil and st.state == "active" and not st.clues[tostring(c:GetAttribute("ClueIndex"))]
				end
			end
			task.wait(0.4)
		end
	end)
end
return M
