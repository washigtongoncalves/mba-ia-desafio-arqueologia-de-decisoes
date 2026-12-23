# ADR-004: Fila no Redis com worker dedicado

- **Status:** Accepted
- **Data:** 2020-02-12
- **Decisores:** Rafael Lima, Marcos Teixeira, Juliana Prado
- **Relações:** relates to [ADR-003](ADR-003-um-schema-por-clinica.md)

## Contexto

Um comando agendado a cada 10 minutos buscava as consultas das próximas 24 horas e enviava os lembretes por e-mail, um por um, dentro da própria execução (`2187466`). Com três clínicas, ele “rodava em 20 segundos” (`contexto/slack/arquitetura.md`, 2020-02-11 09:21, Juliana Prado).

Em fevereiro de 2020, uma execução levou 14 minutos. A causa apontada foi o envio dentro do comando: “uma conexão smtp por e-mail, e o smtp da VPS fica lento de tarde” (`contexto/slack/arquitetura.md`, 2020-02-11 09:22, Juliana Prado). A VPS era o servidor único onde o sistema rodava. A execução seguinte começava antes de ela acabar, “e as duas pegam os mesmos agendamentos” (`contexto/slack/arquitetura.md`, 2020-02-11 09:16, Marcos Teixeira). Uma clínica reclamou que os pacientes recebiam o mesmo lembrete duas ou três vezes.

O time decidiu tirar o envio de dentro do comando. Faltava escolher onde ficaria a fila de envios e quem a processaria.

## Opções consideradas

- **Redis com um worker dedicado**, a opção escolhida (`contexto/slack/arquitetura.md`, 2020-02-12 10:25, Rafael Lima).
- **Fila numa tabela do PostgreSQL, o driver `database` do Laravel.** Era “o mais fácil, não precisa subir nada novo” (`contexto/slack/arquitetura.md`, 2020-02-12 10:12, Marcos Teixeira). Descartada porque o worker consultaria e travaria a tabela o tempo todo: “isso pesaria no Postgres, que já fica apertado na VPS de tarde” (`contexto/slack/arquitetura.md`, 2020-02-12 10:15, Rafael Lima). Também não estava claro em qual schema a tabela ficaria (`contexto/slack/arquitetura.md`, 2020-02-12 10:16, Rafael Lima).
- **Amazon SQS.** Descartada porque o sistema não estava na AWS: “não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê” (`contexto/slack/arquitetura.md`, 2020-02-12 10:19, Rafael Lima). A migração para a AWS terminou em junho de 2021, com o Redis no ElastiCache (`contexto/slack/arquitetura.md`, 2021-06-07 09:35, Rafael Lima). Se a troca pelo SQS foi revista nessa hora: Needs Input.
- **Manter o envio no comando e só impedir execuções sobrepostas, com `withoutOverlapping`.** Rafael sugeriu como paliativo. Não bastava, porque a execução seguinte seria pulada e os lembretes atrasariam: “resolve a duplicação, não o tempo” (`contexto/slack/arquitetura.md`, 2020-02-11 09:31, Juliana Prado). A proteção entrou junto com a fila (`d79772d`).

## Decisão

Usar o Redis como fila e um worker dedicado, um processo separado que só consome a fila e faz os envios: “fechado: redis + worker dedicado” (`contexto/slack/arquitetura.md`, 2020-02-12 10:25, Rafael Lima).

O comando agendado passa a se chamar `lembretes:enfileirar`. Ele seleciona o que precisa sair e cria um job, uma tarefa na fila, por lembrete, numa fila própria chamada `notificacoes`. Ela é separada da fila padrão “pq vai ter outras coisas lá” (`contexto/slack/arquitetura.md`, 2020-02-12 10:26, Rafael Lima).

## Consequências

### Positivas

- O comando deixou de esperar os envios: “o enfileirar tá rodando em 3 segundos agora” (`contexto/slack/arquitetura.md`, 2020-02-17 11:20, Juliana Prado).
- No dia seguinte à entrada no ar, ninguém tinha reclamado de lembrete repetido: “nenhuma reclamação de duplicado desde ontem” (`contexto/slack/arquitetura.md`, 2020-02-18 09:05, Marcos Teixeira).
- Um envio que não acontece na hora pode ser refeito. Em abril de 2022, um deploy ficou travado por cerca de 5h30, e parte dos envios falhou. “Os jobs de lembrete ficaram no Redis e puderam ser reprocessados”, e os que já tinham falhado foram reenviados com `queue:retry` (`docs/postmortems/2022-04-12-deploy-travado.md`), que usa a tabela de falhas criada em `6252025`. Pela estimativa do documento, cerca de 300 não saíram, porque o horário do atendimento já tinha passado.

### Negativas

