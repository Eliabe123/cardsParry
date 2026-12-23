# 01 — Game Design Document (GDD Mestre)

**Codinome do Projeto:** *Project EchoDeck* (Nome final a definir)  
**Plataforma:** Roblox (PC + Mobile + Console)  
**Gênero:** RPG Tático HD-2D de Coleção de Cartas, Exploração Viva e Combate Ativo por Turnos  
**Tema:** Personagens e poderes inspirados em Animes (com nomes e detalhes próprios/originais para segurança de IP no Roblox)

---

## 1. Visão Geral e Proposta Única (Elevator Pitch)

*Project EchoDeck* é um RPG HD-2D no Roblox onde você é um **Treinador de Cartas** equipado com armas próprias, explorando um mundo 3D vivo populado por criaturas e guerreiros em Pixel Art. Você monta **builds táticas de 6 cartas**, domina um **combate ativo inspirado em *Clair Obscur: Expedition 33*** (com Mira da Arma, QTE, Esquiva, Parry Perfeito, Contra-Ataque Sincronizado e Cartas Armadilha estilo *Yu-Gi-Oh!*), descobre **Árvores de Focus únicas baseadas na porcentagem de compatibilidade (`SyncRate`)** de cada carta e escolhe seu nível de risco em **Modos Opcionais e Pactos estilo *Deepwoken*** para conquistar **Ecos** permanentes, construir reputação no Perfil e movimentar uma economia real de trocas.

### Os 4 Pilares Inegociáveis do Design
1. **Estética Inconfundível (HD-2D):** Mundo 3D estilizado com iluminação moderna + personagens, summons, cartas e cut-ins em Pixel Art animada.
2. **Combate de Habilidade + Cérebro:** Nunca vence apenas quem tem a carta mais rara. Build de 6 cartas (Custo + Sinergia), arma do Treinador, Armadilhas e reflexo de Parry determinam a vitória.
3. **Nenhuma Carta é Igual à Outra (`SyncRate` + Árvore de Focus):** Duas cópias da mesma carta e raridade podem destravar galhos e poderes completamente diferentes dependendo da compatibilidade (ex: 77% vs. 88% vs. 100%).
4. **Respeito aos Dois Públicos (Casual + Hardcore):** Múltiplos caminhos para obter cartas (Captura, Roletagem, Drop, Craft, Fusão, Evolução) e modos punitivos/Wipe **100% opcionais**, com Ecos e selos de prestígio premiando quem encara o risco.

---

## 2. Fluxo de Entrada: Tela de Login, Menu Diorama e Tutorial

### 2.1 Tela de Login (Splash Diorama Vivo)
* Nada de imagem estática ou tela feia de "Loading 42%".
* Ao entrar no jogo, a câmera exibe uma **cena 3D HD-2D viva em tempo real** (ex: acampamento num penhasco noturno com fogueira, partículas de brasa, água refletindo o céu e névoa suave).
* Sentados junto à fogueira aparecem o **sprite pixel art do próprio Treinador do jogador** e a **Carta Principal do seu deck**.
* Enquanto a logo em pixel art brilha suavemente com o aviso *"Toque ou pressione qualquer tecla"*, o jogo pré-carrega spritesheets e áudios em segundo plano.

### 2.2 Menu Inicial (`PLAY` → `CUSTOM` → `CRÉDITOS`)
A navegação usa **transições cinematográficas suaves da mesma câmera 3D** dentro do diorama:
* **`PLAY`:** Desliza a câmera para o mural/mapa holográfico de aventura. Permite continuar um Slot existente ou criar um novo escolhendo o **Modo de Jogo** (*Jornada*; *Alma Fraturada* e *Abismo* aparecem conforme 13.4).
* **`CUSTOM`:** Dá zoom suave no Treinador junto à fogueira. Editor de sprite pixel art por camadas (cabelo, roupa/capa, máscara/acessório, paleta de cores, aura desbloqueada por Ecos, pose de vitória e moldura do Perfil).
* **`CRÉDITOS`:** Abre painel estilizado com créditos de criação, agradecimentos e Hall de Recordes do servidor.

### 2.3 Tutorial Pulável (Sem Punição)
No primeiro `PLAY` da conta, o jogador escolhe imediatamente:
* **"Fazer Treinamento Rápido (~3 min)":** Experiência prática curta (1 disparo de Mira na fraqueza, 1 Parry guiado, 1 ativação de Armadilha e 1 Captura no Break).
* **"Pular Tutorial (Já sei jogar)":** Envia o jogador direto ao ponto inicial com **exatamente o mesmo kit inicial** (arma básica + carta inicial + selos). O treino pode ser refeito depois na fogueira do acampamento.

---

## 3. Sistema de Combate (Estilo *Expedition 33* + Treinador de Cartas)

O combate acontece **na própria arena HD-2D** (sem telas lentas de loading) com câmera cinematográfica dinâmica.

### 3.1 Formação em Campo
* **Lado do Jogador:** O **Treinador** (controlável com sua arma e equipamentos) + **1 Carta de Vanguarda** fisicamente invocada em campo (ou até **2 Cartas** em lutas contra Bosses/Raids). As demais cartas do **Deck de 6** ficam na barra tática da mão fornecendo passivas de build e prontas para skills, trocas ou armadilhas.
* **Recurso Compartilhado:** **AP (Pontos de Ação)**, variando de `0` a `9`.

### 3.2 Turno do Jogador (Tática + Timing)
1. **Mira Livre da Arma do Treinador (*Free Aim*):** Gasta `1 AP` por disparo/golpe rápido sem encerrar o turno, até 3 por turno (13.1). Serve para quebrar escudos, atingir pontos fracos do inimigo ou aplicar **Estados Elementais** (ex: *Encharcado*, *Marcado*, *Queimando*) que preparam combos das cartas.
2. **Ataque Básico Sincronizado:** Treinador + Carta em campo atacam juntos para **gerar AP** (`+1` a `+2 AP`) e pressionar a barra de Postura.
3. **Habilidades de Carta com QTE:** Gastam AP para ativar técnicas da Carta em campo ou jogar cartas de efeito/magia direto da mão. Um anel de timing rápido (QTE) aparece: acertar na zona dourada amplifica dano, ativa efeitos secundários e carrega a barra de **Sincronia**.
4. **Troca Tática (*Tag-In*):** Substitui a Carta em campo por outra do Deck de 6 (ex: puxar um Tanque antes de um ataque devastador do Boss). Certas sinergias permitem trocar sem consumir o turno.
5. **Setar Carta Armadilha (*Yu-Gi-Oh! Twist*):** Gasta AP para posicionar **1 carta virada para baixo** no slot de Reação, pronta para responder no turno inimigo.
6. **Carta de Campo / Domínio:** Altera o cenário e a iluminação da arena por alguns turnos (ex: *Domínio Vulcânico*, *Eclipse Carmesim*), concedendo bônus elementais e mudando regras da luta.

