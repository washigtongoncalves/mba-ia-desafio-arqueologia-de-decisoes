# Potential ADR: Busca de pacientes no próprio PostgreSQL, sem motor de busca dedicado

**Module**: DATA
**Category**: Architecture / Technology
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

A busca de pacientes por nome é uma consulta `ilike '%termo%'` no Postgres (desde `81630eb`, 2020-04-15). Em maio de 2023 o time testou Laravel Scout com Meilisearch porque a recepção não encontrava nomes digitados com erro ou sem acento (`a08461f`, `0494bd3`, `8629f57`). O teste tinha prazo combinado de duas semanas.

Em 2023-06-06 o resultado foi "não compensou": mais um serviço para manter (índice, reindexação em caso de falha, backup, alerta) e pouca diferença para o volume, com a maior clínica em torno de 30 mil pacientes. Os três commits foram revertidos (`a9de541`, `307e564`, `c99efbb`). Durante o teste houve índice desatualizado após reinício do Meilisearch (2023-05-24).

## Why This Might Deserve an ADR

- **Impact**: define que busca não tem infraestrutura própria.
- **Trade-offs**: menos operação, mas sem tolerância a erro de digitação ou acento; o problema que motivou o teste continua aberto no código.
- **Complexity**: baixa hoje; adotar um motor traria sincronização e isolamento por clínica no índice.
- **Team Knowledge**: evita repetir o experimento sem conhecer o resultado. O HEAD não mostra nenhum vestígio dele.
- **Future Implications**: os rastros citam melhorar o filtro no próprio banco como saída ("se precisar").

Temporal Context: decisão de 2023-06, mantida há cerca de 3 anos e 6 meses.

## Evidence Found in Codebase

### Key Files
- [`app/Http/Controllers/PacienteController.php`](../../../../../../../app/Http/Controllers/PacienteController.php) - Linha 18
- [`contexto/slack/geral.md`](../../../../../../../contexto/slack/geral.md) - 2023-05-09 a 2023-06-07, discussão e resultado do teste

### Code Evidence
```php
// app/Http/Controllers/PacienteController.php
->when($request->filled('q'), fn ($query) => $query->where('nome', 'ilike', '%'.$request->input('q').'%'))
```

### Impact Analysis
- Introduced: 2020-04-15 (busca no banco); teste de 2023-05-16 a 2023-06-06
- Modified: três commits de adoção e três reverts
- Last change: 2023-06-06 (reverts)
- Affects: busca no painel (WEB), ambiente (INFRA), model `Paciente`
- Recent themes: "scout", "meilisearch", "Revert"

### Alternatives (if observable)
- Laravel Scout com Meilisearch: testado e rejeitado.
- Melhorar o filtro por nome no banco: citado, não implementado.

## Questions to Address in ADR (if created)

- O problema de acentos e erros de digitação é aceito ou está pendente?
- Que volume ou sinal justificaria reavaliar?
- Há índice que suporte o `ilike` com curinga inicial? Nenhuma migration cria índice em `pacientes.nome`.

## Related Potential ADRs
- [PostgreSQL como banco relacional único](../../must-document/DATA/postgresql-como-banco-relacional-unico.md)

## Additional Notes
- Pontuação: serviço de infraestrutura avaliado (categoria 1, base 75), mais escopo 10, custo 5 e conhecimento 5. A regra de "sempre must-document" não foi aplicada porque nada foi adotado. Alternativa: consolidar como seção do ADR do PostgreSQL.
