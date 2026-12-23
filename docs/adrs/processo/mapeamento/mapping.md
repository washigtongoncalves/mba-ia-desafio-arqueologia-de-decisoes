# Codebase Architecture Mapping

Retrato do HEAD `683762f`. O código descrito aqui vai até `989d7cc` (2025-11-18); os dois commits seguintes (`c6caa5f`, `683762f`) acrescentam `contexto/` e o enunciado. Caminhos relativos à raiz do projeto. Mapeamento por leitura estática: a aplicação e os testes não foram executados.

## Project Overview

- **Nome:** Horalis
- **Propósito:** SaaS de agendamento para clínicas: painel da recepção e dos profissionais, API do app do paciente e lembretes de consulta.
- **Tipo:** monólito multi-tenant, com três processos da mesma imagem (web, worker e scheduler). O app do paciente é cliente externo e não está no repositório.
- **Linguagem e framework:** PHP 8.2, Laravel 10 (Blade no painel, JSON em `/api/v1`).
- **Histórico:** de 2019-04-01 (`c5c258b`) a 2025-11-18 no código.
- **Tamanho:** 196 arquivos versionados; `app/` tem 62.

## Technology Stack

| Camada | Tecnologia (versão) | Evidência |
|---|---|---|
| Linguagem | PHP 8.2 (imagem `php:8.2.34-fpm-bookworm`) | `composer.json`, `docker/Dockerfile` |
| Framework | `laravel/framework` v10.50.3 | `composer.lock` |
| Interface web | Blade e CSS estático, sem build de JavaScript | `resources/views/`, `public/css/painel.css` |
| API | REST com versão na URL (`/api/v1`) | `routes/api.php` |
| Autenticação | Sessão (painel); `laravel/sanctum` v3.3.3 (app) | `config/auth.php`, `app/Models/Paciente.php` |
| ORM | Eloquent | `app/Models/` |
| Banco | PostgreSQL 16.15, schema único `public` | `docker-compose.yml`, `config/database.php` |
| Fila, cache, sessão e locks | Redis 7.2.16 via `predis/predis` v2.4.1 | `config/queue.php`, `config/cache.php`, `config/session.php` |
| Arquivos | S3 (`league/flysystem-aws-s3-v3` 3.35.3); `adobe/s3mock:4.7.0` em desenvolvimento | `config/filesystems.php`, `docker-compose.yml` |
| Mensageria externa | WhatsApp Cloud API (Meta), com fallback para SMS via Twilio | `app/Lembretes/Canais/`, `config/lembretes.php` |
| Cliente HTTP | `guzzlehttp/guzzle` 7.15.5 | `composer.lock` |
| Erros | `sentry/sentry-laravel` 4.29.0 | `app/Exceptions/Handler.php`, `config/sentry.php` |
| Servidor web | nginx 1.27.5 e PHP-FPM | `docker/nginx/default.conf` |
| Testes e formatação | PHPUnit 10.5, Pint | `phpunit.xml`, `pint.json` |

**Produção (só nos rastros, sem infraestrutura como código no repositório):** AWS com RDS, ElastiCache, S3 e duas instâncias da aplicação atrás de um balanceador (`contexto/slack/arquitetura.md`, 2021-06-07 e 2021-08-18; `docs/postmortems/2022-04-12-deploy-travado.md`). Não há arquivo de pipeline de CI ou deploy no HEAD, embora o postmortem cite uma pipeline.

## Context Notes

**Source Files:**
- `contexto/LEIA-ME.md`
- `contexto/atas/2019-04-02-kickoff-tecnico.md`
- `contexto/atas/2022-05-20-reuniao-tenancy.md`
- `contexto/emails/2022-05-03-dpo-criptografia.md`
- `contexto/slack/arquitetura.md`
- `contexto/slack/geral.md`
- `docs/ARQUITETURA.md` (julho de 2019, desatualizado)
- `docs/postmortems/2022-04-12-deploy-travado.md`
- README do projeto na versão `dafd64b` (o `README.md` da raiz no HEAD é o enunciado do desafio, não a documentação do sistema)

O `LEIA-ME.md` avisa que o material é incompleto e escrito em parte de memória. Os rastros devem ser tratados como fonte, a conferir no código e no git.

**Key Insights:**

*Architectural patterns mentioned*
- Monólito com renderização no servidor (ata de 2019-04-02).
- Multi-tenancy: schema por clínica (2019), substituído por schema único com `tenant_id` e escopo global (ata de 2022-05-20).
- Criptografia por campo com hash do CPF para busca (e-mail da DPO de 2022-05-03).
- Envio assíncrono por fila dedicada (Slack, 2020-02-12) e interface de canal de lembrete (Slack, 2020-03-10).
- REST versionado na URL com Sanctum (Slack, 2021-02-17).

