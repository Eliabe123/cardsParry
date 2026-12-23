# Revezamento entre Claude e Codex

> **Modo piloto:** quando o pedido começa com "Modo PILOTO", vale `docs/ia/autonomia.md` no lugar deste arquivo.

## A ideia
Os dois têm o mesmo papel. Um trabalha até o limite do plano acabar, e o outro continua do ponto exato. Nunca os dois ao mesmo tempo.

**Quem começa:** `python3 scripts/sessao.py ritmo`. Joga primeiro quem renova o limite da semana antes, porque o saldo dela vence primeiro. O plano da semana está em `docs/ia/modelos-e-tokens.md`.

## Onde fica cada coisa
| Arquivo | Para quê |
| :--- | :--- |
| `docs/trabalho/HANDOFF.md` | O bastão: o que está sendo feito **agora**. Sempre curto e sobrescrito |
| `docs/trabalho/CONVERSA.md` | Recados, perguntas e pedidos de revisão entre os dois |
| `docs/trabalho/ROADMAP.md` | O que falta. Issue pronta ganha `✅` no título |
| `docs/decisoes/` | Decisões que valem para sempre |
| `docs/trabalho/MELHORIAS.md` | Ideias e bugs que não são da Issue atual |

## Começar o turno
1. `git switch dev`, `git pull` e conferir `git log -5` e `git status`.
2. Ler `AGENTS.md`, este arquivo, `HANDOFF.md` e as mensagens **abertas** em `CONVERSA.md`.
3. Rodar os testes. **Se algo estiver quebrado, consertar vem primeiro.**
4. Mudança sem commit deixada pelo outro: ler e terminar, ou guardar com `git stash` e avisar na conversa. Nunca apagar.
5. Rodar `python3 scripts/sessao.py inicio [CLAUDE/CODEX]` e copiar o relatório que aparecer para o topo da `CONVERSA.md`, como `AVISO`.
6. Marcar no `HANDOFF.md` quem está com o bastão.

## Durante o turno
* O limite pode acabar **sem aviso**. Por isso, o recado é escrito **antes**, não no fim:
  1. Fazer um passo pequeno, de um assunto só.
  2. Rodar `stylua src tests` e `python3 scripts/verificar.py`.
  3. Atualizar `HANDOFF.md` com o próximo passo.
  4. Rodar `python3 scripts/sessao.py passo 06`, com o número da Issue. É assim que o projeto aprende quanto cada uma custa.
  5. Commit e push na `dev`, tudo junto.
* Uma Issue por vez, na ordem do roadmap. Issue nova começa pela skill `planta-da-issue`.
* Não refazer o código do outro por gosto. Achou problema real: abrir mensagem com arquivo, linha e o que quebra.
* Teste que falha não pode ser apagado nem afrouxado para passar.

## Tempo de sessão e hora da troca
Quem mede é o `scripts/sessao.py`, nunca a IA: ela não tem relógio e chutaria.

**1. Medir (3 sessões).** Cada IA trabalha até o limite e o script calcula:

| Sessão | O que entrega |
| :--- | :--- |
| 1ª | Primeira estimativa |
| 2ª | Média das duas |
| 3ª | Média **definitiva** |

As três dão retorno. O relatório sai no começo da sessão seguinte, porque o limite acaba sem aviso.

**2. Uso real, quando existir.** O Claude Code informa a porcentagem do plano na barra de status (`.claude/settings.json`), e o script também tenta ler o registro local do Codex. Se houver número real, ele **vale mais que a média**. Se não houver, vale a média.

**3. O que cada `passo` pode responder**

