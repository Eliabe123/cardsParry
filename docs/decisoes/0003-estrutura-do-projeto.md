# Decisão 0003: Estrutura do Projeto

* **Data:** 2026-12-22
* **Status:** Aceita (pedido do dono)

## Contexto
O GDD tinha 44 mil caracteres em 15 seções, com regras novas corrigindo antigas. `CLAUDE.md` e `AGENTS.md` davam papéis diferentes às duas IAs, embora elas trabalhem em revezamento com o mesmo papel.

## Decisão
* `docs/jogo/`: 8 arquivos por assunto, cada regra em um só lugar.
* `AGENTS.md`: regra única das IAs. `CLAUDE.md` só importa.
* `docs/MAPA.md`: diz o que ler para cada tarefa, para gastar menos do limite dos planos.
* Skills dentro do repositório, iguais para Claude Code e Codex.
* A barra "Sincronia" virou **barra de Overdrive**, porque se confundia com SyncRate.
* Saíram os scripts que usavam API paga. `Utils/` virou `Logic/`.

## Consequência
Regra de jogo muda no arquivo dela, nunca em uma seção nova no fim. `docs/arquivo/` é só histórico.
