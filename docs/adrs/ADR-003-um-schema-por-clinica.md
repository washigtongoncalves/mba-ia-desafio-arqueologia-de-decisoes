# ADR-003: Um schema do PostgreSQL por clínica

- **Status:** Superseded
- **Data:** 2019-04-02
- **Decisores:** Helena Duarte, Rafael Lima, Juliana Prado
- **Relações:** superseded by [ADR-013](ADR-013-schema-unico-com-tenant-id.md); depends on [ADR-001](ADR-001-postgresql-como-banco-de-dados.md)

## Contexto

O sistema guardaria dados de saúde de pacientes de várias clínicas, que a LGPD trata como sensíveis. O advogado da empresa recomendou que os dados de cada clínica ficassem isolados “da forma mais forte que for viável, para que um erro de programação não exponha pacientes de uma clínica para outra” (`contexto/atas/2019-04-02-kickoff-tecnico.md`).

Faltava definir como separar as clínicas no banco, que já era o PostgreSQL.

## Opções consideradas

- **Um schema por clínica**, a opção escolhida (`contexto/atas/2019-04-02-kickoff-tecnico.md`).
- **Banco único com uma coluna `clinica_id` em cada tabela.** Descartada “pelo risco de vazamento de dados entre clínicas: basta uma consulta sem o filtro para mostrar dados de outra clínica” (`contexto/atas/2019-04-02-kickoff-tecnico.md`).
- **Um banco por clínica:** Needs Input. A opção só aparece na reunião de 2022 (`contexto/atas/2022-05-20-reuniao-tenancy.md`). Nenhuma fonte diz se foi cogitada em 2019.

## Decisão

Criar um schema para cada clínica, `clinica_<slug>`, todos com as mesmas tabelas. A aplicação identifica a clínica pelo usuário logado e usa o schema dela em cada requisição. O motivo é a proteção contra erro de programação: “Com schemas separados, uma consulta esquecida não enxerga outra clínica.” (`contexto/atas/2019-04-02-kickoff-tecnico.md`)

Na implementação, um middleware troca o `search_path`, a lista de schemas em que a conexão procura as tabelas, e as migrations das clínicas ficam numa pasta própria (`7a4da6a`). O que é comum a todas, as tabelas `tenants` e `users`, fica no schema `public` (`docs/ARQUITETURA.md`).

## Consequências

### Positivas

- A separação protege os dados mesmo quando uma consulta esquece o filtro da clínica (`contexto/atas/2019-04-02-kickoff-tecnico.md`). Três anos depois, a DPO reconheceu esse efeito: juntar os dados “muda o nível de proteção que hoje vem "de graça" pela separação” (`contexto/emails/2022-05-03-dpo-criptografia.md`).

### Negativas

- As migrations precisam rodar em todos os schemas, e cada clínica nova precisa do seu. Rafael previu isso na reunião (`contexto/atas/2019-04-02-kickoff-tecnico.md`), e os comandos vieram em `797ec44` e `47031f4`.
- Uma migration posta na pasta errada cria a tabela só no `public`, “e a tela quebra” (`docs/ARQUITETURA.md`).
- O tempo de migration “é a soma do tempo de cada schema, e cresce com o número de clínicas”. Em 2022-04-12, com 380 schemas, levou cerca de 5h30 (`docs/postmortems/2022-04-12-deploy-travado.md`).
- Durante a migration, parte das clínicas já tem as tabelas alteradas e parte não. No mesmo incidente, o código novo foi publicado antes da migration, e as clínicas ainda não migradas receberam erro 500 (`docs/postmortems/2022-04-12-deploy-travado.md`).
- Algumas tabelas ficam sem um lugar óbvio. A dúvida apareceu com a fila (`contexto/slack/arquitetura.md`, 2020-02-12 10:16, Rafael Lima) e com os tokens do app: “o paciente loga antes de a gente saber a clínica” (`contexto/slack/arquitetura.md`, 2021-02-18 15:12, Beatriz Nogueira).

## Divergências entre fontes

- **De quem partiu o modelo.** Ao explicar o isolamento por schema, `docs/ARQUITETURA.md` diz: “Essa foi a orientação do advogado da empresa.” Na ata, `contexto/atas/2019-04-02-kickoff-tecnico.md`, a recomendação que Helena trouxe dele é o isolamento mais forte que for viável, sem menção a schemas. A forma aparece como decisão da reunião. Esta ADR adota a ata, porque foi escrita no próprio dia e separa a recomendação da decisão. O outro documento, também de um participante, foi escrito em junho de 2019 (`fd9a487`) e resume o assunto numa frase.

## Needs Input

- Um banco por clínica, que separaria ainda mais os dados, foi considerado em 2019? Se foi, por que ficou de fora?

## Evidências

### Commits

- `3b304c1` (2019-05-06): tabela `tenants`, com o nome do schema de cada clínica
- `7a4da6a` (2019-05-08): `search_path` no middleware e migrations da clínica separadas
- `797ec44` (2019-05-10): comando `tenants:migrate`
- `47031f4` (2019-05-17): comando `tenants:criar`
- `fd9a487` (2019-06-14): documento que descreve o modelo

### Arquivos

- `app/Tenancy/GerenciadorSchemas.php` (removido em `827b1b7`): criação e troca de schema
- `app/Http/Middleware/DefinirSchemaTenant.php` (removido em `827b1b7`): escolha do schema por requisição
- `app/Console/Commands/TenantsMigrate.php` (removido em `827b1b7`): migrations em todos os schemas
- `database/migrations/tenant` (removido em `08fab1a`): migrations das tabelas da clínica

### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): decisão, motivo e alternativa
- `contexto/slack/arquitetura.md` (2019-05-14 10:07, Juliana Prado): “o middleware de clínica tá setando o search_path certinho, testei com dois schemas aqui”
- `contexto/slack/arquitetura.md` (2020-02-12 10:16, Rafael Lima): “ainda tem a dúvida de em qual schema essa tabela ficaria”
- `contexto/slack/arquitetura.md` (2021-02-18 15:12, Beatriz Nogueira): “a tabela personal_access_tokens fica em qual schema?”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03): avaliação da DPO sobre a separação
- `docs/ARQUITETURA.md`: descrição do modelo em 2019
- `docs/postmortems/2022-04-12-deploy-travado.md`: efeito do modelo com 380 clínicas
