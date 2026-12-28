--!strict
-- O pedaço do painel de resultado (Lib/ResultPanel) que é das Provas do Bento: a fala dele, as três estrelas caindo, o que valeu e os botões
-- "Outra vez" e "Próxima". O servidor já decidiu tudo (Plugins/TrialService, rewards.extra).
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Sfx = require(script.Parent.Sfx)
local C = require(RS.Shared.Configs.Trials)
local R = require(RS.Shared.Logic.TrialRules)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Text = require(RS.Shared.Configs.Text)
local Net = require(RS.Shared.NetClient)
local M = {}
local T = UI.T
local MID = Enum.TextXAlignment.Center
local DIM = Color3.fromRGB(86, 80, 108)

-- desenha a partir de y e devolve o y de baixo. close = sai da arena (a próxima prova só começa depois)
function M.trial(f: Frame, y: number, ex: any, width: number, close: () -> ()): number
	local q = C.ById[ex.id]
	if not q then return y end
	local pad = 14
	local function line(text: string, color: Color3, size: number, h: number, delay: number)
		local l = UI.label(f, text, { Size = UDim2.new(1, -2 * pad, 0, h), Position = UDim2.fromOffset(pad, y), TextXAlignment = MID, TextSize = size, Font = T.fontBold, TextColor3 = color, ZIndex = 51 })
		l.Visible = false
		task.delay(delay, function() if l.Parent then l.Visible = true end end)
		y += h + 3
	end
	line(Text.pick(q.name), T.dim, 13, 16, 0.2)
	line(Text.pick(if ex.won then C.Text.passed[math.clamp(ex.stars, 1, 3)] else C.Text.failed), T.text, 15, 34, 0.35)
	-- as estrelas caem uma a uma, cada uma um tom acima; a que faltou fica apagada no lugar
	for i = 1, 3 do
		local on = i <= ex.stars
		local x = width / 2 + (i - 2) * 56
		local holder = UI.frame(f, { Name = "Star" .. i, Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y + 22), BackgroundTransparency = 1, ZIndex = 52 })
		holder:SetAttribute("On", on)
		local art = Icons.put(holder, "star", 40, UDim2.new(), 52)
		if not on then for _, d in art:GetDescendants() do if d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundColor3 = DIM end end end
		if not on then continue end
		holder.Visible = false
		task.delay(0.55 + i * 0.32, function()
			if not holder.Parent then return end
			holder.Visible = true
			holder.Position = UDim2.fromOffset(x, y - 60)
			holder.Rotation = -40
			UI.tween(holder, 0.26, { Position = UDim2.fromOffset(x, y + 22), Rotation = 0 }, Enum.EasingStyle.Back)
			Sfx.play("reveal", 0.02, 0.8, 0.8 + i * 0.2)
		end)
	end
	y += 48
	-- as três condições: visto ou traço, e não só a cor
	local rows = {
		Text.pick(C.Text.win),
		Text.pick(C.Text.turns):format(q.turns) .. (if ex.won then ("  (%d)"):format(ex.turns) else ""),
		Text.pick(R.extra(q)),
	}
	for i, text in rows do
		local ok = ex.ok and ex.ok[i] == true
		local row = UI.frame(f, { Name = "Cond" .. i, Size = UDim2.new(1, -2 * pad, 0, 20), Position = UDim2.fromOffset(pad, y), BackgroundTransparency = 1, ZIndex = 51 })
		if ok then Icons.put(row, "check", 16, UDim2.fromOffset(2, 2), 52) else UI.frame(row, { Size = UDim2.fromOffset(10, 3), Position = UDim2.fromOffset(5, 9), BackgroundColor3 = T.dim, ZIndex = 52 }) end
		UI.label(row, text, { Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(26, 0), TextSize = 13, TextColor3 = if ok then T.text else T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 52 })
		y += 21
	end
	y += 4
	if ex.gain > 0 then
		local text = Text.pick(C.Text.got):format(ex.gold, ex.materials) .. (if ex.seals then "  ·  " .. Text.pick(C.Text.seals):format(ex.seals) else "")
		line(text, T.accent, 14, 18, 1.7)
		for _, id in ex.titles or {} do
			local it = Cosmetics.Items[id]
			if it and it.kind == "title" then line(Text.pick(C.Text.newTitle):format(Text.pick(it.name)), T.good, 14, 18, 1.9) end
		end
	elseif ex.won then line(Text.pick(C.Text.noNew), T.dim, 12, 16, 1.7) end
	-- de novo na hora (perder não custa nada), ou a próxima
	local nxt = if ex.won then C.List[q.n + 1] else nil
	local used = false
	local function go(id: string)
		if used then return end
		used = true
		close()
		task.delay(0.9, function() Net.fire("TrialStart", { id = id }) end)
	end
	local wide = if nxt then (width - 2 * pad - 8) / 2 else width - 2 * pad
	local again = UI.button(f, Text.pick(C.Text.again), function() go(q.id) end, { Name = "Again", Size = UDim2.fromOffset(wide, 44), Position = UDim2.fromOffset(pad, y + 2), TextSize = 15, ZIndex = 52 })
	if nxt then UI.gold(UI.button(f, Text.pick(C.Text.next), function() go(nxt.id) end, { Name = "Next", Size = UDim2.fromOffset(wide, 44), Position = UDim2.fromOffset(pad + wide + 8, y + 2), TextSize = 15, ZIndex = 52 }), true)
	else UI.gold(again, true) end
	return y + 52
end
return M
