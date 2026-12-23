---
name: arte-e-som
description: Use ao pedir, criar, importar ou revisar sprites, animações, efeitos, interface, iluminação, sons e música, ou ao preparar pedido para artista ou IA de imagem.
---

# Arte e Som

Direção completa em `docs/tecnico/arte.md`.

## Antes de produzir
* A mecânica já foi aprovada? Se não, usar silhueta simples.
* O estilo já foi aprovado na amostra de 1 minuto da Issue #38? Se não, não produzir em massa.

## Pedido de sprite
```text
Personagem: (papel, elemento, classe, personalidade em uma frase)
Silhueta: (o que o torna reconhecível em preto)
Paleta: (até 16 cores; quais são do Shiny)
Tamanho: 48, 64, 96 ou 160 px, com os pés sempre no mesmo ponto
Quadros: parado 4 · andar 4–6 · atacar 4–6 · Parry 2–3 · dano 2 · retrato 1
Entrega: PNG transparente, grade fixa, mesma ordem de estados, e o arquivo editável
Proibido: nome, roupa, cabelo, marca ou pose de personagem existente
```

## Conferir ao receber
1. Teste da silhueta: alguém reconhece um personagem famoso? Refazer.
2. Fica legível em celular, a 64 px?
3. O golpe tem preparo claro **antes** do impacto? O Parry depende disso.
4. Grade, tamanho e ponto dos pés batem com os outros?
5. Origem e licença registradas junto do id em `src/shared/Configs/`.

## No Roblox
* `ResampleMode.Pixelated` em todo sprite.
* Testar com `DepthOfField`, à noite e com 20 sprites na tela, em celular real.
* Botão de toque com pelo menos 44 px e longe dos controles do Roblox.

## Som
Ordem: Parry, golpes, Break, ambiente, música, interface, voz. Dá para acertar o Parry só pelo som? E com o som desligado? Só material próprio ou licenciado, sem imitar voz de pessoa real.

Quem diz que está bonito é o dono. Mostrar antes e depois e perguntar **o que incomoda**.
