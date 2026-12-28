# G4: consertos de graça (28/12, 3h10)

`.obra/g4` já tem os dois revisores juntos (relatórios em REVISAO-MAPA.json e REVISAO-TELAS.json) e, por cima:
* melodia em duas rodadas (3 e 5 notas) e pedras afastadas; o 5º papel também foge; cada fuga com a sua fala;
* botão de recomeçar para quem está parado no começo e nada começou: "Correr"/"De novo!", "Falar com o vento", "Ouvir" (`StepWorld.again`);
* pegadas pulsando no meio da roda parada (`StepArt.feet`); "Volte ao meio para continuar" quando uma tela interrompe (`StepView`);
* cartão do catavento conta "3 de 5: já dá para cantarolar" e toca as notas juntadas;
* painel: depois das três chamas, o cartaz "Você?" vai na frente; achado não promete nível.

**Provas:** bancada inteira numa cópia congelada (`BANCADA-28-12-3h34.txt`): todos os testes com saída 0.

**Próximo passo exato:** abrir o Studio, `Vez="CLAUDE"`, `bash ferramentas/leva.sh pronto C:/cardsParry/.obra/g4` (já rodado: partes em `.obra/partes_agora`),
colar as partes, `leva.sh colado <soma> C:/cardsParry/.obra/g4`, 136 testes em Play, e jogar os dez passos com o cenário `passo`
(`FxStep` = fuga, socorro, mapa, arvore, pedras, ninho, corrida, vento, bau, melodia) no PC e no celular. Só salvar depois disso.

**Jornada simulada (300 pessoas de cada nível, `JORNADA-28-12-3h36.txt`):** lutas comuns até cada Chefe: médio 2,8 / 4,1 / 7,3; iniciante 4,2 / 7,5 / 15,1; novato 19,9 / 25,2 / 55,7.
A conferir depois do Studio, um número por vez: (1) médio vence o Chefe 3 de primeira 66%, e a regra pede perto de 40%; (2) iniciante vence o Chefe 2 de primeira só 8% e o 3 só 7%;
(3) novato ainda repete luta demais (a simulação não usa a ajuda do Pavio); (4) o médio acaba os três Chefes em 1,5 h: o Poço é o que segura depois disso.
O Studio está fechado e nada do G4 foi colado nele ainda.

**Novidade por minuto (nova medida, `NOVO=1` em `ferramentas/simula/jornada.luau`, 60 pessoas, SEM contar os acontecimentos do mapa):**
| Quem | Na 1ª hora | Maior buraco sem nada novo | Até o Chefe 3 |
|---|---|---|---|
| médio | uma novidade a cada 57 s | mediana 3,0 min, 9 em 10 até 4,0 | uma a cada 61 s, maior buraco 3,8 min |
| iniciante | uma a cada 76 s | mediana 4,2 min, 9 em 10 até 6,4 | uma a cada 111 s, maior buraco 14,7 min (lutas soltas antes do Chefe 3) |
O buraco do iniciante é a luta solta por falta de nível: o Poço (G5) entra exatamente aí. Medir de novo com ele.
Correção: o Chefe 3 está no alvo. O jogador típico, régua usada para fixar a meta, vence de primeira 39%; os 66% são do robô mais completo.
