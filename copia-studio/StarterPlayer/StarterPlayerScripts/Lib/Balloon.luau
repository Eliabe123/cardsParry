--!strict
-- Balão de fala no mundo: uma frase curta em cima de alguém, letra por letra, que some sozinha.
-- Quem usa: o Pavio e os moradores que voltaram. Um balão por peça: a frase nova troca a antiga.
local Players = game:GetService("Players")
local Lib = script.Parent
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local M = {}
local T = UI.T
type Live = { bb: BillboardGui, pop: UIScale, token: number }
local live: { [BasePart]: Live } = {}
local count = 0

-- quanto tempo a frase fica depois de escrita: dá para ler com calma
function M.seconds(text: string): number return 1.6 + (utf8.len(text) or #text) * 0.055 end
function M.hush(part: BasePart, now: boolean?)
	local e = live[part]
	if not e then return end
	live[part] = nil
	if now then e.bb:Destroy() return end
	UI.tween(e.pop, 0.15, { Scale = 0 })
	task.delay(0.16, function() e.bb:Destroy() end)
end
function M.busy(part: BasePart): boolean return live[part] ~= nil end
-- o = { lift = altura, pitch = tom da voz, color = cor da borda, hold = segundos a mais, quiet = sem som }
function M.say(part: BasePart, text: string, o: { lift: number?, pitch: number?, color: Color3?, hold: number?, quiet: boolean? }?)
	local opt = o or {}
	M.hush(part, true)
	count += 1
	local my = count
	local bb = Instance.new("BillboardGui")
	bb.Name = "Balloon"
	-- largura e letra fixas em pontos de tela: lê igual de perto e de longe, no celular e no PC
	bb.Size = UDim2.fromOffset(236, 76) bb.SizeOffset = Vector2.new(0, 0.5) bb.StudsOffsetWorldSpace = Vector3.new(0, opt.lift or 3, 0)
	bb.LightInfluence = 0 bb.AlwaysOnTop = true bb.MaxDistance = 70 bb.Adornee = part
	local box = UI.frame(bb, { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), BackgroundColor3 = T.bg, BackgroundTransparency = 0.08 })
	UI.px(box, opt.color or T.line)
	UI.new("UIPadding", box, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) })
	local pop = UI.new("UIScale", box, { Scale = 0.6 }) :: UIScale
	local l = UI.label(box, text, { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center })
	UI.new("UISizeConstraint", l, { MaxSize = Vector2.new(212, 200) })
	bb.Parent = part
	live[part] = { bb = bb, pop = pop, token = my }
	UI.tween(pop, 0.16, { Scale = 1 })
	task.spawn(function()
		local n = utf8.len(text) or #text
		local i = 0
		while i < n do
			local e = live[part]
			if not e or e.token ~= my or not bb.Parent then return end
			i = math.min(n, i + 2)
			l.MaxVisibleGraphemes = i
			if not opt.quiet and i % 4 == 0 then Sfx.play("talk", 0.12, 0.7, opt.pitch or 1) end
			task.wait(0.035)
		end
		l.MaxVisibleGraphemes = -1
		task.wait(M.seconds(text) + (opt.hold or 0))
		local e = live[part]
		if e and e.token == my then M.hush(part) end
	end)
end
-- começou um filme, uma cena ou uma conversa: nenhum balão fica por cima
local lp = Players.LocalPlayer
for _, a in { "Cinema", "Dialog" } do
	lp:GetAttributeChangedSignal(a):Connect(function()
		if lp:GetAttribute(a) then for part in table.clone(live) do M.hush(part, true) end end
	end)
end
return M
