# Potential ADR: Docker Compose com a mesma imagem para web, worker e scheduler

**Module**: INFRA
**Category**: Architecture
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

O ambiente de desenvolvimento é um Docker Compose, presente desde o primeiro commit (`c5c258b`, 2019-04-01: app, nginx, postgres, mailhog). A aplicação roda como três processos da mesma imagem `horalis-app:dev`: PHP-FPM, `queue:work` e `schedule:work`. O worker entrou em `e4cf1d5` (2020-02-12) e o scheduler em contêiner próprio em `d93c79b` (2021-06-15), que tomou o lugar do cron com `schedule:run` usado na VPS (`scripts/crontab`, removido em `cad4e26`).

Desde `eff7ee9` (2025-03-11) o entrypoint espera o Postgres, roda migrations e seed quando o comando é `php-fpm`, e worker e scheduler só sobem depois do healthcheck do `app`.

Em 2019, o desenvolvimento era em contêineres e a produção não (VPS). Os rastros não registram o motivo do Compose nem confirmam que a produção atual usa esta imagem.

## Why This Might Deserve an ADR

- **Impact**: define o modelo de processos da aplicação e o setup de todo desenvolvedor.
- **Trade-offs**: uma imagem única simplifica a versão dos três processos; o scheduler como processo único não pode ser replicado sem cuidado (o agendamento tem `withoutOverlapping`, sem `onOneServer`).
- **Complexity**: baixa a média.
- **Team Knowledge**: necessário para rodar o projeto e entender onde cada coisa executa.
- **Future Implications**: a imagem atual instala dependências de desenvolvimento e o entrypoint roda `db:seed --force`, o que a torna imprópria para produção sem ajuste. Temporal Context: Compose desde 2019, três processos desde 2021-06.

## Evidence Found in Codebase

### Key Files
- [`docker-compose.yml`](../../../../../../../docker-compose.yml) - linhas 1-46
- [`docker/entrypoint.sh`](../../../../../../../docker/entrypoint.sh)
- [`docker/Dockerfile`](../../../../../../../docker/Dockerfile)
- [`app/Console/Kernel.php`](../../../../../../../app/Console/Kernel.php)

### Code Evidence
```yaml
# docker-compose.yml
worker:
  <<: *app
  command: php artisan queue:work redis --queue=notificacoes,default --tries=3 --timeout=60
scheduler:
  <<: *app
  command: php artisan schedule:work
```

### Impact Analysis
- Introduzido: 2019-04-01 (`c5c258b`)
- Evolução: `e4cf1d5` (worker), `d93c79b` (scheduler), `72295a3` (S3 local), `eff7ee9` (entrypoint), `989d7cc` (tags fixas, 2025-11-18)

## Questions to Address in ADR (if created)

- A produção usa contêineres e esta imagem? Quantos schedulers rodam?
- Onde as migrations rodam em produção? (o postmortem diz que na pipeline)

## Related Potential ADRs
- [Aplicação sem estado local atrás de balanceador](../../must-document/INFRA/aplicacao-sem-estado-local-atras-de-balanceador.md)
- Módulo NOTIF (fila Redis e worker dedicado)

## Additional Notes
- A nota é um julgamento: a escala de pontos não se encaixa bem em ambiente de desenvolvimento (75 de infraestrutura + 10 alcance + 5 custo + 5 conhecimento).
- O worker dedicado foi decidido com a fila (2020-02-12) e deve ficar no ADR de NOTIF; aqui entra só como modelo de processos.
