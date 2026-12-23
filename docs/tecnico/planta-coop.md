# Planta do Co-op

Regras em `docs/jogo/9-coop.md`. Duas etapas, e a segunda só começa se a primeira for aprovada.

## Etapa A — Luta em Grupo (Issue #45)
```text
Pronto quando: 4 celulares vencem o Boss 1 juntos, e 3 grupos de amigos pedem mais uma.
O jogador vê: os amigos ao lado, com vida, AP e "Pronto". Escolhe a ação sem esperar.
  No turno inimigo, só ele controla a própria defesa. Um amigo cai: aparece LEVANTAR.
Fica de fora: convite, prêmio, save, contrato, Golpe Marcado, Abismo.
```

**Uma rodada**
```mermaid
sequenceDiagram
  participant A as Celular A
  participant B as Celular B
  participant S as Servidor
  Note over A,B: 20 s, todos ao mesmo tempo
  A->>S: técnica (Sequence)
  B->>S: levantar aliado
  S->>A: B está pronto
  S->>S: resolve na ordem de confirmação
  S->>A: resultado do grupo
  S->>B: resultado do grupo
  S->>A: golpe (mesmo ritmo, janela de A)
  S->>B: golpe (mesmo ritmo, janela de B)
  A->>S: horário do toque
  B->>S: horário do toque
  S->>S: julga cada um. 2 completos = Contra-Ataque em Grupo
```

**Arquivos**
| Arquivo | Responsabilidade |
| :--- | :--- |
| `src/shared/Logic/GroupScaling.luau` | Vida e Postura por tamanho do grupo, e a conta de quando alguém sai |
| `src/shared/Logic/TurnGate.luau` | Quem já confirmou, tempo esgotado e ausência |
| `src/server/Core/CombatService` | Só passa a percorrer a lista de participantes |
| `src/client/UI/GroupPanel` | Vida, AP e "Pronto" dos amigos |

**Passos:** conta de vida com testes → 2 jogadores em texto → tela do grupo → defesa ao mesmo tempo → cair e levantar → Contra-Ataque em Grupo → 3 e 4 pessoas → teste com amigos.

## Etapa B — Formar Grupo (Issue #46)
```text
Pronto quando: a pessoa chama um amigo, vence um contrato com ele, e cada um recebe o seu.
O jogador vê: Chamar -> amigo surge na fogueira -> voto na decisão -> prêmio próprio.
Dados salvos: ReferredBy, ReferralRewardsClaimed (até 10). O grupo em si não é salvo.
Fica de fora: Laço com nível, Combo de Dupla, World Boss, chat de texto.
```

| Arquivo | Responsabilidade |
| :--- | :--- |
| `src/server/Plugins/Party/` | Convite, entrada, líder, voto e avisos. Desligar este módulo volta o jogo para 1 jogador |
| `src/shared/Logic/GroupRewards.luau` | Laço, quem jogou o bastante e quem pode levar a carta do Boss |

**Roblox:** o convite usa `SocialService`, e o amigo novo é reconhecido por `ReferredByPlayerId`, do sistema oficial de indicação. Se quem convidou estiver fora do jogo, o prêmio espera no perfil dele. Conferir a página oficial antes de programar.

## Furos procurados
| Pergunta | Resposta |
| :--- | :--- |
| Clique duplo | `Sequence` por pessoa: a repetida é ignorada |
| Alguém demora | 20 s e ataque básico. Duas vezes seguidas, ausente |
| Alguém sai ou cai a internet | A parte dele da vida do Boss some, e o resto continua |
| Todos caem juntos | Derrota. Revanche na hora, na Jornada |
| Servidor cai | Luta anulada, sem punição e sem prêmio |
| Prêmio em dobro | Cada perfil grava o prêmio e encerra a própria `ActiveBattle` no mesmo salvamento |
| Cliente mente | Ele só manda pedido e horário. Quem está no grupo é o servidor que sabe |
| Conta falsa parada | Sem agir em metade das rodadas, sem prêmio. Indicação só depois do primeiro contrato |
| Estranho atrapalha | Só entra quem foi convidado ou aceito. Frases prontas, sem texto livre |
| Nível 20 carrega nível 3 | Ajuda a vencer, mas a carta do Boss exige já ter chegado até ele |
| Celular fraco | Até 4 Treinadores, 4 cartas e 1 inimigo. Efeitos dos amigos pela metade |

## Testes
1. Conta de vida: 4 pessoas, uma sai com o Boss em 50%. Continua em 50%.
2. Dois confirmam no mesmo instante: a ordem é a de chegada no servidor, e os dois ataques contam.
3. Levantar a mesma pessoa duas vezes: a segunda é recusada.
4. Dois lançam Selo na mesma rodada e os dois acertam: duas cartas, dois `UUID`.
5. Alguém sai no exato momento da vitória: recebe se agiu o bastante, uma vez só.
6. Amigo novo entra pelo convite: tutorial primeiro, depois surge no grupo certo, mesmo se o líder já trocou de lugar.
7. Voto 2 a 2: o servidor rola o d20, e todos veem o mesmo número.

## Riscos
| Risco | Como a planta reduz |
| :--- | :--- |
| Espera deixa chato | Todos agem juntos |
| Amigo iniciante vira peso | Vida proporcional, Levantar e Último Fôlego |
| Jogo só funciona em grupo | Tudo é possível sozinho, e o Laço é pequeno |
| Bagunça na tela do celular | Painel mínimo dos amigos, efeitos pela metade |