### 3.3 Turno do Inimigo (Reflexo + Adrenalina)
A câmera aproxima e o inimigo telegrafa cada ataque com **sinalização dupla (flash visual + aviso sonoro agudo)** para jogabilidade justa tanto no PC quanto no Mobile:
* **Esquiva (*Dodge*):** Janela de timing mais amigável. Evita 100% do dano. Ideal para aprender padrões.
* **Parry Perfeito:** Janela precisa. Evita 100% do dano, gera **`+1 AP`**, enche **Sincronia** e danifica a Postura inimiga. Dar Parry em **todos os hits** de um combo dispara automaticamente um **Contra-Ataque Sincronizado** (Treinador + Carta revidam juntos!).
* **Ativar Armadilha (Timing Especial):** Em golpes imparáveis ou ataques em área de Boss (sinalizados em brilho roxo/dourado), o jogador pode estourar sua carta virada para baixo no timing certo para anular, refletir dano ou roubar iniciativa.

### 3.4 Quebra de Postura (*Break*), Reações Elementais e *Overdrive*
* **Reações Elementais (Arma + Carta):** A arma do jogador aplica um elemento/status e a carta detona a reação (ex: *Encharcado + Raio = Sobrecarga em Área*; *Óleo/Fogo = Combustão Crítica*).
* **Quebra de Postura (*Break*):** Acertar fraquezas, reagir com elementos e acertar Contra-Ataques de Parry enche a barra de Postura. Ao quebrar, o alvo fica **Atordoado**, sofre dano amplificado **e libera a janela dourada de Captura** (multiplicando a taxa de sucesso da Carta de Selo).
* **Overdrive:** Quando a barra de Sincronia enche, o Treinador canaliza a habilidade máxima da **Árvore de Focus** da carta ativa, alterando temporariamente a aura e desbloqueando golpes cinematográficos.

### 3.5 Dopamina & *Game Feel* (*Juice* Obrigatório no Core)
* **Hitstop (50ms–80ms):** Congelamento breve de frame em Parry Perfeito, QTE dourado e *Break*, acompanhado de leve zoom de câmera e *screen shake*.
* **Medidor de Estilo / Fluxo (`D → C → B → A → S → SS`):** Sobe com Parries consecutivos, Reações Elementais e Armadilhas bem-sucedidas; cai ao tomar dano. Ranks `S` e `SS` intensificam a música de batalha e multiplicam XP, Ecos e taxa de Drop no fim da luta.
* **Cut-in de Anime em Pixel Art:** Faixa diagonal rápida mostrando o rosto em pixel art do Treinador + Carta ao disparar *Overdrive* ou *Armadilha Decisiva*.
* **Suspense na Tela de Recompensa:** Revelação dramática da `% de SyncRate` e de variante *Shiny* ao capturar ou invocar uma carta.

---

## 4. Builds Profundas: Treinador + Deck de 6 Cartas

Para impedir que o meta vire "colocar as 6 cartas mais raras e apertar botão":

### 4.1 Progressão do Treinador (O Jogador)
* **Level & Atributos Próprios:** Vitalidade, Poder de Arma, Maestria Elemental, Espírito (amplifica sinergias) e Reflexo.
* **Armas & Equipamentos:** Espadas, Arcos/Pistolas de Energia, Cajados, Manoplas, Lâminas Duplas — cada classe de arma muda o padrão do *Free Aim* e do ataque básico.
* **Relíquias de Arma (até 2 slots):** Modificadores dropados de Bosses ou craftados (ex: *"Parry Perfeito recarrega o tiro especial"*, *"Quebrar Postura cura 15% da Carta em campo"*).

### 4.2 Deck de 6 Cartas: Custo + Sinergias + Papéis
* **Capacidade de Deck (Custo):** O Treinador possui um limite de pontos de Custo que sobe com o Level (ex: começa em `12`, chega a `24`). Cartas Comuns custam `1–2`; Raras `3`; Épicas `4`; Míticas/Secretas `6–7`. É **impossível** preencher os 6 slots só com Secretas — o jogador precisa montar combinações inteligentes (1 Carry + Tanque + Suportes/Armadilhas baratos).
* **Sinergias (Elemento + Classe):**
  * **Elementos:** Fogo, Água, Raio, Vento, Terra, Luz, Sombra, Vazio.
  * **Classes:** Tanque, Lutador (Melee), Mago, Atirador, Assassino, Suporte, Armadilheiro.
  * Juntar combinações no Deck (ex: `2 Tanques`, `3 Raio`, `2 Armadilheiros`) ativa bônus reais de build.
* **Posicionamento / Papéis na Mão:** Vanguarda (campo), Reservas de Troca Tática, Armadilha e Passivas de Suporte.

---

## 5. A Assinatura do Jogo: Árvore de Focus & `SyncRate` (%)

Toda carta obtida recebe no servidor um valor de compatibilidade **`SyncRate`** (de `50%` a `100%`), salvo permanentemente na instância única (`UUID`) da carta. Esse é o Sync **de nascença**; o uso e a fusão somam até `+20` (13.2).

### Como a `% de Sync` muda os poderes de verdade
Em vez de ser apenas "+X% de ataque genérico", cada espécie de carta possui uma **Árvore de Focus ramificada**. A faixa de `SyncRate` determina quais galhos e nós de poder aquela cópia específica consegue desbloquear e evoluir:

| Faixa de `SyncRate` | Tier de Sincronia | O que libera na Árvore de Focus |
| :--- | :--- | :--- |
| **50% – 69%** | Comum | Nó Raiz (ataque padrão + utilidade básica de campo) e upgrades lineares de status. |
| **70% – 84%** | Sintonizada | Destrava **Ramo A** (variação tática — ex: foco em Quebra de Postura, veneno ou defesa) + bônus de janela QTE. |
| **85% – 94%** | Ressonante | Destrava **Ramo B** (sinergia avançada com a Arma do Treinador ou Contra-Ataque elemental no Parry) + escolha entre especializações exclusivas. |
| **95% – 100%** | Perfeita / Ápice | Destrava o **Nó Ápice** (Habilidade *Overdrive* / Transformação ou Domínio exclusivo daquela carta). Em `100%`, ganha aura visual especial e assinatura dourada no Perfil. |

