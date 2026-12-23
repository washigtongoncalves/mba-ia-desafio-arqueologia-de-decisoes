# Potential ADR: Sentry como serviço de rastreamento de erros

**Module**: INFRA
**Category**: Technology
**Priority**: Must Document (Score: 115)
**Date Identified**: 2026-12-22

---

## What Was Identified

As exceções não tratadas vão para o Sentry, serviço externo. Foi introduzido em 2019-09-10 (`2bc64ae`, mensagem "sentry") e acompanhou os upgrades até o `sentry-laravel` 4 (`4e03756`, 2024-09-24). É o único mecanismo de observabilidade visível no repositório, além dos logs em `stderr` e da rota `/health`.

O motivo da escolha e as alternativas não aparecem em nenhum rastro. O que os rastros mostram é o uso: no incidente de 2022-04-12 o Sentry detectou o erro em dois minutos (postmortem), e uma ação criou alerta para mais de 500 eventos do mesmo erro em 5 minutos.

## Why This Might Deserve an ADR

- **Impact**: todos os processos (web, worker, scheduler) reportam para um terceiro.
- **Trade-offs**: dados de erro de um sistema com dados de saúde saem para um serviço externo. O config mantém `send_default_pii` e os bindings de SQL desligados, mas breadcrumbs de log ficam ligados.
- **Complexity**: baixa no código; troca estimada em 1 a 2 semanas.
- **Team Knowledge**: onde olhar erros e o que não se pode registrar em log ou contexto.
- **Future Implications**: tracing está zerado (`SENTRY_TRACES_SAMPLE_RATE=0`). Temporal Context: estável há mais de seis anos.

## Evidence Found in Codebase

### Key Files
- [`app/Exceptions/Handler.php`](../../../../../../../app/Exceptions/Handler.php) - linhas 27-29
- [`config/sentry.php`](../../../../../../../config/sentry.php) - opções de PII, breadcrumbs e amostragem
- [`composer.json`](../../../../../../../composer.json) - `sentry/sentry-laravel: ^4.1`

### Code Evidence
```php
// app/Exceptions/Handler.php:27
$this->reportable(function (Throwable $e) {
    Integration::captureUnhandledException($e);
});
```

### Impact Analysis
- Introduzido: 2019-09-10 (`2bc64ae`)
- Modificado: nos upgrades de Laravel e do SDK (2019 a 2024)
- Última mudança: 2024-09-24, `chore(deps): sentry-laravel 4`

## Questions to Address in ADR (if created)

- Por que Sentry? (lacuna)
- Que dados pessoais podem chegar lá, e há acordo de tratamento (LGPD)? Nada nos rastros.
- O alerta definido no postmortem existe? Não é verificável pelo repositório.

## Related Potential ADRs
- [Migração da VPS para a AWS](./migracao-da-vps-unica-para-aws-com-servicos-gerenciados.md)

## Additional Notes
- A nota vem da regra do processo para serviços externos (Step 0, categoria 1): 75 + 20 (alcance) + 10 (custo de troca) + 10 (conhecimento). Como o motivo é desconhecido e a troca é barata, é a candidata mais fraca das três de prioridade alta.
- `app/Lembretes/Canais/LogCanal.php` grava telefone e mensagem no log. Com breadcrumbs de log ligados, esses dados iriam ao Sentry se o driver `log` fosse usado em um ambiente com DSN. É um risco inferido, não observado.
