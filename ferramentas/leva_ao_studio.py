# Compara o laboratorio (.lab) com copia-studio e escreve um script que aplica SO as linhas mudadas no Studio.
# Confere a soma antes (o Studio tem de estar igual a copia-studio) e depois (tem de ficar igual ao .lab).
# uso: python leva_ao_studio.py <pasta de saida>  -> parte1.luau, parte2.luau ... (ate ~14 KB cada)
import difflib, os, sys
LAB, COP = 'C:/cardsParry/.lab', 'C:/cardsParry/copia-studio'
def soma(s):
    a = 7
    for b in s.encode('utf8'): a = (a * 31 + b) % 1000000007
    return a
def longa(t):
    n = 1
    while ']' + '=' * n + ']' in t or t.endswith(']' + '=' * n): n += 1
    return '[' + '=' * n + '[\n' + t + ']' + '=' * n + ']'
CAB = '''local P = PARTE
local function soma(s) local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local todo, out = {}, {}
for _, m in P do
	local o: any = game
	for _, k in m.path do o = o:FindFirstChild(k) if not o then error("nao achei " .. table.concat(m.path, "/")) end end
	local src = o.Source
	if soma(src) ~= m.antes then error("diferente do disco: " .. o:GetFullName() .. " " .. #src) end
	local lines = string.split(src, "\\n")
	for i = #m.h, 1, -1 do
		local h = m.h[i]
		local novo = if h[3] == "" then {} else string.split(string.sub(h[3], 1, -2), "\\n")
		local r = {}
		for k = 1, h[1] - 1 do r[#r + 1] = lines[k] end
		for _, l in novo do r[#r + 1] = l end
		for k = h[2] + 1, #lines do r[#r + 1] = lines[k] end
		lines = r
	end
	local s = table.concat(lines, "\\n")
	if soma(s) ~= m.depois then error("soma final errada: " .. o:GetFullName()) end
	local ok, e = loadstring(s)
	if not ok then error(o.Name .. ": " .. tostring(e)) end
	todo[#todo + 1] = { o, s }
end
for _, t in todo do t[1].Source = t[2] out[#out + 1] = t[1].Name end
return "ok " .. table.concat(out, ", ")'''
mods = []
for d, _, fs in os.walk(LAB):
    for f in fs:
        p = os.path.join(d, f).replace('\\', '/')
        rel = p[len(LAB) + 1:]
        q = COP + '/' + rel
        # no disco o git troca o fim de linha; no Studio e sempre \n
        a = open(q, encoding='utf8', newline='').read().replace('\r\n', '\n') if os.path.exists(q) else None
        b = open(p, encoding='utf8', newline='').read().replace('\r\n', '\n')
        if a == b: continue
        if a is None: print('NOVO (criar na mao):', rel); continue
        A, B = a.split('\n'), b.split('\n')
        hs = []
        for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, A, B, autojunk=False).get_opcodes():
            if op == 'equal': continue
            hs.append('{%d,%d,%s}' % (i1 + 1, i2, '""' if j1 == j2 else longa('\n'.join(B[j1:j2]) + '\n')))
        path = rel.replace('.luau', '').split('/')
        mods.append('{path={%s},antes=%d,depois=%d,h={%s}}' % (','.join('"%s"' % x for x in path), soma(a), soma(b), ','.join(hs)))
out, cur = [], []
for m in mods:
    if cur and sum(map(len, cur)) + len(m) > 14000: out.append(cur); cur = []
    cur.append(m)
if cur: out.append(cur)
for i, c in enumerate(out, 1):
    open('%s/parte%d.luau' % (sys.argv[1], i), 'w', encoding='utf8', newline='\n').write(CAB.replace('PARTE', '{' + ',\n'.join(c) + '}', 1))
print(len(mods), 'scripts em', len(out), 'partes')
