# Potential ADR: Isolamento multi-tenant com um schema PostgreSQL por clínica (substituído em 2022)

**Module**: TENANT
**Category**: Architecture
**Priority**: Must Document (Score: 135)
**Date Identified**: 2026-12-22

---

## What Was Identified

No kickoff de 2019-04-02 ficou decidido que cada clínica teria o próprio schema (`clinica_<slug>`) no mesmo banco, com as tabelas do dia a dia repetidas em cada um; `public` guardava `tenants` e `users`. A aplicação trocava o `search_path` da conexão conforme a clínica da requisição. A implementação começou em 2019-05-06 (`3b304c1`, `7a4da6a`), acompanhada de comandos próprios: `tenants:migrate` (`797ec44`) e `tenants:criar` (`47031f4`).

O motivo registrado é a LGPD: o advogado da empresa recomendou o isolamento mais forte que fosse viável para dados de saúde. A alternativa de banco único com coluna `clinica_id` foi descartada na própria ata, porque uma consulta sem o filtro mostraria dados de outra clínica.

O modelo durou até junho de 2022 e foi removido em `827b1b7`. A causa da troca foi o postmortem do deploy de 2022-04-12: `tenants:migrate` levou cerca de 5h30 em 380 schemas, com clínicas em erro 500. A decisão que o substituiu está em outro potential ADR (ver Related).

## Why This Might Deserve an ADR

- **Impact**: determinava a conexão com o banco, as migrations, o provisionamento de clínicas, o login da API e a fila.
- **Trade-offs**: isolamento garantido pelo banco contra tempo de migration proporcional ao número de clínicas e estado misto durante o deploy (cerca de 60 clínicas e 10 minutos em 2020; 380 e 5h30 em 2022, segundo o postmortem).
- **Complexity**: `search_path` por requisição e por job, duas pastas de migrations, tratamento de falha por schema (`827eee1`).
- **Team Knowledge**: explica por que o modelo atual tem riscos que o anterior não tinha, e por que voltar atrás reintroduz o problema de deploy.
- **Future Implications**: um ADR com status substituído registra a razão original (LGPD), que continua válida como requisito.
- **Temporal Context**: em vigor de maio de 2019 a junho de 2022, cerca de 3 anos.

## Evidence Found in Codebase

### Key Files

Os arquivos do modelo não existem mais no HEAD; ver com `git show 827b1b7~1:<caminho>`.

- `app/Tenancy/GerenciadorSchemas.php`: cria schema, migra e troca o `search_path`.
- `app/Http/Middleware/DefinirSchemaTenant.php`: schema pela clínica do usuário ou, sem usuário, pelo cabeçalho `X-Clinica`.
- `app/Console/Commands/TenantsMigrate.php`, `app/Console/Commands/CriarTenant.php`.
- `app/Jobs/EnviarLembreteAgendamento.php`: recebia `tenantId` e chamava `usar()` e `usarPublico()`.

Ainda no HEAD:

- [`contexto/atas/2019-04-02-kickoff-tecnico.md`](../../../../../../../contexto/atas/2019-04-02-kickoff-tecnico.md), seção 3: decisão, motivo e alternativa.
- [`docs/ARQUITETURA.md`](../../../../../../../docs/ARQUITETURA.md): descrição de julho de 2019 (desatualizada).
- [`docs/postmortems/2022-04-12-deploy-travado.md`](../../../../../../../docs/postmortems/2022-04-12-deploy-travado.md): causa raiz e impacto.
- [`database/migrations/2022_06_28_113000_remove_schema_from_tenants_table.php`](../../../../../../../database/migrations/2022_06_28_113000_remove_schema_from_tenants_table.php): remoção da coluna `schema`.

### Code Evidence

```php
// git show 827b1b7~1:app/Tenancy/GerenciadorSchemas.php
private function trocarSchema($schema)
{
    config(['database.connections.pgsql.schema' => $schema]);

    DB::purge('pgsql');
    DB::reconnect('pgsql');
}
```

### Impact Analysis
- Introduced: 2019-05-06 (`3b304c1`); decidido em 2019-04-02.
- Modified: `tenants:migrate` recebeu progresso (`6d40f5d`, 2019-11), tolerância a falha (`827eee1`, 2020-12) e log de tempo por schema (`d2bbdab`, 2022-04).
- Removed: 2022-06-28 (`827b1b7`, "refactor: remove schema por clínica").
- Affects: conexão, migrations, middleware, API, fila, lembretes, anexos e seeders (`827b1b7` alterou 26 arquivos).
- Recent themes: desempenho e observabilidade das migrations.

### Alternatives (if observable)
- Banco único com coluna de clínica: descartada em 2019 pelo risco de vazamento; adotada em 2022.

## Questions to Address in ADR (if created)

- Qual era o requisito de isolamento e de onde vinha?
- Que consequências operacionais o modelo não previu?
- Por que foi substituído, e o que se perdeu na troca?

## Related Potential ADRs
- [Schema único com tenant_id e escopo global](./schema-unico-com-tenant-id-e-escopo-global.md) (substitui este)

## Additional Notes
- A decisão da API de enviar a clínica no cabeçalho `X-Clinica` (Slack `#arquitetura`, 2021-02-18) decorria deste modelo: `personal_access_tokens` ficava no schema da clínica, e era preciso saber o schema antes de validar o token. Registrar como consequência, sem ADR próprio.
- A dúvida "em qual schema ficaria" a tabela de jobs aparece na escolha da fila (Slack, 2020-02-12); pertence ao módulo NOTIF.
