# Técnicas

Cada uma resolve um tipo de erro. Escolher 1 ou 2 por passo, não todas.

| Preciso de... | Técnica |
| :--- | :--- |
| Pedir bem | 1. Quatro partes · 2. Exemplos |
| Não errar regra | 3. Tabela-verdade · 4. Duas contas · 5. Citar a fonte |
| Não me perder | 6. Fatia fina · 7. Esqueleto · 8. Estado em arquivo |
| Achar erro | 9. Três hipóteses · 10. Sabotagem · 11. Atacante |
| Decidir | 12. Meta antes do número · 13. Duas plantas · 14. Olhos frescos |

## 1. Quatro partes
Todo pedido diz objetivo, contexto, limites e pronto quando.
* **Ruim:** "melhora o combate".
* **Bom:** "Objetivo: o Boss 1 usa os 3 ritmos da planta. Contexto: `docs/tecnico/planta-primeira-luta.md`, Etapa B. Limites: não mexer em `DefenseJudge`. Pronto quando: `verificar.py` passa e os 3 ritmos aparecem em 10 rodadas."

## 2. Exemplos
De 3 a 5, variados, incluindo um caso estranho. A IA copia o **formato** do exemplo, então ele precisa ser bom. Modelos deste projeto:
* Regra pura: `src/shared/Logic/DefenseJudge.luau`
* Teste: `tests/DefenseJudge.spec.luau`
* Planta: `docs/tecnico/planta-primeira-luta.md`
* Do começo ao fim: `docs/ia/exemplo-completo.md`

## 3. Tabela-verdade
Antes do código, escrever as combinações e a resposta de cada uma.

| Golpe | Resposta | 100 ms antes | 200 ms antes | 300 ms antes |
| :--- | :--- | :--- | :--- | :--- |
| Comum | Parry | Parry | cedo demais | cedo demais |
| Comum | Esquiva | Perfeita | Esquiva | cedo demais |
| Especial | Parry | **toma o golpe** | cedo demais | cedo demais |
| Especial | Armadilha | Armadilha | Armadilha | cedo demais |

Casa vazia na tabela = regra que falta. Perguntar, não preencher.

## 4. Duas contas
A mesma regra escrita de dois jeitos, em duas linguagens. `scripts/referencia.py` calcula em Python e grava em `tests/casos/`. O Luau precisa dar igual.
* **Quando:** dano, sorteio, preço, prêmio, tempo, qualquer regra com limite.
* **Cuidado:** não traduzir uma da outra. Escrever por outro caminho, senão o erro vai junto.

## 5. Citar a fonte
Começar com: "A regra é: '1 tentativa por golpe' (`docs/jogo/2-combate.md`)". Se não achar a frase, a regra não existe. API do Roblox: abrir a página oficial, não a memória.

## 6. Fatia fina
Fazer algo que atravessa tudo e já funciona, mesmo feio: um botão → servidor → conta → tela. Depois engrossar.
* **Ruim:** semana 1 toda no servidor, semana 2 toda na tela.
* **Bom:** 1 golpe, 1 botão, 1 som. Joga hoje.

## 7. Esqueleto
Em arquivo novo: primeiro os tipos e as funções vazias, conferir se a forma faz sentido, depois o conteúdo. Erro de forma custa pouco nessa hora.

## 8. Estado em arquivo
Nota curta e atualizada vale mais que memória de conversa. `HANDOFF.md` para agora, `ROADMAP.md` para o que falta, `docs/decisoes/` para o porquê, `tests/casos/` para o que é certo.

## 9. Três hipóteses
Bug: escrever 3 causas possíveis, a mais barata de testar primeiro, e **um** experimento por vez. Detalhes na skill `depurar`.

## 10. Sabotagem
Com os testes verdes, quebrar o código de propósito: trocar `>` por `>=`, apagar uma condição. Se nenhum teste falhar, falta teste.
> Neste projeto: 8 sabotagens no `DefenseJudge`, 7 pegas. A oitava mostrou que faltava testar o combo vazio.

## 11. Atacante
Trocar de papel por um minuto e tentar 3 coisas:
1. **Trapaceiro:** e se eu mandar número negativo, enorme, repetido ou de outro jogador?
2. **Azar:** e se a internet cair ou o servidor fechar entre a linha 1 e a 2?
3. **Impaciente:** e se eu apertar sem parar?

> O terceiro ataque achou o maior furo do Parry: ver `docs/ia/exemplo-completo.md`.

## 12. Meta antes do número
Escrever o que se quer sentir, em número, e só então mexer. "Iniciante vence o Boss 1 em 7 de 10." Skill `balanceamento`.

## 13. Duas plantas
Só para decisão cara de desfazer: save, rede, turno em grupo. Cada IA escreve uma planta de até 30 linhas **sem ver a outra**. Comparar em uma tabela e o dono escolhe. Não usar em tarefa comum: custa o dobro.

## 14. Olhos frescos
Quem escreveu não vê o próprio erro. Para o que é crítico, a **outra** IA revisa em conversa nova, recebendo só a regra e a mudança, nunca a explicação de quem fez.

## O que não funciona
| Hábito | Por quê | No lugar |
| :--- | :--- | :--- |
| "Seja perfeito", "verifique 3 vezes" | Gasta token e não diz o que conferir. A Anthropic recomenda tirar esse tipo de ordem no Opus 5, que já confere sozinho | Um comando que prova |
| Esforço máximo em tudo | Gasta rápido e nem sempre melhora | Esforço pelo risco |
| Colar o projeto inteiro | O importante se perde no meio | 3 arquivos certos |
| Dez regras em CAIXA ALTA | Tudo urgente, nada urgente | Regra com motivo |
| Vários agentes ao mesmo tempo | Cada um gasta seu próprio contexto, e um desfaz o outro | Revezamento |
