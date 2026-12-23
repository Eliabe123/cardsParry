# cardsParry (Project EchoDeck)

RPG de cartas HD-2D no Roblox: mundo vivo, captura, deck de 6 e luta por turnos com Parry, sozinho ou com até 3 amigos.

## Começar
Uma coisa só, uma vez só. **Você não manda nada para o Claude nem para o Codex:** o programa chama os dois.

1. Abra o **`INICIAR.bat`** (no Mac: `sh iniciar.sh`). Precisa ter o Roblox Studio instalado.
2. Faça o que a janela pedir, na ordem: aceitar instalar, entrar no Claude, entrar no ChatGPT e 3 cliques no Studio. Use suas contas **pessoais**.
3. Apareceu **"Pode sair"**? Pode sair.

Deixe o PC na tomada, com a tampa aberta, a janela e o Studio abertos, e o Windows Update pausado por 1 semana.

**Seu jogo continua no Roblox Studio.** Esta pasta guarda só o código. As IAs escrevem aqui e o Rojo leva para o Studio na hora. O Claude começa, o Codex entra quando o limite do Claude acaba, e os dois param em 90% da semana.

| Quero... | Fazer |
| :--- | :--- |
| Espiar | Abrir `entrega/ANDAMENTO.md` |
| Parar | Criar um arquivo chamado `PARAR` na pasta. Ele termina o turno e fecha |
| Continuar, ou o PC reiniciou | Abrir o `INICIAR` de novo. Segue de onde parou |
| Jogar | No Studio, aperte **Play**. **Ctrl+S** salva no Roblox |
| Ver o que elas inventaram | "Fora do plano", em `entrega/RESULTADO.md` |
| Próxima semana | Jogar, escrever o que achou e abrir o `INICIAR` depois que o limite renovar |
| Pedir correção | Escrever em `CORRECOES.md` e abrir o `INICIAR` de novo |

**Seu dinheiro:** o piloto usa só o limite dos planos. Ele tira chaves de API do caminho e desliga a IA que for começar a gastar crédito pago. Mesmo assim, deixe os créditos extras desligados na conta.

## Onde está cada coisa
```text
AGENTS.md             Regras das duas IAs (CLAUDE.md só aponta para ele)
docs/
  MAPA.md             O que ler para cada tarefa
  jogo/               O que é o jogo, em 10 arquivos por assunto
  tecnico/            Plantas, arquitetura, arte e simulação
  ia/                 Método, técnicas, modelos, tokens e prompts prontos
  trabalho/           Visão 360, roadmap, revezamento, bastão e lições
  decisoes/           Por que cada escolha foi feita
  arquivo/            Versões antigas, só histórico
.agents/skills/       Skills do projeto (cópia em .claude/skills/)
scripts/              Piloto, prova, ritmo da semana, casos de ouro e simulações
entrega/              O jogo pronto para abrir e o relatório final
CORRECOES.md          Seus pedidos de mudança
src/                  Código do jogo
  shared/             Types, Events, Logic, Configs
  server/             Core e Plugins
  client/             Controllers e UI
tests/                Testes da lógica pura e casos de ouro
```

## Modo manual
Só se você quiser conduzir as IAs em vez de usar o piloto.

### 1. Instalar as ferramentas de Roblox no seu PC
1. Instale o **Roblox Studio** e o **Git**.
2. Instale o **Rokit** (gerenciador moderno de ferramentas Roblox):
   * Windows (PowerShell): `irm https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | iex`
   * macOS / Linux: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | sh`
3. Dentro desta pasta descompactada, rode:
   ```bash
   rokit install
   ```
   Isso instala automaticamente **Rojo**, **Wally**, **Selene** e **StyLua** nas versões do `rokit.toml`. Depois rode:
   ```bash
   wally install   # baixa Signal, Trove e Promise para Packages/
   stylua src tests   # deixa a formatação igual à do CI
   ```
   Repita `wally install` sempre que clonar o projeto ou mudar o `wally.toml`.
4. Instale o plugin do **Rojo** dentro do Roblox Studio (via Creator Store ou rodando `rojo plugin install`).

### 2. Criar o repositório no GitHub
```bash
git init
git branch -M main
git add .
git commit -m "chore: estrutura inicial do projeto HD-2D, regras do jogo, arquitetura e tipos"
git remote add origin https://github.com/SEU-USUARIO/SEU-REPOSITORIO.git
git push -u origin main

# As IAs trabalham na dev; a main só recebe o que você jogou e aprovou
git switch -c dev
git push -u origin dev
```

### 3. Sincronizar com o Roblox Studio
1. No terminal dentro da pasta do projeto, rode:
   ```bash
   rojo serve
   ```
2. Abra um projeto vazio no Roblox Studio, clique no plugin **Rojo** → **Connect**.
3. A partir de agora, tudo o que as IAs programarem em `src/` aparece automaticamente dentro do Roblox Studio em tempo real!

### 4. Colocar as IAs para trabalhar
1. Abra o Claude Code ou o Codex pelo terminal, **dentro da pasta do projeto**, e aceite confiar nela.
2. Cole o prompt que está no fim de `docs/trabalho/REVEZAMENTO.md`.
3. No Windows, se `python3` não funcionar, use `python`, inclusive em `.claude/settings.json`.

No GitHub, proteja a `main` (Settings → Branches) exigindo Pull Request e CI verde.

### 5. Ligar a IA ao Roblox Studio (opcional)
Use o plugin oficial, `Roblox/roblox-studio-agent-plugin`:
* **No Studio:** configurações do Assistant → ligar "Enable Studio as MCP server".
* **Claude Code:** `/plugin`, procurar "Roblox Studio" e instalar.
* **Codex:** `codex plugin marketplace add Roblox/roblox-studio-agent-plugin`, depois `/plugins`.

Ele altera o place aberto, e nem tudo dá para desfazer. Salve uma versão antes e use só no place de teste. **O código continua vindo do Rojo:** com o Studio, a IA testa e olha, mas não edita script.
