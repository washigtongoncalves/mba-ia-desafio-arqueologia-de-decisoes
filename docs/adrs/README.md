# Decisões arquiteturais da Horalis

Uma ADR (Architecture Decision Record) registra uma decisão de arquitetura: o contexto, as opções, o motivo e as consequências. Esta pasta reúne as que moldaram a Horalis, de 2019 a 2023, reconstruídas a partir do código, do histórico do git e dos rastros que sobraram: atas, e-mail, Slack, documento de arquitetura e postmortem. De 2024 e 2025, nenhuma mudança encontrada pediu ADR.

- [Linha do tempo](#linha-do-tempo): todas as ADRs, em ordem
- [Relações](#relações): quais decisões substituem, emendam ou dependem de outras
- [Candidatos descartados](#candidatos-descartados): o que foi avaliado e ficou sem ADR, com o motivo

## Como ler

- **Status:** `Accepted` é uma decisão em vigor. `Superseded` foi substituída por outra, e a ADR diz qual.
- **Data:** o dia da conversa que fechou a decisão. Quando essa conversa não existe nas fontes, vale o registro mais próximo: o commit inicial na 001, o anúncio da migração concluída na 009 e o anúncio do novo canal na 014.
- **`Needs Input`:** as fontes não respondem, e a ADR diz qual pergunta falta responder.

Para saber quais decisões valem hoje, comece pelas `Accepted`. O retrato do sistema atual está no [HLD](../HLD.md). A 005 continua em vigor, mas precisa ser lida com a 014, que a emenda.

## Linha do tempo

| Nº | Título | Status | Data | Em uma frase |
|---|---|---|---|---|
| 001 | [PostgreSQL como banco de dados](ADR-001-postgresql-como-banco-de-dados.md) | Accepted | 2019-04-01 | O sistema usa PostgreSQL desde o primeiro commit. O motivo não está registrado. |
| 002 | [Monólito Laravel com telas em Blade](ADR-002-monolito-laravel-com-blade.md) | Accepted | 2019-04-02 | Uma aplicação só, em PHP com Laravel, com as telas montadas no servidor. |
| 003 | [Um schema do PostgreSQL por clínica](ADR-003-um-schema-por-clinica.md) | Superseded | 2019-04-02 | Cada clínica tem as próprias tabelas, num schema separado. Substituída pela 013. |
| 004 | [Fila no Redis com worker dedicado](ADR-004-fila-no-redis-com-worker-dedicado.md) | Accepted | 2020-02-12 | Os lembretes vão para uma fila, e um processo separado faz os envios. |
| 005 | [Lembretes por SMS via Twilio](ADR-005-lembretes-por-sms-via-twilio.md) | Accepted | 2020-03-10 | O SMS substitui o e-mail nos lembretes. Emendada pela 014, que o torna reserva. |
| 006 | [Interface `CanalLembrete` entre o job e os canais de envio](ADR-006-interface-canal-lembrete.md) | Accepted | 2020-03-10 | O código que envia o lembrete não sabe por qual canal ele sai. |
| 007 | [API REST com versão na URL](ADR-007-api-rest-com-versao-na-url.md) | Accepted | 2021-02-17 | O app do paciente usa uma API em `/api/v1`, dentro do mesmo monólito. |
| 008 | [Autenticação da API com Sanctum e token opaco](ADR-008-sanctum-com-token-opaco.md) | Accepted | 2021-02-17 | O app se identifica com um token guardado no banco. |
| 009 | [Migração da produção da VPS para a AWS](ADR-009-migracao-da-vps-para-a-aws.md) | Accepted | 2021-06-07 | A produção sai de um servidor único e vai para a AWS, onde o banco e o Redis são gerenciados. O motivo não está registrado. |
| 010 | [Anexos no S3 com URL pré-assinada](ADR-010-anexos-no-s3-com-url-pre-assinada.md) | Accepted | 2021-08-10 | Os anexos saem do disco do servidor, e cada download usa um link temporário. |
| 011 | [Sessões do painel no Redis](ADR-011-sessoes-no-redis.md) | Accepted | 2021-08-10 | As sessões saem do disco do servidor e passam a valer em qualquer instância. |
| 012 | [Criptografia de campo e hash do CPF](ADR-012-criptografia-de-campo-e-hash-do-cpf.md) | Accepted | 2022-05-04 | A aplicação criptografa CPF e notas clínicas, e a busca por CPF usa um hash. |
| 013 | [Schema único com `tenant_id` e escopo global](ADR-013-schema-unico-com-tenant-id.md) | Accepted | 2022-05-20 | Todas as clínicas ficam nas mesmas tabelas, com um filtro automático por clínica. |
| 014 | [WhatsApp como canal principal, com SMS de fallback](ADR-014-whatsapp-como-canal-principal.md) | Accepted | 2023-09-12 | O lembrete vai por WhatsApp para quem aceitou. Sem aceite, ou se o envio falhar, vai por SMS. |

## Relações

A seta sai da ADR que declara a relação. Quando a relação aparece nas duas ADRs, como na substituição e na emenda, a seta sai da mais nova.

```mermaid
flowchart LR
    ADR001["001 PostgreSQL"]
    ADR002["002 Monólito Laravel"]
    ADR003["003 Um schema por clínica (Superseded)"]
    ADR004["004 Fila no Redis"]
    ADR005["005 SMS via Twilio"]
    ADR006["006 Interface de canal"]
    ADR007["007 API REST"]
    ADR008["008 Sanctum"]
    ADR009["009 VPS para AWS"]
    ADR010["010 Anexos no S3"]
    ADR011["011 Sessões no Redis"]
    ADR012["012 Criptografia de campo"]
    ADR013["013 Schema único"]
    ADR014["014 WhatsApp"]

    ADR013 ==>|supersedes| ADR003
    ADR014 ==>|amends| ADR005
    ADR003 -->|depends on| ADR001
    ADR005 -->|depends on| ADR006
    ADR007 -->|depends on| ADR002
    ADR008 -->|depends on| ADR007
    ADR010 -->|depends on| ADR009
    ADR011 -->|depends on| ADR004
    ADR011 -->|depends on| ADR009
    ADR013 -->|depends on| ADR012
    ADR014 -->|depends on| ADR006
    ADR004 -.->|relates to| ADR003
    ADR006 -.->|relates to| ADR004
    ADR008 -.->|relates to| ADR013
    ADR010 -.->|relates to| ADR011
```

| Termo | Significado |
|---|---|
| `supersedes` | substitui a outra, que deixa de valer |
| `amends` | muda parte da outra, que continua valendo |
| `depends on` | só funciona ou só faz sentido com a outra |
| `relates to` | as duas se afetam, sem que uma dependa da outra |

## Candidatos descartados

Uma decisão pede ADR quando passa nos 3 Es:

1. **Estrutural:** muda como o sistema é construído ou como as partes se ligam.
2. **Evidente:** outros engenheiros vão precisar entender o porquê.
3. **Estável:** dura meses ou anos.

Cada candidato abaixo falhou em pelo menos um. A última coluna diz em qual.

| Candidato | Evidência | Por que ficou de fora |
|---|---|---|
| Busca de pacientes com Scout e Meilisearch | `a08461f`, `0494bd3` e `8629f57`, desfeitos em `a9de541`, `307e564` e `c99efbb`; `contexto/slack/geral.md` (2023-05-09 11:10, Rafael Lima): “ok, mas é teste. duas semanas e a gente decide” | Não é **estável**: foi um teste, desfeito por inteiro três semanas depois. A busca voltou ao que era, no PostgreSQL da 001. |
| Horários gravados em hora local, sem fuso | `9657955`, `fb963ec`, `3b304c1`, `a00525b`, `81c9949`; `app/Http/Resources/AgendamentoResource.php`; `contexto/slack/geral.md` (2022-11-08 21:53, Juliana Prado): “o horário do agendamento tá gravado no horário de Brasília” | Não é **estrutural**: é uma convenção de formato. Ela aparece também no fuso de cada clínica e nas datas que a API troca com o app, mas não cria componente nem define como eles se ligam. É o caso mais próximo de virar ADR: dura desde 2019 e contribuiu para um incidente em 2022, quando um comando comparou esses horários com a hora em UTC (consequências da 013). Nenhuma fonte discute a escolha. |
| Trava contra agendamento duplo na API | `7be0a67`; `docs/ARQUITETURA.md`: “Não deixamos dois agendamentos do mesmo profissional se sobreporem.” | Não é **estrutural**: é uma correção dentro de um método da API, para uma regra que já existia. |
| Serviço `Disponibilidade` e cálculo de horários livres a cada consulta | `c1f87bc`, `e3b2252`, `8cd4f7d` | Não é **estrutural**: o cálculo é a lógica da funcionalidade, e o serviço de 2025 reúne esse cálculo, que estava na API, e as checagens repetidas no painel e na API. A recusa de marcação fora da agenda, que veio junto, está na 007. |
| Evento `AgendamentoStatusAlterado` | `8aad4ed`, `9c5c3ab`, `3f24942` | Não é **estrutural**: organiza o código por dentro, com um recurso padrão do Laravel. O registro no log e a marcação da lista de espera usam o evento, dentro da mesma aplicação e da mesma requisição. Nenhum rastro discute a escolha. |
| Eloquent como acesso a dados | `c5c258b` | Não é **evidente**: vem com o Laravel, e o porquê é o da 002. O que passou a depender dele está na 012 e na 013. |
| Sentry para erros | `2bc64ae` | Não é **estrutural**: a aplicação envia as exceções a partir de um ponto só, `app/Exceptions/Handler.php`, e nenhuma outra parte depende disso. |
| Atualizações de Laravel, PHP, PostgreSQL e Redis | `5f57d55`, `2069974`, `ea99585`, `9cae2ef`, `3962b4f`, `40d1dc9`, `c83bd4a`; `contexto/slack/arquitetura.md` (2023-07-05 10:00, Rafael Lima): “laravel 10 + php 8.2 rodando em staging” | Não é **estrutural**: as peças continuam as mesmas, em versão nova. O `40d1dc9` também mudou a imagem Docker e a configuração de proxy, e nenhum rastro trata isso como decisão. A do proxy está na 009. |
| Tempo limite, tentativas e espera do job de lembrete | `83763e2`; `contexto/slack/arquitetura.md` (2024-03-12 09:55, Thiago Fonseca): “vou ajustar no `EnviarLembreteAgendamento`” | Não é **estrutural**: ajusta parâmetros da fila que a 004 criou. |
| Correção dos lembretes adiantados | `81c9949`; `contexto/slack/geral.md` (2022-11-08 21:52, Juliana Prado): “a comparação de horário tá sendo feita em UTC” | Não é **estrutural**: é correção de um erro. A causa está nas consequências da 013. |
| Remoção do canal de e-mail | `5b4aca3` | Não é **evidente**: apaga uma classe que ficou sem uso em `16d93d2`, o commit da 014. |
| VPS como hospedagem em 2019 | `48fa4b5`; `contexto/atas/2019-04-02-kickoff-tecnico.md`: “Hospedagem: uma VPS contratada pelo Rafael” | Não é **estrutural**: a ata só registra onde o MVP ficou hospedado, e no repositório isso eram scripts de deploy e de tarefas agendadas. O que mudou o sistema foi sair dela (009) e, depois, rodar em duas instâncias (010 e 011). |
| Scheduler em contêiner próprio | `d93c79b` | Não é **estrutural**: muda quem dispara as tarefas agendadas, sem mexer no código. Nenhuma fonte discute a escolha. |
| Docker Compose com a mesma imagem para app, worker e scheduler | `c5c258b`, `e4cf1d5`, `d93c79b`, `40d1dc9` | Não é **estrutural**: monta o ambiente de desenvolvimento. Os três usam o mesmo Dockerfile e, desde `40d1dc9`, a mesma imagem. O worker separado, que muda o sistema, está na 004. |
| Troca do php-cs-fixer pelo Pint | `d179407`, `97ab0bf`; `contexto/slack/geral.md` (2023-01-10 10:00, Marcos Teixeira): “troquei o php-cs-fixer pelo Pint (o formatador oficial do laravel)” | Não é **estrutural**: só muda a formatação do código. |

## Como a pesquisa foi feita

- [Base de evidências](processo/evidencias.md): commits, arquivos e rastros de cada decisão, com divergências e lacunas
- [Diário do processo](processo/diario.md): prompts, revisões e erros da IA
