# Potential ADR: Sessões do painel no Redis para rodar mais de uma instância

**Module**: AUTH
**Category**: Architecture
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

A sessão do painel saiu do driver `file` (disco local) para o Redis em 2021-08-17 (`4e96d46`), substituindo o padrão que `docs/ARQUITETURA.md` (julho de 2019) ainda descreve.

O gatilho está no #arquitetura: em 2021-08-10, com a segunda instância atrás do balanceador, usuários passaram a ser deslogados (e anexos a sumir). A segunda instância foi retirada e decidiu-se mover anexos para o S3 e sessão para o Redis, "que a gente já tem no ElastiCache". As duas instâncias voltaram em 2021-08-18. O mesmo commit também mudou o padrão do cache para `redis`.

## Why This Might Deserve an ADR

- **Impact**: condição para escalar a aplicação horizontalmente; o Redis passa a ser necessário para o login da equipe.
- **Trade-offs**: concentra fila, cache, locks e sessão no mesmo Redis; em troca, nenhum serviço novo.
- **Complexity**: baixa no código (configuração); a consequência operacional é o que importa.
- **Team Knowledge**: explica por que nada de estado pode ficar no disco da instância.
- **Future Implications**: indisponibilidade ou limpeza do Redis desconecta a equipe.
- **Temporal Context**: estável desde agosto de 2021.

## Evidence Found in Codebase

### Key Files
- [`config/session.php`](../../../../../../../config/session.php) - `'driver' => env('SESSION_DRIVER', 'redis')`
- [`.env.example`](../../../../../../../.env.example) - `SESSION_DRIVER=redis`, `SESSION_LIFETIME=120`
- [`contexto/slack/arquitetura.md`](../../../../../../../contexto/slack/arquitetura.md) - 2021-08-10 a 2021-08-18
- [`docs/postmortems/2022-04-12-deploy-travado.md`](../../../../../../../docs/postmortems/2022-04-12-deploy-travado.md) - "Redis gerenciado (ElastiCache) para fila e sessões"

### Code Evidence
```php
// config/session.php
'driver' => env('SESSION_DRIVER', 'redis'),
```

### Impact Analysis
- Introduced: 2021-08-17 (`4e96d46`)
- Modified: só upgrades e formatação depois
- Last change: 2023-07-11 (`40d1dc9`)
- Affects: login do painel e topologia de produção
- Recent themes: "upgrade"

### Alternatives (if observable)
- Manter em arquivo com uma única instância (estado provisório de 2021-08-10). Não há registro de sessão em banco, cookie ou afinidade no balanceador terem sido avaliados.

## Questions to Address in ADR (if created)

- A separação entre sessão, cache e fila no mesmo Redis é suficiente?
- O que acontece com os usuários numa reinicialização do ElastiCache?

## Related Potential ADRs
- Anexos no S3 com URL temporária (módulo FILES), decidido na mesma conversa e pelo mesmo incidente
- Redis como backend da fila de lembretes (módulo NOTIF), de 2020, que trouxe o Redis para o sistema

## Additional Notes
- Pode ser consolidada com o ADR de anexos no S3 (um único ADR sobre instâncias sem estado local) ou com o ADR do Redis. Pontuação: base 70 (reaproveita serviço existente) + escopo 10 + custo de mudança 5 + conhecimento 10.
