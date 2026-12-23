---
name: balanceamento
description: Use ao criar ou mudar números do jogo, como dano, vida, AP, chances, XP, preços e tempo, ou quando algo parecer forte, fraco, lento ou rápido demais.
---

# Balanceamento

Objetivo: mudar número com motivo e prova, não por palpite.

## Passos
1. Escrever a **meta em sensação e em número**. Exemplo: "Boss inicial: iniciante vence 1 em cada 3, em até 7 minutos".
2. Medir como está: `python3 scripts/combat_sim.py` para luta, `python3 scripts/coop_sim.py` para grupo, ou uma conta curta para sorteio e economia.
3. Mudar **um número por vez** e medir de novo.
4. Ver os extremos: iniciante e experiente, só Parry e só Esquiva, sozinho e em grupo **misto**, carta comum e secreta, sem passe e com 3x de drop.
5. Atualizar `BalanceConfig.luau` e, se a regra mudou, o arquivo em `docs/jogo/`.
6. `python3 scripts/referencia.py` vai acusar os casos de ouro. Olhar o que mudou e só então usar `--gravar`.
7. Registrar antes e depois em `docs/tecnico/simulacao.md`.

## Contas úteis
* Tentativas para 50% de chance: `ln(0,5) / ln(1 − p)`. Com 5%, 14. Com 10%, 7.
* Tempo até o item = tentativas × minutos por tentativa. Decidir pelo tempo, não pela porcentagem.
* Moeda: somar quanto entra e quanto sai por hora. Se só entra, os preços do mercado disparam.

## Sinais de problema
* Uma opção é melhor em todos os perfis de jogador.
* A mesma ação é repetida o turno inteiro.
* A luta comum passa de 90 segundos.
* Quem paga termina o conteúdo em metade do tempo.

O simulador usa jogadores supostos. Quando existir teste real, trocar os perfis pelos números medidos. Marcar palpite com `[INICIAL]`.
