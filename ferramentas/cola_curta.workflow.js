export const meta = {
  name: 'cola-curta-no-studio',
  description: 'Cola no Roblox Studio as partes prontas do codigo novo, uma por uma, e devolve a soma final',
  phases: [{ title: 'Colar', detail: 'um agente so, em ordem', model: 'sonnet' }],
}
const SCHEMA = {
  type: 'object',
  properties: {
    ultima: { type: 'integer', description: 'numero da ultima parte aceita (0 se nenhuma)' },
    soma: { type: 'integer', description: 'o numero que veio depois de "soma geral" na resposta da ultima parte (0 se nao veio)' },
    resposta: { type: 'string', description: 'texto exato da resposta da ultima chamada' },
    erro: { type: 'string', description: 'texto exato do erro que fez parar, ou vazio' },
  },
  required: ['ultima', 'soma', 'resposta', 'erro'],
}
const total = args.total
let feito = (args.desde || 1) - 1
let soma = 0
const relatos = []
let paradas = 0
while (feito < total && relatos.length < 9 && paradas < 2) {
  const de = feito + 1
  const ate = Math.min(total, feito + (args.porVez || 12))
  const r = await agent(`Tarefa mecanica de copia fiel. Voce vai colar partes de codigo Luau no Roblox Studio, da parte ${de} ate a parte ${ate} (de um total de ${total}), em ordem, uma por vez.

Preparo: carregue a ferramenta com ToolSearch, query "select:mcp__Roblox_Studio__execute_luau".

Para cada numero i, de ${de} a ${ate}:
1. Leia o arquivo ${args.pasta}/curta<i>.luau inteiro com a ferramenta Read. O numero da linha e o primeiro TAB que a ferramenta mostra NAO fazem parte do arquivo; os TABs depois disso fazem.
2. Chame mcp__Roblox_Studio__execute_luau com studio_id "${args.studio}", datamodel_type "Edit", timeout 120 e code = o conteudo exato do arquivo, caractere por caractere: mesmos TABs, acentos, aspas, simbolos, espacos e quebras de linha. Nao resuma, nao corrija, nao reformate, nao troque nada, nao acrescente comentario.
3. A resposta certa comeca com "cesta:". Na parte ${total} (a ultima de todas) a resposta certa traz tambem "soma geral" e um numero. So entao va para a proxima parte.

Se a resposta trouxer "soma final errada" ou um erro de sintaxe, voce copiou algo diferente: leia o arquivo de novo e repita a mesma parte, com mais atencao, ate 4 vezes.
Se trouxer "diferente do disco", "nao achei", "mudou no meio" ou "falta parte", pare na hora e relate o texto exato.
Se a ferramenta falhar por conexao ou demora, tente a mesma parte de novo ate 3 vezes (repetir uma parte ja feita nao estraga nada).

Regras: nao use nenhuma outra ferramenta do Studio, nao edite arquivos, nao rode outras partes, nao escreva explicacoes entre as chamadas. Outra pessoa cuida do resto.

No fim devolva: ultima = numero da ultima parte aceita; soma = o numero depois de "soma geral" (0 se nao apareceu); resposta = texto exato da ultima resposta; erro = texto exato do erro que fez voce parar, ou vazio.`,
    { label: `partes ${de} a ${ate}`, phase: 'Colar', model: 'sonnet', effort: 'low', schema: SCHEMA })
  relatos.push(r)
  if (!r || r.ultima <= feito) { paradas++; log(`parou em ${feito}: ${r ? r.erro : 'agente sem resposta'}`); continue }
  paradas = 0
  feito = Math.min(total, r.ultima)
  soma = r.soma || soma
  log(`coladas ate a parte ${feito} de ${total}${r.erro ? ' | erro: ' + r.erro : ''}`)
}
return { feito, total, soma, relatos }