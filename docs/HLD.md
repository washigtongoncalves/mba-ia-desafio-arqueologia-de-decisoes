# HLD da Horalis

Este documento descreve a Horalis como ela está no código em novembro de 2025, na última mudança da aplicação (`989d7cc`). O motivo de cada escolha está nas [ADRs](adrs/README.md), e aqui ficam só os links.

A fonte principal é o código deste repositório. Quando a informação vem de uma conversa, ata ou postmortem, a fonte e a data aparecem ao lado. O que as fontes não respondem está marcado como `Needs Input`.

## Objetivo técnico

A Horalis marca consultas para clínicas. Uma única aplicação atende três necessidades:

- **Painel da clínica:** a equipe consulta a agenda, marca consultas, cadastra pacientes, muda o status dos atendimentos e guarda anexos.
- **App do paciente:** o paciente entra, vê horários livres, marca, remarca e cancela pela API. O app não está neste repositório. Aqui ele só aparece como cliente da API.
- **Lembretes:** o paciente recebe uma mensagem nas 24 horas antes da consulta, por WhatsApp ou SMS.

O desenho atende a estas condições, todas visíveis no código:

- várias clínicas dividem a mesma aplicação e o mesmo banco, e cada uma só vê os próprios dados;
- CPF e notas clínicas ficam criptografados no banco;
- a aplicação não guarda sessão nem anexo no próprio disco, então pode rodar em mais de uma instância;
- o envio de lembretes não ocupa as requisições do painel nem da API.

Em fevereiro de 2025 eram 900 clínicas ativas (`contexto/slack/geral.md`, 2025-02-03 10:00).

`Needs Input`: nenhuma fonte define metas de disponibilidade, de tempo de resposta ou de volume.

## Arquitetura geral

A Horalis é um monólito Laravel com telas em Blade ([ADR-002](adrs/ADR-002-monolito-laravel-com-blade.md)). A mesma imagem Docker roda em três containers, cada um com um comando diferente: a aplicação web, o worker da fila e o agendador.

```mermaid
flowchart LR
    equipe["Equipe da clínica<br/>(navegador)"]
    app_paciente["App do paciente"]

    subgraph horalis["Horalis"]
        nginx["nginx"]
        app["app<br/>PHP-FPM, Laravel"]
        worker["worker<br/>queue:work"]
        scheduler["scheduler<br/>schedule:work"]
        postgres[("PostgreSQL")]
        redis[("Redis")]
        s3[("Armazenamento S3")]
    end

    whatsapp["WhatsApp Cloud API"]
    twilio["Twilio"]
    sentry["Sentry"]

    equipe -->|HTTP| nginx
    app_paciente -->|"HTTP, JSON"| nginx
    nginx -->|FastCGI| app
    app -->|SQL| postgres
    app -->|"sessão, cache"| redis
    app -->|"API S3"| s3
    equipe -->|"URL pré-assinada"| s3
    scheduler -->|"SQL, leitura"| postgres
    scheduler -->|"enfileira lembretes"| redis
    worker -->|"consome a fila"| redis
    worker -->|SQL| postgres
    worker -->|HTTPS| whatsapp
    worker -->|HTTPS| twilio
    app -.->|erros| sentry
    worker -.->|erros| sentry
    scheduler -.->|erros| sentry
```

O mesmo sistema está desenhado em três níveis do modelo C4: [contexto](c4/horalis-c1.puml), [containers](c4/horalis-c2.puml) e [componentes](c4/horalis-c3.puml).

### Containers

| Container | Tecnologia | Papel |
|---|---|---|
| nginx | nginx 1.27 | Recebe o HTTP, entrega os arquivos de `public/` e repassa o resto para a aplicação |
| app | PHP 8.2 (FPM), Laravel 10 | Painel e API |
| worker | mesma imagem, `queue:work redis` | Executa os jobs das filas `notificacoes` e `default` ([ADR-004](adrs/ADR-004-fila-no-redis-com-worker-dedicado.md)) |
| scheduler | mesma imagem, `schedule:work` | Dispara `lembretes:enfileirar` a cada 10 minutos |
| PostgreSQL | PostgreSQL 16 | Guarda todos os dados das clínicas ([ADR-001](adrs/ADR-001-postgresql-como-banco-de-dados.md)) |
| Redis | Redis 7.2 | Fila, sessões do painel e cache ([ADR-004](adrs/ADR-004-fila-no-redis-com-worker-dedicado.md), [ADR-011](adrs/ADR-011-sessoes-no-redis.md)) |
| Armazenamento S3 | API do S3 | Guarda os anexos ([ADR-010](adrs/ADR-010-anexos-no-s3-com-url-pre-assinada.md)). No ambiente local, quem responde é o `adobe/s3mock` |

