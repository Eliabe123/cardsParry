# Compara uma pasta de codigo com copia-studio e escreve partes de ate ~14 KB que levam SO o que mudou para o Studio.
# Confere a soma antes (o Studio tem de estar igual a copia-studio) e depois (tem de ficar igual a pasta). Cria script novo,
# apaga o que saiu e divide o que e grande em passos. Cole parte1, parte2... e por ultimo troca.luau.
# Mais curto (gasta menos): cole curta1, curta2... A função que confere e troca mora em ServerStorage.cardsParry.Cola (ferramentas/Cola.luau);
# a última curta já faz a troca e devolve a soma geral.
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
# Cada parte escreve numa cesta (ServerStorage.cardsParryNovo), que nao roda. So a ultima, troca.luau, confere tudo e poe no lugar:
# se a colagem parar no meio, o jogo continua inteiro, e rodar de novo uma parte ja feita nao estraga nada.
CAB = '''local P = PARTE
local function soma(s) local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local SS = game:FindFirstChild("ServerStorage")
local cesta = SS:FindFirstChild("cardsParryNovo")
if not cesta then cesta = Instance.new("Folder") cesta.Name = "cardsParryNovo" cesta.Parent = SS end
local out = {}
for _, m in P do
	local chave = table.concat(m.path, "/")
	local alvo = cesta:FindFirstChild(chave)
	local src = ""
	if alvo then src = alvo.Source
	else
		local o: any = game
		for _, k in m.path do o = if o then o:FindFirstChild(k) else nil end
		if not o and not m.cria then error("nao achei " .. chave) end
		if o then src = o.Source end
	end
	if alvo and (alvo:GetAttribute("Passo") or 0) >= m.k then out[#out + 1] = m.path[#m.path] .. " (ja estava)" continue end
	if soma(src) ~= m.antes then error("diferente do disco: " .. chave .. " " .. #src) end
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
	if soma(s) ~= m.depois then error("soma final errada: " .. chave) end
	if m.fim then local ok, e = loadstring(s) if not ok then error(chave .. ": " .. tostring(e)) end end
	if not alvo then alvo = Instance.new("ModuleScript") alvo.Name = chave alvo.Parent = cesta end
	alvo.Source = s
	alvo:SetAttribute("Passo", m.k)
	out[#out + 1] = m.path[#m.path]
end
return "ok " .. table.concat(out, ", ")'''
TROCA = '''-- confere a cesta inteira e troca tudo de uma vez
local L = LISTA
local function soma(s) local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local SS = game:FindFirstChild("ServerStorage")
local cesta = SS:FindFirstChild("cardsParryNovo")
if not cesta then error("sem cesta") end
local function acha(caminho) local o: any = game for _, k in string.split(caminho, "/") do o = if o then o:FindFirstChild(k) else nil end return o end
local ruim = {}
for _, m in L do
	local o, n = acha(m[1]), cesta:FindFirstChild(m[1])
	if soma(if o then o.Source else "") ~= m[3] then ruim[#ruim + 1] = "mudou no meio: " .. m[1] end
	if m[4] and (not n or soma(n.Source) ~= m[4]) then ruim[#ruim + 1] = "falta na cesta: " .. m[1] end
end
if #ruim > 0 then error(table.concat(ruim, " | ")) end
local criados, mudados, apagados = 0, 0, 0
for _, m in L do
	local o = acha(m[1])
	if not m[4] then o:Destroy() apagados += 1 continue end
	if not o then
		local pai: any = game
		local ks = string.split(m[1], "/")
		for i = 1, #ks - 1 do
			local f = pai:FindFirstChild(ks[i])
			if not f then f = Instance.new("Folder") f.Name = ks[i] f.Parent = pai end
			pai = f
		end
		o = Instance.new(m[2]) o.Name = ks[#ks]
		o.Source = cesta:FindFirstChild(m[1]).Source
		o.Parent = pai
		criados += 1
	else o.Source = cesta:FindFirstChild(m[1]).Source mudados += 1 end
end
cesta:Destroy()
return ("trocado: %d criados, %d mudados, %d apagados"):format(criados, mudados, apagados)'''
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
        out.append(op(path, '%sk=%d,antes=%d,depois=%d,%sh={%s}' % (cria, n + 1, soma(antes), soma('\n'.join(txt)), 'fim=true,' if n == len(grupos) - 1 else '', corpo)))
    assert '\n'.join(txt) == b, rel
    return out
velho, novo = arquivos(COP), arquivos(LAB)
ops, n, lista, apaga = [], 0, [], []
for rel in sorted(novo):
    a, b = velho.get(rel), novo[rel]
    if a == b: continue
    n += 1
    if a is None: print('novo:', rel)
    ops += passos(rel, a, b)
    path, cl = nome(rel)
    lista.append('{"%s","%s",%d,%d}' % ('/'.join(path), cl, soma(a or ''), soma(b)))
# so apaga dentro das pastas que a copia tem (as obras nao guardam o ServerStorage, onde ficam os papeis e as ferramentas)
tem = {r.split('/')[0] for r in novo}
for rel in sorted(r for r in set(velho) - set(novo) if r.split('/')[0] in tem):
    print('apaga:', rel); n += 1
    lista.append('{"%s","",%d}' % ('/'.join(nome(rel)[0]), soma(velho[rel])))
    apaga.append(op(nome(rel)[0], 'k=1,antes=%d,apaga=true' % soma(velho[rel])))
partes, cur = [], []
for o in ops:
    if cur and sum(map(len, cur)) + len(o) > CHEIO: partes.append(cur); cur = []
    cur.append(o)
if cur: partes.append(cur)
os.makedirs(SAI, exist_ok=True)
for f in glob.glob(SAI + '/parte*.luau') + glob.glob(SAI + '/curta*.luau'): os.remove(f)
for i, c in enumerate(partes, 1):
    fim = i == len(partes)
    open('%s/curta%d.luau' % (SAI, i), 'w', encoding='utf8', newline='\n').write('return require(game.ServerStorage.cardsParry.Cola)({' + ',\n'.join(c + (apaga if fim else [])) + '}' + (', true' if fim else '') + ')')
for i, c in enumerate(partes, 1):
    open('%s/parte%d.luau' % (SAI, i), 'w', encoding='utf8', newline='\n').write(CAB.replace('PARTE', '{' + ',\n'.join(c) + '}', 1))
open(SAI + '/troca.luau', 'w', encoding='utf8', newline='\n').write(TROCA.replace('LISTA', '{' + ','.join(lista) + '}', 1))
print(n, 'scripts em', len(partes), 'partes; a maior tem', max([len(open('%s/parte%d.luau' % (SAI, i + 1), encoding='utf8').read()) for i in range(len(partes))] or [0]), 'letras')
