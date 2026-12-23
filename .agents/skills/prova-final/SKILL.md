---
name: prova-final
description: Use antes de dizer que qualquer passo ou Issue está pronto, antes de passar o bastão e quando o dono perguntar se algo funciona. Mostra o que foi provado, o que não foi e tenta quebrar o que é crítico.
---

# Prova Final

Objetivo: o dono e a outra IA conseguem confiar no "pronto" sem refazer a conferência.

## Passos
1. `python3 scripts/verificar.py`. `FALHOU` volta para o trabalho. `NÃO RODOU` é dito com todas as letras.
2. Abrir o critério de aceite no `docs/trabalho/ROADMAP.md` e responder **item por item**.
3. Risco crítico: fazer 3 ataques e sabotar 1 linha para ver se algum teste cai.
4. Escrever no `HANDOFF.md`, no formato abaixo.

## Formato
```text
Issue #45, passo 2 de 7
PROVA: 7 passou
Critério                                   Resultado
Ninguém espera mais de 20 s para agir      [TESTADO] TurnGate.spec, caso "tempo esgotado"
Um sai e a luta segue justa                [TESTADO] grupo.json, 4 -> 3 pessoas
Fica bom no celular                        [SUPOSIÇÃO] ninguém abriu em aparelho real
Ataques: confirmar duas vezes (ignorado) · sair no último golpe (prêmio 1 vez) · mandar AP -5 (recusado)
Para o dono testar em 2 minutos: abrir a cena de teste com 2 celulares e deixar um parado
```

## Três ataques
* **Trapaceiro:** negativo, enorme, repetido, de outro jogador, `NaN`.
* **Azar:** sair, cair a internet, servidor fechar entre duas linhas.
* **Impaciente:** apertar sem parar, abrir duas telas, clicar antes de carregar.

O terceiro achou o maior furo do Parry. A história está em `docs/ia/exemplo-completo.md`.

## O que nunca vira prova
"Deve funcionar", "o código está correto", teste que só roda sem comparar nada, e qualquer nota sobre diversão ou beleza. Isso é do dono.