* **Variação entre cópias:** Mesmo que dois amigos tenham o mesmo personagem na mesma raridade, um de `77%` constrói uma build focada no Ramo A, o de `88%` acessa combinações do Ramo B, e o de `100%` tem mais caminhos para escolher (11.1) — criando muito valor estratégico e de mercado nas trocas.

---

## 6. Modos de Jogo Opcionais, Pactos de Risco e Sistema de Ecos (*Deepwoken*)

**Regra de Ouro:** Dados de **Conta Permanente** (Ecos, VIP, Gamepasses, Cosméticos, Cofre Global) são 100% separados dos dados do **Slot de Personagem**. Nenhum Wipe jamais apaga algo comprado ou salvo no Cofre da Conta.

### 6.1 Modos de Jogo (Escolhidos ao criar um Slot)
| Modo | Regra de Morte / Punição | Recompensas & Prestígio |
| :--- | :--- | :--- |
| **Jornada (Amigável)** | Ao cair, retorna à última fogueira perdendo apenas parte do loot não guardado da expedição. Cartas nunca se perdem. | Experiência completa, ideal para colecionar, treinar Parries, testar builds e jogar sem estresse. |
| **Alma Fraturada (Nuzlocke / Punitivo)** | Se uma carta chega a 0 HP em batalha, fica **Estilhaçada** (indisponível no slot até passar por um ritual caro de restauração; volta Rachada e, se cair assim, vira Pó de Eco. Ver 11.7). | Multiplicador de XP/Drop, piso mínimo maior de `SyncRate` em capturas e maior chance de *Shiny*. |
| **Abismo (Ironman / Extremo)** | Slot isolado de trocas externas. O Treinador tem **3 Vidas de Alma**. Ao zerar as vidas, ocorre o **Wipe**: o progresso do slot é encerrado e **toda a trajetória é convertida em Ecos permanentes**. | Maior multiplicador de **Ecos**, selo exclusivo **"Forjado no Abismo"** nas cartas (com contador global próprio) e **Provação de Graduação** (ao vencer o chefe final do Abismo, pode transferir 1 carta Forjada no Abismo para o Cofre Global!). |

### 6.2 Pactos de Risco (Modificadores Voluntários em Qualquer Modo)
Ativáveis na fogueira antes de enfrentar Bosses, Ruínas ou expedições:
* **Pacto da Lâmina:** Esquiva desativada — apenas Parry Perfeito defende (`+40% Ecos`, maior chance de `SyncRate 95%+`).
* **Pacto da Escassez:** Sem itens de cura em combate (`+25% Drop`).
* **Pacto do Caçador:** Inimigos causam mais dano e executam combos com 1 golpe extra (`+35% XP e Ecos`).
* **Pacto da Sobrecarga:** Começa lutas com menos HP, mas ganha Rank de Estilo mais rápido (`+30% Ecos`).

### 6.3 Árvore de Legado (Onde gastar Ecos Permanentes)
Ecos são acumulados na conta ao vencer Bosses com Pactos, completar marcos do Codex ou converter um Wipe no Abismo:
* **Melhorias de Conta:** `+1 AP` inicial em batalha, aumento do piso mínimo de `SyncRate`, mais espaços no Cofre Global, bônus de coleta/craft.
* **Origens de Treinador:** Novas classes iniciais na tela `CUSTOM` (ex: *Mestre de Armadilhas*, *Caçador Selvagem*, *Andarilho do Abismo*), cada uma com passiva e arma inicial distintas.
* **Cosméticos de Status (Não vendáveis por Robux):** Capas, auras pixel art, molduras de perfil e títulos que provam habilidade real.

---

## 7. Múltiplos Caminhos de Obtenção de Cartas & Progressão

Para equilibrar diversão de coleção com respeito à habilidade:
1. **Captura no Mapa (Estilo *Palworld* / *Pokémon*):** Enfraquecer e quebrar a Postura (*Break*) de criaturas/guerreiros selvagens no mapa e lançar uma Carta de Selo com timing.
2. **Roletagem / Altar de Invocação (Estilo *Simulator*):** Usa `SummonShards`, moeda obtida jogando (regras em 11.4), para puxar variedade rápida, farmar cartas de fusão e caçar **Shinies**.
3. **Drop de Combate & Bosses:** Bosses de Arena, Ruínas, Raids e World Bosses têm pools dedicados de cartas, armas e relíquias.
4. **Craft (Forja de Cartas e Equipamentos):** Reúne fragmentos elementais e essências coletadas no mundo para forjar cartas específicas e armas de build.
5. **Fusão & Evolução:** Combinar cartas compatíveis ou cumprir condições de nível/batalha evolui a carta para formas superiores (preservando ou melhorando seu potencial de Focus).
6. **Variantes Shiny & Selos:** Versões com paleta de pixel art alternativa, aura especial e multiplicador estético/raridade de mercado.

---

## 8. Mundo Vivo, Base/Utilidades, Economia e Social

### 8.1 Mundo Vivo (*Palworld* Vibe)
* **NPCs e Criaturas Soltas:** Mobs patrulham, interagem com o ambiente e variam conforme **Clima e Ciclo Dia/Noite** (ex: criaturas de Sombra só surgem à noite ou sob tempestade).
* **Utilidades de Campo das Cartas:** Ter certas cartas no deck concede habilidades de exploração (sprint aumentado, pulo duplo, radar de Shinies/Raros, bônus de coleta).
* **Fogueiras:** Salvam loot no Cofre, permitem cozinhar comidas com buffs temporários, editar o Deck de 6 cartas e ativar Pactos.
* **Santuário / Base Pessoal (Camada 4):** Ilha instanciada onde cartas fora do deck principal trabalham em pixel art gerando selos, minerando fragmentos de Focus, treinando XP passivo e pesquisando fusões.

### 8.2 Contador Global de Existentes
* Exibe em toda carta e no **Codex/Bestiário** quantas cópias daquela carta existem hoje no jogo (11.5) (ex: *100.420.110 existentes* para uma comum; *8.412 existentes* para uma forma Secreta; *37 existentes* para uma Shiny Forjada no Abismo).
* **Não é um limite máximo (cap)** — é um indicador vivo de raridade e histórico do servidor que impulsiona a economia.

