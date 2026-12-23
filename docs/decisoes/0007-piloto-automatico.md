# Decisão 0007: Piloto Automático

* **Data:** 2026-12-22
* **Status:** Aceita (pedido do dono)

## Contexto
O dono não quer acompanhar. As IAs devem trabalhar sem parar e sem pedir permissão até cerca de 90% do limite da semana, fazer o checklist e avisar. Ele joga, avalia e pede correção depois.

## Decisão
| Tema | Escolha | Motivo |
| :--- | :--- | :--- |
| Quem comanda | `scripts/piloto.py`, não uma IA | Programa não esquece, não se empolga e não gasta limite |
| Ordem | Claude até a janela de 5 h acabar, depois Codex, e volta | Pedido do dono |
| Parada | 90% da semana de cada IA | Pedido do dono. Sobra reserva para o checklist |
| Permissão | Nunca pergunta. Claude em modo `auto` sem pedidos, Codex em `workspace-write` | O que é perigoso é recusado, e o trabalho segue |
| Modo sem nenhuma proteção | **Não** | A Anthropic indica só para máquina isolada, e este é o PC pessoal do dono |
| Salvar | Só o piloto | O Codex não consegue fazer commit nesse modo, e a prova precisa vir antes |
| Prova vermelha 3 vezes | Volta ao último ponto bom e guarda a tentativa em outra branch | Nada se perde, nada quebrado fica |
| Revisão | Toda Issue passa pela outra IA, até 4 rodadas. O que o jogador vê também é lapidado | O dono prefere qualidade a prazo |
| Fim da semana | Para em 90%, o dono joga e só então a semana seguinte começa | É a única hora em que uma pessoa diz se diverte |
| Criatividade | As IAs podem mudar regras do jogo e inventar, avisando em "Fora do plano". A cada 3 Issues, uma ideia própria | Pedido do dono em 2026-12-23 |
| Studio | Ligado às IAs só durante o turno. Loja, envio de imagem, trocar e salvar o jogo ficam bloqueados | Elas jogam e veem a tela sem poder mexer no que é do dono |
| Portões com pessoas | Ficam para o fim | O dono aceitou o risco de construir antes de saber se diverte |

## Também aceitas nesta data
Decisões 0002, 0004, 0005 e 0006, a lore e o nome provisório `cardsParry`, porque o dono pediu para definir tudo. Os detalhes estão em `docs/ia/autonomia.md`.

## Risco assumido
Sem ninguém jogando no meio, a luta pode não divertir, e parte do que vier depois muda. Por isso o protótipo do Parry vem quase no começo e cada Issue entra no painel de teste.

## Fontes (consulta em 2026-12-22)
* Uso sem pessoa por perto: https://code.claude.com/docs/en/headless e https://code.claude.com/docs/en/permission-modes
* `claude -p` gasta o limite do plano: https://support.claude.com/en/articles/15036540-use-the-claude-agent-sdk-with-your-claude-plan
* Codex sem pessoa por perto: https://learn.chatgpt.com/docs/non-interactive-mode e https://learn.chatgpt.com/docs/agent-approvals-security
