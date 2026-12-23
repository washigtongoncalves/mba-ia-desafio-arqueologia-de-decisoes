# Potential ADR: Migração da VPS única para a AWS com serviços gerenciados

**Module**: INFRA
**Category**: Architecture
**Priority**: Must Document (Score: 140)
**Date Identified**: 2026-12-22

---

## What Was Identified

A produção saiu de uma única VPS, onde conviviam nginx, PHP-FPM, PostgreSQL e cron, para a AWS com RDS (PostgreSQL), ElastiCache (Redis) e a aplicação e o worker rodando lá. O registro da conclusão é de Rafael Lima em 2021-06-07: "a migração da VPS pra AWS terminou na sexta" (2021-06-04), com desligamento da VPS no dia 30 (`contexto/slack/arquitetura.md`). Depois vieram o S3 para anexos e a segunda instância atrás do balanceador (agosto de 2021).

A VPS foi escolha explícita do kickoff de 2019-04-02 (`contexto/atas/2019-04-02-kickoff-tecnico.md`, "Hospedagem"), e `docs/ARQUITETURA.md` (julho de 2019) descreve o servidor único. Em 2020-02-12 Rafael ainda rejeitava a AWS para um caso específico: "não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê". A decisão de 2021 reverte a hospedagem original.

O motivo da migração não aparece em nenhum rastro examinado. Não há ata, e-mail nem mensagem com a discussão, as alternativas ou o critério; só o anúncio depois de feita. Os rastros mostram problemas anteriores da VPS (Postgres "apertado" à tarde em 2020-02-12, SMTP lento em 2020-02-11, disco em 85% em 2020-05-06), mas nenhum deles é ligado à migração, e não devem ser apresentados como motivo.

## Why This Might Deserve an ADR

- **Impact**: define onde e como todo o sistema roda, inclusive banco, fila, sessão e arquivos.
- **Trade-offs**: serviços gerenciados no lugar de operação própria, com dependência da AWS. Em 2023-10-17 a conta do RDS é tema de conversa (`contexto/slack/geral.md`), então custo é uma variável acompanhada.
- **Complexity**: não há infraestrutura como código nem pipeline no repositório. A topologia só pode ser reconstruída por rastros.
- **Team Knowledge**: quem decidiu (Rafael) saiu em 2024-06-28; Thiago começou no dia do anúncio.
- **Future Implications**: habilitou S3 e múltiplas instâncias. Temporal Context: estável desde 2021-06, conforme os rastros.

## Evidence Found in Codebase

### Key Files
- [`scripts/deploy.sh`, `scripts/crontab`, `scripts/supervisor/horalis-worker.conf`](../../../../../../../) - removidos em `cad4e26` (ver `git show cad4e26`)
- [`docs/ARQUITETURA.md`](../../../../../../../docs/ARQUITETURA.md) - seção "Infraestrutura": VPS única
- [`docs/postmortems/2022-04-12-deploy-travado.md`](../../../../../../../docs/postmortems/2022-04-12-deploy-travado.md) - seção "Contexto da infraestrutura": RDS, ElastiCache, duas instâncias, pipeline

### Code Evidence
```bash
# scripts/deploy.sh, removido em cad4e26
SERVIDOR=${SERVIDOR:-deploy@vps1.horalis.example}
...
php artisan down
git pull
```

### Impact Analysis
- VPS introduzida: 2019-04 (ata), script de deploy em `48fa4b5` (2019-06-25)
- Migração concluída: 2021-06-04 (Slack)
- Script da VPS removido: `cad4e26` (2021-06-08); scheduler em contêiner próprio em `d93c79b` (2021-06-15)
- Temas posteriores: atualização do RDS (2024-02-07), incidente de deploy (2022-04-12)

### Alternatives (if observable)
- Permanecer na VPS é o estado anterior. Nenhuma outra nuvem ou provedor aparece nos rastros.

## Questions to Address in ADR (if created)

- Qual problema a migração resolvia? (lacuna: perguntar a Thiago ou Rafael)
- Por que AWS e serviços gerenciados?
- Como é o deploy atual? O postmortem cita uma pipeline (código nas duas instâncias, depois migration, depois restart do worker) que não está no repositório.
- A aplicação roda em contêineres em produção? O Slack de 2021-06-07 não diz.

## Related Potential ADRs
- [Aplicação sem estado local atrás de balanceador](./aplicacao-sem-estado-local-atras-de-balanceador.md)

## Additional Notes
- Tudo sobre produção vem dos rastros e não pode ser conferido no repositório.
- O Slack de 2020-02-17 fala em "container `worker`" na VPS, mas o repositório da época tem `scripts/supervisor/horalis-worker.conf` rodando `php /var/www/horalis/artisan` direto no servidor. Divergência sem solução nos rastros.
- O deploy passou a ser feito fora do horário comercial após o postmortem de 2022-04 (política de processo, não tratada como ADR própria).
