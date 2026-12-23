# Método de Precisão

Como uma IA trabalha aqui para errar pouco. Vale igual para Claude e Codex.

**A ideia:** precisão não vem de pedir "faça perfeito". Vem de dar à IA uma **resposta certa para comparar** e uma forma barata de descobrir que errou.

## Por que a IA erra e o antídoto
| Causa | Como aparece | Antídoto neste projeto |
| :--- | :--- | :--- |
| Inventa regra que ninguém escreveu | Número ou comportamento que não está em `docs/jogo/` | Porta 1: citar o arquivo e a frase |
| Lembra errado da API do Roblox | Função que não existe ou mudou | `docs/ia/erros-luau.md` e a página oficial |
| Diz que está pronto sem estar | "Deve funcionar" | Porta 5: colar a `PROVA` do `verificar.py` |
| O teste confirma o próprio erro | Teste e código escritos com o mesmo mal-entendido | Casos de ouro, calculados fora do Luau |
| Perde o fio em conversa longa | Refaz o que já fez, esquece decisão | 1 passo por conversa, estado em arquivo |
| Faz mais do que foi pedido | Arquivo novo, camada nova, "já aproveitei e..." | Seção "Fora desta Issue" na planta |
| Insiste no caminho errado | Quarta tentativa parecida com a primeira | Regra das 3 tentativas |

## As 6 portas
Só passa para a próxima quem cumpriu a anterior.

| Porta | O que entrega | Passou quando |
| :--- | :--- | :--- |
| **1. Entender** | As frases da regra que valem, com o arquivo | Toda palavra da regra está definida. Se não estiver, pergunta ao dono |
| **2. Desenhar** | A planta (skill `planta-da-issue`) | Cabe em uma tela e diz o que fica de fora |
| **3. Prever** | Casos de ouro ou exemplos com número: entra isto, sai aquilo | Existe pelo menos 1 caso de limite, 1 de erro e 1 de abuso |
| **4. Construir** | Um passo pequeno | O teste falhou antes e passou depois |
| **5. Provar** | A linha `PROVA:` do `python3 scripts/verificar.py` | Nada falhou, e o que não rodou foi dito |
| **6. Atacar** | 3 tentativas de quebrar o que acabou de ser feito | Cada ataque virou teste ou foi descartado com motivo |

### Quais portas para cada risco
Processo demais também desperdiça. O risco de cada Issue está em `docs/ia/modelos-e-tokens.md`.

| Risco | Exemplos | Portas |
| :--- | :--- | :--- |
| **Leve** | Texto, dado de carta, ajuste visual | 1, 4 e 5 |
| **Normal** | Tela, mecânica nova que usa peças prontas | 1 a 5 |
| **Crítico** | Save, compra, luta, rede, prêmio, item entre jogadores | As 6, e revisão da outra IA |

## Pronto para começar
A Issue só começa se houver: regra escrita em `docs/jogo/`, peça anterior pronta, critério de aceite que dá para testar. Faltou um, avisar o dono em uma frase.

## Pronto de verdade
1. O critério de aceite foi verificado **um por um**, com o resultado ao lado.
2. A `PROVA:` está colada no `HANDOFF.md`.
3. Número novo está em `BalanceConfig.luau`, e regra nova em `docs/jogo/`, no lugar da antiga.
4. O próximo passo está escrito para alguém que não viu a conversa.
5. O que **não** foi testado está dito.

## Dizer o quanto sabe
Toda afirmação importante no `HANDOFF.md` e na `CONVERSA.md` leva uma etiqueta:

| Etiqueta | Significa |
| :--- | :--- |
| `[TESTADO]` | Rodei e vi o resultado. Diz qual comando |
| `[LI]` | Está na documentação oficial ou no código. Diz onde |
| `[SUPOSIÇÃO]` | Parece certo, mas ninguém conferiu |

A outra IA constrói em cima de `[TESTADO]` e `[LI]`. `[SUPOSIÇÃO]` ela confere primeiro.

## Parar e pensar
* **3 tentativas** no mesmo problema: parar, desfazer, usar a skill `depurar`.
* **Mudança com mais de 300 linhas** que não sejam dados: dividir.
* **Vontade de mexer num teste para ele passar:** o errado é o código ou a regra. Descobrir qual.
* **Contexto acima da metade** ou conversa resumida 1 vez: salvar o estado e começar outra.

## Contexto: ler pouco e certo
* 1 conversa por passo da planta. Mudou de assunto: `/clear` no Claude Code, conversa nova no Codex.
* Ordem de leitura: `HANDOFF.md` → `docs/MAPA.md` → só o arquivo do assunto → o código que vai mudar.
* Procurar antes de abrir. Abrir só o trecho.
* Saída longa de comando: olhar o fim. O `verificar.py` já corta.
* O que precisa sobreviver fica em arquivo: planta, decisão, lição. Conversa se perde.

## Aprender com o erro
Erro que apareceu 2 vezes, ou 1 vez com dano, entra em `docs/trabalho/LICOES.md`. Se der para um script pegar, ele vai para `scripts/conferir.py` ou vira caso de ouro. **Regra que a máquina confere vale mais que regra que a IA precisa lembrar.**

## Medir as IAs
No fim de cada seção do roadmap, anotar em `LICOES.md`: bugs que **o dono** encontrou, Issues que voltaram e tentativas por Issue. Se subir, o problema costuma ser planta fraca ou passo grande demais, não falta de modelo forte.

## Fontes (consulta em 2026-12-22)
* Anthropic, boas práticas de prompt: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
* Anthropic, uso de tokens no Claude Code: https://code.claude.com/docs/en/costs
* OpenAI, modelos e esforço: https://learn.chatgpt.com/docs/models