As fontes são `docker-compose.yml`, `docker/Dockerfile`, `docker/nginx/default.conf` e `app/Console/Kernel.php`.

### Sistemas externos

| Sistema | Uso | Onde |
|---|---|---|
| App do paciente | Cliente da API. O código dele não está neste repositório | `routes/api.php` |
| WhatsApp Cloud API (Meta) | Canal principal dos lembretes ([ADR-014](adrs/ADR-014-whatsapp-como-canal-principal.md)) | `app/Lembretes/Canais/WhatsAppCloud.php` |
| Twilio | Lembrete por SMS, quando o WhatsApp não pode ser usado ou falha ([ADR-005](adrs/ADR-005-lembretes-por-sms-via-twilio.md)) | `app/Lembretes/Canais/SmsTwilio.php` |
| Sentry | Registro de erros | `app/Exceptions/Handler.php`, `config/sentry.php` |

### Implantação

O repositório só descreve o ambiente de desenvolvimento, em `docker-compose.yml`. O que se sabe de produção vem dos rastros:

| Informação | Fonte |
|---|---|
| Roda na AWS, com o banco no RDS e o Redis no ElastiCache ([ADR-009](adrs/ADR-009-migracao-da-vps-para-a-aws.md)) | `contexto/slack/arquitetura.md`, 2021-06-07 |
| O bucket S3 dos anexos está em produção | `contexto/slack/arquitetura.md`, 2021-08-12 |
| Duas instâncias da aplicação atrás de um balanceador, uma instância de RDS e um container de worker | `docs/postmortems/2022-04-12-deploy-travado.md`, documento de 2022-04-14 |
| O RDS continuava em uso, com uma atualização agendada | `contexto/slack/arquitetura.md`, 2024-02-07 |

Em 2022, a pipeline de deploy atualizava o código nas duas instâncias, rodava as migrations e reiniciava o worker (`docs/postmortems/2022-04-12-deploy-travado.md`). O comando de migration daquela época saiu do código com a mudança para um schema único.

No ambiente local, o container `app` roda as migrations e os seeders ao subir (`docker/entrypoint.sh`). Os seeders não fazem nada se já houver uma clínica no banco.

`Needs Input`: as fontes não dizem quantas instâncias rodam hoje, como o agendador roda em produção, nem como são o deploy e o backup atuais.

## Componentes

Estes são os componentes do código da aplicação. A última coluna diz em que container cada um roda.

