# Potential ADR: Aplicação sem estado local, com várias instâncias atrás de balanceador

**Module**: INFRA
**Category**: Architecture
**Priority**: Must Document (Score: 130)
**Date Identified**: 2026-12-22

---

## What Was Identified

Os processos da aplicação não guardam estado no disco do servidor: sessão e cache no Redis, anexos no S3 e logs em `stderr`. Isso permite colocar mais de uma instância atrás do balanceador.

A decisão veio de um incidente. A segunda instância subiu em 2021-08-09 e no dia seguinte uma clínica relatou anexo "sumido" (404 intermitente) e usuários deslogados. A causa era disco local para anexos e sessão em arquivo. A segunda instância foi retirada, Rafael definiu S3 com URL pré-assinada e sessão no Redis "que a gente já tem no ElastiCache", e as duas instâncias voltaram em 2021-08-18 (`contexto/slack/arquitetura.md`). Isso substitui o desenho de 2019 (anexos em `storage/app/anexos`, sessão em arquivo, `docs/ARQUITETURA.md`).

Os logs passaram por duas mudanças no `.env.example`: `stack` para `daily` (`abd9fdd`, 2019-08-20) e `daily` para `stderr` (`69b2887`, 2021-05-11, "configuração para rodar atrás do load balancer"). O mesmo commit definiu `TrustProxies` com `'*'`. Essa segunda parte **não vale mais no HEAD**: o upgrade para Laravel 10 (`40d1dc9`, 2023-07-11) voltou a propriedade para vazia, sem menção no commit nem nos rastros.

## Why This Might Deserve an ADR

- **Impact**: restrição sobre todo código novo (nada de arquivo local, sessão em arquivo ou log em arquivo).
- **Trade-offs**: Redis passa a concentrar fila, sessão, cache e locks, um ponto único de dependência; arquivos dependem de S3.
- **Complexity**: a regra não está escrita em lugar nenhum do repositório; violá-la só falha com duas ou mais instâncias, o que o ambiente local não reproduz.
- **Team Knowledge**: já causou um incidente em produção.
- **Future Implications**: pré-requisito de escala horizontal. Temporal Context: estável desde 2021-08.

## Evidence Found in Codebase

### Key Files
- [`config/session.php`](../../../../../../../config/session.php) - linha 21: default `redis`
- [`config/cache.php`](../../../../../../../config/cache.php) - default `redis`
- [`.env.example`](../../../../../../../.env.example) - `LOG_CHANNEL=stderr`, `CACHE_DRIVER=redis`, `SESSION_DRIVER=redis`
- [`app/Http/Middleware/TrustProxies.php`](../../../../../../../app/Http/Middleware/TrustProxies.php) - linha 15: `protected $proxies;` (vazio no HEAD)

### Code Evidence
```php
// config/session.php:21
'driver' => env('SESSION_DRIVER', 'redis'),

// app/Http/Middleware/TrustProxies.php:15 (HEAD)
protected $proxies;
```

### Impact Analysis
- Logs em stderr: `69b2887` (2021-05-11)
- Disco s3: `72295a3` (2021-08-10); anexos com URL temporária: `1eec607` (2021-08-11); migração dos arquivos: `220dd2e` (2021-08-12), cerca de 41 mil arquivos
- Sessão e cache no Redis: `4e96d46` (2021-08-17)
- Regressão de `TrustProxies`: `40d1dc9` (2023-07-11)

### Alternatives (if observable)
- Nenhuma alternativa (sticky sessions, volume compartilhado, sessão em banco) aparece nos rastros.

## Questions to Address in ADR (if created)

- Registrar a regra "sem estado local" e o que ela proíbe.
- A retirada de `proxies = '*'` foi intencional? Se não, atrás do balanceador os cabeçalhos `X-Forwarded-*` são ignorados (IP do cliente e esquema HTTPS). Efeito em produção não verificado; há risco de a produção configurar isso fora do repositório.
- O cache em Redis saiu junto com a sessão sem discussão registrada.

## Related Potential ADRs
- [Migração da VPS para a AWS](./migracao-da-vps-unica-para-aws-com-servicos-gerenciados.md)
- Módulos NOTIF (Redis como fila), AUTH (sessão) e FILES (S3 e URL temporária)

## Additional Notes
- Possível sobreposição com AUTH e FILES: este registro trata só da regra transversal. Na consolidação, se FILES tiver ADR de anexos no S3, deixar lá os detalhes de armazenamento.
- A mudança de log e de `TrustProxies` é anterior ao incidente; a ausência de estado local não foi planejada por inteiro em maio de 2021.
