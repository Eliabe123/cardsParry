# Operação: o que o dono faz com as próprias mãos

Tudo aqui é para o dono. Nada disto acontece sozinho.

## 1. Desligar uma mecânica com o jogo no ar
1. Creator Hub > a experiência > **Configs** (ou, no Studio, File > **Open Configs**).
2. Criar a chave `Flag_<nome>`, tipo **Boolean**, valor `false`. Publicar a mudança.
3. Em cerca de um minuto todos os servidores seguem. Ninguém precisa sair do jogo.
4. Para voltar: apagar a chave (vale o de fábrica) ou pôr `true`.

| Chave | Desligada, a pessoa vê |
| :--- | :--- |
| `Flag_Party` | Joga sozinha. O convite responde que está desligado |
| `Flag_DailyMemory` | O placar fica só para ler |
| `Flag_Capture`, `Flag_Fusion`, `Flag_FocusTree`, `Flag_Trainer`, `Flag_Album`, `Flag_Fogueira` | "Em manutenção" no lugar da ação. Descansar na fogueira continua |
| `Flag_Feast` | Sem Banquete do Caçador |
| `Flag_Codes` | O campo de código avisa que está desligado |
| `Flag_Referral` | Prêmio de indicação espera. Ninguém perde |
| `Flag_Tutorial` | Quem entra vai direto para o jogo |
| `Flag_Metrics` | Para de mandar números |
| `Flag_Contracts`, `Flag_Friendship`, `Flag_D20`, `Flag_Creatures`, `Flag_Elites`, `Flag_WorldLife`, `Flag_Road`, `Flag_Drops`, `Flag_Spectate` | Só aquela parte some |

O save não tem chave. A luta (`Flag_Combat`) só para emergência: ninguém consegue lutar. Se um dos dois quebrar, volte a versão publicada.

Só `true` e `false` contam. Número ou texto no painel é ignorado.

## 2. Apagar a conta de alguém (pedido de privacidade)
1. Studio, com o lugar **publicado** aberto e o jogo **parado**.
2. Game Settings (em versões novas, Experience Settings) > Security > **Enable Studio Access to API Services** ligado.
3. View > **Command Bar**. Colar, com o número da conta (UserId):

```lua
print(require(game.ServerScriptService.Server.Core.AccountTools).apagar(123456))
```

4. Deve responder `Conta 123456 apagada...`. Se responder `NÃO terminou`, espere um minuto e rode de novo: repetir não estraga nada.

O que some: o save, o nome dela nas contas de quem ela trouxe ou que a trouxe, e a linha dela nos 4 placares. Se ela estiver jogando, sai do jogo em até um minuto.

**Automático (fazer uma vez, antes do lançamento):** Creator Hub > a experiência > Configurations > Data stores manager > **RTBF Deletion**. Cadastrar:

| Tipo | Nome | Modelo da chave |
| :--- | :--- | :--- |
| Data store | `cardsParry_Save_v1` | `u_{UserId}` |
| Ordered data store | `cardsParry_Dia_1`, `cardsParry_Dia_2`, `cardsParry_Dia_3`, `cardsParry_Dia_4` | `u_{UserId}` |

Com isto o Roblox apaga sozinho quando recebe o pedido. O comando de cima limpa também as contas dos amigos.

## 3. Devolver o progresso de alguém
O Roblox guarda uma cópia por hora de jogo, por 30 dias.

```lua
print(require(game.ServerScriptService.Server.Core.AccountTools).versoes(123456))
```

Aparece uma lista com número, data e resumo (aventuras, nível, ouro). Escolha uma linha e use o número dela:

```lua
print(require(game.ServerScriptService.Server.Core.AccountTools).restaurar(123456, 2))
```

Se a pessoa estiver jogando, sai do jogo em até um minuto e volta já com a cópia. O que ela fez depois daquela hora se perde: avise antes.

**Treinar antes do lançamento:** jogue 5 minutos, saia, espere uma hora, jogue mais, saia e volte para a primeira cópia da **sua** conta.

## 4. Códigos de brinde
Lista em `ServerScriptService/Server/Plugins/CodeService`, tabela `S.Codes`. Só o servidor vê.

```lua
NOVOCODIGO = { seals = 5, cosmetic = "pioneiro", ends = os.time({ year = 2027, month = 6, day = 30, hour = 23, min = 59, sec = 59 }) },
```

* Nome em maiúsculas, sem espaço nem traço. A pessoa pode digitar de qualquer jeito.
* Só Selos (`seals`) e visuais (`cosmetic`, de `Configs/Cosmetics`). Hora em UTC. Sem `ends`, não vence.
* Não reaproveite o nome de um código antigo: quem já usou não recebe de novo.
* O do teste fechado é `FAISCA50`: 5 Selos e o título Pioneiro, até 31/03/2027.

