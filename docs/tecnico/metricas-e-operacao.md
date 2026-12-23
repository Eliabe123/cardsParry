# Métricas e Operação

## Funil: onde as pessoas desistem
Cada evento é contado uma vez por jogador. Se entre dois passos some mais gente que a meta, o problema está ali.

| # | Evento | Meta de quem chega `[INICIAL]` | Se cair aqui, olhar |
| :--- | :--- | :--- | :--- |
| 1 | Entrou | 100% | Ícone promete outra coisa |
| 2 | Primeira defesa certa | 85% | Tutorial, janela do Parry |
| 3 | Primeira captura | 75% | Ritmo dos 5 minutos iniciais |
| 4 | Abriu o mundo | 70% | Criação de personagem longa |
| 5 | Primeiro contrato terminado | 45% | Jogador perdido |
| 6 | Primeiro Boss vencido | 25% | Dificuldade |
| 7 | Voltou no dia seguinte | 15% | Motivo para voltar |
| 8 | Jogou com amigo | 20% | Botão Chamar escondido |

**Também contar:** Parry tentado e certo por Boss, tempo de luta, Gold que entra e sai por hora, erro por tela, quadros por segundo por aparelho, uso de cada Talento.

* Um evento só existe se alguém for **decidir algo** com ele.
* Usar o serviço de análise do próprio Roblox. Nada de enviar dado de jogador para fora.
* Por que co-op importa na divulgação: jogar de propósito com amigos é um dos sinais da recomendação do Roblox (https://create.roblox.com/docs/discovery-faq, consulta em 2026-12-22).

## Chaves de desligar
Cada mecânica de `Plugins/` tem uma chave que muda **sem publicar versão nova**. Se algo quebrar, desliga só aquilo.

| Chave | Desligada, o jogador vê |
| :--- | :--- |
| Loja e cada passe | O item some |
| Co-op | Joga sozinho |
| Captura, fusão, códigos, indicação | "Em manutenção" no lugar do botão |
| Memória do Dia | O placar fica só para leitura |

Save e luta não têm chave: se quebrarem, volta a versão anterior.

## Publicar uma versão
1. `verificar.py` sem `FALHOU` e sem `NÃO RODOU`.
2. Publicar na experiência de **teste**. O dono joga o roteiro de 5 minutos.
3. Perfil antigo entra e continua igual.
4. Publicar na principal em horário calmo, **nunca sexta à noite**.
5. Olhar erros e funil por 30 minutos. Piorou: voltar a versão e só depois investigar.

## Deu problema
| Gravidade | Exemplo | O que fazer |
| :--- | :--- | :--- |
| **1** | Some save, item duplicado, compra não entregue | Desligar a chave ou voltar a versão **antes** de entender. Avisar os jogadores |
| **2** | Boss trava, tela não abre | Desligar a mecânica. Corrigir no mesmo dia |
| **3** | Texto errado, efeito feio | Entra em `docs/trabalho/MELHORIAS.md` |

Depois de um caso 1 ou 2: causa em uma frase, teste que teria pego e linha em `docs/trabalho/LICOES.md`.

**Devolver o que se perdeu:** o `DataStore` guarda versões anteriores por um tempo. Saber restaurar **um** perfil de teste antes do lançamento, não no dia do problema.

## Divulgação
| Fase | O que fazer |
| :--- | :--- |
| Depois do Portão | Gravar 10 s do Contra-Ataque. Se ninguém reagir ao vídeo, o problema é o efeito, não a divulgação |
| Durante a 1.6 | 3 ícones e 3 imagens de capa. Comparar qual chama mais clique |
| Teste fechado | 20 a 50 pessoas, com um código de brinde próprio para medir de onde vieram |
| Lançamento | Vídeos curtos: luta, captura com Sync alto, quarteto vencendo Boss |
| Depois | Atualização com data. Mostrar o que os jogadores pediram |

## Primeira semana no ar
| Dia | Foco |
| :--- | :--- |
| 1 | Só erros e save. Nenhuma novidade |
| 2 e 3 | O maior buraco do funil |
| 4 e 5 | Dificuldade dos Bosses com dados reais, trocando os jogadores supostos do simulador |
| 6 e 7 | Ler o que pedem. Escolher **um** item para o update 2.1 |
