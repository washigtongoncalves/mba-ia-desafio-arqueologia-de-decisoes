# Potential ADR: Multi-tenancy em schema único com `tenant_id` e escopo global na aplicação

**Module**: TENANT
**Category**: Architecture
**Priority**: Must Document (Score: 150)
**Date Identified**: 2026-12-22

---

## What Was Identified

Todas as clínicas compartilham as tabelas do schema `public`, e cada linha tem `tenant_id`. O isolamento é feito pela aplicação: a trait `BelongsToTenant` registra um escopo global do Eloquent (`TenantScope`) e preenche `tenant_id` na criação; o middleware `tenant` define o `TenantContext` a partir do usuário da sessão ou do paciente dono do token. O banco não impõe o isolamento.

A decisão é de 2022-05-20 e substitui o schema por clínica. O motivo registrado na ata é o deploy (tempo de migration e estado misto); ela diz que a economia de RDS "não foi motivo da escolha". A implementação vai de `396964c` (2022-06-07) a `827b1b7` (2022-06-28), com testes de isolamento (`f61f605`), comando de cópia dos dados (`f60eb60`) e janela de migração em um sábado, confirmada no Slack em 2022-06-27.

A unificação ficou condicionada à criptografia de `cpf` e `notas_clinicas`, orientação da DPO (e-mail de 2022-05-03), porque a separação física deixaria de existir.

## Why This Might Deserve an ADR

- **Impact**: todo acesso a dado de clínica depende disso, no painel, na API, nos comandos e na fila.
- **Trade-offs**: migration única e sem estado misto, em troca de isolamento que depende de código. Consultas com `DB::table`, SQL cru, `withoutGlobalScopes` ou execução sem contexto não são filtradas.
- **Complexity**: baixa no caminho HTTP; exige filtro manual fora dele.
- **Team Knowledge**: quem escreve qualquer consulta, job ou comando precisa saber que sem contexto o escopo não filtra.
- **Future Implications**: voltar a separar fisicamente exigiria nova migração de dados. A ata deixa RLS como possibilidade a revisitar se o time ganhar experiência.
- **Temporal Context**: estável há cerca de 4 anos (desde junho de 2022). O código de `app/Tenancy/` só teve ajustes de estilo e de tipos depois (`97ab0bf`, `9e96e89`).

## Evidence Found in Codebase

### Key Files
- [`app/Tenancy/TenantScope.php`](../../../../../../../app/Tenancy/TenantScope.php): filtro condicionado ao contexto ativo.
- [`app/Tenancy/BelongsToTenant.php`](../../../../../../../app/Tenancy/BelongsToTenant.php): escopo e preenchimento na criação.
- [`app/Http/Middleware/IdentificarTenant.php`](../../../../../../../app/Http/Middleware/IdentificarTenant.php): contexto a partir de `$request->user()`.
- [`app/Http/Controllers/Api/V1/AuthController.php`](../../../../../../../app/Http/Controllers/Api/V1/AuthController.php): único ponto em que a clínica vem do cliente (slug no login, antes da credencial).
- [`app/Console/Commands/EnfileirarLembretes.php`](../../../../../../../app/Console/Commands/EnfileirarLembretes.php), [`app/Console/Commands/RelatorioFaltas.php`](../../../../../../../app/Console/Commands/RelatorioFaltas.php), [`app/Listeners/AvisarListaEspera.php`](../../../../../../../app/Listeners/AvisarListaEspera.php): filtro explícito por `tenant_id`.
- [`database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`](../../../../../../../database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php): coluna (anulável), chave estrangeira e unicidade `(tenant_id, email)` de paciente.
- [`tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`](../../../../../../../tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php): mitigação combinada na ata.
- [`contexto/atas/2022-05-20-reuniao-tenancy.md`](../../../../../../../contexto/atas/2022-05-20-reuniao-tenancy.md), [`contexto/emails/2022-05-03-dpo-criptografia.md`](../../../../../../../contexto/emails/2022-05-03-dpo-criptografia.md): opções, motivo e condição.

### Code Evidence
```php
// app/Tenancy/TenantScope.php
if ($contexto->ativo()) {
    $builder->where($model->qualifyColumn('tenant_id'), $contexto->id());
}
```

### Impact Analysis
- Introduced: 2022-06-07 (`396964c`); middleware em 2022-06-08 (`e75b0d0`); colunas em 2022-06-09 (`08fab1a`).
- Modified: `827b1b7` (remoção do modelo anterior, 2022-06-28), `9356b12` (2022-07-12), `d7a7363` (remoção do comando de unificação, 2022-08-09), `e5cb391` (teste do middleware, 2024-09-10).
- Last change: `app/Tenancy/` em 2023-07-13 (`9e96e89`, tipos de retorno no upgrade).
- Affects: 9 models usam a trait (todos menos `Tenant`), inclusive `lista_espera`, criada em 2023.
- Recent themes: testes.

### Alternatives (if observable)
Registradas na ata de 2022-05-20:
- Manter schema por clínica com migrations em paralelo (protótipo: cerca de 50 min com 8 processos): o tempo continua crescendo e o estado misto permanece.
- Um banco por clínica: piora a migração e o limite de conexões do RDS.
- Schema único com Row Level Security: risco com conexões reaproveitadas e ninguém no time dominava RLS.

## Questions to Address in ADR (if created)

- Qual problema motivou a troca, e qual não motivou (economia)?
- Que regra vale para código sem contexto (console, fila, login)?
- A revisão obrigatória de `withoutGlobalScopes` e `DB::table` prevista na ata é aplicada como?
- Como uma clínica nova é provisionada hoje?

## Related Potential ADRs
- [Isolamento por schema por clínica](./isolamento-por-schema-por-clinica.md) (substituído por este)
- Criptografia por campo de CPF e notas clínicas (módulo PRIVACY), condição para esta migração

## Additional Notes

Partes desta decisão consolidadas aqui, sem ADR próprio:

- **Clínica derivada da credencial.** Após `827b1b7`, a API ainda lia a clínica do cabeçalho `X-Clinica` (`IdentificarTenantPorCabecalho`); `9356b12` (2022-07-12) removeu o cabeçalho e passou a usar o dono do token. O commit não tem corpo que explique o motivo.

Divergências entre registro e código, a tratar com cuidado no ADR:

- A ata diz que "os jobs carregam o `tenant_id` no payload". O código faz o contrário: `827b1b7` retirou `tenantId` de `EnviarLembreteAgendamento`, que hoje busca o agendamento por id sem definir contexto.
- A ata pede teste de que nenhuma rota, consulta ou job cruze clínicas; o teste de isolamento cobre rotas do painel e da API, não jobs.
- `contexto/slack/geral.md` (2023-10-17): Helena atribui a unificação à economia no RDS e Thiago responde "sim" sobre a queda da conta. A ata, contemporânea, prevalece quanto ao motivo.
- Na reescrita de `827b1b7`, `EnfileirarLembretes` passou a comparar com `now()` do banco, o que gerou lembretes 3h adiantados, corrigidos em `81c9949` (2022-11-08). É consequência da unificação sobre o fuso por clínica.

Observações (inferência a partir do código, sem registro que confirme):

- Os controladores buscam por `findOrFail($id)` em rotas `{id}`, sem route model binding. Como `SubstituteBindings` está no grupo de middleware e roda antes de `tenant`, um binding implícito resolveria o model sem filtro. Nenhum comentário ou commit examinado diz que a escolha é proposital.
- `tenants:criar` foi removido em `827b1b7`; no HEAD, `Tenant::create` só aparece em seeders.