| Componente | Responsabilidade | Código | Roda em |
|---|---|---|---|
| Painel | Telas da equipe: agenda, agendamentos, pacientes, profissionais e lista de espera | `app/Http/Controllers/`, `resources/views/` | app |
| API v1 | Horários, agendamentos e token do paciente, em JSON ([ADR-007](adrs/ADR-007-api-rest-com-versao-na-url.md)) | `app/Http/Controllers/Api/V1/` | app |
| Autenticação | Sessão para a equipe e token do Sanctum para o paciente ([ADR-008](adrs/ADR-008-sanctum-com-token-opaco.md)) | `app/Http/Controllers/Auth/LoginController.php`, `app/Http/Controllers/Api/V1/AuthController.php` | app |
| Identificação e escopo da clínica | Descobre a clínica de quem fez a requisição e filtra as consultas ao banco por ela ([ADR-013](adrs/ADR-013-schema-unico-com-tenant-id.md)) | `app/Http/Middleware/IdentificarTenant.php`, `app/Tenancy/` | app |
| Disponibilidade | Calcula horários livres, conflitos, bloqueios e feriados | `app/Agenda/Disponibilidade.php` | app |
| Anexos | Grava no S3 e gera a URL temporária de download ([ADR-010](adrs/ADR-010-anexos-no-s3-com-url-pre-assinada.md)) | `app/Anexos/ArmazenamentoAnexos.php` | app |
| Hash do CPF | Gera o valor que permite buscar por CPF sem abrir a criptografia ([ADR-012](adrs/ADR-012-criptografia-de-campo-e-hash-do-cpf.md)) | `app/Criptografia/HashCpf.php` | app e linha de comando |
| Eventos de status e lista de espera | Registra no log cada mudança de status e, no cancelamento, marca as entradas da lista de espera | `app/Events/`, `app/Listeners/` | app |
| Comandos Artisan | O agendado procura as consultas das próximas 24 horas e enfileira os lembretes. Outros dois são manuais | `app/Console/` | scheduler e linha de comando |
| Lembretes | Monta a mensagem, escolhe o canal e envia ([ADR-006](adrs/ADR-006-interface-canal-lembrete.md)) | `app/Jobs/EnviarLembreteAgendamento.php`, `app/Lembretes/` | worker |
| Models Eloquent | Entidades, relacionamentos e criptografia dos campos | `app/Models/` | app, worker e scheduler |

Os dois comandos manuais, fora do agendador, são: `relatorios:faltas`, que mostra a taxa de faltas por profissional, e `pacientes:criptografar`, que criptografa dados gravados antes da criptografia de campo.

## Fluxo de requisição

### Painel

1. O navegador chama o nginx, que repassa a requisição ao PHP-FPM.
2. O grupo `web` abre a sessão, que fica no Redis, e confere o token de CSRF nas requisições que alteram dados.
3. O middleware `auth` exige login. Sem ele, redireciona para `/login`.
4. O middleware `tenant` busca a clínica do usuário e a guarda no `TenantContext`. Sem clínica, responde 403.
5. O controller executa. Os models com `BelongsToTenant` recebem o filtro de `tenant_id` em cada consulta e, na criação, o `tenant_id` da clínica atual.
6. A resposta volta como HTML renderizado no servidor.

Na marcação pelo painel, a aplicação recusa dia bloqueado, feriado e conflito de horário. Ela aceita data passada e horário fora da faixa de atendimento do profissional, que a API recusa.

No download de anexo, a aplicação confere se o arquivo é da clínica e redireciona o navegador para uma URL do S3 que vale 10 minutos. O arquivo não passa pela aplicação nessa hora. No envio, passa.

### Marcação pela API

```mermaid
sequenceDiagram
    participant P as App do paciente
    participant A as app
    participant B as PostgreSQL

    P->>A: POST /api/v1/agendamentos (token)
    A->>B: procura o token e o paciente
    A->>B: procura a clínica do paciente
    A->>B: abre transação e trava o profissional
    A->>B: há conflito no horário?
    alt horário ocupado
        A-->>P: 409
    else fora da agenda do profissional
        A-->>P: 422
    else horário livre
        A->>B: grava o agendamento
        opt remarcação
            A->>B: cancela o agendamento anterior
        end
        A-->>P: 201
    end
```

O diagrama deixa de fora o limite de requisições, contado no Redis, e o 404 de profissional, serviço ou agendamento inexistente.

A trava na linha do profissional faz dois pedidos simultâneos da API para o mesmo profissional esperarem um pelo outro. A remarcação usa a mesma rota, com o campo `reagendar_de`, e roda na mesma transação.

### Lembrete

```mermaid
sequenceDiagram
    participant S as scheduler
    participant R as Redis
    participant W as worker
    participant B as PostgreSQL
    participant Z as WhatsApp Cloud API
    participant T as Twilio

    loop a cada 10 minutos
        S->>B: clínicas e consultas das próximas 24 horas sem lembrete
        S->>R: marca o agendamento por 1 hora e enfileira
    end
    W->>R: retira o job
    W->>B: carrega o agendamento
    alt paciente aceita WhatsApp
        W->>Z: envia
        opt a chamada falha
            W->>T: envia por SMS
        end
    else não aceita
        W->>T: envia por SMS
    end
    W->>B: grava lembrete_enviado_em
```

