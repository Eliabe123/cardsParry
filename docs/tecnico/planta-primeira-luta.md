# Planta da Primeira Luta

Duas etapas. A segunda só começa se a primeira for aprovada.

## Etapa A — Protótipo do Parry (Issue #43)
```text
Pronto quando: 5 pessoas jogam 3 minutos no celular e dá para saber em qual ritmo erram.
O jogador vê: um bloco inimigo avança. Dois botões grandes: ESQUIVA e PARRY.
  Acertou: flash, som metálico, congelada curta e "+1". Combo inteiro: contra-ataque.
  Errou: tela pisca e a vida cai. No fim: acertos por ritmo e botão "De novo".
Fica de fora: servidor, save, cartas, AP, arte, menu.
```

**Ritmos de teste**
| Ritmo | Preparo até o impacto | Para descobrir |
| :--- | :--- | :--- |
| Normal | 700 ms | A janela de 150 ms é justa no toque? |
| Atrasado | 1.100 ms, com pausa no alto | As pessoas apertam cedo? |
| Finta | Movimento falso aos 500 ms, golpe aos 1.200 ms | A finta é legível ou parece injusta? |

* **Espaço mínimo entre golpes: 500 ms.** Menos que isso vira reflexo puro no toque.
* **1 tentativa por golpe:** apertar cedo perde aquele golpe. A simulação mostrou que, com a trava antiga de 300 ms, apertar sem parar acertava até 73% dos Parries.
* O preparo nunca fica abaixo de 500 ms: ver, decidir e tocar leva tempo.
* A janela conta pelo relógio, não por quadro, para ser igual em celular lento.

**Arquivos**
| Arquivo | Responsabilidade |
| :--- | :--- |
| `src/shared/Logic/DefenseJudge.luau` | Recebe horário do toque e do impacto, devolve o resultado. **Vai para o jogo final** |
| `tests/DefenseJudge.spec.luau` | Testes do julgamento. **Os dois já estão prontos** e servem de modelo |
| `src/client/Controllers/ParryPrototype.client.luau` | Cena descartável |

**Testes do julgamento**
1. No limite da janela do Parry, por dentro e por fora.
2. Esquiva dentro da janela do Parry vira Esquiva Perfeita.
3. Toque depois do impacto, dentro e fora da folga de 30 ms.
4. Toque cedo demais perde o golpe, e só ele. Apertar sem parar dá zero Parry.
5. Golpe especial: Parry falha, Esquiva funciona, Armadilha funciona.

**Passos:** ~~julgamento com testes~~ (pronto) → bloco com ritmo normal → som, flash e congelada → outros ritmos → placar → testar com pessoas.

**Aprovação do dono:** ele joga e responde se quer repetir. Se não quiser, mexer primeiro em **som e congelada**, depois na janela, por último na regra.

---

## Etapa B — A luta completa (Issues #06, #07 e #08)
```text
Pronto quando: 1 jogador vence ou perde o Boss 1 com 3 cartas fixas, validado pelo servidor.
Fica de fora: captura, save, deck editável, mundo, co-op.
```

**Quem faz o quê em cada turno**
```mermaid
sequenceDiagram
  participant J as Jogador
  participant C as Celular
  participant S as Servidor
  J->>C: toca em Técnica
  C->>S: PlayerActionRequest (Sequence)
  S->>S: confere turno, AP e dono
  S->>C: CombatSnapshot
  J->>C: acerta o QTE
  C->>S: QTEReport (só o horário)
  S->>S: calcula dano
  S->>C: AttackPatternSeed (golpes no futuro)
  J->>C: Parry
  C->>C: som e congelada na hora
  C->>S: ClientDefenseReport (só o horário)
  S->>S: julga com a mesma regra
  S->>C: CombatSnapshot
```

**O celular e o servidor usam o mesmo `DefenseJudge`.** Se discordarem por causa da internet, vale o servidor, e a tela corrige sem repetir o efeito.

**Estados:** Início → Turno do jogador → (QTE) → Break? → Turno inimigo → Contra-Ataque? → Vitória, Derrota ou volta.

**Testes**
1. Mesmo `Sequence` duas vezes: conta uma.
2. Ação sem AP, fora do turno ou com carta que não está na luta: recusada.
3. Relatório repetido, atrasado ou do futuro: golpe conta como acerto do inimigo.
4. Combo inteiro no Parry: contra-ataque uma vez só.
5. Vanguarda cai: a próxima entra sem perder o turno.
6. Jogador sai no meio: a luta termina e nada fica preso na memória.
7. `CommonMob` quebra antes de morrer em 95% das lutas simuladas.

**Passos:** regras puras com testes → servidor com luta em texto → tela simples → turno inimigo → Break e contra-ataque → efeitos → Boss 1 → Portão.
