# Soma de todos os scripts de uma copia no disco, para comparar com o Studio sem exportar nada.
# uso: python soma_geral.py [pasta] [-v]   -> imprime a soma geral (e, com -v, uma linha por script)
# No Studio, o mesmo calculo esta em ferramentas/soma_geral.luau (cole no execute_luau, modo Edit).
import os, sys
D = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] != '-v' else 'C:/cardsParry/copia-studio'
def soma(b):
    a = 7
    for x in b: a = (a * 31 + x) % 1000000007
    return a
linhas = []
for s in ('ReplicatedFirst', 'ReplicatedStorage', 'ServerScriptService', 'StarterPlayer'):
    for d, _, fs in os.walk(os.path.join(D, s)):
        for f in fs:
            if not f.endswith('.luau'): continue
            rel = os.path.relpath(os.path.join(d, f), D).replace('\\', '/').replace('.server.luau', '').replace('.client.luau', '').replace('.luau', '')
            linhas.append('%s %d' % (rel, soma(open(os.path.join(d, f), 'rb').read().replace(b'\r\n', b'\n'))))
linhas.sort()
if '-v' in sys.argv: print('\n'.join(linhas))
print(len(linhas), 'scripts, soma geral', soma('\n'.join(linhas).encode('utf8')))