A janela de 24 horas usa o fuso de cada clínica. O job leva só o id do agendamento e confere de novo se ele continua ativo e sem lembrete. Quando todos os canais que atendem o paciente falham, ou quando nenhum o atende por falta de telefone, o job tenta de novo, até 3 vezes no total, com esperas crescentes. Depois disso, vai para a tabela `failed_jobs`. Como o agendamento continua sem lembrete, o comando enfileira um job novo quando a marca de 1 hora vence, até a hora da consulta.

### Cancelamento

Toda mudança de status passa por `Agendamento::alterarStatus`, que dispara o evento `AgendamentoStatusAlterado`. Dois listeners rodam na mesma requisição, sem fila. Um registra a mudança no log. O outro, quando o novo status é cancelado, procura quem espera aquele dia, com aquele profissional ou com qualquer um, marca `avisado_em` e escreve no log. Nenhuma mensagem sai para o paciente.

## Modelo de dados

O banco tem um único schema, e as tabelas de cada clínica têm a coluna `tenant_id` ([ADR-013](adrs/ADR-013-schema-unico-com-tenant-id.md)).

```mermaid
erDiagram
    tenants ||--o{ users : "equipe"
    tenants |o--o{ profissionais : ""
    tenants |o--o{ servicos : ""
    tenants |o--o{ pacientes : ""
    profissionais ||--o{ disponibilidades : "atende em"
    profissionais |o--o{ bloqueios : "não atende em"
    pacientes ||--o{ agendamentos : "marca"
    profissionais ||--o{ agendamentos : "atende"
    servicos ||--o{ agendamentos : "define a duração"
    agendamentos ||--o{ anexos : "tem"
    pacientes ||--o{ lista_espera : "espera"
    profissionais |o--o{ lista_espera : "preferido"
    servicos |o--o{ lista_espera : "desejado"
    pacientes ||--o{ personal_access_tokens : "acessa com"
```

Para caber na página, o diagrama só liga `tenants` a quatro tabelas. `disponibilidades`, `bloqueios`, `agendamentos`, `anexos` e `lista_espera` também têm `tenant_id`. O círculo ao lado de `tenants` indica que a coluna aceita nulo naquela tabela (risco 2).

| Tabela | O que guarda | Detalhes |
|---|---|---|
| `tenants` | Clínicas | `slug` único, usado no login do app, e `timezone` |
| `users` | Equipe da clínica | E-mail único em todo o sistema; `papel` admin, recepcao ou profissional |
| `profissionais`, `servicos` | Quem atende e o quê | A duração do serviço define o fim da consulta |
| `disponibilidades` | Faixas de atendimento por dia da semana | |
| `bloqueios` | Dias sem atendimento | Sem profissional, vale para a clínica inteira |
| `pacientes` | Cadastro, senha do app e aceite do WhatsApp | `cpf` criptografado e `cpf_hash` com índice não único; e-mail único por clínica |
| `agendamentos` | Consultas | Status agendado, confirmado, cancelado, faltou ou realizado; `notas_clinicas` criptografado |
| `anexos` | Dados do arquivo | O arquivo fica no S3, no caminho `tenants/{clínica}/agendamentos/{agendamento}/` |
| `lista_espera` | Pacientes que querem uma data | `avisado_em` marca quando a vaga abriu |
| `personal_access_tokens` | Tokens do app | Tabela do Sanctum, que guarda o hash do token |
| `failed_jobs` | Jobs que esgotaram as tentativas | |
| `password_resets` | Nada | Criada pela migration padrão do Laravel. Nenhum código a usa |

Os horários de `inicio` e `fim` são gravados na hora local da clínica, sem fuso. O fuso vem de `tenants.timezone`.

O Redis guarda dados que expiram ou são consumidos: jobs, sessões, contadores do limite de requisições, as marcas que evitam enfileirar o mesmo lembrete duas vezes e a trava que impede duas execuções simultâneas do `lembretes:enfileirar`.

As fontes são `database/migrations/` e `app/Models/`.

## Interfaces públicas

### API do paciente

