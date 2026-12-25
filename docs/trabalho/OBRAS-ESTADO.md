# Obras paralelas: juntadas (25/12/2026)

As cinco obras de 24/12 (A luta, B1 história, B2 mundo, C dados, D telas), as quatro revisões (R1 a R4) e as quatro obras de 25/12 (N1 luta, N2 arte, N3 telas, N4 história) e as quatro da segunda rodada (P1 luta, P2 telas, P3 mundo, P4 criaturas) estão juntas em `.obra/fundacao` e no Studio: 175 scripts, versão salva 258. As outras pastas de `.obra` são histórico e podem ser apagadas.

O contrato entre as cinco primeiras continua valendo como descrição do que cada parte promete à outra: [CONTRATO-OBRAS.md](CONTRATO-OBRAS.md).

| Pasta | O que é agora |
| :--- | :--- |
| `.obra/fundacao` | A cópia onde se mexe. Fica na frente do Studio até a próxima cola |
| `copia-studio` | O que está de fato no Studio, conferido por soma |
| `.obra/critica3_codigo` | Clone só de leitura para os críticos da 3ª rodada (criar na hora) |

## Levar o código ao Studio, passo a passo
1. `python -X utf8 ferramentas/leva_ao_studio.py .obra/partes .obra/fundacao` compara com `copia-studio` e escreve as partes. `lune run ferramentas/prova_leva .obra/partes .obra/fundacao` prova fora do Studio que elas dão o código exato.
2. Colar cada parte no modo Edit, com `execute_luau`. Repetir uma parte não estraga.
3. Conferir a soma da pasta de espera, trocar os scripts, conferir a soma geral com `ferramentas/soma_geral.py`.
4. Copiar o que entrou para `copia-studio`, gravar no git, testes de unidade em Play, salvar o lugar.

## Conferir no Studio (só a vista confirma)
As obras de 25/12 (N1 luta, N2 arte, N3 telas, N4 história) já estão no Studio. Relatórios em `critica-25-12/obras`.

**Já visto no jogo, 25/12:** filme, aula com um botão por vez, criação, passado, menu da fogueira; os 3 Chefes nas 3 fases, com desenho próprio de golpe; os 5 horizontes das arenas; Domínio sobre outra arena; derrota com o Treinador caído; conversa com a Mara, Banca longe, Treinador, Talentos, Álbum, Opções; moradores às 10h e à noite; trocas de tela em vídeo; Chefes 1 e 3 no iPhone 7; rede ruim; Menos clarão; título na segunda vez (JOGAR, Visual, Voltar, aventuras); moradores na chuva e às 2h; placas de dia e de noite; derrota numa luta comum; Chefe 3 inteiro, com o "Não acabou..." da fase 3; subida do pico na neve; tempestade.

**Falta ver:**
* Frasco dourado com vida abaixo de 40%. Derrota para Elite.
* Banca: seguir a seta até a Dona Brasa, comprar um Selo, a fala mudar.
* Menu aberto andando para fora da fogueira: Descansar vira Ver o caminho.
* Falas da Mara: na chuva, depois de perder e de vencer um Chefe. Cenas de amizade de Tito e Dona Brasa.
* Caçada da Mara: perder de propósito, Tentar de novo, Frasco de volta.
* Elites da escada no mapa (nível baixo só vê Veloz e Sedenta).
* Custo da arena de Água.
* Grupo no celular: convite, votação com duas linhas.
