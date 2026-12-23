---
name: arquitetura-roblox
description: Use ao criar, mover ou dividir módulos do jogo, ao mexer em save, rede ou comunicação entre sistemas, ou quando houver dúvida de onde algum código deve ficar.
---

# Arquitetura Roblox

Regras completas em `docs/tecnico/arquitetura.md`. Esta skill é o guia rápido.

## Onde colocar
| O que é | Onde |
| :--- | :--- |
| Conta pura: dano, sorteio, validação | `src/shared/Logic/` + teste |
| Número | `src/shared/Configs/BalanceConfig.luau` |
| Carta, NPC, texto, id de imagem ou som | `src/shared/Configs/` |
| Formato de dado | `src/shared/Types/` |
| Nome de evento ou Remote | `src/shared/Events/` |
| Esqueleto que tudo usa | `src/server/Core/` |
| Mecânica que pode ser desligada | `src/server/Plugins/Nome/` |
| Estado e conversa com o servidor | `src/client/Controllers/` |
| Tela | `src/client/UI/` |

## Escolher como dois sistemas conversam
* Algo **já aconteceu** e outros querem saber: evento.
* Precisa **mudar um número** no meio do cálculo: modificador (`ModifierTypes`).
* Precisa de **resposta na hora**: chamar função pública do `Core`.
* Plugin chamando Plugin: errado. Passar por evento ou subir a parte comum para o `Core`.

## Mexeu em save
1. Campo novo tem valor padrão, e `SchemaVersion` sobe com migração testada.
2. É da conta ou do slot? O wipe apaga?
3. Cresce sem limite? Definir teto.
4. Envolve dois jogadores? Usar o diário de trocas, nunca só a memória.

## Mexeu em rede
Tipo, faixa, limite de chamadas, estado atual do jogador e dono do item. Payload desconhecido é recusado, sem erro que derrube o serviço.

## Terminar
`python3 scripts/conferir.py` verifica parte dessas regras. Decisão nova vai para `docs/decisoes/`.
