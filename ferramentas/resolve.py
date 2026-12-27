# Resolve trechos em disputa. uso em python: from resolve import resolve; resolve(arquivo, [texto novo de cada trecho, em ordem], raiz=...)
import re
def resolve(rel, novos, raiz='C:/cardsParry/.obra/junta'):
    p = raiz + '/' + rel
    s = open(p, encoding='utf-8', newline='').read()
    pat = re.compile(r'<<<<<<< MINHA\n(.*?)=======\n(.*?)>>>>>>> OUTRA\n', re.S)
    achados = pat.findall(s)
    assert len(achados) == len(novos), '%s: %d trechos, %d respostas' % (rel, len(achados), len(novos))
    it = iter(novos)
    def f(m):
        n = next(it)
        return n(m.group(1), m.group(2)) if callable(n) else n
    s = pat.sub(f, s)
    assert '<<<<<<<' not in s and '>>>>>>>' not in s
    open(p, 'w', encoding='utf-8', newline='').write(s)
    print('ok', rel)