### 8.3 Perfil do Jogador & Bestiário (Codex)
* **Perfil:** Exibe avatar pixel art, título, vitórias em combate, Bosses derrotados, vitórias em Torneios/Campeonatos, maior Rank de Estilo, marcos do Abismo e **3 Cartas Favoritas fixadas** (mostrando `SyncRate`, Shiny e Contador Global).
* **Bestiário / Codex:** Registra fraquezas, timing de ataques parreáveis e progresso de coleção (rendendo Ecos por metas).

### 8.4 Economia de Trocas (*Trading*) & Monetização Saudável
* **Trade Hub:** Troca de cartas, itens de craft, equipamentos e relíquias entre jogadores (exceto slots Ironman/Abismo antes da graduação). Toda transação é **atômica no servidor** com log de auditoria e rastreamento por `UUID`.
* **Monetização (VIP / Gamepasses / Servidores Privados):**
  * **Servidores VIP:** Farm tranquilo, treino com amigos e eventos privados.
  * **VIP / Gamepasses:** a loja completa está na **seção 14**. **Regra:** Selos de prestígio (Abismo, Torneios, Ecos) nunca são vendidos por Robux.

---

## 9. Expansões de Conteúdo (Camada 5 — Plugáveis no Mesmo Motor)

Todas estas ideias estão preservadas e já suportadas pela arquitetura sem exigir reescrita do núcleo:
* **Treinadores Rivais & Arenas:** Usam o mesmo motor de combate, mas a IA controla um Deck de 6 cartas e Armadilhas próprias.
* **Templos & Ruínas:** Masmorras curtas de 3–5 batalhas sequenciais + Guardião (ideais para Pactos de Risco).
* **Modo História:** Módulo leve de diálogos em pixel art e missões conectando regiões, ruínas e arenas.
* **Eventos de Eclipse / Fenda:** Mudança temporária de céu/iluminação no mapa criando zonas de alto risco e alto drop.
* **World Boss, Raids, Trials, PvP & Torneios/Campeonatos:** Conteúdo cooperativo e competitivo de endgame alimentando o Perfil e os rankings sazonais.

---

## 10. Estratégia de Segurança de IP (Tema Anime no Roblox)

* Os personagens são **inspirados em arquétipos e estéticas de animes populares**, mas com **nomes adaptados, silhuetas próprias em pixel art e descrições originais**.
* **Regra Técnica:** 100% dos nomes, textos, ícones e IDs de spritesheets residem em `src/shared/Configs/Cards/`. Caso qualquer asset precise ser alterado por moderação do Roblox, basta editar 1 arquivo de configuração sem tocar em nenhuma linha de lógica do jogo.

---

## 11. Regras de Fechamento (os pingos nos is)

Nenhuma mecânica das seções 1 a 10 foi removida. Esta seção define o que elas deixavam em aberto e **vale em caso de dúvida**.

### 11.1 `SyncRate` e Árvore de Focus
* As faixas (50 / 70 / 85 / 95) e o que cada uma libera continuam iguais.
* Cada carta tem um **limite de Pontos de Focus menor que o custo da árvore inteira**. Sync alto abre mais opções, não todas ao mesmo tempo.
* O **Ápice exige o Ramo A ou o Ramo B**, não os dois. Na carta de exemplo (limite 9): `Raiz + A + B`, `Raiz + A + Ápice` ou `Raiz + B + Ápice`.
* Especializações exclusivas usam `ExclusiveGroup`: só uma ativa por vez. Redistribuir pontos é possível na fogueira.
* **Overdrive existe para toda carta:** sem o Ápice, a carta usa a versão básica da sua habilidade mais forte desbloqueada. O Ápice dá a versão exclusiva.

### 11.2 Combate
* Parry e Esquiva respondem na hora no aparelho do jogador. O dano, o AP e a recompensa são confirmados pelo servidor.
* **Parry no estilo *Expedition 33*:**
  * Cada golpe defendido com Parry dá `+1 AP`, **sem teto por turno**. O único limite é o máximo de 9 AP.
  * O tempo certo é **logo antes do impacto**. Padrão: 150 ms para o Parry e 220 ms para a Esquiva. Errou o Parry, tomou o dano cheio; errar a Esquiva causa 60% (13.1).
  * **Esquiva Perfeita:** esquivar dentro da janela do Parry mostra "PERFEITO". A cada 3, dá `+1 AP` (13.1). Serve para treinar o tempo antes de arriscar o Parry.
  * **Contra-Ataque Sincronizado** só sai se **todos** os golpes do combo forem respondidos com Parry ou Armadilha. Uma única Esquiva cancela o contra-ataque, mas o AP já ganho fica.
  * **Combos têm ritmo próprio:** pausas, golpes atrasados e fintas. O jogador aprende o inimigo, não um tempo fixo. Toda finta precisa ser legível na animação.
  * **Sem apertar sem parar:** apertar cedo demais trava a defesa por um instante (`WhiffRecoveryMs`).
  * **O aviso não entrega o tempo exato:** o flash e o som anunciam o golpe, e a animação mostra o impacto.
* **Golpe especial (roxo/dourado):** o Parry não funciona, a Esquiva funciona, e a Armadilha é a resposta forte. No *Pacto da Lâmina*, sem Esquiva, o Parry funciona no golpe especial, mas sem dar AP.
* **Tempo assistido:** opção com janelas maiores, disponível só na *Jornada*. *Alma Fraturada*, *Abismo*, PvP e ranking usam sempre o padrão.
* No PvP o Parry é igual, com tolerância de rede menor. Contas com precisão anormal ficam fora do ranking até análise.

### 11.3 Modos punitivos
* **Sair no meio da luta** conta como derrota em *Alma Fraturada* e *Abismo*. Há **uma queda de conexão perdoada a cada 24 h**. Se o servidor cair, ninguém é punido. Na *Jornada*, sair equivale a cair em combate.
* **Cofre Global:** depositar só na fogueira, fora de combate e de expedição. Carta depositada vinda de *Alma Fraturada* não volta para esse slot.
* Carta Estilhaçada não pode ser depositada, trocada nem fundida.
* O *Abismo* não recebe nada do Cofre nem de trade. Só sai a carta da **Provação de Graduação**, e a única entrada permitida é a **Herança** (11.8).

