# Potential ADRs Index

Saída do `/adr-map` e do `/adr-identify`, guardada como o plugin a gerou, inclusive com os erros. É rascunho de processo: as decisões aceitas são só as ADRs de `docs/adrs/`. O destino de cada sugestão e os erros encontrados estão no [diário](../diario.md#t2-segunda-opinião-do-plugin-2026-12-22).

O comando pede que cada agente atualize este índice. Como os dez rodaram ao mesmo tempo, ele foi montado depois, a partir dos metadados dos arquivos.

## Analysis Progress
### Analyzed Modules

- **TENANT**: Multi-tenancy: isolamento de dados entre clínicas - 2026-12-22 - 2 high, 0 medium
- **AUTH**: Autenticação da equipe e do paciente - 2026-12-22 - 1 high, 1 medium
- **WEB**: Painel Blade - 2026-12-22 - 1 high, 1 medium
- **API**: API REST do app do paciente - 2026-12-22 - 1 high, 1 medium
- **AGENDA**: Disponibilidade, agendamentos e lista de espera - 2026-12-22 - 3 high, 0 medium
- **PRIVACY**: Dados pessoais e sensíveis de pacientes - 2026-12-22 - 1 high, 0 medium
- **NOTIF**: Lembretes e processamento assíncrono - 2026-12-22 - 2 high, 1 medium
- **FILES**: Anexos - 2026-12-22 - 1 high, 0 medium
- **DATA**: Persistência e modelo de dados - 2026-12-22 - 3 high, 1 medium
- **INFRA**: Execução, configuração e observabilidade - 2026-12-22 - 3 high, 1 medium

## High Priority ADRs (must-document/)

| Module | Title | Category | Score | File |
|---|---|---|---|---|
| AGENDA | Horários livres calculados sob demanda por um serviço de disponibilidade compartilhado | Architecture | 120 | [Link](./potential-adrs/must-document/AGENDA/calculo-de-horarios-livres-sob-demanda.md) |
| AGENDA | Datas e horários gravados em hora local, sem fuso, com "agora" calculado no fuso de cada clínica | Architecture | 130 | [Link](./potential-adrs/must-document/AGENDA/horarios-em-hora-local-da-clinica.md) |
| AGENDA | Conflito de horário evitado na aplicação, com lock pessimista no profissional apenas na API | Architecture | 115 | [Link](./potential-adrs/must-document/AGENDA/prevencao-de-conflito-por-lock-no-profissional.md) |
| API | API REST com versão na URL para o app do paciente | Architecture | 120 | [Link](./potential-adrs/must-document/API/api-rest-versionada-na-url.md) |
| AUTH | Token opaco do Sanctum para autenticar o app do paciente (em vez de JWT) | Security | 125 | [Link](./potential-adrs/must-document/AUTH/token-opaco-sanctum-para-o-app-do-paciente.md) |
| DATA | Eloquent (Active Record) como camada de acesso a dados | Technology / Architecture | 140 | [Link](./potential-adrs/must-document/DATA/eloquent-como-camada-de-acesso-a-dados.md) |
| DATA | Horários de agenda gravados em hora local da clínica, sem fuso | Architecture | 125 | [Link](./potential-adrs/must-document/DATA/horarios-em-hora-local-da-clinica-sem-fuso.md) |
| DATA | PostgreSQL como banco de dados relacional único | Technology / Architecture | 145 | [Link](./potential-adrs/must-document/DATA/postgresql-como-banco-relacional-unico.md) |
| FILES | Anexos em armazenamento de objetos (S3) com download por URL temporária | Architecture | 115 | [Link](./potential-adrs/must-document/FILES/anexos-no-s3-com-download-por-url-temporaria.md) |
| INFRA | Aplicação sem estado local, com várias instâncias atrás de balanceador | Architecture | 130 | [Link](./potential-adrs/must-document/INFRA/aplicacao-sem-estado-local-atras-de-balanceador.md) |
| INFRA | Migração da VPS única para a AWS com serviços gerenciados | Architecture | 140 | [Link](./potential-adrs/must-document/INFRA/migracao-da-vps-unica-para-aws-com-servicos-gerenciados.md) |
| INFRA | Sentry como serviço de rastreamento de erros | Technology | 115 | [Link](./potential-adrs/must-document/INFRA/sentry-para-rastreamento-de-erros.md) |
| NOTIF | Envio assíncrono de lembretes por fila Redis com worker dedicado | Architecture | 125 | [Link](./potential-adrs/must-document/NOTIF/fila-redis-com-worker-dedicado-para-envio-de-lembretes.md) |
| NOTIF | WhatsApp pela Cloud API da Meta como canal principal de lembrete, com fallback para SMS | Technology / Architecture | 120 | [Link](./potential-adrs/must-document/NOTIF/whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md) |
| PRIVACY | Criptografia por campo de CPF e notas clínicas na aplicação, com índice cego (HMAC) para busca por CPF | Security | 130 | [Link](./potential-adrs/must-document/PRIVACY/criptografia-por-campo-de-cpf-e-notas-clinicas.md) |
| TENANT | Isolamento multi-tenant com um schema PostgreSQL por clínica (substituído em 2022) | Architecture | 135 | [Link](./potential-adrs/must-document/TENANT/isolamento-por-schema-por-clinica.md) |
| TENANT | Multi-tenancy em schema único com `tenant_id` e escopo global na aplicação | Architecture | 150 | [Link](./potential-adrs/must-document/TENANT/schema-unico-com-tenant-id-e-escopo-global.md) |
| WEB | Monólito Laravel com painel renderizado no servidor (Blade), sem front-end separado | Architecture | 150 | [Link](./potential-adrs/must-document/WEB/monolito-laravel-com-painel-blade-sem-front-end-separado.md) |

## Medium Priority ADRs (consider/)

| Module | Title | Category | Score | File |
|---|---|---|---|---|
| API | Trava pessimista no profissional contra agendamento duplo pela API | Architecture | 95 | [Link](./potential-adrs/consider/API/trava-pessimista-contra-agendamento-duplo.md) |
| AUTH | Sessões do painel no Redis para rodar mais de uma instância | Architecture | 95 | [Link](./potential-adrs/consider/AUTH/sessoes-do-painel-no-redis.md) |
| DATA | Busca de pacientes no próprio PostgreSQL, sem motor de busca dedicado | Architecture / Technology | 95 | [Link](./potential-adrs/consider/DATA/busca-de-pacientes-no-postgresql-sem-motor-dedicado.md) |
| INFRA | Docker Compose com a mesma imagem para web, worker e scheduler | Architecture | 95 | [Link](./potential-adrs/consider/INFRA/docker-compose-com-mesma-imagem-para-web-worker-e-scheduler.md) |
| NOTIF | SMS via Twilio no lugar do e-mail como canal de lembrete (substituída em parte) | Technology | 95 | [Link](./potential-adrs/consider/NOTIF/sms-via-twilio-no-lugar-do-e-mail-nos-lembretes.md) |
| WEB | Busca de pacientes por nome no PostgreSQL, sem motor de busca dedicado (Scout e Meilisearch testados e revertidos) | Technology | 95 | [Link](./potential-adrs/consider/WEB/busca-de-pacientes-no-postgresql-sem-motor-de-busca-dedicado.md) |

## Summary

- High Priority: 18 ADRs
- Medium Priority: 6 ADRs
- Total: 24 ADRs
- Modules Analyzed: 10 of 10
