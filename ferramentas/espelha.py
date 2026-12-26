# Copia o código de .obra/fundacao para copia-studio, só o que mudou. Use depois que o Studio já recebeu o mesmo código. Uso: espelha.py [pasta da obra]
import os, sys
F, C = (sys.argv[1].rstrip('/') + '/' if len(sys.argv) > 1 else 'C:/cardsParry/.obra/fundacao/'), 'C:/cardsParry/copia-studio/'
n = 0
for raiz in ('ReplicatedFirst', 'ReplicatedStorage', 'ServerScriptService', 'StarterPlayer'):
    for d, _, fs in os.walk(F + raiz):
        for f in fs:
            if not f.endswith('.luau'): continue
            r = os.path.relpath(os.path.join(d, f), F).replace('\\', '/')
            s = open(F + r, encoding='utf-8', newline='').read().replace('\r\n', '\n')
            p = C + r
            v = open(p, encoding='utf-8', newline='').read().replace('\r\n', '\n') if os.path.exists(p) else None
            if v == s: continue
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, 'w', encoding='utf-8', newline='').write(s.replace('\n', '\r\n'))
            n += 1
print(n, 'arquivos espelhados')
