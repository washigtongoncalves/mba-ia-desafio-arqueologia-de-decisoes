# Potential ADR: Envio assíncrono de lembretes por fila Redis com worker dedicado

**Module**: NOTIF
**Category**: Architecture
**Priority**: Must Document (Score: 125)
**Date Identified**: 2026-12-22

---

## What Was Identified

O comando agendado apenas seleciona os agendamentos das próximas 24 horas e despacha um job `EnviarLembreteAgendamento` por lembrete na fila `notificacoes`, em Redis. Um processo separado (`worker`, `queue:work redis --queue=notificacoes,default`) faz o envio. A duplicidade é contida em três pontos: `withoutOverlapping` no schedule, `Cache::add` por agendamento (validade de 1 hora) e a checagem de `lembrete_enviado_em` no job.

Substitui o desenho de 2019: comando `lembretes:enviar` no cron a cada 10 minutos, enviando e-mail por SMTP de forma síncrona (`2187466`, ata de 2019-04-02; no Slack, 2019-06-03: "por enquanto síncrono mesmo, são 3 clínicas"). Em fevereiro de 2020 uma execução levou 14 minutos, a seguinte começava antes de a anterior terminar, e pacientes receberam o lembrete duas ou três vezes (Slack #arquitetura, 2020-02-11).

A decisão foi introduzida entre 2020-02-12 e 2020-02-27 (`e4cf1d5`, `2fb26b9`, `d79772d`, `6252025`, `8142e75`) e continua em vigor no HEAD.

## Why This Might Deserve an ADR

- **Impact**: acrescenta Redis e um processo worker à infraestrutura; define como todo trabalho assíncrono é executado. O Redis passou depois a ser usado também para cache e sessões (`4e96d46`, 2021-08).
- **Trade-offs**: o envio deixa de bloquear o scheduler (o enfileiramento caiu para 3 segundos, Slack 2020-02-17), em troca de mais um serviço e de entrega que pode se repetir quando um job é interrompido depois de o provedor aceitar a mensagem (Slack, 2024-03-12).
- **Complexity**: a ordem `timeout` do job (30 s) < `--timeout` do worker (60 s) < `retry_after` (90 s) precisa ser mantida.
- **Team Knowledge**: quem cria um job precisa conhecer essa relação e o fato de o worker rodar sem contexto de tenant.
- **Future Implications**: o caminho natural para novos envios (lista de espera, push) é esta fila.
- **Temporal Context**: estável há mais de 6 anos; só os parâmetros de resiliência mudaram.

Pontuação: base 75 (serviço de infraestrutura, Redis) + escopo 15 + custo de mudança 15 + conhecimento do time 20 = 125.

## Evidence Found in Codebase

### Key Files
- [`app/Console/Commands/EnfileirarLembretes.php`](../../../../../../../app/Console/Commands/EnfileirarLembretes.php) - Linhas 21-38
  - Itera as clínicas, calcula a janela no fuso de cada uma e despacha um job por agendamento
- [`app/Jobs/EnviarLembreteAgendamento.php`](../../../../../../../app/Jobs/EnviarLembreteAgendamento.php) - Linhas 17-39
  - `tries`, `timeout`, `backoff`, fila `notificacoes` e checagem de reenvio
- [`app/Console/Kernel.php`](../../../../../../../app/Console/Kernel.php) - Linha 15
- [`docker-compose.yml`](../../../../../../../docker-compose.yml) - Linhas 40-46 (`worker` e `scheduler`)
- [`config/queue.php`](../../../../../../../config/queue.php) - Linhas 65-72 (`retry_after` 90); 103-107 (jobs falhos no banco)

### Code Evidence
```php
// app/Console/Commands/EnfileirarLembretes.php
if (Cache::add("lembretes:enfileirado:{$id}", true, now()->addHour())) {
    EnviarLembreteAgendamento::dispatch($id);
}

// app/Jobs/EnviarLembreteAgendamento.php
public $tries = 3;
public $timeout = 30;
public $backoff = [30, 120, 300];
```

### Impact Analysis
- Introduced: 2020-02-12/13 (`e4cf1d5`, `2fb26b9`)
- Modified: comando com 6 commits (2020-02 a 2025-04) e job com 8 (2020-02 a 2025-04)
- Last change: 2025-04-15, `c068e49` ("lembrete para agendamento confirmado")
- Affects: `app/Jobs`, `app/Console`, `config/queue.php`, `docker-compose.yml`
- Recent themes: correção de fuso (`81c9949`), resiliência (`83763e2`: de `tries=5`/`timeout=120` para 3/30 com `backoff`, depois de jobs presos e SMS repetidos com o Twilio instável)

### Alternatives (if observable)
Todas no Slack #arquitetura:
- **Apenas `withoutOverlapping` como paliativo**: rejeitado como solução única, porque resolve a duplicação mas atrasa os lembretes (2020-02-11). Entrou junto com a fila.
- **Driver `database`**: rejeitado pelo polling e lock na tabela `jobs` sobre um Postgres já apertado na VPS, e pela dúvida de em qual schema a tabela ficaria (2020-02-12).
- **SQS**: rejeitado porque o sistema não estava na AWS; "se um dia a gente for pra lá a gente revê" (2020-02-12). A migração para a AWS terminou em 2021-06 e não há registro de revisão.

## Questions to Address in ADR (if created)

- Qual garantia de entrega o sistema pretende ter (ao menos uma vez ou no máximo uma vez)?
- A escolha contra SQS continua válida depois da ida para a AWS?
- O que deve acontecer com um lembrete cujas tentativas se esgotam?

## Related Potential ADRs
- [WhatsApp Cloud API como canal principal](./whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)
- [SMS via Twilio no lugar do e-mail](../../consider/NOTIF/sms-via-twilio-no-lugar-do-e-mail-nos-lembretes.md)

## Additional Notes
- **Divergência com a documentação**: a ata de 2022-05-20 diz que "os jobs carregam o `tenant_id` no payload". O commit `827b1b7` removeu o `tenantId` do job; hoje ele carrega só `agendamentoId`, roda sem `TenantContext` (escopo global inativo) e o comando filtra `tenant_id` manualmente. Interessa ao módulo TENANT.
- A chave de deduplicação expira em 1 hora. Se as tentativas falharem e `lembrete_enviado_em` continuar nulo, o agendamento volta a ser enfileirado enquanto estiver na janela (inferência pela leitura do código, não executada).
- A validade de 1 hora e a lista `backoff` não têm justificativa registrada além da mensagem de 2024-03-12 para os valores dos jobs.
- Até 2021-08-17 o `.env.example` usava `CACHE_DRIVER=file`, então o lock criado em 2020-02 provavelmente era local ao servidor (a configuração de produção não está no repositório).
- `docs/ARQUITETURA.md` ainda descreve o envio síncrono por cron.
