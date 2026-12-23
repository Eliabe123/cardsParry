# Decisão 0002: Regras de Fechamento

* **Data:** 2026-12-21
* **Status:** Aceita (o dono pediu para definir tudo em 2026-12-22, decisão 0007)
* **Autor:** Claude

## 1. Contexto
A análise do kit encontrou regras em aberto ou contraditórias. O dono pediu para resolvê-las **mantendo o jogo como foi imaginado**.

## 2. Decisões
| Ponto | O que continua | O que foi definido | Onde |
| :--- | :--- | :--- | :--- |
| SyncRate | Faixas e poderes | Limite de pontos; Ápice por A ou B | `docs/jogo/3-cartas.md` |
| Overdrive | Exclusivo no Ápice | Versão básica para as demais cartas | `docs/jogo/3-cartas.md` |
| Parry | Resposta em 0ms | Servidor calcula o delta; estilo Expedition 33, sem teto de AP por turno | `docs/jogo/2-combate.md` e Arquitetura, regra 4 |
| Pactos e Focus no combate | Plugins isolados | Registro de modificadores | Arquitetura, regra 1 |
| Trade | Trocas entre jogadores | Diário com recuperação | Arquitetura, regra 6 |
| Roleta | Para todos | Moedas separadas; parte paga desligada até cumprir as regras | `docs/jogo/7-economia.md` |
| Modos punitivos | Os três modos | Desconexão e Cofre | `docs/jogo/5-modos.md` |
| Contador | Exibido em toda carta | Existentes e já obtidas | `docs/jogo/7-economia.md` |
| Roadmap | As 24 Issues | Nova ordem e Portão de Diversão | Roadmap |

## 3. Consequências
Os tipos do save já nascem com esses campos, para evitar migração. Valores marcados `[INICIAL]` em `BalanceConfig.luau` devem ser ajustados em playtest.
