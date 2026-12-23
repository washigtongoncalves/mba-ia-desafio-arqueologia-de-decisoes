# ADR-011: Sessões do painel no Redis

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima
- **Relações:** depends on [ADR-004](ADR-004-fila-no-redis-com-worker-dedicado.md); depends on [ADR-009](ADR-009-migracao-da-vps-para-a-aws.md)

## Contexto

A sessão, o registro que mantém o usuário do painel logado, ficava em arquivo no disco do servidor (`docs/ARQUITETURA.md`). Em agosto de 2021, a aplicação passou a rodar em duas instâncias atrás de um balanceador.

No dia seguinte havia “gente sendo deslogada do nada” (`contexto/slack/arquitetura.md`, 2021-08-10 10:46, Thiago Fonseca). A causa: “trocou de instância, perdeu a sessão” (`contexto/slack/arquitetura.md`, 2021-08-10 10:47, Juliana Prado). É a mesma situação que fez os anexos sumirem, tratada na [ADR-010](ADR-010-anexos-no-s3-com-url-pre-assinada.md).

## Opções consideradas

- **Guardar as sessões no Redis**, a opção escolhida (`contexto/slack/arquitetura.md`, 2021-08-10 11:06, Rafael Lima).
- **Ficar com uma instância só.** Foi a medida imediata, e provisória: “tira a segunda instância por enquanto” (`contexto/slack/arquitetura.md`, 2021-08-10 10:50, Rafael Lima).
- **Outras opções:** Needs Input. Nenhuma aparece na conversa (`contexto/slack/arquitetura.md`, 2021-08-10 11:06, Rafael Lima).

## Decisão

Guardar as sessões no Redis, compartilhado pelas instâncias: “a sessão vai pro Redis, que a gente já tem no ElastiCache”, o Redis gerenciado da AWS (`contexto/slack/arquitetura.md`, 2021-08-10 11:06, Rafael Lima).

Esse Redis tinha entrado no sistema para a fila de lembretes, na [ADR-004](ADR-004-fila-no-redis-com-worker-dedicado.md) (`e4cf1d5`), e foi para o ElastiCache na [ADR-009](ADR-009-migracao-da-vps-para-a-aws.md).

## Consequências

### Positivas

- Nenhum serviço novo: “sessão é só SESSION_DRIVER=redis, usa a conexão que já existe” (`contexto/slack/arquitetura.md`, 2021-08-10 11:13, Rafael Lima).
- A segunda instância voltou ao balanceador uma semana depois (`contexto/slack/arquitetura.md`, 2021-08-18 08:50, Thiago Fonseca).

### Negativas

- O login no painel passou a depender do Redis, o mesmo que atende a fila de lembretes: “Redis gerenciado (ElastiCache) para fila e sessões.” (`docs/postmortems/2022-04-12-deploy-travado.md`)
- Desvantagens discutidas na época: Needs Input. Nenhuma aparece na conversa (`contexto/slack/arquitetura.md`, 2021-08-10 11:13, Rafael Lima).

## Needs Input

- Que alternativas foram avaliadas para a sessão?
- Alguma desvantagem de usar o mesmo Redis da fila foi discutida?
- Por que o cache foi para o Redis no mesmo commit, `4e96d46`? A conversa só fala da sessão.

## Evidências

### Commits

- `e4cf1d5` (2020-02-12): Redis entra no sistema, para a fila
- `4e96d46` (2021-08-17): sessão e cache passam de arquivo para Redis

### Arquivos

- `config/session.php`: Redis como padrão da sessão
- `config/cache.php`: Redis como padrão do cache

### Rastros

- `contexto/slack/arquitetura.md` (2021-08-10 10:46, Thiago Fonseca): “acho que explica outra reclamação de hoje: gente sendo deslogada do nada”
- `contexto/slack/arquitetura.md` (2021-08-10 10:47, Juliana Prado): “sessão também tá em arquivo, storage/framework/sessions. trocou de instância, perdeu a sessão”
- `contexto/slack/arquitetura.md` (2021-08-10 11:06, Rafael Lima): “no mesmo movimento a sessão vai pro Redis, que a gente já tem no ElastiCache”
- `contexto/slack/arquitetura.md` (2021-08-18 08:50, Thiago Fonseca): “sessão no redis, duas instâncias de volta no balanceador”
- `docs/ARQUITETURA.md`: “A sessão é a padrão do Laravel, em arquivo”
- `docs/postmortems/2022-04-12-deploy-travado.md`: uso do Redis em 2022