- São dois serviços a mais para manter no ar, o Redis e o worker, e o deploy passou a ter de reiniciar o worker (`e4cf1d5`).
- A fila precisou de uma trava à parte. Se o worker atrasa, o comando seleciona e enfileira de novo um lembrete que ainda não saiu. Juliana previu isso (`contexto/slack/arquitetura.md`, 2020-02-12 10:28, Juliana Prado), e a trava por agendamento veio em `8142e75`.
- Os limites de tempo do job e do worker precisam combinar. Em março de 2024 o provedor de SMS ([ADR-005](ADR-005-lembretes-por-sms-via-twilio.md)) ficou instável, e houve lembretes repetidos. Thiago atribuiu a repetição a esses limites: “o worker matava o job antes, ele voltava pra fila, e às vezes o SMS já tinha saído” (`contexto/slack/arquitetura.md`, 2024-03-12 09:52, Thiago Fonseca). O ajuste está em `83763e2`.
- O worker é mais uma peça a controlar no deploy. Em abril de 2022, ele não foi pausado enquanto a migration passava pelos schemas das clínicas. Os jobs das que ainda não tinham sido migradas falharam, até ele ser pausado à mão (`docs/postmortems/2022-04-12-deploy-travado.md`).

## Divergências entre fontes

- **Onde o worker rodava.** O Slack fala em “worker rodando no container `worker`, com supervisor reiniciando se cair” (`contexto/slack/arquitetura.md`, 2020-02-17 09:40, Marcos Teixeira). O arquivo do supervisor criado em `e4cf1d5` executa o `artisan` direto na VPS, sem contêiner. Esta ADR registra só o que as duas fontes confirmam: um processo separado da aplicação.
- **Hora da entrada no ar.** No Slack, o `lembretes:enfileirar` já rodava às 11:20 de 2020-02-17. O commit que cria o comando, `d79772d`, é das 16:10 do mesmo dia. A diferença não muda a data da decisão.

## Needs Input

- O SQS foi reavaliado na ida para a AWS, como Rafael tinha dito que seria? Em 2022 a fila estava no Redis gerenciado da AWS (`docs/postmortems/2022-04-12-deploy-travado.md`), e o código atual continua no Redis (`config/queue.php`). Nenhuma fonte registra a revisão.

## Evidências

### Commits

- `2187466` (2019-06-04): lembrete por e-mail, enviado dentro do comando
- `e4cf1d5` (2020-02-12): Redis e worker no Docker Compose, supervisor da VPS e reinício do worker no deploy
- `2fb26b9` (2020-02-13): job de envio e Redis como conexão padrão da fila
- `d79772d` (2020-02-17): `lembretes:enviar` vira `lembretes:enfileirar`, com `withoutOverlapping`
- `6252025` (2020-02-19): tabela de jobs que falharam
- `8142e75` (2020-02-27): trava contra o mesmo lembrete enfileirado duas vezes
- `83763e2` (2024-03-12): ajuste de tempo limite e tentativas

### Arquivos

- `app/Console/Commands/EnfileirarLembretes.php`: seleção e enfileiramento
- `app/Jobs/EnviarLembreteAgendamento.php`: job de envio
- `config/queue.php`: Redis como conexão padrão
- `docker-compose.yml`: serviços `redis` e `worker`
- `app/Console/Commands/EnviarLembretes.php` (removido em `d79772d`): envio síncrono anterior
- `scripts/supervisor/horalis-worker.conf` (removido em `cad4e26`): worker na VPS

### Rastros

- `contexto/slack/arquitetura.md` (2020-02-11 09:14, Marcos Teixeira): “a Clínica Movimento ligou de novo reclamando que paciente recebeu o lembrete duas vezes, às vezes três”
- `contexto/slack/arquitetura.md` (2020-02-11 09:15, Marcos Teixeira): “olhei o log e o `lembretes:enviar` ontem às 18h levou 14 min pra rodar”
- `contexto/slack/arquitetura.md` (2020-02-11 09:22, Juliana Prado): “o envio é síncrono, uma conexão smtp por e-mail, e o smtp da VPS fica lento de tarde”
- `contexto/slack/arquitetura.md` (2020-02-11 09:33, Rafael Lima): “então vamos tirar o envio de dentro do comando, e o withoutOverlapping entra junto”
- `contexto/slack/arquitetura.md` (2020-02-12 10:16, Rafael Lima): “ainda tem a dúvida de em qual schema essa tabela ficaria”
- `contexto/slack/arquitetura.md` (2020-02-12 10:25, Rafael Lima): “fechado: redis + worker dedicado”
- `contexto/slack/arquitetura.md` (2020-02-12 10:28, Juliana Prado): “precisa de uma trava pra não despachar o mesmo lembrete duas vezes se o worker atrasar”
- `contexto/slack/arquitetura.md` (2021-06-07 09:35, Rafael Lima): “RDS, ElastiCache, aplicação e worker rodando lá”
- `contexto/slack/arquitetura.md` (2024-03-12 09:52, Thiago Fonseca): “o job tava com timeout de 120s e 5 tentativas, e o worker com o timeout default de 60s”
- `docs/postmortems/2022-04-12-deploy-travado.md`: comportamento da fila no incidente de 2022
