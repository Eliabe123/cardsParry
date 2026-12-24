# Compara uma pasta de codigo com copia-studio e escreve partes de ate ~14 KB que levam SO o que mudou para o Studio.
# Confere a soma antes (o Studio tem de estar igual a copia-studio) e depois (tem de ficar igual a pasta). Cria script novo,
# apaga o que saiu e divide o que e grande em passos.
# uso: python -X utf8 leva_ao_studio.py <pasta de saida> [pasta do codigo, padrao .obra/fundacao]
import difflib, glob, os, sys
COP = 'C:/cardsParry/copia-studio'
SAI = sys.argv[1]
LAB = (sys.argv[2] if len(sys.argv) > 2 else 'C:/cardsParry/.obra/fundacao').replace('\\', '/').rstrip('/')
RAIZES = ('ReplicatedFirst', 'ReplicatedStorage', 'ServerScriptService', 'ServerStorage', 'StarterGui', 'StarterPlayer')
CHEIO = 13500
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
local fonte, ordem, out = {}, {}, {}
for _, m in P do
	local o: any = game
	for i, k in m.path do
		local f = o:FindFirstChild(k)
		if not f then
			if not m.cria then error("nao achei " .. table.concat(m.path, "/")) end
			f = Instance.new(if i == #m.path then m.cria else "Folder")
			f.Name = k f.Parent = o
		end
		o = f
	end
	local src = fonte[o] or o.Source
	if m.cria and src == "return nil" or m.cria and src == "-- Hello world!" then src = "" end
	if soma(src) ~= m.antes then error("diferente do disco: " .. o:GetFullName() .. " " .. #src) end
	if m.apaga then fonte[o] = false ordem[#ordem + 1] = o continue end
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
	if m.fim then local ok, e = loadstring(s) if not ok then error(o.Name .. ": " .. tostring(e)) end end
	if fonte[o] == nil then ordem[#ordem + 1] = o end
	fonte[o] = s
end
for _, o in ordem do
	out[#out + 1] = o.Name .. (if fonte[o] == false then " (apagado)" else "")
	if fonte[o] == false then o:Destroy() else o.Source = fonte[o] end
end
return "ok " .. table.concat(out, ", ")'''
def arquivos(raiz):
    r = {}
    for topo in RAIZES:
        for d, _, fs in os.walk(raiz + '/' + topo):
            for f in fs:
                if f.endswith('.luau'):
                    p = os.path.join(d, f).replace('\\', '/')
                    # no disco o git troca o fim de linha; no Studio e sempre \n
                    r[p[len(raiz) + 1:]] = open(p, encoding='utf8', newline='').read().replace('\r\n', '\n')
    return r
def nome(rel):
    p = rel[:-5]
    for fim, cl in (('.server', 'Script'), ('.client', 'LocalScript')):
        if p.endswith(fim): return p[:-len(fim)].split('/'), cl
    return p.split('/'), 'ModuleScript'
def op(path, extra): return '{path={%s},%s}' % (','.join('"%s"' % x for x in path), extra)
def passos(rel, a, b):
    path, cl = nome(rel)
    cria = 'cria="%s",' % cl if a is None else ''
    a = a or ''
    A, B = a.split('\n'), b.split('\n')
    # mudancas de baixo para cima; as grandes viram varias (a de cima entra por ultimo)
    hs = []
    for o, i1, i2, j1, j2 in reversed(difflib.SequenceMatcher(None, A, B, autojunk=False).get_opcodes()):
        if o == 'equal': continue
        blocos, cur = [], []
        for l in B[j1:j2]:
            if cur and sum(len(x) + 1 for x in cur) + len(l) > 9000: blocos.append(cur); cur = []
            cur.append(l)
        if cur: blocos.append(cur)
        if len(blocos) <= 1: hs.append((i1, i2, B[j1:j2]))
        else:
            hs.append((i1, i2, blocos[-1]))
            for bl in reversed(blocos[:-1]): hs.append((i1, i1, bl))
    grupos, cur = [], []
    for h in hs:
        if cur and sum(sum(len(l) + 1 for l in x[2]) + 20 for x in cur + [h]) > 9500: grupos.append(cur); cur = []
        cur.append(h)
    if cur: grupos.append(cur)
    out, txt = [], A
    for n, g in enumerate(grupos):
        antes = '\n'.join(txt)
        for i1, i2, ls in g: txt = txt[:i1] + ls + txt[i2:]  # de baixo para cima: os indices de cima continuam certos
        # no script as mudancas sao aplicadas da ultima para a primeira: grava em ordem de aplicacao invertida
        corpo = ','.join('{%d,%d,%s}' % (i1 + 1, i2, '""' if not ls else longa('\n'.join(ls) + '\n')) for i1, i2, ls in reversed(g))
        out.append(op(path, '%santes=%d,depois=%d,%sh={%s}' % (cria, soma(antes), soma('\n'.join(txt)), 'fim=true,' if n == len(grupos) - 1 else '', corpo)))
    assert '\n'.join(txt) == b, rel
    return out
velho, novo = arquivos(COP), arquivos(LAB)
ops, n = [], 0
for rel in sorted(novo):
    a, b = velho.get(rel), novo[rel]
    if a == b: continue
    n += 1
    if a is None: print('novo:', rel)
    ops += passos(rel, a, b)
# so apaga dentro das pastas que a copia tem (as obras nao guardam o ServerStorage, onde ficam os papeis e as ferramentas)
tem = {r.split('/')[0] for r in novo}
for rel in sorted(r for r in set(velho) - set(novo) if r.split('/')[0] in tem):
    print('apaga:', rel); n += 1
    ops.append(op(nome(rel)[0], 'apaga=true,antes=%d' % soma(velho[rel])))
partes, cur = [], []
for o in ops:
    if cur and sum(map(len, cur)) + len(o) > CHEIO: partes.append(cur); cur = []
    cur.append(o)
if cur: partes.append(cur)
os.makedirs(SAI, exist_ok=True)
for f in glob.glob(SAI + '/parte*.luau'): os.remove(f)
for i, c in enumerate(partes, 1):
    open('%s/parte%d.luau' % (SAI, i), 'w', encoding='utf8', newline='\n').write(CAB.replace('PARTE', '{' + ',\n'.join(c) + '}', 1))
print(n, 'scripts em', len(partes), 'partes; a maior tem', max([len(open('%s/parte%d.luau' % (SAI, i + 1), encoding='utf8').read()) for i in range(len(partes))] or [0]), 'letras')
