# Regras das IAs

RPG de cartas HD-2D no Roblox, em Luau. Claude Code e Codex têm o **mesmo papel** e trabalham em revezamento: `docs/trabalho/REVEZAMENTO.md`.

**Pedido começa com "Modo PILOTO"?** Ler `docs/ia/autonomia.md` primeiro. Lá está o que muda: não perguntar, não usar `git` para salvar, liberdade para criar e registrar decisões.

## Antes de tudo
1. Ler `docs/trabalho/HANDOFF.md`.
2. Usar `docs/MAPA.md` para ler só o que a tarefa pede.
3. Conferir os tipos em `src/shared/Types/` e os eventos em `src/shared/Events/`. Nunca duplicar.

## Como trabalhar
Método completo em `docs/ia/metodo.md`. O essencial:
* **Regra vem de `docs/jogo/`.** Não achou a frase? Pergunte. Não invente.
* **O caso certo vem antes do código.** Casos de ouro em `tests/casos/`. Modelo de código: `src/shared/Logic/DefenseJudge.luau`.
* **Pronto é `python3 scripts/verificar.py` sem `FALHOU`**, com a linha `PROVA:` no `HANDOFF.md`. Diga também o que não rodou.
* Etiquete o que afirma: `[TESTADO]`, `[LI]` ou `[SUPOSIÇÃO]`.
* Faça só o que a planta pede. Ideia extra vai para `docs/trabalho/MELHORIAS.md`.
* 3 tentativas falhas: pare e use a skill `depurar`.
* Leia pouco: procure antes de abrir, e abra só o trecho.

## Falar com o dono
Em português simples, sem jargão. Um comando por vez quando ele precisar executar algo. Dizer o que foi testado e o que não foi. Nunca dizer que ficou divertido ou bonito: isso é com ele.

## Regras fixas
* `--!strict` na primeira linha. Sem `any` para calar erro.
* **O servidor decide** dano, drop, SyncRate, preço, troca e compra. O cliente pede e mostra.
* Todo Remote passa pelo `NetworkRouter`, com tipo, faixa e limite de chamadas.
* Parry: o cliente envia só o horário do toque. O servidor calcula o resultado.
* `AccountData` nunca é apagado por wipe.
* Toda carta, arma e relíquia nasce com `UUID`.
* `Core/` nunca importa `Plugins/`. **Evento avisa, modificador calcula.**
* Regra de jogo fica em `src/shared/Logic/`, sem API do Roblox, com teste.
* Número só em `src/shared/Configs/BalanceConfig.luau`. Nome, texto e id de carta só em `src/shared/Configs/`.
* Sorte paga só pelo `ComplianceService`.
* Conexões limpas com `Trove`. Nada de `print` esquecido.
* Nenhuma chave, senha ou dado pessoal no repositório.
* Nunca copiar código sem licença compatível.

## O que precisa de aprovação do dono
Mudar `docs/jogo/`, regras fixas, CI ou scripts; instalar pacote ou skill; apagar dados; publicar; gastar dinheiro. Proponha em `docs/decisoes/` e avise na `CONVERSA.md`.

## Antes de cada commit
`stylua src tests` · `python3 scripts/verificar.py` · `HANDOFF.md` atualizado · `python3 scripts/sessao.py passo [Issue]`

## Skills do projeto
| Skill | Quando |
| :--- | :--- |
| `planta-da-issue` | Antes de programar qualquer Issue |
| `arquitetura-roblox` | Criar ou mover módulo, save, rede |
| `analise-de-mecanica` | Ideia nova ou regra que não fecha |
| `balanceamento` | Mexer em número |
| `arte-e-som` | Sprite, efeito, interface, áudio |
| `depurar` | Algo não funciona ou não bate |
| `prova-final` | Antes de dizer que está pronto |
| `revisao-de-codigo` | Pedido `REVISAR`, save, compra ou troca |
| `playtest` | Preparar teste com pessoas |

Modelo e esforço de cada Issue: `docs/ia/modelos-e-tokens.md`. Prompts prontos: `docs/ia/prompts.md`.

Editar em `.agents/skills/` e rodar `python3 scripts/conferir.py --copiar`.