### 11.4 Roleta e moedas
| Moeda | Como se obtém | Uso |
| :--- | :--- | :--- |
| `Gold` | Jogando. Não é vendido; o passe **Ganhos 2x** acelera | Loja, forja e mercado. **Nunca paga roleta nem vira `SummonShards`** |
| `SummonShards` | **Só jogando.** Nenhum passe acelera | Roleta para todos os jogadores |
| `PremiumShards` | Robux | Roleta acelerada, só para quem pode por lei e pela política do Roblox |

* A roleta acelerada nasce **desligada** (`PaidSummonEnabled = false`). Antes de ligar: chances numéricas de todos os resultados visíveis antes da compra e bloqueio por `PolicyService`. Se a consulta falhar, o jogador é tratado como restrito.
* Jogador restrito **não vê** a opção paga e continua com a roleta grátis, com as mesmas cartas.
* VIP ou item pago que mexa em sorte conta como item aleatório pago e segue as mesmas regras.
* Carta de roleta paga leva `PaidOrigin = true`. Fusão com ela herda a marca. Ela só pode ser trocada se `IsPaidItemTradingAllowed` permitir para **os dois** jogadores.

### 11.5 Contador Global
* **Existentes** = criadas − destruídas (fusão, estilhaço definitivo e wipe). É o número da carta.
* **Já obtidas** = total histórico. Aparece no Codex.

### 11.6 Personagens
* Inspiração em arquétipo de anime continua sendo o tema. Cada carta passa por um teste: *sem ler o nome, alguém reconheceria um personagem específico?* Se sim, mude silhueta, cores ou marca registrada antes de publicar.
* Isolar nomes em `Configs/` facilita trocar, mas não substitui esse cuidado.

### 11.7 Wipe de jogador e perda de carta
| Modo | Carta cai em combate | Treinador cai |
| :--- | :--- | :--- |
| **Jornada** | Volta na fogueira | Perde parte do loot não guardado. **Nunca há wipe** |
| **Alma Fraturada** | 1ª queda: **Estilhaçada**, fora de uso até o ritual. Restaurada, fica **Rachada**. Se cair Rachada, vira **Pó de Eco** para sempre | Volta à fogueira e perde o loot não guardado |
| **Abismo** | Fica fora até a fogueira | Perde 1 das 3 Vidas de Alma. Ver **11.8** |

* Esta tabela corrige a seção 6.1: uma carta estilhaçada não luta, então não poderia "cair de novo". Quem corre risco definitivo é a carta **Rachada**. Vencer 10 lutas sem cair cura a rachadura.
* **O Wipe apaga:** nível, cartas, deck, armas, relíquias, materiais e Gold **daquele slot**.
* **O Wipe preserva:** Ecos, Cofre Global, compras, cosméticos, Codex, Perfil, amizades marcadas como permanentes e os outros slots.
* **Conversão em Ecos:** soma dos **Feitos** daquela vida (11.8), vezes o bônus dos Pactos.
* Antes de criar slot em modo punitivo, a tela mostra o que pode ser perdido e pede confirmação.

### 11.8 Morte e Wipe no Abismo (estrutura estilo *Deepwoken*)

| Vidas | Estado | O que acontece ao morrer |
| :--- | :--- | :--- |
| **3** | **Íntegro** | Volta à fogueira **Marcado**: barra de vida rachada, visível para todos |
| **2** | **Marcado** | É puxado para **O Esquecimento** |
| **1** | **No Esquecimento** | **Wipe.** O personagem acaba |

**Limpar a Marca:** subir de nível na superfície devolve a vida perdida. Não funciona dentro do Esquecimento.

**O Esquecimento:** região separada, escura e silenciosa, com inimigos fortes e loot exclusivo.
* A saída é a **Provação do Retorno**, luta contra a memória de um Boss, ajustada ao nível do jogador e a quantas vezes ele já caiu ali.
* Escapar devolve as **3 vidas** e leva à última fogueira.
* Dá para entrar por vontade própria atrás do loot. Mesmo assim, morrer lá é wipe.
* Sair do jogo não tira ninguém de lá: ao voltar, continua no mesmo lugar.

**O que cai ao morrer:** metade do loot **não guardado** fica no chão, e qualquer jogador do Abismo pode pegar. Cartas, armas e relíquias equipadas só se perdem no wipe. Guardar na fogueira faz parte da sobrevivência.

**Executar ou Poupar (PvP):** quem é derrotado fica caído, e o vencedor escolhe:
* **Executar:** conta como morte e segue a tabela, inclusive no Esquecimento. Dá mais bounty e deixa o vencedor **Procurado**.
* **Poupar:** a vítima se levanta sem perder vida. Dá honra e melhora a relação com algumas facções.
* **Proteções:** só entre jogadores do modo Abismo e fora de cidades. Nível abaixo de 10 não pode ser executado. O mesmo rival só pode executar você 1 vez a cada 24 h. Há 60 s de proteção ao chegar ao Esquecimento.

**A Última Fogueira (tela do wipe):** cena própria, com a fogueira apagando e a história daquela vida: tempo, bosses, amigos e quem o derrotou. Nela o jogador:
1. Recebe a **Nota** daquela vida, de `E` a `SS`, e os **Ecos**.
2. Escolhe **1 Herança**: uma arma ou relíquia que passa para o próximo personagem do Abismo. Carta não passa.
3. Gasta Ecos na Árvore de Legado e cria outro personagem.

**Feitos:** objetivos que só contam uma vez por vida (nível, Boss, amizade máxima, região descoberta, escapar do Esquecimento, vencer com Pacto). São eles que rendem Ecos, então morrer cedo de propósito quase não rende.

**Encerrar por escolha:** dá para terminar a vida na fogueira digitando o nome do personagem.

**Reviver por Robux não existe.** Vender a fuga da morte tiraria o peso do modo.

---

## 12. Sistemas de Expansão

Entram na ordem do roadmap. Nenhum é necessário para provar a luta.

### 12.1 Classes e elementos
* **Quais entram no lançamento:** ver 15.1.
* **Classes atuais (7)** + **Duelista** (cresce com Parries seguidos) e **Ceifador** (ganha força quando alguém cai). Depois: Berserker, Invocador, Amaldiçoador, Dominador e Mímico.
* **Ciclo:** Água > Fogo > Vento > Terra > Raio > Água. **Luz e Sombra** são fortes uma contra a outra. **Vazio** não tem vantagem nem fraqueza, mas apaga efeitos.
* Vantagem: `+25%` de dano e de Postura. Desvantagem: `-20%`. Carta evoluída pode ter 2 elementos.

