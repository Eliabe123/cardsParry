# G4, segunda metade: o que a pessoa vê e ouve nos dez passos

Leia nesta ordem, inteiros, antes da primeira linha de código:
1. `C:/cardsParry/docs/trabalho/graca/BRIEFING.md` (como se trabalha, regras, peças prontas, bancada).
2. `C:/cardsParry/docs/trabalho/graca/G4-PASSOS.md` (o desenho dos dez passos: experiência, falas, números).
3. `C:/cardsParry/docs/trabalho/g4/REGRAS.json`, campos `protocolo` e `desvios` (o que o servidor manda e aceita). **O servidor está pronto e testado: não mude regra.**
4. Este arquivo: de quem é cada coisa.

Os dados e textos dos passos estão em `ReplicatedStorage/Shared/Configs/Steps.luau`; as contas, em `Shared/Logic/StepRules.luau`.

## O recado que manda em tudo
O dono jogou e disse: *"tá bem xoxo... vazio... sem objetivo e graça"*. Estes dez passos existem para isso acabar. Cada passo é um **verbo diferente** e tem de dar vontade de ver o próximo.
Em cada momento pergunte: **o que a pessoa quer agora, e o que a surpreende?** Um passo que é só "ande até o ponto e apareça um texto" está errado, mesmo sem defeito.
Três camadas em tudo o que reage: antecipação (algo se prepara), ação (forte e curta), resposta (o mundo muda e **fica** mudado).

## Quatro construtores ao mesmo tempo, cada um na sua cópia
| Quem | Cópia | É dono de |
|---|---|---|
| **Regras** | `C:/cardsParry/.obra/g4_regra2` | tudo em `ServerScriptService/Server` (menos `Map/*`), `Configs/Steps`, `Configs/Road`, `Configs/Wanted`, `Logic/StepRules`, `Logic/PlayerSchema`, `C:/cardsParry/ferramentas/simula`, `bancada/G4_passos.luau` |
| **Tela** | `C:/cardsParry/.obra/g4_tela` | NOVO `Controllers/StepView.luau`, `Controllers/WorldHud.luau`, `Lib/Icons.luau`, NOVO `bancada/G4_passos_tela.luau` |
| **Luta** | `C:/cardsParry/.obra/g4_luta` | `Lib/TwistActs.luau`, `Lib/TwistView.luau`, `Controllers/CombatController.luau`, `Lib/ResultPanel.luau`, NOVO `bancada/G4_lutas_tela.luau` |
| **Mundo** | `C:/cardsParry/.obra/g4_mundo` | NOVO `Controllers/StepWorld.luau`, NOVO `Lib/StepArt.luau`, `Controllers/PavioController.luau`, `Configs/Pavio.luau`, `Controllers/Ambience.luau`, `Server/Map/*`, NOVO `bancada/G4_mundo.luau` |

Precisa de algo no arquivo de outro? Faça o seu lado funcionar sem ele e escreva o pedido no relatório, com a linha exata.
As quatro cópias saíram da mesma base e serão juntadas por programa, trecho a trecho: em arquivo que já existe, **mude o mínimo de linhas** e não arrume o que não é seu.

## Quem mostra o quê (para nada aparecer duas vezes nem faltar)
Os dois controladores novos escutam a mesma mensagem `Step` (`Net.on` aceita mais de um ouvinte).

| Momento | **Mundo** (3D, balões, som do lugar) | **Tela** (2D) |
|---|---|---|
| Passo novo (`start` com `fresh`) | a cena no lugar: o Pavio dispara, Dona Cida grita, o papel balança | faixa curta com o nome do passo e o porquê (o `banner` do WorldHud serve de modelo) |
| Durante | a chaminha do passo em cima do lugar (vista a 120 passos), o Pavio na frente, as peças | painel do objetivo: título, partes feitas em **desenho** (não só número), porquê |
| Falas de `Steps.say` | **todas**, em balão de quem fala (Pavio, Dona Cida, Nilo, o vento) | nenhuma |
| `fuga` | tochas, corrida do Pavio, câmera do Forjão (marca `Cinema`) | só o painel |
| `mapa` | papéis, voo do papel | o mapinha que se completa (2,5 s por pedaço) |
| `pedras`, `melodia` | pedras, sinais, luz, notas, raízes | "Olhe" / "Sua vez", rodada, quantas faltam |
| `corrida` | argolas, setas no chão, vento | contagem de largada, relógio, argolas 0/3 |
| `vento` | rajada, chapéu contornado no ar | a pergunta, as três respostas, o dado |
| `ninho`, `bau`, `socorro`, `arvore` | quem e o que está no lugar, antes e depois da luta | painel |
| Fim (`done`) | o lugar muda para sempre (tocha acesa, catavento girando, raiz aberta, baú aberto) | cartão do prêmio: XP, ouro, Selos, a nota devolvida. Espera `Cinema` acabar |
| Lembrança (`gift`) | nada | nada: a janela de sempre já abre |
| Avisar o servidor que há tela aberta (`StepAct` `wait`) | nada | **Tela** manda, para `Dialog`, `MenuOpen`, `Cinema`, `Telling` |

**Luta** cuida de tudo o que acontece dentro da arena nas regras `cha`, `fila` e `pressa` (e de tirar o "Sem Selo" onde o Selo vale).

## O que não pode acontecer
* Nada aparece por cima de luta, conversa, cena ou menu; o que estava na tela sai sozinho e limpa tudo ao trocar de aventura, sair de perto ou acabar.
* Entrar no jogo no meio de um passo (`start` com `fresh = false`), voltar de uma luta, trocar de aventura e chave `Steps` desligada: tudo certo e sem sobra. O que fica para sempre vem do save (`slot.steps`), não de mensagem.
* Som existe só o que já está em `Lib/Sfx`: combine e mude o tom. As cinco notas são uma escala agradável, sempre a mesma para a mesma pedra e o mesmo catavento.
* No máximo 40 peças por passo. Conferir distância a cada 0,25 s ou mais. Nada em laço por quadro longe da pessoa.
* `Sense.less()` ("Menos efeitos") e `Data.settings().reducedFlash` valem em tudo.
* Celular: 666×374 tem de caber sem cobrir botões de andar (canto de baixo, dos dois lados) nem o painel do objetivo.

## Provas
**Uma prova por vez no PC inteiro** (o PC tem pouca memória e o dono pode estar jogando): use sempre
`bash /c/cardsParry/ferramentas/prova.sh C:/cardsParry/.obra/<sua cópia> <teste>`
Ela espera a vez e a memória, roda em prioridade baixa e guarda a saída inteira em `bancada/_saida_<teste>.txt`. Nunca rode `lune` direto, nem `bancada_toda.sh`, nem duas provas ao mesmo tempo. Se ela disser que não havia memória, espere e tente de novo; se não der, escreva no relatório que **não rodou**.
Conferir código: `bash /c/cardsParry/ferramentas/confere.sh C:/cardsParry/.obra/<sua cópia>` (0 erros; `<<< SELENE NAO TERMINOU` significa que não conferiu).
Na sua prova: cada passo que você desenha, do começo ao fim, em 666×374 e 1334×750, pt e en; nada por cima de nada; nada sobrando depois do fim, da troca de aventura e da luta.
Rode também as vizinhas do que você mudou e conserte o que for seu.

## Relatório
Preencha o formato pedido, curto e exato. **Nunca escreva que passou o que não rodou.** O que só dá para saber olhando no Studio, liste em `falta`.
