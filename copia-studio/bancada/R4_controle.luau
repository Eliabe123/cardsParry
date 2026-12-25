--!nocheck
-- Revisão R4: controle. B volta nas páginas do título, e em nenhuma tela o direcional alcança botão que está embaixo de outra janela.
local A = require("./D_apoio")
local Tela = A.Tela
local ok, bad = 0, 0
local function is(v, what) if v then ok += 1 else bad += 1 print("  FALHA " .. what) end end
local function press(d, name) d.press(name) return true end
do
	local d = A.new({ intro = true, players = { { level = 8, deck = { "brasinha" }, past = "cacador" } } })
	A.wait(5)
	for _, page in { "^JOGAR", "^Visual", "^Créditos" } do
		A.tap(d, page) A.wait(1)
		is(d.findBtn("^Voltar"), page .. " abriu com Voltar")
		is(press(d, "Cancel"), "achou a ação Cancel") A.wait(1)
		is(d.findBtn("^JOGAR") and not d.findBtn("^Voltar"), "B volta de " .. page .. " ao título")
	end
	press(d, "Cancel") A.wait(1)
	is(d.findBtn("^JOGAR"), "B no título não faz nada")
	for _, e in A.errors(d) do is(false, e) end
end
local SKIP = { Interact = true, TestPanel = true, Toasts = true }
local function chain(o) local c = {} while o and o.ClassName ~= "ScreenGui" do table.insert(c, 1, o) o = o.Parent end return c end
-- a está na frente de b? compara o primeiro irmão diferente
local function infront(a, b)
	local x, y = chain(a), chain(b)
	for i = 1, math.min(#x, #y) do if x[i] ~= y[i] then
		local p, q = x[i].ZIndex or 1, y[i].ZIndex or 1
		if p ~= q then return p > q end
		local ks = x[i].Parent:GetChildren()
		return table.find(ks, x[i]) > table.find(ks, y[i])
	end end
	return false
end
for _, file in { "./D_cenas", "./R4_cenas" } do for _, c in require(file) do
	local good, d = pcall(c.run, A)
	if not good then is(false, c.name .. ": " .. tostring(d):sub(1, 200)) continue end
	local top = nil
	local function usable(g)
		local t = {}
		for _, b in g:GetDescendants() do if (b.ClassName == "TextButton" or b.ClassName == "ImageButton") and b.Active and b.Selectable ~= false and Tela.shown(b) then table.insert(t, b) end end
		return t
	end
	for _, g in Tela.layout(d) do if not SKIP[g.Name] and #usable(g) > 0 and (not top or g.DisplayOrder > top.DisplayOrder) then top = g end end
	if not top then continue end
	for _, b in usable(top) do
		local s = Tela.shown(b)
		local x, y = s.x + s.w / 2, s.y + s.h / 2
		for _, f in top:GetDescendants() do
			if f.ClassName == "Frame" and f.Visible and (f.BackgroundTransparency or 0) < 0.6 and not b:IsDescendantOf(f) and not f:IsDescendantOf(b) then
				local r = Tela.shown(f)
				if r and r.w > 100 and r.h > 60 and x > r.x and x < r.x + r.w and y > r.y and y < r.y + r.h and infront(f, b) then
					is(false, ("%s [%s]: '%s' está embaixo de %s"):format(c.name, top.Name, d.textOf(b), f.Name)) break
				end
			end
		end
	end
	ok += 1
end end
print(("R4_controle: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
