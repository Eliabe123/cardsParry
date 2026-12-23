# Modo Piloto

O dono não acompanha. Ele volta no fim para jogar, avaliar e pedir correção. Este arquivo vale quando o pedido começa com **"Modo PILOTO"**, e aí vence as regras de `docs/trabalho/REVEZAMENTO.md`.

## O que muda
| Normal | Piloto |
| :--- | :--- |
| Falta regra: perguntar | Escolher o caminho mais simples de desfazer e registrar em `docs/trabalho/DECISOES-DA-IA.md` |
| A IA faz commit e push | Só o piloto salva. A IA não usa `git` para mudar nada |
| Parar no fim da seção | Seguir para a próxima Issue |
| O Portão precisa de pessoas | Marcar `[DONO]` no critério e seguir. O dono testa no fim |
| `sessao.py` e `CONVERSA.md` | Não usar. O piloto mede e escolhe quem joga |
| Mudar `docs/jogo/` com aprovação | Pode mudar, trocando o texto antigo e registrando em "Fora do plano" |
| Ideia extra vai para `MELHORIAS.md` | Pode construir. Ver "Liberdade para criar" |

## Qualidade antes de velocidade
O dono não tem pressa: prefere 5 Issues ótimas a 15 pela metade. Não corra para fechar a lista.

| Etapa | Quem | O que precisa acontecer |
| :--- | :--- | :--- |
| Planta | IA da vez | Regra, casos e passos pequenos antes do código |
| Construir | IA da vez | Teste antes, prova sem `FALHOU` |
| Lapidar | IA da vez | Só no que o jogador vê: jogar como novato e corrigir os 3 piores pontos |
| Revisar | **A outra IA** | Toda Issue e toda correção, não só as críticas |
| Ajustar | Quem está na vez | Até 4 rodadas. Da 3ª em diante, com modelo mais forte |

Issue **Crítica** com problema conhecido não fecha: fica travada e volta depois. As outras fecham "com ressalvas", e a ressalva aparece no relatório.

## Liberdade para criar
O dono quer que vocês melhorem, inventem e apliquem ideias sem pedir.

* **Ideia que cabe na Issue:** fazer na hora.
* **Ideia grande:** depois que a luta (#08) existe, o piloto abre um turno `CRIAR` a cada 3 Issues prontas. A escolha é da IA da vez.
* **Sempre avisar:** uma linha em "Fora do plano" de `docs/trabalho/DECISOES-DA-IA.md`, com o jeito de desligar. Sem essa linha, a revisão devolve.
* **Toda ideia pode ser desligada** sem quebrar o resto: módulo próprio ou chave em `src/shared/Configs/`.
* Não desfazer ideia da outra IA por gosto. Só se quebrar algo.
* Regra mudou? O teste e o documento mudam juntos. Mudar a regra só para o código passar é trapaça.

**O que não muda nem com ideia boa:** ninguém perde carta para outro jogador, sem aposta, sem vantagem paga no PvP, personagens originais.

## Já está decidido
O dono pediu para definir tudo. Não reabrir.

| Tema | Decisão |
| :--- | :--- |
| **Nome** | `cardsParry`, provisório. Só em `src/shared/Configs/`, para trocar em um lugar |
| **Lore** | O mundo esquecido de `docs/jogo/4-mundo.md` |
| **Nomes de cartas, NPCs e lugares** | A IA cria. Originais, fáceis de falar em português e inglês, sem lembrar personagem conhecido |
| **Arte** | Provisória e original, desenhada por código: matriz de cores em `src/shared/Configs/Sprites/`, montada com `EditableImage` e `ResampleMode.Pixelated`. Se a API recusar, forma simples colorida com contorno. 16×16 ou 24×24 pixels, 2 a 4 quadros |
| **Som** | Sons que já vêm com o Roblox (`rbxasset://sounds/`), com volume e tom variados. Sem áudio, o jogo continua funcionando |
| **Mapa** | Criado por código ao iniciar o servidor, com peças simples e luz bonita: vila, floresta, ruína e arena. As peças recebem tag |
| **Interface** | `Instance` pura, em componentes pequenos em `src/client/UI/Components/`. Sem biblioteca nova. Toque primeiro |
| **Save** | `ProfileStore` em `src/server/Vendor/`, já baixado pelo piloto. No Studio sem acesso à API, usar o modo de teste dele, sem erro vermelho |
| **Loja** | Código pronto e **desligado**: ids zerados, chave desligada, nenhum preço real |
| **Idioma** | Português e inglês, com textos em `src/shared/Configs/` |
| **Pacotes** | Só os do `wally.toml`. Nada novo |
| **Números** | Os do `BalanceConfig.luau`. Mudar só com simulação antes e depois |

## Sempre jogável
O dono vai abrir `entrega/cardsParry.rbxl` e apertar **Play**. Então:
* Ao terminar qualquer turno, o jogo abre sem erro vermelho e faz alguma coisa.
* Nada depende de peça montada à mão no Studio. O que não nasce do código não existe.
* **Painel de teste**, só com `RunService:IsStudio()`: ir direto para cada luta, Boss, contrato e tela, ganhar cartas e subir de nível. Cada Issue acrescenta o seu botão. Sem isso, o dono levaria horas para avaliar.
* Funciona com 1 jogador e com 2 no teste local.

## Testar no Studio
**O jogo do dono vive no Roblox Studio**, no lugar `cardsParry`. O código nasce nos arquivos desta pasta e entra lá sozinho pelo Rojo.

Se aparecerem ferramentas do Roblox Studio (`Roblox_Studio`):
1. `list_roblox_studios` e usar só o `cardsParry`. Se for outro jogo, não tocar.
   * Na primeira vez, olhar o que o dono já fez com `search_game_tree` e anotar em `docs/trabalho/HANDOFF.md`. Mapa, modelo ou script dele: usar e respeitar, **nunca apagar nem mover**.
   * `ReplicatedStorage.Shared` vazio quer dizer que o Rojo não está conectado: escrever `NÃO RODOU no Studio` e seguir.
2. Iniciar, ler o console, corrigir todo erro vermelho, capturar a tela e olhar.
3. Parar o jogo. **O código muda só nos arquivos**, nunca dentro do Studio.

Sem as ferramentas: escrever `NÃO RODOU no Studio` no `HANDOFF.md`. Não fingir.

## Nunca, nem no modo piloto
* Publicar o jogo, gastar Robux ou dinheiro, criar produto ou passe.
* Pôr modelo, script ou plugin da loja do Roblox. É a porta de entrada mais comum de vírus.
* Sair desta pasta, mexer em outros projetos ou em configuração do computador.
* Escrever chave, senha ou dado pessoal.
* Copiar código, arte ou personagem de terceiros.
* Afrouxar teste, caso de ouro, `verificar.py` ou regra para ficar verde.
* Dizer que ficou divertido ou bonito.

## Registrar decisão
Uma linha em `docs/trabalho/DECISOES-DA-IA.md`: o que faltava, o que escolheu, onde muda. Só o que o jogador percebe ou o que custa desfazer. Nome de variável não é decisão.

## Quando dizer TRAVADA
Só se for impossível seguir sem algo que não existe aqui: arquivo que não baixou, regra que se contradiz ou teste errado. Dificuldade não é travamento: divida o passo.

## Última linha da resposta
```text
RESULTADO: CONTINUA | o Parry já toca som, falta o segundo ritmo
```
Sem essa linha, o piloto entende `CONTINUA`.
