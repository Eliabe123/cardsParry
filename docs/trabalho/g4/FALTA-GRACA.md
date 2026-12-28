# G4: consertos de graça pedidos pelo revisor (28/12, 3h)

Feitos em `.obra/g4` (dados e servidor, `G4_passos` cobre):
* Melodia com duas rodadas (3 notas, depois 5) e pedras afastadas: nenhum caminho passa perto de outra pedra.
* O 5º pedaço do mapa também foge (`hops[5]`), e cada fuga tem a sua fala (`say.hop`, uma por fuga).

Faltam na tela e no mapa, **depois de juntar `.obra/g4_rev2`** (ele mexe nos mesmos arquivos):
1. `StepWorld`, papel que foge: `wick(v, d.say.hop[1])` vira a fala da vez (1ª fuga = 1, 2ª = 2, 3ª = 3).
2. `StepWorld`, corrida perdida: botão "De novo!" na largada, que manda `StepAct { what = "go" }` (o servidor já aceita a até 9 passos).
3. `StepWorld`, vento com a janela fechada: botão "Falar com o vento", mesmo `go`.
4. `StepWorld`, pedras e melodia paradas: pegadas pulsando no meio da roda.
5. `StepView`, menu aberto no meio da roda: ao fechar, "Volte ao meio para continuar".
6. Provas de tela com a melodia de duas rodadas: `G4_mundo` (`tune("melodia", ...)`), `G4_passos_tela` (linhas 194 a 229) e `G4_mundo_foto`.