As rotas ficam em `routes/api.php`, com a versão na URL ([ADR-007](adrs/ADR-007-api-rest-com-versao-na-url.md)). As entradas e respostas são JSON. Menos a primeira, todas exigem o token no cabeçalho `Authorization: Bearer`.

| Rota | Função | Respostas principais |
|---|---|---|
| `POST /api/v1/auth/token` | Recebe e-mail, senha e slug da clínica e devolve o token | 201, 422 |
| `GET /api/v1/horarios` | Horários livres de um profissional, para um serviço e um dia | 200, 404, 422 |
| `GET /api/v1/agendamentos` | Agendamentos do paciente, 20 por página | 200 |
| `POST /api/v1/agendamentos` | Marca ou remarca | 201, 404, 409, 422 |
| `DELETE /api/v1/agendamentos/{id}` | Cancela um agendamento do paciente | 204, 404 |

Sem token válido, a resposta é 401. Acima do limite de requisições, é 429. O 401 e o 422 de validação dependem de o cliente enviar `Accept: application/json`. Sem esse cabeçalho, a aplicação redireciona (302). O 422 de credenciais inválidas e o de horário fora da agenda saem em JSON de qualquer forma. A clínica vem do paciente dono do token, e só o login informa o slug.

A API não tem rota para listar profissionais ou serviços, e as duas rotas que precisam desses ids os recebem prontos. Cada agendamento que o paciente já tem traz os ids do seu profissional e do seu serviço (`app/Http/Resources/AgendamentoResource.php`), mas não os dos outros. `Needs Input`: as fontes não dizem de onde o app tira esses ids.

### Painel

As rotas ficam em `routes/web.php` e respondem em HTML.

| Rota | Função |
|---|---|
| `GET /login`, `POST /login`, `POST /logout` | Entrada e saída da equipe |
| `GET /agenda` | Agenda do dia, com filtro por profissional. `GET /` redireciona para ela |
| `GET /agendamentos/novo`, `POST /agendamentos` | Novo agendamento |
| `PATCH /agendamentos/{id}/status` | Mudança de status |
| `POST /agendamentos/{id}/anexos`, `GET /anexos/{id}` | Envio e download de anexo |
| `GET /pacientes`, `GET /pacientes/{id}`, `POST /pacientes` | Lista, ficha e cadastro |
| `GET /pacientes/busca` | Busca por CPF |
| `GET /profissionais`, `GET /lista-espera` | Somente leitura |

### Operação

- `GET /health` responde `{"status": "ok"}`, sem exigir login. O risco 17 diz o que essa resposta não garante.
- Comandos: `lembretes:enfileirar`, `relatorios:faltas {clinica}` e `pacientes:criptografar`.

## Escalabilidade

- **Aplicação:** pode rodar em várias instâncias, porque a sessão fica no Redis ([ADR-011](adrs/ADR-011-sessoes-no-redis.md)) e os anexos ficam no S3 ([ADR-010](adrs/ADR-010-anexos-no-s3-com-url-pre-assinada.md)). Em agosto de 2021 voltaram a ser duas (`contexto/slack/arquitetura.md`, 2021-08-18).
- **Lembretes:** o envio fica fora das requisições, na fila. Mais workers podem consumir a mesma fila ([ADR-004](adrs/ADR-004-fila-no-redis-com-worker-dedicado.md)). O compose tem um.
- **Agendador:** `withoutOverlapping` impede que uma execução comece antes de a anterior acabar. A marca de 1 hora no cache evita enfileirar o mesmo agendamento duas vezes nesse prazo.
- **Banco:** todas as clínicas dividem o mesmo banco e as mesmas tabelas. As migrations rodam uma vez só, e não uma vez por clínica ([ADR-013](adrs/ADR-013-schema-unico-com-tenant-id.md)). `config/database.php` não separa leitura e escrita.
- **Índices:** as tabelas das clínicas têm índice em `tenant_id`, e `agendamentos` tem também em profissional e início, e em convênio.
- **API:** o limite é de 60 requisições por minuto, por paciente. No login, que ainda não tem paciente, é por IP (`app/Providers/RouteServiceProvider.php`). Requisições sem token válido são recusadas antes de entrar na conta.

