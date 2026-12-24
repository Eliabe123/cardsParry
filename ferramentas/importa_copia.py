# Le as partes exportadas do Studio (ServerStorage.cardsParry.Exportador) e atualiza copia-studio/.
# Uso: python -I importa_copia.py arquivo1.txt arquivo2.txt ...
# So apaga script antigo da copia com --completa (exportacao inteira) e com TODAS as partes. O delta nunca apaga.
import json, os, sys

RAIZ = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "copia-studio")
EXT = {"ModuleScript": ".luau", "Script": ".server.luau", "LocalScript": ".client.luau"}


def ler(caminho):
    bruto = open(caminho, encoding="utf-8").read()
    ini = bruto.index('{"')
    obj, _ = json.JSONDecoder().raw_decode(bruto[ini:])
    return obj


def main(arquivos, completa):
    partes, total, count = {}, None, None
    for a in arquivos:
        o = ler(a)
        partes[o["part"]] = o["scripts"]
        total, count = o["total"], o["count"]
    faltam = [i for i in range(1, total + 1) if i not in partes]
    novos, mudou = {}, []
    for lista in partes.values():
        for nome, classe, fonte in lista:
            rel = nome.replace(".", os.sep) + EXT.get(classe, ".luau")
            novos[rel] = fonte
    for rel, fonte in sorted(novos.items()):
        cam = os.path.join(RAIZ, rel)
        os.makedirs(os.path.dirname(cam), exist_ok=True)
        antes = open(cam, encoding="utf-8", newline="").read() if os.path.exists(cam) else None
        fonte = fonte.replace("\r\n", "\n")
        if antes != fonte:
            mudou.append(("novo  " if antes is None else "mudou ") + rel)
            with open(cam, "w", encoding="utf-8", newline="") as f:
                f.write(fonte)
    print(f"partes {sorted(partes)} de {total}; scripts {len(novos)} de {count}")
    for m in mudou:
        print("  " + m)
    if not completa:
        return
    if faltam:
        print("FALTAM partes:", faltam, "(nada foi apagado)")
        return
    linhas = []
    for base, _, arqs in os.walk(RAIZ):
        for a in arqs:
            if not a.endswith(".luau"):
                continue
            rel = os.path.relpath(os.path.join(base, a), RAIZ)
            if rel not in novos:
                os.remove(os.path.join(base, a))
                print("  apagado " + rel)
    for rel, fonte in sorted(novos.items()):
        linhas.append(f"{rel} | {len(fonte)}")
    open(os.path.join(RAIZ, "_conferencia.txt"), "w", encoding="utf-8").write("\n".join(linhas) + "\n")


main([a for a in sys.argv[1:] if a != "--completa"], "--completa" in sys.argv)
