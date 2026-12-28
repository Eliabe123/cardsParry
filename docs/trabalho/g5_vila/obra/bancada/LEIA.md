# Bancada: o jogo rodando fora do Studio (Lune)
Rode de dentro desta pasta. O código testado é o da pasta de cima (ou `SIM=<pasta>`).
`L=~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe`

| Comando | O que faz |
| :--- | :--- |
| `$L run testes [nome]` | Todos os `Tests/*_spec` |
| `$L run liga` | Liga o servidor inteiro (Main, Core, Plugins), entra um jogador e mostra o que ele recebe |
| `$L run lixo` | Milhares de pedidos válidos e inválidos nos Remotes, conferindo o save |
| `$L run luta_uma` | Uma luta com o CombatController de verdade contra o CombatService de verdade |
| `$L run vigia 1 6` | Um jogador faz de tudo ao acaso em todas as telas (sementes 1 a 6). No fim nada pode estar preso nem ter dado erro |
| `$L run R3_saves` · `R3_caos` · `R3_lotado` · `R3_chaves` · `R3_ganancia` · `R3_abuso` · `R3_chances` · `R3_lento` | Revisão R3: DataStore lento; saves velhos e estragados; 3 servidores com DataStore falhando e caindo; 12 pessoas por horas (`R3_lotado "" 120`); chaves mudando com gente usando; cliente trapaceiro; formas de incomodar outra pessoa; chance mostrada contra a sorteada |
| `$L run c_dados` · `c_chaves` · `c_aventuras` · `c_grupo` | Obra C com servidores de verdade: save em vários servidores, chaves no ar, aventuras e fogueira, grupo, Memória do Dia, Álbum, códigos, indicação, métricas e loja |

Peças: `servidor.luau` (servidor inteiro, relógio virtual, DataStore simulado, dois servidores no mesmo save se quiser), `mundo.luau` + `luta.luau` (luta), `cliente.luau` (um aparelho com telas simuladas), `telas.luau` (todas as telas contra os serviços), `fonte.luau` (largura de texto com a fonte de verdade).
Teste novo de uma obra: arquivo próprio, `<obra>_<assunto>.luau`. Simulação de serviço do Roblox que faltar: bloco próprio em `servidor.luau` ou `cliente.luau`.

## Telas (obra D)
| Comando | O que faz |
| :--- | :--- |
| `$L run D_telas [nome]` | Toca em cada tela do Menu, título e criação; o servidor do contrato às vezes não responde |
| `$L run D_inteiro [nome]` | As mesmas telas contra o servidor inteiro de verdade (precisa dos serviços da obra C na pasta) |
| `bash D_foto.sh <saída> [cena]` | Fotografa cada cena (`D_cenas.luau`) em PNG e lista defeitos: toque pequeno, texto que não cabe, peça embaixo dos botões do Roblox |

## Revisao R2 (mundo e historia)
- `R2_streaming`: o mapa chega aos pedacos e some com a distancia (StreamingEnabled); nada do cliente pode ficar sem a peca.
- `R2_roda [saida.json]`: a roda da fogueira projetada na tela, 1 a 8 pessoas, 5 tamanhos de tela, Menu aberto e fechado.
- `R2_sentado`: 60 historias ao acaso de quem descansa; a camera sempre volta.
- `R2_cena`: o que fica entre a camera e o assunto some em filme, cena curta e conversa, e volta.
- `R2_historia [de] [ate]`: a historia interrompida de todo jeito, sozinho e em grupo de 2 a 4.
- `R2_objetivo`: todo texto do painel do objetivo cabe e aponta para onde se cumpre.
- `P3_conta`: quantas coisas se mexem em cada regiao, de noite (minimo 5, sem contar bicho).
- `R2_mapa`: peca solta no ar ou escondida dentro de outra. `R2_peso`: raios por segundo das sombras.

`volta [robôs] [semente]`: a volta final inteira, do perfil zerado ao último Chefe, com o servidor e a tela de verdade no relógio falso. É o cenário `volta` do Studio, em 1 a 3 minutos de máquina por robô.

## Leitura da luta (obra N1)
- `N1_luta`: a aula que acende um botao de cada vez, o Selo travado no comeco, o Chefe inteiro entre o painel e os botoes (6 telas, e grupo de 4), a mensagem do golpe da vez, o Frasco que chama e o Menos clarao.
- `FOTO=N1_foto bash A_foto.sh <saida> [boss1|boss2|boss3|aula|faixa|numeros|combo|final] [w] [h]`: a luta com os bonecos e os avisos na camera de verdade. `EN=1`, `TS=1.3` e `PAD=1` mudam idioma, letra e controle.
- `G2_achados`: as contas e o serviço dos Achados (perto, longe, luta, noite, chuva, elemento, bicho que dorme, marcos, save antigo e estragado).
- `G2_achados_mapa [sorteios]`: monta o mapa e prova que se chega andando a cada achado. Mudou um lugar em Configs/Finds? Rode este.
- `G2_achados_tela`: baú, pedra, luneta, luzes do Lume, faro e Menu na tela de verdade.
