# Guarda no git a obra que ainda nao foi para o Studio (a pasta .obra fica fora do git): copia so os arquivos novos ou mudados.
# uso: python ferramentas/guarda_obra.py graca   ->  docs/trabalho/graca/obra/...
# para refazer: cp -r copia-studio .obra/graca && cp -r docs/trabalho/graca/obra/. .obra/graca/
import os, shutil, sys
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
nome = sys.argv[1]
obra, base, dest = os.path.join(raiz, ".obra", nome), os.path.join(raiz, "copia-studio"), os.path.join(raiz, "docs", "trabalho", nome, "obra")
def ler(p):
    try:
        with open(p, "rb") as f: return f.read().replace(b"\r\n", b"\n")
    except FileNotFoundError: return None
if os.path.isdir(dest): shutil.rmtree(dest)
n = 0
for d, _, fs in os.walk(obra):
    for f in fs:
        if not f.endswith((".luau", ".md", ".json", ".py", ".sh")): continue
        p = os.path.join(d, f); rel = os.path.relpath(p, obra)
        novo = ler(p)
        if novo != ler(os.path.join(base, rel)):
            alvo = os.path.join(dest, rel); os.makedirs(os.path.dirname(alvo), exist_ok=True)
            with open(alvo, "wb") as g: g.write(novo)
            n += 1; print("  " + rel.replace("\\", "/"))
print(f"{n} arquivos guardados")
