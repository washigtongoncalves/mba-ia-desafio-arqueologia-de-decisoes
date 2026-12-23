# ADR-001: PostgreSQL como banco de dados

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Rafael Lima
- **Relações:** nenhuma

## Contexto

A Horalis precisava de um banco para a agenda, os pacientes e as clínicas. O PostgreSQL já estava no primeiro commit do repositório, `c5c258b`, configurado como conexão padrão da aplicação e como serviço do ambiente de desenvolvimento.

No dia seguinte, a reunião de kickoff tratou o banco como assunto resolvido: “Banco: Postgres (o Rafael já deixou configurado)” (`contexto/atas/2019-04-02-kickoff-tecnico.md`). A ata explica a escolha do PHP, do Laravel e do Blade, mas não a do banco.

## Opções consideradas

- **PostgreSQL**, a opção adotada (`c5c258b`).
- **Outros bancos:** Needs Input. Nenhuma fonte diz se algum foi comparado.

## Decisão

Usar o PostgreSQL como banco de dados da aplicação. O motivo não está registrado: Needs Input.

A data é a do commit inicial, o registro mais antigo da escolha.

## Consequências

### Positivas

- O isolamento por schema, decidido no dia seguinte, foi construído sobre um recurso do PostgreSQL, o `search_path`, que define em quais schemas a conexão procura as tabelas (`7a4da6a`). Ver a [ADR-003](ADR-003-um-schema-por-clinica.md).

### Negativas

- Needs Input. Nenhuma fonte avalia as desvantagens da escolha.

## Needs Input

- Por que PostgreSQL?
- Que outros bancos foram considerados, se algum foi?
- Que desvantagens foram aceitas com a escolha?

## Evidências

### Commits

- `c5c258b` (2019-04-01): projeto inicial, com `DB_CONNECTION=pgsql` e o serviço `postgres:11`
- `7a4da6a` (2019-05-08): uso do `search_path` para separar as clínicas

### Arquivos

- `config/database.php`: conexão padrão `pgsql`
- `.env.example`: `DB_CONNECTION=pgsql`
- `docker-compose.yml`: serviço `postgres`, hoje na versão 16

### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): “Banco: Postgres (o Rafael já deixou configurado)”
- `docs/ARQUITETURA.md`: “O banco é PostgreSQL.”
