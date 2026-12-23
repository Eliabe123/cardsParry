---
name: revisao-de-codigo
description: Use quando houver pedido REVISAR na conversa, em qualquer mudança de save, compra ou item entre jogadores, ou quando o dono pedir para analisar o projeto ou procurar problemas.
---

# Revisão de Código

Objetivo: achar o que quebra, não o que é diferente do seu gosto.

## Preparar
`git add -N .` e `git diff main`, para ver também os arquivos novos. Ler a planta da Issue. Rodar `python3 scripts/verificar.py`.

**Conversa nova, sem ler a explicação de quem fez.** Ler a regra, depois a mudança, e só então a planta. Quem lê a explicação antes tende a concordar com ela.

## Procurar, nesta ordem
1. **Perda ou cópia de item:** clique duplo, reconexão, servidor caindo entre dois saves, migração.
2. **Trapaça:** Remote sem validação, cliente mandando resultado, preço ou dono.
3. **Dinheiro e regra do Roblox:** recibo entregue uma vez só, `ComplianceService`, chances na tela iguais às do sorteio.
4. **Travamento:** conexão não limpa, trabalho pesado por quadro, laço sem espera.
5. **Regra do jogo:** bate com `docs/jogo/`?
6. **Arquitetura:** `Core` importando `Plugins`, número fora da configuração, `Logic` usando API do Roblox.
7. **Teste** que passa sem testar nada.

## Sabotar
Em código crítico, trocar um `>` por `>=` ou apagar uma condição. Se nenhum teste cair, falta teste, e isso é um achado. Desfazer depois.

## Escrever
Cada achado: gravidade · `arquivo:linha` · cenário concreto que quebra · correção.

| Gravidade | Quando |
| :--- | :--- |
| `[BLOQUEANTE]` | Perda, cópia, trapaça, dinheiro, regra do Roblox ou erro que o jogador vê |
| `[MELHORIA]` | Vale fazer, mas não impede |
| `[PERGUNTA]` | Precisa de decisão |

Sem cenário concreto, não é achado. Não achou nada: dizer o que foi verificado. Terminar com `APROVADO` ou `AJUSTAR` na `docs/trabalho/CONVERSA.md`. A palavra final é do dono.
