# Potential ADR: PostgreSQL como banco de dados relacional único

**Module**: DATA
**Category**: Technology / Architecture
**Priority**: Must Document (Score: 145)
**Date Identified**: 2026-12-22

---

## What Was Identified

Todo o estado relacional do Horalis (clínicas, equipe, pacientes, agenda, anexos, lista de espera, tokens e jobs falhos) fica em um único banco PostgreSQL. O `postgres:11` está no `docker-compose.yml` desde o commit inicial (`c5c258b`, 2019-04-01). A ata do kickoff registra a escolha em uma linha, "Banco: Postgres (o Rafael já deixou configurado)", sem alternativas nem motivo.

A escolha sobreviveu a todas as grandes mudanças. Em 2019 o banco sustentou o isolamento por schema (`search_path`); em 2020 a fila em banco foi rejeitada para não pesar no Postgres; em 2021 a produção foi para o RDS; em 2022 a unificação em schema único manteve o Postgres, avaliou e rejeitou Row Level Security e um banco por clínica. As versões de desenvolvimento subiram de 11 para 13 (2022-01), 15 (2023-04) e 16 (2024-05), com tag fixa `16.15` em 2025-11. A versão usada em produção não aparece no repositório.

O código já depende do dialeto do Postgres: busca por nome com `ilike` e `ALTER TABLE ... TYPE text` em SQL direto.

## Why This Might Deserve an ADR

- **Impact**: é a única base persistente relacional; todos os módulos dependem dela.
- **Trade-offs**: banco gerenciado único concentra carga e é ponto único de falha; o número de conexões do RDS foi citado como preocupação em 2022-05-20.
- **Complexity**: trocar de banco exige migrar dados de produção e revisar SQL específico.
- **Team Knowledge**: quem mexe em migrations, busca ou relatórios precisa saber que o alvo é Postgres, inclusive nos testes (`horalis_test`).
- **Future Implications**: condiciona opções já discutidas, como RLS e melhoria da busca no próprio banco.

Temporal Context: estável há cerca de 7 anos e 8 meses (2019-04 a 2026-12).

## Evidence Found in Codebase

### Key Files
- [`docker-compose.yml`](../../../../../../../docker-compose.yml) - Linha 49
  - imagem `postgres:16.15-alpine`
- [`config/database.php`](../../../../../../../config/database.php) - Linhas 18 e 66-78
  - conexão padrão `pgsql`, `search_path` `public`
- [`app/Http/Controllers/PacienteController.php`](../../../../../../../app/Http/Controllers/PacienteController.php) - Linha 18
  - busca com `ilike`
- [`database/migrations/2022_05_10_142000_altera_cpf_para_text_em_pacientes.php`](../../../../../../../database/migrations/2022_05_10_142000_altera_cpf_para_text_em_pacientes.php) - Linhas 10 e 15
  - DDL em SQL direto
- [`phpunit.xml`](../../../../../../../phpunit.xml) - Linha 24
  - os testes usam o banco `horalis_test` (sem troca de driver)

### Code Evidence
```php
// config/database.php
'default' => env('DB_CONNECTION', 'pgsql'),
```

### Impact Analysis
- Introduced: 2019-04-01 (`c5c258b`)
- Modified: versão da imagem alterada em `ea99585`, `3962b4f`, `40d1dc9` (só o sufixo alpine), `c83bd4a` e `989d7cc`
- Last change: 2025-11-18 ("chore: imagens do compose com tag fixa")
- Affects: todas as migrations e models; módulos TENANT, AUTH, AGENDA, API, WEB, PRIVACY, NOTIF, FILES
- Recent themes: atualização de versão, fixação de imagem, banco de testes separado (`5bedfc9`)

### Alternatives (if observable)
- Para o motor de banco em si, nenhuma alternativa registrada nos rastros.
- Sobre o uso do Postgres: RLS e um banco por clínica rejeitados (`contexto/atas/2022-05-20-reuniao-tenancy.md`); fila com driver `database` rejeitada (`contexto/slack/arquitetura.md`, 2020-02-12).

## Questions to Address in ADR (if created)

- Que problema o Postgres resolvia em 2019, além de já estar configurado? Os rastros não dizem; não preencher por suposição.
- A dependência de recursos específicos (`ilike`, DDL direto) é aceita?
- Qual versão roda em produção e qual a política de atualização? (Slack cita atualização do RDS em 2024-02-07.)
- Quais as consequências de um único banco para todas as clínicas (carga, conexões, falha)?

## Related Potential ADRs
- [Eloquent como camada de acesso a dados](./eloquent-como-camada-de-acesso-a-dados.md)
- [Horários de agenda em hora local da clínica, sem fuso](./horarios-em-hora-local-da-clinica-sem-fuso.md)
- [Busca de pacientes no próprio PostgreSQL](../../consider/DATA/busca-de-pacientes-no-postgresql-sem-motor-dedicado.md)

## Additional Notes
- A passagem de schema por clínica para schema único é decisão do módulo TENANT e não é repetida aqui.
- A hospedagem em RDS é decisão de infraestrutura (INFRA), conhecida só pelos rastros.