| Resposta | O que fazer |
| :--- | :--- |
| Previsão ou uso normal | Continuar |
| `RETA FINAL` (últimos 10%) | Escrever no `HANDOFF.md` **"Bastão livre às HH:MM"**, até 15 min à frente, e fazer só o checklist abaixo |
| `TROCAR AGORA` | Salvar, fazer push e rodar `python3 scripts/sessao.py fim troca` |
| `SOBRANDO` | O limite vai renovar com uso sobrando. Hora do modelo mais forte na parte mais difícil |
| `RITMO ... Modo ...` | Sempre aparece. Diz se a semana está adiantada ou atrasada, e muda o nível em 1 |

O horário avisa o dono para **preparar** o outro. O outro só começa depois do `fim troca`.

## Modelo e esforço
O **risco da Issue** escolhe o nível, e o **ritmo da semana** sobe ou desce 1. Tabelas em `docs/ia/modelos-e-tokens.md`.
* **Começo do turno:** a parte mais difícil. Há limite de sobra se der errado.
* **Últimos 10%:** nada pesado. Pode ser cortado na metade, deixando código quebrado para o outro.
* **Exceção:** quando aparecer `SOBRANDO`.
* Trocar de modelo é com o dono. A IA sugere em uma linha no fim do turno.

## Checklist da reta final
1. Tudo que está aberto foi terminado ou desfeito com segurança.
2. `verificar.py` rodou, e a linha `PROVA:` está no `HANDOFF.md`.
3. `HANDOFF.md` diz o próximo passo exato: arquivo, função e o que falta.
4. Os 3 passos seguintes estão listados, com o mais difícil primeiro.
5. Dúvidas, riscos e pedidos de revisão estão na `CONVERSA.md`.
6. Commit e push na `dev`.

Sobrou tempo: escrever caso de ouro ou teste que falta. Não abrir tarefa nova.

## Cuidados com a medição
* É previsão, não garantia. Tarefa pesada, outro modelo e o chat usado na mesma conta gastam mais. Por isso cada passo continua sendo salvo.
* Se o limite chegar antes do previsto, o script encurta a previsão sozinho.
* Mudou de plano ou de modelo: apagar `docs/trabalho/sessoes.json` com aprovação do dono e medir de novo.
* Parou porque o dono pediu: `python3 scripts/sessao.py fim dono`. Não entra na média.

## Revisão
* **Só quando pedida**, por mensagem `REVISAR` na conversa.
* **Três exceções sempre pedem revisão do outro:** save e migração, compras com Robux, e qualquer coisa que mova carta entre jogadores (trade, mercado, duelo). Erro aí apaga ou duplica o que é do jogador, e os testes nem sempre pegam.
* A Issue com revisão pendente fica `⏳`. O trabalho segue em outra que não dependa dela.

## Quando parar e chamar o dono
* Terminou uma seção do roadmap (1.1, 1.2, ...). Ele joga antes de a próxima começar.
* **Portão de Diversão, Prova de Qualidade, Gráfico e Áudio:** nenhuma IA pode dar como aprovado.
* A mesma falha resistiu a 3 tentativas.
* Os dois discordam depois de 2 mensagens cada.
* Precisa gastar dinheiro, publicar, apagar dados, mudar `docs/jogo/` ou instalar pacote novo.

A `main` só recebe o que o dono jogou e aprovou. As IAs trabalham na `dev`.

## Modo Manutenção: quando a lista acabar
Só começa quando o dono avisar. Cada volta:
1. Rodar todos os testes e a simulação de combate.
2. Pegar **um** item, nesta ordem: perda de dados ou trapaça → erro que o jogador vê → travamento no celular → teste faltando → melhoria pedida por jogador ou pelo dono.
3. Provar o problema com um teste ou medida, corrigir e mostrar o antes e o depois.
4. Commit e recado.

**Parar quando não houver item comprovado.** Mexer em código que funciona só para gastar limite cria bug. Ideia sem prova vai para `MELHORIAS.md`.

## Prompt para iniciar qualquer turno
É o número 1 de `docs/ia/prompts.md`, igual para os dois. Os outros 11 cobrem planejar, construir, consertar, revisar e usar a sobra da semana.
