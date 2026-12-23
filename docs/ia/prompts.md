# Prompts Prontos

Copiar, trocar o que está entre colchetes e colar. Todos têm as quatro partes: objetivo, contexto, limites e pronto quando. **1 prompt por conversa.**

| Situação | Prompt | Nível |
| :--- | :--- | :--- |
| Começar o dia | 1 | N2 |
| Issue nova | 2 e 3 | O da Issue |
| Algo quebrou | 4 | N2, depois N4 |
| Conferir o que a outra fez | 5 | N3 |
| Número estranho | 6 | N2 |
| Sobrou limite | 7 | N2 |
| Vou dormir | 8 | N2 |
| Terminou uma seção | 9 | N3 |
| Ideia nova | 10 | N2 |
| Pedir arte | 11 | N1 |
| Não gostei e não sei explicar | 12 | N2 |

## 1. Começar o turno
```text
Você é o [CLAUDE / CODEX] no revezamento deste projeto.
Leia docs/trabalho/REVEZAMENTO.md e siga "Começar o turno".
Continue do próximo passo do HANDOFF.md, uma Issue por vez, na branch dev.
Faça commits pequenos, com o HANDOFF.md atualizado em cada um, porque seu limite pode acabar a qualquer momento.
Pare e me chame nos casos listados em "Quando parar e chamar o dono".
```

## 2. Planejar uma Issue
```text
Objetivo: planta da Issue #[06], sem escrever código ainda.
Contexto: use a skill planta-da-issue. O modelo de profundidade é docs/tecnico/planta-primeira-luta.md.
Limites: cite a frase da regra que cada parte atende. Se faltar regra, pergunte em vez de decidir.
Pronto quando: a planta está no HANDOFF.md, com exemplos em número e a lista do que fica de fora.
```

## 3. Construir um passo
```text
Objetivo: passo [2] da planta que está no HANDOFF.md.
Contexto: siga docs/ia/metodo.md nas portas do risco [Crítico]. Código-modelo: src/shared/Logic/DefenseJudge.luau.
Limites: só os arquivos deste passo. O teste falha antes e passa depois. Não mude teste para ele passar.
Pronto quando: python3 scripts/verificar.py não mostra FALHOU, e a linha PROVA está no HANDOFF.md.
```

## 4. Consertar um bug
```text
Objetivo: corrigir: [o que aconteceu, em qual tela, com quantos jogadores].
Contexto: use a skill depurar. Erro completo: [colar]. Começou depois de: [mudança, se souber].
Limites: primeiro um teste que repete o bug. Um experimento por vez. No máximo 3 tentativas.
Pronto quando: o teste novo passa, os antigos também, e a causa está escrita em uma frase.
```

## 5. Revisar o trabalho da outra IA
```text
Objetivo: achar o que quebra na Issue #[02]. Não conserte ainda.
Contexto: skill revisao-de-codigo. Leia a regra em docs/jogo/ e a diferença do Git. Não leia a explicação de quem fez.
Limites: cada achado tem arquivo, linha e uma situação concreta que quebra. Gosto pessoal não conta.
Pronto quando: a resposta está na CONVERSA.md com APROVADO ou AJUSTAR.
```

## 6. Ajustar número
```text
Objetivo: [o Boss 2 está fácil demais].
Contexto: skill balanceamento. Dados do teste: [quantos jogaram, quantos venceram].
Limites: escreva a meta antes. Mude um número por vez. Não mexa na janela do Parry.
Pronto quando: tenho uma tabela de antes e depois, e referencia.py e verificar.py passam.
```

## 7. Usar o que sobrou da semana
```text
Objetivo: aproveitar o limite que vence em [HH:MM].
Contexto: Fila B em docs/ia/modelos-e-tokens.md, primeiro item ainda não feito.
Limites: nada que dependa do meu gosto ou do Portão. Um item inteiro é melhor que três pela metade.
Pronto quando: o item passa no caso de ouro dele e está salvo. Se a Fila B acabou, pare e avise.
```

## 8. Deixar trabalhando enquanto não estou
```text
Objetivo: passos [2 a 4] da planta aprovada no HANDOFF.md.
Contexto: não estarei aqui para responder. Branch dev.
Limites: nada de save, compra, publicação, pacote novo ou exclusão. Dúvida de regra: anote na CONVERSA.md, pule para o próximo passo que não dependa dela.
Pronto quando: cada passo tem seu commit com a linha PROVA. Falhou 3 vezes no mesmo ponto: desfaça, anote e pare.
```

## 9. Auditoria da seção
```text
Objetivo: dizer se a seção [1.2] está pronta para eu jogar.
Contexto: critérios de aceite no ROADMAP.md, docs/trabalho/VISAO-360.md e docs/trabalho/LICOES.md.
Limites: confira cada critério rodando, não lendo. Etiquete com [TESTADO], [LI] ou [SUPOSIÇÃO].
Pronto quando: tenho uma tabela critério por critério, um roteiro de 5 minutos para eu jogar e as 3 maiores dúvidas.
```

## 10. Ideia nova
```text
Objetivo: dizer se esta ideia entra: [ideia].
Contexto: skill analise-de-mecanica. Veja se já foi avaliada em docs/jogo/10-ideias.md.
Limites: seja honesto. Se entrar no lançamento, diga o que do mesmo tamanho sai.
Pronto quando: tenho o veredito, a regra em até 6 linhas e quando entra.
```

## 11. Pedir arte
```text
Objetivo: pedido de sprite para [Tanque de Terra, carta comum].
Contexto: skill arte-e-som e docs/tecnico/arte.md.
Limites: personagem original. 16 quadros. Descreva a silhueta sem citar anime nem personagem conhecido.
Pronto quando: tenho um texto que serve para artista ou IA de imagem, e a lista para conferir quando chegar.
```

## 12. Não gostei
```text
Objetivo: descobrir o que me incomoda em [a luta / a tela / o som].
Contexto: joguei agora. Senti: [chato, confuso, lento, sem graça, feio].
Limites: me faça no máximo 3 perguntas de escolher entre A e B. Não mude nada ainda.
Pronto quando: você me mostra 2 opções pequenas para eu testar, cada uma mudando uma coisa só.
```

## Montar um prompt novo
Se não couber nas quatro partes, a tarefa está grande ou vaga. Dividir. Se "pronto quando" depende de opinião, quem decide é você, então a IA entrega **opções**, não a resposta.
