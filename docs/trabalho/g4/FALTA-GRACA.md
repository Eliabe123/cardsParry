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