## 5. Ler as métricas
Creator Hub > a experiência > Analytics. Os números aparecem de um dia para o outro.

| Onde | O que tem |
| :--- | :--- |
| Funnels > Onboarding | Os 8 passos, de "Entrou" a "Jogou com amigo". O funil não aceita passo fora de ordem: quem joga com amigo antes de vencer um Chefe só conta no 8 depois de completar os do meio |
| Custom > `Marco` | Os mesmos 8 passos, contados na hora em que aconteceram |
| Economy > Ouro | Entra e sai, por origem (`luta`, `contrato`, `selo`, `melhoria`...) |
| Custom > `ParryCerto`, `ParryTentado`, `ChefeSegundos` | Por Chefe, resultado e tamanho do grupo |
| Custom > `TalentoEscolhido`, `TalentoUsado` | Qual Talento é escolhido e em quantas lutas ficou |
| Custom > `Codigo` | Quem veio de cada código |

## 6. Ligar a loja (hoje desligada e sem produto)
Só depois do teste fechado e de ler as regras do Roblox para sorte paga.

1. Creator Hub > a experiência > Monetization > Passes: criar o passe e copiar o número.
2. `Plugins/ShopService`, tabela `S.Passes`: pôr o número em `id`. Publicar.
3. Painel de Configs: `Flag_Shop = true` **e** a do passe (`Flag_ShopLoot2x`, `Flag_ShopGains2x`, `Flag_ShopBackpack`, `Flag_ShopVip`).

Falta uma das três coisas, o passe não aparece e não vale. Desligar a chave tira o efeito na hora.

| Passe | O que faz |
| :--- | :--- |
| Saque 2x | Dobra a chance do prêmio raro. Quem o Roblox restringe não vê. O Banquete do Caçador dá o mesmo de graça |
| Ganhos 2x | Dobra XP e Ouro de luta e contrato |
| Mochila+ | 80 cartas a mais na coleção |
| VIP | Título Patrono e Moldura do Patrono, só enquanto o passe vale |

**Antes de ligar o Ganhos 2x:** confirmar com o Roblox que prêmio fixo dobrado não conta como item aleatório pago.

## 7. Antes de publicar
1. No Studio: Play, entrar, capturar uma carta, descansar, sair e entrar de novo. Tudo igual.
2. Publicar primeiro na experiência de teste.
3. Olhar Creator Hub > Monitoring > Errors por 30 minutos. Piorou: voltar a versão e só depois investigar.
4. No fim de uma atualização, use **Restart servers** no Creator Hub: cada servidor espera até 27 s para gravar todo mundo.
5. Número de pessoas por servidor: pôr **20** nas configurações do lugar. Hoje está 60, e o jogo foi pensado para 20.
6. Ícone e capas: `arte/divulgacao`. Subir `icone_a.png` e as três capas.

## 8. Publicar: o que o Roblox pede hoje
Lido na documentação oficial em 24/12/2026. As regras mudam; confira antes.

**Teste fechado, de graça:** File > **Invite early testers**. Até 10 amigos, sem lançar o jogo. É o melhor jeito de fazer o teste da Issue #40.

**Abrir para quem tem 16 anos ou mais:**
* conta com pelo menos 2 dias e em dia com as regras;
* conferência de idade, por câmera ou documento;
* responder se o jogo tem conteúdo restrito. Este não tem: é luta de fantasia em pixel, sem sangue, sem aposta e sem conversa por fora do chat do Roblox.

**Abrir para todas as idades, que é o público deste jogo.** Além do que está acima:
* conta verificada (com documento, para maiores de 18) e verificação em duas etapas ligada;
* **uma** destas duas: assinatura Roblox Plus ou Premium por 2 meses seguidos, **ou** a taxa de 1.000 Robux por jogo, que o Roblox diz devolver depois. Isto custa dinheiro, e a decisão é sua;
* 100 partidas de pessoas de 16 anos ou mais que o Roblox considere muito ativas, em 60 dias;
* responder o questionário de classificação inteiro.

Então o lançamento tem duas etapas: primeiro 16+, depois todo mundo. As métricas da primeira etapa vêm de um público mais velho que o do jogo.

**Texto pronto para a página do jogo**

> Colecione cartas, monte seu baralho e apare cada golpe no tempo certo! Luta por turnos em que a defesa é sua: Parry, Esquiva e contra-ataque. Enfrente criaturas e Chefes de três fases, sozinho ou com até 3 amigos, e decida no dado como cada história termina.

> Collect cards, build your deck and parry every blow with perfect timing! Turn-based fights where defense is in your hands: Parry, Dodge and strike back. Face creatures and three-phase Bosses, solo or with up to 3 friends, and let the dice decide how each story ends.

Gênero: RPG. Subgênero: luta por turnos, se houver na lista.