### 12.2 Técnicas trocáveis
* Cada carta tem 1 técnica **exclusiva e fixa**, 2 **trocáveis** e 1 armadilha ou passiva.
* Elemento e classe definem o que ela pode aprender. A troca é feita na fogueira.
* Usar uma relíquia por algumas lutas ensina a passiva dela, que passa a poder ir em outras cartas, com limite de pontos.

### 12.3 Posição, correntes e combos
* **Frente** (mais dano, mais risco) ou **trás**, trocando por AP no turno do jogador. Não há movimento livre durante o Parry.
* **Corrente:** Bosses também armam cartas, e o jogador pode responder com a dele.
* **Combo de dupla:** pares definidos em `Configs/` liberam um ataque com cut-in.

### 12.4 Amizade com NPCs e facções
* 5 níveis, com missão, cena e recompensa: carta, técnica, relíquia ou acesso a elemento.
* Facções rivais fecham técnicas umas das outras **naquele slot**. Isso cria builds.
* Amizade dá **opções**, não poder obrigatório: toda recompensa tem equivalente de força por outro caminho.

### 12.5 Montarias e travessia
* Certas cartas viram montaria de terra, água ou voo e abrem áreas. O mapa inicial tem dash, pulo duplo, planar e escalar.

### 12.6 Duelo de Honra
**Nenhuma carta ou item muda de dono.** O que se arrisca é o direito de uso por um tempo.

1. **Escolha:** cada jogador põe de **1 a 3 cartas** (mínimo 1) e, se quiser, até **2 itens**.
2. **Prazo:** os dois escolhem juntos: 1 hora, 1 dia, 3 dias ou 7 dias.
3. **Aviso:** a tela mostra tudo que será bloqueado e por quanto tempo. Os dois confirmam. Qualquer mudança cancela as confirmações.
4. **Luta:** 5 minutos. No fim do tempo, vence quem tiver maior porcentagem de vida; no empate, maior Rank de Estilo; persistindo, ninguém perde nada.
5. **Quem perde:** o que escolheu fica **Silenciado** pelo prazo, em todos os modos. Continua sendo dele.
6. **Quem vence:** recebe um **clone temporário** do que o rival escolheu, pelo mesmo prazo, e **bounty**.
7. **Revanche:** abre na metade do prazo. Se quem perdeu vencer, o bloqueio e o clone acabam na hora e a carta ganha o selo **"Redimida"**. Se perder, o prazo não aumenta.

**Regras do clone:** mesmas técnicas e SyncRate, com nível limitado ao do dono do clone. Não pode ser trocado, vendido, fundido, evoluído, depositado nem usado em outro duelo. Não entra no Contador Global. Some no fim do prazo.

**Bounty:** vencer dá Marcas de Caça e aumenta a recompensa pela sua cabeça; quem derrubar você fica com ela. O valor depende do nível do rival e da sequência de vitórias, **nunca** do que foi posto no duelo.

**Travas:**
* Sempre opcional, sem taxa de entrada e sem aposta de plateia.
* O jogador precisa continuar com um deck utilizável e com pelo menos 1 arma.
* Ficam fora: carta de roleta paga, cartas de história, Carta do Campeão, cartas numeradas e slots do Abismo.
* Sair da luta é derrota. Queda do servidor anula o duelo.
* Mesmo rival: 1 duelo com recompensa por semana, fora a revanche. Rival muito mais fraco não dá bounty.
* **Antes de lançar:** confirmar com o suporte do Roblox que o formato não se enquadra em aposta. Se não for aceito, remove-se o clone e o bloqueio, e ficam bounty e revanche.

### 12.7 Mercado, cartas numeradas e torneio
* **Mercado** em Gold, com leilão, histórico de preço e taxa que retira moeda do jogo. Vender por dinheiro real fora do Roblox é proibido.
* **Cartas numeradas** (ex: `#07/100`) só em eventos, com visual único e **mesma força** da versão comum.
* **Torneio mundial** por temporada, com entrada grátis. A **Carta do Campeão** é única e passa ao próximo campeão; o anterior fica com uma réplica assinada.

### 12.8 Mundo vivo, história e cutscenes
* NPCs com rotina, criaturas que caçam e dormem, clima e vilas que mudam com a história.
* Cutscenes feitas no próprio jogo, poucas e puláveis: abertura, bosses e viradas.
* A fogueira do menu muda com o progresso, e NPCs amigos aparecem sentados nela.
* **Lore em aprovação pelo dono:** o mundo está sendo esquecido, e as cartas são Ecos de quem foi esquecido.

### 12.9 Contratos: o centro do RPG
Cada contrato é uma história curta e completa, em 4 passos:
1. **Investigar:** pistas no cenário, testemunhas e rastros.
2. **Preparar:** o Bestiário revela fraqueza e ritmo dos golpes conforme o que foi descoberto. Deck, elemento e comida certos fazem diferença.
3. **Caçar:** luta ou conversa.
4. **Decidir:** derrotar, capturar ou libertar. Cada opção tem recompensa e custo diferentes, e o jogo não diz qual é a certa.

* Parte das consequências aparece **mais tarde**, em outro lugar ou outra missão.
* Nada de "mate 10". Lançar com **3 contratos muito bons**.
* Nomes, criaturas e personagens são sempre originais.

### 12.10 Toques de RPG de mesa
* **Teste de d20 + atributo**, 1 ou 2 vezes por contrato, fora do combate: convencer, perceber, forçar. O dado é rolado no servidor e mostrado na tela.
* **Falhar abre outro caminho**, nunca trava a missão. 1 e 20 naturais têm cenas próprias.
* **Passado do personagem**, escolhido na criação: muda falas, pistas e soluções.
* **Narrador:** comenta em texto escolhas e feitos do jogador.
* Não existe nova rolagem nem bônus de dado por Robux.

### 12.11 Ambientação
**Sensação:** o mundo continua vivendo quando o jogador não está olhando. Ritmo calmo na exploração, para a luta e o silêncio terem peso.

