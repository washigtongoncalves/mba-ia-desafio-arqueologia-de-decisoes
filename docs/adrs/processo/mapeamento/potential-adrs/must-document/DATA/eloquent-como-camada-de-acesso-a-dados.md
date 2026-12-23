# Potential ADR: Eloquent (Active Record) como camada de acesso a dados

**Module**: DATA
**Category**: Technology / Architecture
**Priority**: Must Document (Score: 140)
**Date Identified**: 2026-12-22

---

## What Was Identified

O acesso a dados é feito por models Eloquent usados diretamente por controllers, serviços, comandos e jobs, sem camada de repositório. O padrão vem do esqueleto do Laravel 5.8 no commit inicial (`c5c258b`, 2019-04-01) e não há registro de que tenha sido discutido à parte da escolha do framework.

Com o tempo, preocupações transversais passaram a depender do ORM: o isolamento entre clínicas é um escopo global e um evento `creating` (trait `BelongsToTenant`, 2022-06-07); a criptografia de CPF e notas clínicas é um cast `encrypted`; o `cpf_hash` é preenchido no evento `saving`. Consultas que não passam pelo Eloquent (`DB::table`) ficam sem escopo de clínica e sem casts.

## Why This Might Deserve an ADR

- **Impact**: segurança (isolamento e criptografia) depende do caminho de acesso escolhido em cada consulta.
- **Trade-offs**: produtividade e regras centralizadas nos models, contra proteções implícitas que o SQL direto contorna.
- **Complexity**: trocar de abordagem exigiria reescrever models, casts, escopo e consultas.
- **Team Knowledge**: todos precisam saber que `DB::table` e `withoutGlobalScopes` exigem revisão.
- **Future Implications**: a ata de 2022-05-20 fixou como mitigação testes de isolamento e revisão obrigatória desses usos.

Temporal Context: em uso desde 2019; papel ampliado em 2022.

## Evidence Found in Codebase

### Key Files
- [`app/Models/Paciente.php`](../../../../../../../app/Models/Paciente.php) - Linhas 13, 35-49
  - trait de tenant, casts e evento `saving`
- [`app/Tenancy/BelongsToTenant.php`](../../../../../../../app/Tenancy/BelongsToTenant.php) - escopo global e `creating`
- [`app/Console/Commands/CriptografarDadosPacientes.php`](../../../../../../../app/Console/Commands/CriptografarDadosPacientes.php) - Linhas 22-44
  - uso deliberado de `DB::table`, fora do ORM
- [`app/Console/Commands/RelatorioFaltas.php`](../../../../../../../app/Console/Commands/RelatorioFaltas.php) - Linhas 43-44
  - agregação com `DB::raw` sobre consulta Eloquent, com filtro manual de `tenant_id`

### Code Evidence
```php
// app/Tenancy/BelongsToTenant.php
static::addGlobalScope(new TenantScope);
```

### Impact Analysis
- Introduced: 2019-04-01 (`c5c258b`); primeiros models de domínio em 2019-04-10 (`8859caf`)
- Modified: 32 commits em `app/Models`
- Last change: 2025-04-15 ("fix: lembrete para agendamento confirmado")
- Affects: 10 models e seus consumidores em WEB, API, AGENDA, NOTIF, TENANT, PRIVACY, FILES
- Recent themes: lista de espera, opt-in de WhatsApp, serviço de disponibilidade

### Alternatives (if observable)
Nenhuma alternativa de ORM ou de camada de repositório aparece no código, nos commits ou em `contexto/`.

## Questions to Address in ADR (if created)

- O Eloquent foi escolha explícita ou consequência do Laravel? Os rastros só permitem afirmar a segunda.
- Quando é permitido usar `DB::table` ou SQL direto, e quem revisa?
- O que garante isolamento onde o contexto de tenant não está ativo (console e fila)?

## Related Potential ADRs
- [PostgreSQL como banco relacional único](./postgresql-como-banco-relacional-unico.md)

## Additional Notes
- A escolha do Laravel com Blade é decisão de framework (mapeada a outros módulos); este registro pode ser consolidado nela se o índice preferir um ADR único de stack. Pela regra de categoria (ORM), foi mantido separado.
- O escopo global e a criptografia são decisões de TENANT e PRIVACY; aqui só se registra a dependência do ORM.
