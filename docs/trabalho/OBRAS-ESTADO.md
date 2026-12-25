# Obras paralelas: juntadas (24/12/2026)

As cinco obras (A luta, B1 história, B2 mundo, C dados, D telas) foram juntadas em `.obra/fundacao` e entraram no Studio às 20h: 167 scripts, versão salva 221, commit `025fab3`. As pastas `.obra/A` a `.obra/D` são só histórico e podem ser apagadas.

O contrato entre elas continua valendo como descrição do que cada parte promete à outra: [CONTRATO-OBRAS.md](CONTRATO-OBRAS.md).

| Pasta | O que é agora |
| :--- | :--- |
| `.obra/fundacao` | A cópia onde se mexe. Fica na frente do Studio até a próxima cola |
| `.obra/R1` a `R4` | Revisão do código juntado: luta, mundo e história, dados e dinheiro, telas e textos |
| `copia-studio` | O que está de fato no Studio, conferido por soma |

## Levar o código ao Studio, passo a passo
1. `python -X utf8 ferramentas/leva_ao_studio.py .obra/partes .obra/fundacao` compara com `copia-studio` e escreve as partes. `lune run ferramentas/prova_leva .obra/partes .obra/fundacao` prova fora do Studio que elas dão o código exato.
2. Colar cada parte no modo Edit, com `execute_luau`. Repetir uma parte não estraga.
3. Conferir a soma da pasta de espera, trocar os scripts, conferir a soma geral com `ferramentas/soma_geral.py`.
4. Copiar o que entrou para `copia-studio`, gravar no git, testes de unidade em Play, salvar o lugar.

## Conferir no Studio (só a vista confirma)
* Conta nova: filme até o quadro da lagoa sem nada na frente do Eco; aula com Gotinha e depois Pluma; técnica FORTE; moldura dourada em Atacar e Cartas.
* As 3 fogueiras com o Menu aberto e fechado; andar levanta o boneco. Moradores sentados à noite, ninguém na frente de ninguém.
* Chefe mudando de fase: câmera, faixas, fala. Domínio de cada elemento. QUEBRADO! legível na barra e no meio.
* Noite nova, vento nas folhas perto da câmera, árvore e bandeirinha perto da lente.
* Votação com a segunda linha. Objetivo com texto comprido. Nome do lugar à direita do objetivo no celular.
* Celular (667x375 e 844x390): Voltar da escolha de aventura, Tática com Domínio em duas linhas, Levantar primeiro na lista.
* Rede com 600 ms de ida e volta: Parry no Chefe 1 sem perder vida.
