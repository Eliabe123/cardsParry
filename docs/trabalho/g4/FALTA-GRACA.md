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
