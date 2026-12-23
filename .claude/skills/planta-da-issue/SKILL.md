---
name: planta-da-issue
description: Use antes de programar qualquer Issue do roadmap, ou quando o dono pedir para planejar, desenhar ou pensar uma parte do jogo. Transforma a Issue em uma planta curta com arquivos, fluxo, riscos e testes.
---

# Planta da Issue

Objetivo: pensar antes de construir. A planta cabe em uma tela e é escrita **antes** do código.

## Passos
1. Ler a Issue no `docs/trabalho/ROADMAP.md` e, pelo `docs/MAPA.md`, só os arquivos do assunto.
2. Copiar as frases da regra que valem, com o arquivo. Palavra sem definição vira pergunta, não decisão sua.
3. Olhar o que já existe em `src/` e ler `docs/trabalho/LICOES.md`. Reaproveitar antes de criar.
4. Escrever a planta no `docs/trabalho/HANDOFF.md`, no formato abaixo.
5. Reler procurando furos com as perguntas do fim.
6. Se a regra do jogo tiver buraco, usar `analise-de-mecanica` e perguntar ao dono. Não inventar regra.

## Formato
```text
Planta da Issue #XX
Pronto quando: (critério de aceite em uma frase que dá para testar)
O jogador vê: (o que muda na tela, passo a passo)
Arquivos: (novo/alterado · caminho · responsabilidade em uma linha)
Fluxo: botão → Remote → serviço → Logic → perfil → tela
Dados salvos: (campo novo? precisa de migração?)
Exemplos: (entra isto, sai aquilo, com número; 1 de limite, 1 de erro, 1 de abuso)
Risco e nível: (tabela de docs/ia/modelos-e-tokens.md)
Testes: (3 a 6 casos, incluindo erro e trapaça)
Passos: (cada um termina com commit e testes verdes)
Fora desta Issue: (o que não será feito agora)
```

## Exemplo de um bom "Exemplos"
```text
Vida do Boss com 4 pessoas -> 3,4x. Uma sai com o Boss em 50% -> continua em 50%, agora de 2,6x.
Limite: 1 pessoa -> 1,0x.  Erro: 0 ou 5 pessoas -> recusar.
Abuso: entrar em 4 e três saírem para enfraquecer o Boss -> não ajuda, a porcentagem é a mesma.
```
Quem ler isso programa certo sem perguntar nada. "A vida escala com o grupo" não basta.

Modelos inteiros: `docs/tecnico/planta-primeira-luta.md` e `docs/ia/exemplo-completo.md`.

## Perguntas que acham furo
* E se o jogador clicar duas vezes, sair no meio ou a internet cair?
* E se o cliente mentir em cada campo?
* E com 30 jogadores no servidor? E em celular fraco?
* O que acontece se o servidor cair neste passo?
* Dá para fazer com metade dos arquivos?

Conferir em `docs/tecnico/planta-geral.md` de quem a Issue depende. Se a peça que ela usa ainda não existe, a ordem está errada: avisar o dono.

Mais de 8 arquivos novos ou mais de 6 passos: dividir a Issue.
