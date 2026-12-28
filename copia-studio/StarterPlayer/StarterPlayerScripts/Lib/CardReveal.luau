--!strict
-- A carta nova em cena: chega de verso, treme, vira e enche o Sync. Usada na captura, no prêmio do Chefe e nos presentes dos moradores.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local CardFace = require(script.Parent.CardFace)
local Input = require(script.Parent.Input)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local R = {}
R.focus = false -- a Árvore de Focus já abriu nesta aventura? (o HubController mantém em dia)
local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function during(secs: number, fn: (number) -> ())
	local t0 = os.clock()
	while true do
		local a = math.clamp((os.clock() - t0) / secs, 0, 1)
		fn(a)
		if a >= 1 then return end
		RunService.RenderStepped:Wait()
	end
end
-- a palavra sobe para o lugar dela
local function rise(l: TextLabel)
	l.TextTransparency = 1
	UI.tween(l, UI.IN, { TextTransparency = 0 })
	UI.enter(l, UDim2.fromOffset(0, 16))
end
export type Info = { species: string, sync: number, shiny: boolean?, fresh: boolean?, title: string?, calm: boolean?, frame: Color3? }
-- fresh: primeira desta espécie; title: de quem veio; calm: sem clarões (opção do jogador); frame: moldura do Álbum de quem recebeu
function R.show(gui: Instance, info: Info, done: () -> ()): Frame
	local sp = Cards.Species[info.species]
	local col: Color3 = Cards.Elements[sp.element] or sp.color
	local f = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 1, ZIndex = 60, Active = true })
	UI.tween(f, 0.25, { BackgroundTransparency = 0.18 })
	local flash = UI.frame(f, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, BackgroundTransparency = 1, ZIndex = 90 })
	local function blink(alpha: number)
		flash.BackgroundTransparency = 1 - (if info.calm then alpha * 0.25 else alpha)
		UI.tween(flash, 0.25, { BackgroundTransparency = 1 })
	end
	-- raios lentos atrás da carta, na cor do elemento
	local rays = {}
	for i = 1, if info.calm then 0 else 5 do
		rays[i] = UI.frame(f, { Size = UDim2.fromOffset(34, 2200), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0), BackgroundColor3 = col, BackgroundTransparency = 1, ZIndex = 61 })
	end
	local W = 142
	local H = math.floor(W * CardFace.RATIO)
	local slot = UI.frame(f, { Size = UDim2.fromOffset(W + 12, H + 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1.4, 0), BackgroundTransparency = 1, ZIndex = 62 })
	local back = CardFace.back(slot, W, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	UI.tween(slot, 0.35, { Position = UDim2.new(0.5, 0, 0.42, 0) }, Enum.EasingStyle.Back)
	Sfx.play("dodge", 0.05)
	local spin = RunService.RenderStepped:Connect(function() for i, q in rays do q.Rotation = (os.clock() * 14 + i * 36) % 360 end end)
	f.Destroying:Once(function() spin:Disconnect() end)
	if info.title then rise(UI.label(f, info.title, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.42, -H / 2 - 46), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 17, Font = T.fontBold, TextColor3 = T.accent, ZIndex = 63 })) end
	task.spawn(function()
		task.wait(0.42)
		for _ = 1, 2 do
			if not f.Parent then return end
			Sfx.play("cue", 0, 0.6)
			during(0.22, function(a) slot.Rotation = math.sin(a * math.pi * 2) * 7 end)
		end
		slot.Rotation = 0
		if not f.Parent then return end
		-- vira: fecha até sumir, troca e abre
		during(0.12, function(a) back.Size = UDim2.fromOffset(W * (1 - a), H) end)
		back:Destroy()
		if not f.Parent then return end
		Sfx.play("reveal") Sfx.play("perfect")
		blink(0.4)
		local win = UI.frame(slot, { Size = UDim2.fromOffset(0, H + 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ClipsDescendants = true })
		local _, an, bar = CardFace.front(win, { species = info.species, shiny = info.shiny, sync = info.sync, calm = info.calm, frame = info.frame or CardFace.myFrame }, W, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		bar.set(0, false) bar.text("Sync 0%")
		during(0.14, function(a) win.Size = UDim2.fromOffset((W + 12) * a, H + 12) end)
		win.ClipsDescendants = false
		an:play("victory")
		for _, q in rays do UI.tween(q, 0.4, { BackgroundTransparency = 0.88 }) end
		if info.fresh then
			local tag = UI.label(slot, two("NOVA!", "NEW!"), { Size = UDim2.fromOffset(70, 26), Position = UDim2.new(1, -44, 0, -12), Rotation = 12, BackgroundTransparency = 0, BackgroundColor3 = T.accent, TextColor3 = T.bg, Font = T.fontBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 70 })
			UI.corner(tag, 2)
		end
		local target = info.sync
		for v = 0, target, math.max(1, math.floor(target / 24)) do
			if not f.Parent then return end
			bar.set(v / 100, false) bar.text("Sync " .. v .. "%") Sfx.play("click", 0.2, 0.3) task.wait(0.03)
		end
		bar.set(target / 100, false) bar.text("Sync " .. target .. "%")
		local tier = (target >= 100 and 5) or (target >= 95 and 4) or (target >= 85 and 3) or (target >= 70 and 2) or 1
		bar.fill.BackgroundColor3 = ({ T.dim, T.good, T.parry, T.trap, Color3.fromRGB(255, 215, 90) })[tier]
		if target >= 85 then Sfx.play("good") blink(0.25) end
		-- o que este Sync vale, em uma linha. Antes de o Focus abrir, ela fala do laço, que é o que a pessoa já conhece
		local line = if not R.focus then ({ two("Sync é o laço entre vocês. Repetidas aumentam.", "Sync is your bond. Duplicates raise it."), two("Ela já confia em você.", "It already trusts you."), two("Laço forte! Essa carta é boa de verdade.", "Strong bond! This one is a keeper."), two("Laço raro! Guarde bem esta.", "Rare bond! Take care of this one."), two("Laço perfeito. Ninguém confia mais em você.", "Perfect bond. Nobody trusts you more.") })[tier] else ({ two("Sync é o laço entre vocês. Repetidas aumentam.", "Sync is your bond. Duplicates raise it."), two("Bom laço! Ela aprende até o Ramo A do Focus.", "Good bond! It can learn up to Focus Branch A."), two("Laço forte! Ela aprende os Ramos A e B do Focus.", "Strong bond! It can learn Focus Branches A and B."), two("Laço raro! Ela chega ao Ápice do Focus.", "Rare bond! It can reach the Focus Apex."), two("Sync perfeito. Ápice Dourado!", "Perfect Sync. Golden Apex!") })[tier]
		if info.shiny then line = two("BRILHANTE!  ", "SHINY!  ") .. line end
		rise(UI.label(f, line, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0.42, H / 2 + 12), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 15, ZIndex = 63 }))
		local function close() Sfx.play("close") UI.leave(f, 16) f:Destroy() done() end
		local go = UI.button(f, Text.get("continue"), close, { Size = UDim2.fromOffset(160, 44), Position = UDim2.new(0.5, -80, 1, -54), ZIndex = 64 })
		UI.main(go)
		go:SetAttribute("PadFirst", true)
		Input.enters(go, close)
		UI.enter(go, UDim2.fromOffset(0, 70))
	end)
	return f
end
return R
