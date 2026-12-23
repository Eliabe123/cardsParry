# Testes

* `casos/`: **casos de ouro.** Entrada e resposta certa de cada regra, geradas por `scripts/referencia.py`. Não editar à mão.
* `Modulo.spec.luau`: um por módulo de `src/shared/Logic/`. Lê o caso de ouro e compara. Modelo: `DefenseJudge.spec.luau`.
* `rodar.luau`: roda todos fora do Studio, com `lune run tests/rodar`. O Lune é instalado na Issue #00.

## Criar um teste
1. Escrever a regra em `scripts/referencia.py`, por um caminho **diferente** do que o Luau vai usar.
2. Incluir caso de limite, de erro e de abuso, com nome que diz o que se espera.
3. `python3 scripts/referencia.py --gravar` e **ler** o resultado. Surpresa aqui é furo na regra.
4. Escrever o `.spec.luau` e só então o módulo.