*Business domains identified:* agenda (disponibilidade, bloqueio, feriado, agendamento), pacientes, profissionais e serviços, lembretes, anexos, lista de espera, relatório de faltas, clínicas (tenants).

*Technologies documented x descobertas*

| Documentado | Situação no HEAD | Evidência da mudança |
|---|---|---|
| Laravel 5.8 | Laravel 10 | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9` |
| Schema por clínica e `tenants:migrate` | Removido | `7a4da6a`, `396964c`, `08fab1a`, `f60eb60`, `827b1b7`, `d7a7363` |
| Tenant pelo cabeçalho `X-Clinica` na API | Removido; vem do dono do token | `9356b12` |
| VPS, `scripts/deploy.sh`, cron e supervisor | Removidos do repositório | `cad4e26`, `d93c79b` |
| Lembrete síncrono por e-mail (SMTP) | Fila; WhatsApp e SMS; e-mail removido | `2fb26b9`, `d79772d`, `850b301`, `8aad430`, `16d93d2`, `5b4aca3` |
| Anexos em disco local | S3 com URL temporária | `72295a3`, `1eec607`, `220dd2e` |
| Sessão em arquivo | Redis | `4e96d46` |
| MailHog no compose | Removido | `9ca4b39` |
| MinIO como S3 local | `adobe/s3mock` | `72295a3`, `23ac85a` |
| App com API GraphQL | A API construída é REST | `4381c6b` a `4f09b9c` |
| Agenda como microsserviço | Não há; `Disponibilidade` é uma classe do monólito | `e3b2252` |
| Busca com Scout e Meilisearch (teste) | Revertida | `a08461f`, `0494bd3`, `8629f57`; reverts `a9de541`, `307e564`, `c99efbb` |

*Discrepancies*
1. **Contexto de tenant no worker.** A ata de 2022-05-20 diz que "os jobs carregam o `tenant_id` no payload". `app/Jobs/EnviarLembreteAgendamento.php` carrega só `agendamentoId` e não define `TenantContext`, então o escopo global fica inativo no job. `app/Console/Commands/EnfileirarLembretes.php` filtra `tenant_id` manualmente.
2. **Motivo da unificação do banco.** A ata de 2022-05-20 registra o deploy como motivo e diz que a economia "não foi motivo da escolha". Em `contexto/slack/geral.md` (2023-10-17), Helena afirma que foi para economizar no RDS; a resposta de Thiago confirma a queda da conta, não o motivo.
3. **`docs/ARQUITETURA.md`** descreve o estado de julho de 2019 e não serve de retrato atual.
4. **Isolamento por LGPD.** O kickoff e o documento de 2019 justificam schemas separados pelo risco de um filtro esquecido; o modelo atual depende desse filtro, compensado por criptografia por campo e testes (`tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`).
5. **Feriados móveis.** `config/feriados.php` lista datas móveis apenas de 2019 e 2020.

*Lacunas (nada nos rastros examinados explica o motivo):* remoção do canal de e-mail (`5b4aca3`), troca do MinIO pelo s3mock (`23ac85a`), escolha do Sentry (`2bc64ae`), uso do `predis` como cliente Redis.

## System Modules

### Module Index

1. [TENANT] - Multi-tenancy: isolamento de dados entre clínicas
2. [AUTH] - Autenticação da equipe e do paciente
3. [WEB] - Painel Blade
4. [API] - API REST do app do paciente
5. [AGENDA] - Disponibilidade, agendamentos e lista de espera
6. [PRIVACY] - Dados pessoais e sensíveis de pacientes
7. [NOTIF] - Lembretes e processamento assíncrono
8. [FILES] - Anexos
9. [DATA] - Persistência e modelo de dados
10. [INFRA] - Execução, configuração e observabilidade

### [TENANT]: Multi-tenancy

**Purpose**: Restringir cada requisição aos dados da clínica do usuário ou paciente autenticado.
**Location**: `app/Tenancy/*`, `app/Http/Middleware/IdentificarTenant.php`, `app/Models/Tenant.php`
**Key Components**: `TenantContext` (singleton), `TenantScope`, trait `BelongsToTenant`, middleware `tenant`
**Technologies**: global scope e eventos do Eloquent
**Dependencies**: Internal: AUTH, DATA. External: nenhuma
**Patterns**: schema compartilhado com coluna discriminadora; contexto por requisição. Sem contexto definido (console, fila), o escopo não filtra. Validações usam `Rule::exists(...)->where('tenant_id', ...)`; `CriptografarDadosPacientes` usa `DB::table` sem filtro (conversão global).
**Key Files**: `app/Tenancy/BelongsToTenant.php`, `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`
**Scope**: Small - 5 arquivos de código

### [AUTH]: Autenticação

**Purpose**: Login da equipe no painel e emissão de token para o paciente no app.
**Location**: `app/Http/Controllers/Auth/LoginController.php`, `app/Http/Controllers/Api/V1/AuthController.php`, `config/auth.php`, `config/sanctum.php`
**Key Components**: guard `web` sobre `User` (papéis admin, recepcao, profissional); `Paciente` como `Authenticatable` com `HasApiTokens`
**Technologies**: sessão em Redis; Sanctum com token opaco em `personal_access_tokens`
**Dependencies**: Internal: TENANT, DATA. External: Redis
**Patterns**: dois públicos com mecanismos distintos; um token por dispositivo; clínica informada por slug no login da API. `config/sanctum.php` tem `expiration => null`. `AuthServiceProvider` não define policies, e não há checagem de `papel` nas rotas de `routes/web.php`.
**Key Files**: `routes/web.php`, `routes/api.php`, `app/Models/User.php`
**Scope**: Small - cerca de 8 arquivos

### [WEB]: Painel

**Purpose**: Telas da recepção e dos profissionais: agenda, agendamentos, pacientes, profissionais, lista de espera e anexos.
**Location**: `app/Http/Controllers/*.php`, `resources/views/*`, `routes/web.php`, `public/css/painel.css`
**Key Components**: `AgendaController`, `AgendamentoController`, `PacienteController`, `AnexoController`
**Technologies**: Blade, CSRF, sessão
**Dependencies**: Internal: AUTH, TENANT, AGENDA, FILES, PRIVACY
**Patterns**: MVC com renderização no servidor; `GET /health` para verificação de saúde
**Key Files**: `routes/web.php`, `app/Http/Controllers/AgendamentoController.php`
**Scope**: Medium - 7 controladores de painel (incluindo login), 8 views

### [API]: API do app do paciente

**Purpose**: Token, horários livres, listagem, marcação, reagendamento e cancelamento.
**Location**: `app/Http/Controllers/Api/V1/*`, `app/Http/Resources/*`, `routes/api.php`
**Key Components**: `AuthController`, `HorarioController`, `AgendamentoController`, `AgendamentoResource`
**Technologies**: REST/JSON, Sanctum, rate limit de 60 requisições por minuto
**Dependencies**: Internal: AUTH, TENANT, AGENDA. External: app do paciente (fora do repositório)
**Patterns**: versionamento na URL; transação com `lockForUpdate` no profissional e resposta 409 em conflito (`app/Http/Controllers/Api/V1/AgendamentoController.php`). O painel não usa o mesmo lock.
**Key Files**: `routes/api.php`, `tests/Feature/Api/AgendamentosTest.php`
**Scope**: Small - 5 arquivos de código

### [AGENDA]: Agenda

**Purpose**: Calcular horários livres, detectar conflito e controlar o ciclo de status do agendamento.
**Location**: `app/Agenda/*`, `app/Models/{Agendamento,Disponibilidade,Bloqueio,ListaEspera,Servico,Profissional}.php`, `app/Events/*`, `app/Listeners/*`, `config/feriados.php`
**Key Components**: `Disponibilidade` (serviço), evento `AgendamentoStatusAlterado`, listeners `RegistrarMudancaDeStatus` e `AvisarListaEspera`
**Technologies**: Carbon, eventos do Laravel (listeners síncronos)
**Dependencies**: Internal: TENANT, DATA
**Patterns**: serviço de domínio usado por painel e API; eventos para efeitos de mudança de status. O aviso da lista de espera só grava `avisado_em` e um log; não envia mensagem. Fuso por clínica em `Tenant::agora()`; `config/app.php` define o fuso global (`9657955`).
**Key Files**: `app/Agenda/Disponibilidade.php`, `app/Models/Agendamento.php`
**Scope**: Medium - cerca de 12 arquivos

### [PRIVACY]: Dados de pacientes

**Purpose**: Proteger CPF e notas clínicas mantendo a busca por CPF.
**Location**: `app/Criptografia/*`, `app/Rules/Cpf.php`, casts em `app/Models/{Paciente,Agendamento}.php`, `app/Console/Commands/CriptografarDadosPacientes.php`
**Key Components**: cast `encrypted` em `cpf` e `notas_clinicas`; `HashCpf` (HMAC-SHA256 com `CPF_HASH_KEY`); comando `pacientes:criptografar`
**Technologies**: Crypt do Laravel (`APP_KEY`)
**Dependencies**: Internal: DATA, TENANT
**Patterns**: criptografia em nível de aplicação com índice cego para busca. O driver `LogCanal` registra telefone e mensagem no log (`app/Lembretes/Canais/LogCanal.php`).
**Key Files**: `app/Models/Paciente.php`, `tests/Feature/CriptografiaTest.php`
**Scope**: Small - cerca de 6 arquivos

### [NOTIF]: Lembretes e processamento assíncrono

**Purpose**: Enfileirar e enviar lembretes nas 24 horas anteriores à consulta.
**Location**: `app/Lembretes/*`, `app/Jobs/*`, `app/Console/Commands/EnfileirarLembretes.php`, `app/Console/Kernel.php`, `config/lembretes.php`, `config/queue.php`
**Key Components**: `CanalLembrete`, `FabricaDeCanais`, `CanalComFallback`, `WhatsAppCloud`, `SmsTwilio`, `LogCanal`, job `EnviarLembreteAgendamento`
**Technologies**: fila Redis `notificacoes`; scheduler a cada 10 minutos com `withoutOverlapping`
**Dependencies**: Internal: AGENDA, TENANT. External: WhatsApp Cloud API, Twilio, Redis
**Patterns**: interface com implementações intercambiáveis, cadeia de fallback, driver `log` para desenvolvimento, lock em cache contra duplicação, `tries=3`, `timeout=30`, `backoff` de 30, 120 e 300 s; worker com `--timeout=60` e `retry_after=90`. Opt-in de WhatsApp em `pacientes.aceita_whatsapp`.
**Key Files**: `app/Lembretes/CanalComFallback.php`, `app/Jobs/EnviarLembreteAgendamento.php`
**Scope**: Medium - cerca de 12 arquivos

### [FILES]: Anexos

**Purpose**: Guardar exames e documentos do agendamento e entregá-los à equipe.
**Location**: `app/Anexos/*`, `app/Http/Controllers/AnexoController.php`, `app/Models/Anexo.php`
**Key Components**: `ArmazenamentoAnexos`
**Technologies**: disco `s3`, URL temporária de 10 minutos, `AWS_PUBLIC_ENDPOINT` para o ambiente local
**Dependencies**: Internal: TENANT, AGENDA. External: S3
**Patterns**: chave prefixada por tenant e agendamento; download por redirecionamento, sem tráfego do arquivo pela aplicação
**Key Files**: `app/Anexos/ArmazenamentoAnexos.php`
**Scope**: Small - 3 arquivos de código

### [DATA]: Persistência

**Purpose**: Esquema relacional e dados de desenvolvimento.
**Location**: `database/*`, `app/Models/*`, `config/database.php`
**Key Components**: tabelas `tenants`, `users`, `profissionais`, `servicos`, `disponibilidades`, `bloqueios`, `pacientes`, `agendamentos`, `anexos`, `lista_espera`, `personal_access_tokens`, `password_resets`, `failed_jobs`
**Technologies**: PostgreSQL, migrations e Eloquent; `ilike` na busca por nome
**Dependencies**: Internal: base dos demais módulos
**Patterns**: Active Record; chave estrangeira `tenant_id` acrescentada como anulável em `2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`; jobs falhos vão para o banco, não para o Redis
**Key Files**: `database/migrations/`
**Scope**: Medium - 26 migrations, 10 models

### [INFRA]: Execução e observabilidade

**Purpose**: Subir o ambiente, configurar processos, logs e erros.
**Location**: `docker-compose.yml`, `docker/*`, `.env.example`, `config/*`, `app/Providers/*`
**Key Components**: containers `nginx`, `app`, `worker`, `scheduler`, `postgres`, `redis`, `s3`
**Technologies**: Docker Compose, nginx, PHP-FPM, Sentry, log em `stderr`
**Dependencies**: External: Sentry
**Patterns**: mesma imagem para três processos; entrypoint aguarda o banco, roda migrations e seed; `TrustProxies` confia em qualquer proxy (`69b2887`)
**Key Files**: `docker-compose.yml`, `docker/entrypoint.sh`
**Scope**: Medium - 6 arquivos em `docker/`, 18 em `config/`

## Cross-Cutting Concerns

**Infrastructure.** Desenvolvimento em Docker Compose. A topologia de produção só aparece nos rastros e não pode ser conferida no repositório.

**Auth.** Sessão para a equipe e token Sanctum para o paciente, ambos seguidos do middleware `tenant`.

**Data Layer.** Banco único com isolamento lógico. Redis acumula fila, sessão, cache e locks. S3 guarda os anexos.

**API Layer.** Painel em HTML e API REST `/api/v1`, no mesmo monólito, compartilhando models e o serviço `App\Agenda\Disponibilidade`.

**Integrations.** WhatsApp Cloud API, Twilio, S3 e Sentry. O app do paciente é consumidor da API.

**Testes.** PHPUnit em `tests/Unit` e `tests/Feature`, com banco `horalis_test` (`phpunit.xml`, `5bedfc9`).

## Ordem sugerida para a Fase 2

1. TENANT e PRIVACY (decisões ligadas entre si, com substituição de modelo).
2. NOTIF.
3. AUTH e API.
4. FILES e INFRA.
5. AGENDA, DATA e WEB.