* **Rotina:** cada NPC tem casa, trabalho e horário. Ele lembra se foi ajudado, ignorado ou atacado e muda o cumprimento.
* **Natureza:** animais caçam, fogem, bebem água e dormem. Pássaros levantam voo quando alguém passa correndo.
* **Clima com antecipação:** o vento muda e o céu escurece antes da chuva. Poças, neblina de manhã, poeira ao galope.
* **Rastros:** pegadas na neve e na lama, que também servem de pista nos contratos.
* **Encontros na estrada:** curtos e opcionais: carroça quebrada, desconhecido na fogueira, briga entre facções. Não se repetem para o mesmo jogador até a lista acabar.
* **Vínculo com a montaria:** nome, cuidado e confiança. Mais vínculo libera manobras.
* **Acampamento:** NPCs amigos conversam entre si, cantam e reagem ao último feito do jogador.
* **Som antes de música:** vento, insetos, madeira rangendo. A trilha entra em momentos marcados, não o tempo todo.
* **Interface discreta:** na exploração, o HUD some quando não é necessário.

**Sem exagerar no realismo:** nada de barra de fome obrigatória, animação lenta para cada item ou viagem longa sem opção. Ritual é escolha do jogador.

**Para rodar no celular:** uma região **pequena e densa**, em vez de mapa enorme vazio. Só quem está perto do jogador é simulado de verdade; longe, o servidor calcula apenas onde cada NPC deveria estar naquele horário. Efeitos de clima são locais e têm versão reduzida.

### 12.12 Como o PvP começa
| Tipo | Regra | Onde |
| :--- | :--- | :--- |
| **Desafio** | A pessoa pode recusar | Qualquer lugar |
| **Fila** | Rival de nível parecido, em qualquer servidor | Menu ou arena |
| **Emboscada** | Começa sem pedir | Zona Vermelha e Abismo |
| **Invasão** | Jogador puxado aleatoriamente por uma fenda | Zona Vermelha, Abismo ou com o **Pacto da Fenda** ligado |
| **Caçada** | Posição aproximada do **Procurado** revelada de tempos em tempos | Onde ele estiver com o PvP ligado (15.3) |

* **Nunca** puxa quem está em cidade, conversa, cutscene, contrato, tutorial ou modo Jornada sem o Pacto.
* Mundo e entrada da Zona Vermelha avisam o risco e pedem confirmação na primeira vez.
* A arena se forma no local, e outros jogadores assistem sem interferir. Turno de até 15 segundos.
* No PvP o atacante escolhe o **ritmo** do golpe (normal, atrasado ou com finta), dentro de limites do servidor.
* Depois de uma invasão, há 10 minutos de proteção.

---

## 13. Ajustes da Simulação de Papel

Vêm de `docs/06_SIMULACAO.md`. Em conflito com seções anteriores, vale esta.

### 13.1 Combate
* **Derrota:** o Treinador chegou a 0 de vida. Se a carta de Vanguarda cai, outra do deck entra sem gastar o turno.
* **Esquiva protege, Parry acelera.** Errar a Esquiva causa só 60% do dano; errar o Parry causa 100%. A Esquiva Perfeita tira um pouco de Postura, e a cada 3 dá `+1 AP`.
* **`+1 AP` no começo de cada turno**, para ninguém ficar sem ação.
* **Mira Livre:** até 3 tiros por turno, cada um com 70% da força do anterior.
* **Contra-Ataque** cresce com o número de golpes aparados no combo.
* **Mobs comuns** são lutas de cerca de 1 minuto. Atacar primeiro no mapa dá `+2 AP`. Inimigo muito mais fraco foge ou é vencido na hora.
* **Celular, turno do jogador:** 4 botões: Atacar, Cartas, Mirar e Tática (trocar, posição, armadilha, domínio). **Turno inimigo:** Parry, Esquiva e, se houver, Armadilha.

### 13.2 SyncRate
* **Chances:** 50–69: 55% · 70–84: 30% · 85–94: 12% · 95–99: 2,7% · 100: 0,3%. Um sorteio igual para todos os valores daria Ápice em 1 de cada 8 cartas.
* **Ressonância:** o Sync de nascença não muda, mas a carta ganha até `+10` por afinidade (usar em luta) e até `+10` fundindo cópias da mesma espécie.
* A **carta inicial nasce com 75**. Quem ficar com ela pode chegar a 95 e abrir o Ápice.
* **100 só de nascença**, com a assinatura dourada. O máximo por Ressonância é 99.

### 13.3 Abismo
* A Marca também sai com um **Ritual de Limpeza** na fogueira, feito com materiais raros. Sem isso, quem está no nível máximo nunca limparia.

### 13.4 Ordem de descoberta
O jogador conhece um sistema por vez. O menu só mostra o que já foi liberado.

| Quando | Libera |
| :--- | :--- |
| 0–7 min | Primeira luta em até 90 s, primeiro Contra-Ataque e **primeira captura** |
| 7–20 min | Esquiva Perfeita, segunda carta, gancho da história |
| 20–60 min | Deck de 6, fogueira, elementos |
| 1–3 h | Árvore de Focus, amizade, primeiro contrato |
| 3–6 h | Técnicas trocáveis, relíquias, Pactos (e a roleta grátis, quando o update dela sair) |
| 6–10 h | Alma Fraturada, montaria, PvP por desafio |
| 10 h ou mais | Abismo, Zona Vermelha, trade, Duelo de Honra |

* **Moedas:** no começo só Gold. `SummonShards` aparece com a roleta, Ecos com o primeiro Pacto e Marcas de Caça com o PvP. O Pó de Eco vira material comum, não moeda.

---

## 14. Loja: como o jogo ganha dinheiro

**Princípio:** o pago **acelera e enfeita o PvE**. Não vence PvP, não compra prestígio e não foge da morte.

### 14.1 O que vende no lançamento
| Produto | O que faz | Quem pode comprar |
| :--- | :--- | :--- |
| **Saque 2x** (passe) | Dobra a **chance** de drop raro no PvE | Só quem o Roblox libera para item aleatório pago |
| **Ganhos 2x** (passe) | Dobra XP e Gold de recompensas **fixas** | Todos |
| **Mochila+** (passe) | Mais decks salvos e mais espaço de inventário e Cofre | Todos |
| **VIP** (passe) | Visual: capa, moldura, cor do nome, emotes e fogueira própria | Todos |
| **Cosméticos** | Roupas, auras e montarias visuais, vistos antes de comprar | Todos |
| **Servidor privado** | Jogar só com amigos | Todos |