Os números de volume e tempo que aparecem nas fontes são avulsos, e só o primeiro é recente:

| Número | Fonte |
|---|---|
| 900 clínicas ativas | `contexto/slack/geral.md`, 2025-02-03 |
| Cerca de 30 mil pacientes na maior clínica | `contexto/slack/geral.md`, 2023-06-06 |
| Cerca de 41 mil arquivos de anexo | `contexto/slack/arquitetura.md`, 2021-08-18 |
| 3 segundos para enfileirar os lembretes | `contexto/slack/arquitetura.md`, 2020-02-17 |

`Needs Input`: as fontes não trazem teste de carga, volume de requisições nem tempo de resposta atual.

## Segurança

**Acesso**

- A equipe entra com e-mail e senha, e a sessão fica no Redis ([ADR-011](adrs/ADR-011-sessoes-no-redis.md)). O cookie de sessão não é acessível por JavaScript.
- O paciente entra com e-mail, senha e clínica e recebe um token opaco do Sanctum ([ADR-008](adrs/ADR-008-sanctum-com-token-opaco.md)).
- As senhas são guardadas com bcrypt.
- A API aceita chamadas de páginas de qualquer origem (`config/cors.php`).
- Não há rota para recuperar senha, nem da equipe nem do paciente.

**Isolamento entre clínicas**

- O isolamento é lógico: um escopo global do Eloquent filtra por `tenant_id` ([ADR-013](adrs/ADR-013-schema-unico-com-tenant-id.md)).
- Os formulários do painel conferem se paciente, profissional e serviço são da mesma clínica.
- `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php` cobre paciente, agenda, busca por CPF, anexo e cancelamento pela API com duas clínicas.

**Dados pessoais e de saúde**

- CPF e notas clínicas são criptografados pela aplicação, com a `APP_KEY`. A busca por CPF usa um hash com outra chave, a `CPF_HASH_KEY` ([ADR-012](adrs/ADR-012-criptografia-de-campo-e-hash-do-cpf.md)).
- Nome, telefone, e-mail e data de nascimento ficam em texto claro no banco.
- O link de um anexo expira em 10 minutos ([ADR-010](adrs/ADR-010-anexos-no-s3-com-url-pre-assinada.md)). O envio aceita PDF, JPG, PNG e TXT de até 10 MB.
- O Sentry está configurado para não enviar dados pessoais por padrão (`send_default_pii`, em `config/sentry.php`).

**Infraestrutura, segundo os rastros**

- Em maio de 2022, o disco do banco na AWS era criptografado (`contexto/emails/2022-05-03-dpo-criptografia.md`).
- Em agosto de 2021, o bucket dos anexos foi planejado com bloqueio de acesso público, criptografia e uma permissão da aplicação só para gravar e ler. Dois dias depois, o bucket e a permissão estavam prontos (`contexto/slack/arquitetura.md`, 2021-08-10 e 2021-08-12).

**Segredos:** as chaves e credenciais vêm de variáveis de ambiente, listadas em `.env.example`. Em 2020, antes da AWS, as credenciais do Twilio ficavam no arquivo de ambiente de produção (`contexto/slack/arquitetura.md`, 2020-03-11). `Needs Input`: as fontes não dizem onde os segredos ficam hoje.

## Observabilidade

| Sinal | O que existe | Onde |
|---|---|---|
| Erros | Exceções não tratadas vão para o Sentry, quando o DSN está configurado | `app/Exceptions/Handler.php` |
| Logs | Laravel. No `.env.example`, saem no `stderr` do container | `config/logging.php` |
| Mudança de status | Agendamento, clínica, status anterior, status novo e quem mudou | `app/Listeners/RegistrarMudancaDeStatus.php` |
| Falha de canal | Um aviso no log para cada canal que falha, com o id do paciente e o erro | `app/Lembretes/CanalComFallback.php` |
| Jobs perdidos | Tabela `failed_jobs` | `config/queue.php` |
| Verificação de vida | `GET /health` | `routes/web.php` |
| Rastreamento | O SDK do Sentry suporta, mas o `.env.example` deixa a amostragem em zero | `config/sentry.php` |

