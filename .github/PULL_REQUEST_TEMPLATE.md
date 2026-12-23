## Resumo da Entrega
- **Issue Relacionada:** `#XX`
- **Agente Autor:** `[ ] Claude  [ ] Codex  [ ] Humano`
- **Parte do Roadmap:** `[ ] Lançamento  [ ] Update`

### O que foi feito
- 

---

## Checklist Obrigatório antes da Revisão
- [ ] Todos os novos arquivos `.luau` possuem `--!strict`.
- [ ] `stylua --check src/` e `selene src/` passaram sem erros.
- [ ] Respeita separação `AccountData` vs. `SlotData` e `UUID` em novas instâncias.
- [ ] Comunicação entre módulos segue `EventBusContract.luau` (sem acoplamento circular).
- [ ] Todos os `RemoteEvents` possuem validação server-side e proteção contra spam/exploits.
- [ ] Compatibilidade Mobile + PC considerada (se envolver UI ou Input).
- [ ] Se alguma decisão livre de arquitetura foi tomada, existe um arquivo em `docs/decisoes/`.
- [ ] `docs/trabalho/HANDOFF.md` foi atualizado para o próximo agente.
