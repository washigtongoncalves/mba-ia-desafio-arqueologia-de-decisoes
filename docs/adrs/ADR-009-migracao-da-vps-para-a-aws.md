# ADR-009: Migração da produção da VPS para a AWS

- **Status:** Accepted
- **Data:** 2021-06-07
- **Decisores:** Needs Input. Rafael Lima anunciou a migração concluída
- **Relações:** nenhuma

## Contexto

Desde 2019, a produção rodava num único servidor alugado, uma VPS: servidor web, aplicação, PostgreSQL e tarefas agendadas na mesma máquina (`docs/ARQUITETURA.md`). Rafael cuidava dela (`contexto/atas/2019-04-02-kickoff-tecnico.md`). Em fevereiro de 2020, o Redis e o worker dos lembretes entraram também (`contexto/slack/arquitetura.md`, 2020-02-17 09:40, Marcos Teixeira). A empresa não tinha conta na AWS: “se um dia a gente for pra lá a gente revê”, escreveu Rafael ao descartar o SQS, a fila da AWS, na [ADR-004](ADR-004-fila-no-redis-com-worker-dedicado.md) (`contexto/slack/arquitetura.md`, 2020-02-12 10:19, Rafael Lima).

Em 2020 há registros de aperto nesse ambiente. O envio de e-mail pelo provedor da VPS “fica lento de tarde” (`contexto/slack/arquitetura.md`, 2020-02-11 09:22, Juliana Prado), o PostgreSQL “já fica apertado na VPS de tarde” (`contexto/slack/arquitetura.md`, 2020-02-12 10:15, Rafael Lima), e o disco chegou a 85% de uso (`contexto/slack/arquitetura.md`, 2020-05-06 14:20, Marcos Teixeira), resolvido cinco dias depois com uma limpeza. Nenhuma fonte liga esses registros à migração.

A decisão só aparece depois de executada. Ela é anterior a 2021-05-11, se o commit que prepara a aplicação para rodar atrás de um balanceador (`69b2887`) já fazia parte da migração. A data desta ADR é a da mensagem que registra a conclusão, 2021-06-07. Segundo ela, a migração tinha terminado na sexta-feira anterior.

## Opções consideradas

- **AWS, com banco e Redis gerenciados**, a opção escolhida (`contexto/slack/arquitetura.md`, 2021-06-07 09:35, Rafael Lima).
- **Outras opções:** Needs Input. Nenhuma fonte diz se o time avaliou uma VPS maior, outro provedor ou outra forma de rodar na AWS.

## Decisão

Mover a produção para a AWS, com o PostgreSQL no RDS e o Redis no ElastiCache, os serviços gerenciados da AWS, e com a aplicação e o worker rodando lá: “RDS, ElastiCache, aplicação e worker rodando lá. a VPS desliga dia 30” (`contexto/slack/arquitetura.md`, 2021-06-07 09:35, Rafael Lima).

Motivo: Needs Input. A mensagem comunica o resultado e não explica a escolha.

## Consequências

### Positivas

- A aplicação passou a rodar atrás de um balanceador, e uma segunda instância foi ligada em agosto de 2021 (`contexto/slack/arquitetura.md`, 2021-08-10 09:12, Thiago Fonseca).
- O banco na AWS tem criptografia de disco. A DPO, encarregada de proteção de dados, disse que isso “é bom e deve continuar, mas protege contra outro tipo de risco (alguém levar o disco ou um backup)”. Contra o acesso pela aplicação ou por consultas, ela não basta (`contexto/emails/2022-05-03-dpo-criptografia.md`).

### Negativas

- Os anexos e as sessões ainda ficavam no disco do servidor. Com duas instâncias, anexos deram erro 404 e usuários foram deslogados, e a segunda instância foi retirada no mesmo dia (`contexto/slack/arquitetura.md`, 2021-08-10 10:51, Thiago Fonseca). As correções estão na [ADR-010](ADR-010-anexos-no-s3-com-url-pre-assinada.md) e na [ADR-011](ADR-011-sessoes-no-redis.md).
- Em 2022, com um schema por clínica ([ADR-003](ADR-003-um-schema-por-clinica.md)), “o limite de conexões do RDS já é uma preocupação hoje” (`contexto/atas/2022-05-20-reuniao-tenancy.md`).
- Desvantagens consideradas na época da escolha: Needs Input. As duas anteriores só aparecem em registros posteriores.

## Needs Input

- Por que a produção saiu da VPS?
- Que alternativas foram avaliadas?
- Quando a decisão foi tomada, e por quem?
- Que desvantagens foram consideradas?
- A produção ainda depende da configuração de proxy feita para o balanceador? Ela entrou em `69b2887` e foi desfeita em `40d1dc9`, dentro de uma atualização do Laravel.

## Evidências

### Commits

`69b2887` e `cad4e26` são os indícios da migração no código, e nenhum dos dois cita a AWS. A ligação vem da data e da mensagem no Slack.

- `69b2887` (2021-05-11): “chore: configuração para rodar atrás do load balancer”
- `cad4e26` (2021-06-08): remoção do script de deploy, do cron e do supervisor da VPS
- `40d1dc9` (2023-07-11): atualização do Laravel que desfaz a configuração de proxy

### Arquivos

- `app/Http/Middleware/TrustProxies.php`: configuração de proxy
- `scripts/deploy.sh` (removido em `cad4e26`): deploy na VPS
- `scripts/crontab` (removido em `cad4e26`): tarefas agendadas na VPS
- `scripts/supervisor/horalis-worker.conf` (removido em `cad4e26`): worker na VPS

### Rastros

- `contexto/slack/arquitetura.md` (2021-06-07 09:35, Rafael Lima): “a migração da VPS pra AWS terminou na sexta”
- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): “Hospedagem: uma VPS contratada pelo Rafael; ele cuida do servidor e dos backups.”
- `docs/ARQUITETURA.md`: “Produção roda numa única VPS”
- `contexto/slack/arquitetura.md` (2020-02-12 10:21, Marcos Teixeira): “sobe um container de redis na VPS”
- `docs/postmortems/2022-04-12-deploy-travado.md`: “Duas instâncias da aplicação Laravel atrás de um balanceador.”
- `contexto/slack/arquitetura.md` (2020-05-11 09:10, Rafael Lima): “limpei, 52% agora”
- `contexto/slack/arquitetura.md` (2021-08-10 09:12, Thiago Fonseca): “subi ontem no fim do dia a segunda instância da aplicação atrás do balanceador”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03): “o banco na AWS já está com criptografia de disco ativada”
