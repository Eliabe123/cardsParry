# Erros Comuns de IA em Luau e Roblox

Ler antes de escrever código de servidor, rede ou save. Os exemplos são curtos de propósito e não foram executados no Studio. Dúvida sobre API: https://create.roblox.com/docs, nunca a memória.

## Valores que enganam
| Errado | Certo | Motivo |
| :--- | :--- | :--- |
| `if n < 0 or n > 100 then return end` | `if n ~= n or n < 0 or n > 100 then return end` | `NaN` passa em qualquer comparação |
| `local x = ok and false or true` | `local x = if ok then false else true` | Com `false` no meio, `and/or` devolve o outro |
| `#inventario == 0` em mapa por UUID | `next(inventario) == nil` | `#` só conta lista sem buraco |
| `for k in mapa do` para sortear ou somar em ordem | Ordenar as chaves antes | A ordem do mapa não é garantida, e o resultado muda |
| `hp == 0` depois de dano com vírgula | Arredondar no fim, comparar `hp <= 0` | Sobra de casa decimal |
| `table.freeze(config)` e achar que protege tudo | Congelar cada tabela de dentro | Só congela o primeiro nível |

## Tempo
| Uso | Função |
| :--- | :--- |
| Horário do golpe, igual para cliente e servidor | `workspace:GetServerTimeNow()` |
| Medir duração | `os.clock()` |
| Dia da Memória do Dia | `os.date("!%Y-%m-%d")` no servidor. O `!` usa UTC, igual para todos |
| Esperar | `task.wait()`, `task.delay()`, `task.spawn()`. Nunca `wait`, `delay`, `spawn` |

## Rede
```lua
-- Errado: confia no cliente
remote.OnServerEvent:Connect(function(player, damage, targetId)
	applyDamage(targetId, damage)
end)

-- Certo: o cliente pede, o servidor confere tudo e calcula
router:Handle("CombatPlayerAction", function(player, request)
	local battle = battles[player]
	if not battle or typeof(request) ~= "table" then
		return
	end
	if request.TurnNumber ~= battle.TurnNumber or battle.UsedSequences[request.Sequence] then
		return
	end
	-- ... tipo, dono da carta, AP. Só então resolve
end)
```
* O 1º parâmetro do servidor é sempre quem mandou. Nunca aceitar um `Player` ou `UserId` vindo na mensagem como sendo o autor.
* `InvokeClient` não existe aqui: o cliente pode nunca responder.
* `UnreliableRemoteEvent` só para efeito visual que pode se perder.

## Depois de esperar, o mundo mudou
```lua
local profile = loadProfile(player) -- demora
if not player:IsDescendantOf(Players) then -- saiu no meio?
	profile:EndSession()
	return
end
```
Vale para qualquer função que espera: carregar, teleportar, consultar política.

## Save
* Chave de mapa salvo é sempre texto. Número vira texto ao salvar, e a busca falha depois.
* Não salvar `Instance`, `Vector3`, função, `NaN` nem infinito.
* Lista com `nil` no meio quebra. Usar mapa por `UUID`.
* Dentro da função do `UpdateAsync` não pode esperar.
* Tirar do inventário e entregar o prêmio na **mesma** gravação. Entre duas gravações, o servidor pode cair.
* `ProcessReceipt` só responde `PurchaseGranted` depois que o perfil foi salvo com aquele `PurchaseId`.

## Sorteio
`Random.new()` no servidor, guardado no serviço. Pesos em inteiros. A tela lê a **mesma** tabela do sorteio. Em lote de 1 milhão, a frequência bate com o peso.

## Mundo e memória
* `StreamingEnabled`: no cliente, a peça pode não existir ainda. Usar `CollectionService` e esperar com prazo.
* `Parent` por último ao criar `Instance`.
* Toda conexão entra num `Trove`, limpo quando o jogador sai ou a luta acaba.
* Nada pesado em `RenderStepped`. Mudou só quando algo muda: usar evento.

## Tipos
* `any` só na borda, onde chega dado de fora, e some depois de validar.
* `:: Tipo` não confere nada: é a IA prometendo. Preferir `if typeof(x) == "string"`.
* Tipo compartilhado mora em `src/shared/Types/`. Dois tipos iguais em lugares diferentes viram bug.

## Sinais de que a IA está inventando
Nome de função bom demais, parâmetro que resolve tudo, biblioteca que não está no `wally.toml`, "por padrão o Roblox já faz isso". Parar e abrir a documentação.
