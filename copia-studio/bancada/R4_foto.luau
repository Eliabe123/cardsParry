--!nocheck
-- Revisão R4: folhas de fotos em vários tamanhos, idiomas e letras. uso: lune run R4_foto <pasta> <L> <A> <pt|en> <letra> <colunas> <por folha> [cena...]
-- Cada cena abre em português e troca de idioma com a tela aberta, como quem muda nas opções. Lista também os defeitos (Tela.audit).
local process = require("@lune/process")
local fs = require("@lune/fs")
local A = require("./D_apoio")
local a = process.args
local out, w, h, lang, ts, cols, per = a[1], tonumber(a[2]), tonumber(a[3]), a[4], tonumber(a[5]), tonumber(a[6]), tonumber(a[7])
local want = {} for i = 8, #a do table.insert(want, a[i]) end
local new, last = A.new, nil
A.new = function(o) o.w, o.h, o.touch = w, h, w < 1100 last = new(o) return last end
local list = {}
for _, f in { "./D_cenas", "./R4_cenas" } do for _, c in require(f) do table.insert(list, c) end end
local pages, n = {}, 0
local function flush()
	if #pages == 0 then return end
	n += 1
	local buf = { ("<!doctype html><body style='margin:0;background:#222;display:grid;grid-template-columns:repeat(%d,%dpx);gap:6px 6px'>"):format(cols, w) }
	for _, p in pages do table.insert(buf, ("<div style='color:#ff0;font:12px sans-serif'>%s<iframe src='%s.html' style='border:0;display:block;width:%dpx;height:%dpx'></iframe></div>"):format(p, p, w, h)) end
	local rows = math.ceil(#pages / cols)
	fs.writeFile(("%s/folha%02d_%dx%d.htm"):format(out, n, cols * (w + 6), rows * (h + 22)), table.concat(buf))
	table.clear(pages)
end
local bad = 0
for _, c in list do
	local go = #want == 0
	for _, q in want do if c.name:find("^" .. q .. "$") then go = true end end
	if not go or (c.name:find("_ts$") or c.name:find("_en$")) and #want == 0 then continue end
	local ok, d = pcall(c.run, A)
	if not ok then bad += 1 print("QUEBROU " .. c.name .. ": " .. tostring(d):sub(1, 300)) d = last end
	local st = d.me.account.settings
	if lang ~= "pt" or ts ~= 1 then st.language, st.textScale = lang, ts d.G.Data.push(d.me) A.wait(1.2) end
	A.Tela.layout(d) A.wait(0.3)
	A.save(d, out .. "/" .. c.name .. ".html", c.back)
	print("== " .. c.name)
	for _, e in A.errors(d) do bad += 1 print("  ERRO " .. e) end
	for _, e in A.Tela.audit(d) do print("  " .. e) end
	table.clear(A.K.errors)
	table.insert(pages, c.name)
	if #pages == per then flush() end
end
flush()
print("erros: " .. bad)
