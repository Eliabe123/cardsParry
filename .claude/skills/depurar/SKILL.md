---
name: depurar
description: Use sempre que algo não funcionar como esperado, mesmo que pareça simples. Teste vermelho, erro no Studio, comportamento estranho relatado pelo dono, número que não bate, ou segunda tentativa de corrigir a mesma coisa.
---

# Depurar

Objetivo: achar a **causa**, não calar o sintoma. Correção por tentativa costuma esconder o erro e criar outro, e a próxima IA não sabe o que aconteceu.

## Passos
1. **Repetir.** Escrever o menor teste ou passo a passo que mostra o erro toda vez. Sem isso, não dá para saber se corrigiu.
2. **Dizer a diferença.** "Esperado: `Hit`. Veio: `Parry`. Só no 2º golpe."
3. **Três hipóteses**, cada uma com o experimento mais barato que a derruba.
4. **Um experimento por vez.** Duas mudanças juntas não provam nada. Desfazer o que não ajudou.
5. **Causa em uma frase**, que explique todos os sinais. Se um sinal ficou de fora, ainda não é a causa.
6. **Corrigir na origem**, com o teste do passo 1 virando permanente.
7. **Procurar irmãos.** O mesmo erro existe em outro lugar? `docs/ia/erros-luau.md` lista os mais comuns.

## Formato no HANDOFF.md
```text
Erro: contra-ataque dispara com 1 Esquiva no meio
Repete com: caso "Uma Esquiva Perfeita no meio" em tests/casos/defesa_combo.json
H1 earnsCounter aceita PerfectDodge      -> ler a função            -> descartada
H2 o cliente manda a lista sem a Esquiva -> imprimir o que chega     -> CONFIRMADA
H3 o servidor julga o combo anterior     -> comparar TurnNonce       -> não precisou
Causa: o relatório era montado antes do último golpe fechar.
```

## Quando parar
Depois de 3 tentativas sem confirmar uma hipótese, desfazer tudo e escolher um caminho:
* Falta informação: acrescentar registro temporário e pedir ao dono **um** teste específico.
* A regra está confusa: usar `analise-de-mecanica`.
* Está travado de verdade: abrir conversa nova com nível N4 (`docs/ia/modelos-e-tokens.md`), levando só o quadro acima. Contexto limpo resolve mais que insistência.

Nunca afrouxar o teste, engolir o erro com `pcall` vazio ou colocar espera a mais "para dar tempo".