No log de mudança de status, `usuario_id` recebe o id de quem está logado. Pelo painel é um membro da equipe, e pela API é um paciente. O registro não diz qual dos dois.

O sistema não publica métricas próprias, como tamanho da fila ou lembretes enviados por canal. O postmortem de 2022 previa um alerta no Sentry para o mesmo erro repetido (`docs/postmortems/2022-04-12-deploy-travado.md`). `Needs Input`: as fontes não mostram se ele foi criado.

## Riscos

Estes riscos foram encontrados na leitura do código e dos rastros. Cada um diz o que acontece hoje e onde se confirma. Não há proposta de correção, porque decidir isso cabe ao time.

### Isolamento e acesso

1. **O filtro por clínica some quando não há clínica definida.** O `TenantScope` só filtra com o `TenantContext` preenchido, e o worker e os comandos rodam sem ele. `lembretes:enfileirar` e `relatorios:faltas` filtram por `tenant_id` à mão, e `pacientes:criptografar` percorre todas as clínicas. Um job ou comando novo que esqueça esse filtro lê os dados de todas as clínicas, sem erro. Nenhum teste cobre os lembretes com duas clínicas. Fontes: `app/Tenancy/TenantScope.php`, `app/Console/Commands/` e `tests/Feature/Lembretes/`.
2. **O `tenant_id` aceita nulo em 7 tabelas.** São `profissionais`, `servicos`, `disponibilidades`, `bloqueios`, `pacientes`, `agendamentos` e `anexos`. O banco não impede um registro sem clínica, e o painel e a API não o mostram. Fonte: `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`.
3. **O token da API não expira e nada o revoga.** `expiration` é nulo, e nenhum código apaga tokens. Cada login cria mais um, mesmo no mesmo aparelho. Fontes: `config/sanctum.php` e `app/Http/Controllers/Api/V1/AuthController.php`.
4. **O papel do usuário é gravado, mas nenhuma rota o confere.** Qualquer pessoa da equipe acessa tudo na sua clínica, inclusive as notas clínicas na ficha do paciente. Fontes: `app/Models/User.php`, `routes/web.php` e `resources/views/pacientes/show.blade.php`.
5. **O login do painel não limita tentativas.** O limite de requisições vale só para o grupo `api`. Fontes: `app/Http/Kernel.php` e `app/Http/Controllers/Auth/LoginController.php`.
6. **Nenhum proxy é confiável.** Até julho de 2023 a aplicação confiava em todos. O upgrade do Laravel (`40d1dc9`) removeu essa configuração. Se produção ainda usa o balanceador de 2022, a aplicação vê o endereço dele no lugar do endereço do cliente. Nesse caso, os logins da API que chegam pelo mesmo endereço do balanceador dividem o limite de 60 por minuto. Fonte: `app/Http/Middleware/TrustProxies.php`.

### Agenda

7. **O painel pode marcar dois pacientes no mesmo horário.** Ele confere o conflito e grava em seguida, sem trava nem transação. A trava que a API usa não protege contra uma gravação simultânea pelo painel. Fontes: `app/Http/Controllers/AgendamentoController.php` e `app/Http/Controllers/Api/V1/AgendamentoController.php`.
8. **O status muda sem nenhuma regra de transição.** Um agendamento cancelado pode voltar a agendado sem nova checagem de conflito, mesmo que o horário já tenha sido ocupado. Pela API, o paciente pode cancelar uma consulta já marcada como falta ou realizada, que então sai do relatório de faltas. Fontes: `app/Models/Agendamento.php`, `app/Http/Controllers/AgendamentoController.php`, `app/Http/Controllers/Api/V1/AgendamentoController.php` e `app/Console/Commands/RelatorioFaltas.php`.
9. **Os feriados móveis param em 2020.** Carnaval, Sexta-feira Santa e Corpus Christi deixaram de bloquear a agenda a partir de 2021. Fonte: `config/feriados.php`.
10. **A lista de espera não avisa ninguém.** O aviso só marca a data e escreve no log. Também não há tela, rota ou comando que cadastre alguém na lista. Fontes: `app/Listeners/AvisarListaEspera.php` e `routes/web.php`.