Depois do lançamento: **passe de temporada** só visual, com prêmios em ordem fixa e conhecida, sem sorteio.

### 14.2 Passe Saque 2x
* **Vale em:** mobs, Bosses e contratos, na *Jornada* e na *Alma Fraturada*.
* **Dobra a chance de:** cartas, armas, relíquias e materiais raros. Uma chance de 5% vira 10%. Nenhuma passa de 50% por causa do passe.
* **Não mexe em:** PvP, Deck de Saque, SyncRate, Shiny, captura, roleta, cartas numeradas e *Abismo*.
* **Caminho grátis para todos:** o **Banquete do Caçador**, feito na fogueira com ingredientes do mapa, dá o mesmo 2x por 1 hora, uma vez por dia. Não soma com o passe.
* **Teto:** passe, Pactos, modo e Rank de Estilo juntos não passam de 3x.

**Regras obrigatórias** (o Roblox trata passe de sorte como item aleatório pago):
1. O jogador restrito por `ArePaidRandomItemsRestricted` **não vê** o passe e usa o Banquete. No Brasil, isso inclui menores de 18. Erro na consulta conta como restrito. A checagem vale na compra e no uso.
2. Todo inimigo com drop raro mostra a **tabela de chances**. Com o 2x ativo, ela mostra os números já dobrados.
3. A página do passe explica, antes da compra, o que dobra, o que não dobra e onde não vale.
4. O item que só caiu por causa do passe leva `PaidOrigin = true` e segue a regra de troca de 11.4. Como saber: com chance `p`, sorteio menor que `p` é drop normal; entre `p` e `2p` é drop do passe.

### 14.3 Passe Ganhos 2x
* Dobra só valor **fixo e conhecido**: XP do Treinador, XP das cartas e Gold de luta e contrato. Nada sorteado.
* Não vale no *Abismo* nem em recompensa de PvP. Não acelera `SummonShards`, Ecos, afinidade nem Marcas de Caça.
* **Antes de lançar:** confirmar com o Roblox que dobrar recompensa fixa não conta como item aleatório pago, porque a lista deles cita "drops de recurso melhorados".

### 14.4 O que nunca se vende
Reviver ou proteção contra wipe, Ecos, selos, Marcas de Caça, SyncRate, nova rolagem de d20, bônus em PvP e chance no Deck de Saque.

---

## 15. Fechamento da Análise

Regras que faltavam ou se contradiziam. Motivos em `docs/08_ANALISE.md`.

### 15.1 Conteúdo do lançamento [INICIAL]
| Item | Quantidade |
| :--- | :--- |
| Cartas | **20**: 5 elementos × 4 cartas |
| Elementos | Fogo, Água, Raio, Vento e Terra (o ciclo completo) |
| Classes | Tanque, Duelista, Mago, Suporte e Armadilheiro (4 cartas de cada) |
| Bosses | 3, com ritmos bem diferentes |
| Região | 1, pequena e densa, com 1 vila |
| Contratos | 3 |
| NPCs com amizade | 3 |

* **Luz, Sombra, Vazio** e as outras classes chegam em updates. Elemento novo é motivo forte para voltar.
* **Inimigo e carta usam a mesma animação:** a criatura do mapa é a carta que se captura. Isso corta boa parte da arte.
* Deck: no máximo **1 cópia de cada espécie**. Sinergia conta espécies diferentes.

### 15.2 Mundo compartilhado
* Os três modos dividem o **mesmo mundo e os mesmos servidores**. Loot no chão e Executar só funcionam entre jogadores do *Abismo*, e o *Abismo* não troca com ninguém.
* **Zona Vermelha:** região de borda com materiais melhores. Entrar é aceitar PvP. Quem cai perde metade dos **materiais** recolhidos ali e não guardados; na *Jornada* e na *Alma Fraturada*, o vencedor recebe esses materiais. Carta capturada vai direto para a coleção e nunca cai.
* **Servidor privado:** PvE normal. PvP vale só como treino: sem Marcas, bounty nem Deck de Saque.

### 15.3 PvP justo
* **Fila, Desafio e Duelo de Honra:** nível do Treinador e das cartas é igualado, e bônus da Árvore de Legado ficam desligados. Contam build, SyncRate e habilidade.
* **Emboscada e Invasão:** sem igualar, mas só entre jogadores com até 5 níveis de diferença.
* Poções não funcionam no PvP.
* **Bounty é por personagem** e só cresce com o PvP ligado (Zona Vermelha, *Abismo* ou Pacto da Fenda). Com o PvP desligado, congela e o Procurado não aparece no mapa.

**Cada luta dá um tipo de prêmio, nunca somados:**
| Luta | Perde | Ganha |
| :--- | :--- | :--- |
| **Desafio e Fila** | Nada | Marcas de Caça e chance no Deck de Saque |
| **Zona Vermelha, Emboscada e Invasão** | Materiais não guardados | Marcas, bounty e materiais |
| **Duelo de Honra** | Uso das cartas por um tempo | Clone temporário, Marcas e bounty |
| **Abismo** | Vida de Alma | Bounty, honra ou infâmia |

### 15.4 Deck de Saque
* **Opcional.** O jogador liga e escolhe de 1 a 6 cartas. Só vale se os dois ligaram.
* Quem vence tem **10%** de chance de ganhar uma **cópia** de uma carta do Deck de Saque do rival. **Ninguém perde carta.**
* Só saem cópias de raridade **igual ou menor** que a melhor carta do Deck de Saque do vencedor. Quem põe carta boa disputa carta boa.
* Cada vitória sem saque soma `+5%`. Zera quando sai.
* A cópia nasce com SyncRate sorteado e não pode ser trocada nem vendida. Entra no Contador Global.
* Limites: 1 por dia e 1 por rival por semana. Ficam fora cartas numeradas, Carta do Campeão e cartas com `PaidOrigin`.
* **Nenhum passe altera essa chance.**

### 15.5 Cura
* **Frasco da Fogueira:** 2 cargas, recarregadas na fogueira. Usar não encerra o turno, 1 por turno. Cartas de Suporte também curam. O *Pacto da Escassez* bloqueia os dois.

### 15.6 Motivo para voltar amanhã
* **Memória do Dia:** um Boss conhecido com ritmo e regra diferentes, igual para todos os jogadores, com prêmio fixo na primeira vitória e placar do dia.
* Sem punição para quem falta: nada de sequência que zera.
