# troca_em.py: troca exata de trechos num arquivo da obra. Uso (de outro script): from troca_em import troca; troca(arquivo, [(velho, novo), ...])
# Para se um trecho não existe, ou existe duas vezes. Guarda o fim de linha que o arquivo já usa.
RAIZ = "C:/cardsParry/.obra/graca/"
def troca(p, pares, raiz=RAIZ):
    p = raiz + p
    b = open(p, "rb").read().decode("utf-8"); nl = "\r\n" if "\r\n" in b else "\n"; t = b.replace("\r\n", "\n")
    for a, n in pares:
        assert t.count(a) == 1, (p, t.count(a), a[:110])
        t = t.replace(a, n)
    open(p, "wb").write(t.replace("\n", nl).encode("utf-8"))
