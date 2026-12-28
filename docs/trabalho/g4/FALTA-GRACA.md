# G4: consertos de graça (28/12, 3h10)

`.obra/g4` já tem os dois revisores juntos (relatórios em REVISAO-MAPA.json e REVISAO-TELAS.json) e, por cima:
* melodia em duas rodadas (3 e 5 notas) e pedras afastadas; o 5º papel também foge; cada fuga com a sua fala;
* botão de recomeçar para quem está parado no começo e nada começou: "Correr"/"De novo!", "Falar com o vento", "Ouvir" (`StepWorld.again`);
* pegadas pulsando no meio da roda parada (`StepArt.feet`); "Volte ao meio para continuar" quando uma tela interrompe (`StepView`);
* cartão do catavento conta "3 de 5: já dá para cantarolar" e toca as notas juntadas;
* painel: depois das três chamas, o cartaz "Você?" vai na frente; achado não promete nível.

**Próximo passo exato:** `prova.sh C:/cardsParry/.obra/g4 G4_mundo` (bloco "de novo", prova nova: faltava a fala da 2ª e da 3ª fuga),
depois `G4_passos_tela`, `R2_objetivo`, `N3_lugar`, `G4_lutas_tela`, `G4_ajuda`; bancada inteira numa cópia congelada; e então levar ao Studio
(`leva.sh pronto C:/cardsParry/.obra/g4`) e jogar os dez passos com o cenário `passo`.