### Lembretes

11. **Um lembrete pode sair duas vezes.** O job envia a mensagem e só depois grava `lembrete_enviado_em`. Se falhar entre os dois passos, a nova tentativa envia de novo. Em março de 2024 isso aconteceu por diferença de tempo limite entre o job e o worker: “o worker matava o job antes, ele voltava pra fila, e às vezes o SMS já tinha saído” (`contexto/slack/arquitetura.md`, 2024-03-12 09:52, Thiago Fonseca). Os tempos foram ajustados, mas a ordem dos passos é a mesma. Fonte: `app/Jobs/EnviarLembreteAgendamento.php`.
12. **Uma mensagem de WhatsApp não entregue não aciona o SMS.** A troca de canal depende do erro na chamada. Se a Meta aceita a mensagem e não a entrega, a Horalis não fica sabendo e registra o lembrete como enviado. Não há rota que receba o retorno da entrega. Fontes: `app/Lembretes/CanalComFallback.php` e `routes/api.php`.
13. **Sem configuração, o lembrete vai só para o log.** O driver padrão dos dois canais é `log`. Se a variável de ambiente faltar, o telefone e a mensagem vão para o log, nada chega ao paciente e o lembrete fica marcado como enviado. Se faltar só a do WhatsApp, quem aceitou WhatsApp também não recebe o SMS, porque o log conta como envio feito. Fontes: `config/lembretes.php` e `app/Lembretes/Canais/LogCanal.php`.
14. **O aceite do WhatsApp só é gravado no cadastro.** Não há tela nem rota para o paciente ou a clínica mudarem essa escolha depois. Em setembro de 2023, a previsão era que “no app entra na próxima versão” (`contexto/slack/geral.md`, 2023-09-12 10:09, Beatriz Nogueira), mas a API não tem esse campo. Fonte: `app/Http/Controllers/PacienteController.php`.
15. **O job não leva a clínica.** A ata da unificação previa que “os jobs carregam o `tenant_id` no payload” (`contexto/atas/2022-05-20-reuniao-tenancy.md`). O `EnviarLembreteAgendamento` leva só o id do agendamento e o busca sem filtro de clínica. Fonte: `app/Jobs/EnviarLembreteAgendamento.php`.

### Operação

16. **O Redis é um ponto único de falha.** Ele concentra fila, sessões e cache. Sem ele, a equipe perde o acesso ao painel, os lembretes param e a API falha ao contar o limite de requisições. Fontes: `config/queue.php`, `config/session.php` e `config/cache.php`.
17. **O `/health` não testa o banco nem o Redis.** A rota devolve um texto fixo, então responde ok mesmo com o banco fora do ar. Com o Redis fora, ela responde 500, mas por efeito indireto: está no grupo `web`, que abre a sessão antes. Fontes: `routes/web.php`, `app/Providers/RouteServiceProvider.php` e `app/Http/Kernel.php`.
18. **Vários cadastros não têm tela nem comando.** Clínica, usuário, profissional, serviço, disponibilidade e bloqueio só são criados pelos seeders, que são dados de exemplo. Havia um comando para criar clínica, removido em `827b1b7`. `Needs Input`: as fontes não dizem como eles são criados em produção hoje. Fontes: `routes/web.php`, `app/Console/Commands/` e `database/seeders/`.
19. **A infraestrutura de produção não está no repositório.** Não há definição do ambiente da AWS nem da pipeline de deploy, então o que este HLD diz sobre produção depende de conversas e de um postmortem antigos. A DPO recomendou “restringir quem tem acesso direto ao banco de produção e manter esse acesso registrado” (`contexto/emails/2022-05-03-dpo-criptografia.md`, 2022-05-03, Paula Mendes), e nenhuma fonte mostra se isso foi feito. Fonte: `docker-compose.yml`.
20. **O documento de arquitetura do repositório é de 2019.** `docs/ARQUITETURA.md` descreve isolamento, lembretes, anexos, sessões e infraestrutura que já foram trocados. Quem começar por ele vai entender o sistema errado. As decisões que o mudaram estão no [índice das ADRs](adrs/README.md).
