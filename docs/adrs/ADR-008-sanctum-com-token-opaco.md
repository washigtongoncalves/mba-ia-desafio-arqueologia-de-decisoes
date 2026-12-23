# ADR-008: Autenticação da API com Sanctum e token opaco

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima, Beatriz Nogueira, Juliana Prado
- **Relações:** depends on [ADR-007](ADR-007-api-rest-com-versao-na-url.md); relates to [ADR-013](ADR-013-schema-unico-com-tenant-id.md)

## Contexto

A API do app do paciente precisava identificar quem faz cada chamada. O painel já tinha login, mas por sessão guardada no servidor e só para a equipe da clínica (`docs/ARQUITETURA.md`).

O time levantou duas situações em que o acesso teria de ser cortado: “paciente perde o celular, clínica bloqueia o paciente, como derruba o token?” (`contexto/slack/arquitetura.md`, 2021-02-17 10:24, Juliana Prado)

## Opções consideradas

- **Laravel Sanctum, com token opaco**, a opção escolhida (`contexto/slack/arquitetura.md`, 2021-02-17 10:30, Rafael Lima). O token opaco é um código sem significado próprio, conferido numa tabela do banco a cada chamada.
- **JWT, com o pacote `tymon/jwt-auth`.** Foi a primeira ideia de Beatriz, que já o usava no emprego anterior (`contexto/slack/arquitetura.md`, 2021-02-17 10:20, Beatriz Nogueira). O JWT leva os dados dentro do próprio token e é validado sem consulta ao banco, por isso “é chato de revogar” (`contexto/slack/arquitetura.md`, 2021-02-17 10:24, Juliana Prado). As saídas citadas foram “blacklist no cache, ou token curto com refresh” (`contexto/slack/arquitetura.md`, 2021-02-17 10:25, Beatriz Nogueira): uma lista de tokens bloqueados, ou tokens de vida curta renovados com frequência. Descartada: “aí a gente reinventa sessão em cima de jwt” (`contexto/slack/arquitetura.md`, 2021-02-17 10:27, Rafael Lima).

## Decisão

Autenticar o app com o Laravel Sanctum: “token opaco guardado no banco, revogar é apagar a linha” (`contexto/slack/arquitetura.md`, 2021-02-17 10:27, Rafael Lima). Cada dispositivo teria o seu token (`contexto/slack/arquitetura.md`, 2021-02-17 10:30, Rafael Lima).

## Consequências

### Positivas

- Revogar um acesso é apagar um registro, sem lista de bloqueio nem renovação de token (`contexto/slack/arquitetura.md`, 2021-02-17 10:27, Rafael Lima).
- O pacote “é oficial do laravel, menos uma dependência de terceiro” (`contexto/slack/arquitetura.md`, 2021-02-17 10:28, Beatriz Nogueira).

### Negativas

- O token no banco esbarrou no modelo de um schema por clínica, da [ADR-003](ADR-003-um-schema-por-clinica.md): “a tabela personal_access_tokens fica em qual schema? o paciente loga antes de a gente saber a clínica” (`contexto/slack/arquitetura.md`, 2021-02-18 15:12, Beatriz Nogueira). A saída foi guardá-la no schema da clínica e fazer o app mandar o identificador da clínica no login e no cabeçalho `X-Clinica` de cada chamada (`contexto/slack/arquitetura.md`, 2021-02-18 15:20, Rafael Lima). O cabeçalho saiu em `9356b12`: nas chamadas autenticadas, a clínica passou a vir do dono do token. No login, o app ainda informa a clínica (`app/Http/Controllers/Api/V1/AuthController.php`).
- Quando os schemas foram unificados, em 2022, a tabela mudou de lugar (`08fab1a`) e os tokens existentes se perderam: “Os tokens do app não são copiados: os pacientes vão precisar entrar de novo.” (`app/Console/Commands/UnificarSchemas.php`)

## Divergências entre fontes

- **Um token por dispositivo.** Foi o combinado na conversa. No código, cada login cria um token com o nome do dispositivo, e o anterior do mesmo aparelho continua válido (`app/Http/Controllers/Api/V1/AuthController.php`).
- **Revogação.** Foi o motivo da escolha. O código atual não tem rota nem comando que revogue tokens, e a configuração não define prazo de validade (`config/sanctum.php`). Se ela é feita de outra forma: Needs Input.

## Needs Input

- A revogação é feita de outra forma, por exemplo direto no banco, quando um paciente perde o celular ou é bloqueado?

## Evidências

### Commits

- `4381c6b` (2021-03-02): instalação do Sanctum e tabela de tokens
- `e75f608` (2021-03-04): login do paciente, que devolve o token
- `08fab1a` (2022-06-09): tabela de tokens passa para o schema único
- `9356b12` (2022-07-12): clínica identificada pelo dono do token

### Arquivos

- `config/sanctum.php`: configuração, sem prazo de validade
- `app/Http/Controllers/Api/V1/AuthController.php`: login e criação do token
- `database/migrations/2019_12_14_000001_create_personal_access_tokens_table.php`: tabela de tokens
- `app/Http/Middleware/IdentificarTenantPorCabecalho.php` (removido em `9356b12`): leitura do cabeçalho `X-Clinica`
- `app/Console/Commands/UnificarSchemas.php` (removido em `d7a7363`): cópia dos dados na unificação, sem os tokens

### Rastros

- `contexto/slack/arquitetura.md` (2021-02-17 10:20, Beatriz Nogueira): “pensei em JWT com tymon/jwt-auth, que eu usava no meu emprego anterior”
- `contexto/slack/arquitetura.md` (2021-02-17 10:24, Juliana Prado): “jwt stateless é chato de revogar”
- `contexto/slack/arquitetura.md` (2021-02-17 10:27, Rafael Lima): “o Sanctum resolve: token opaco guardado no banco, revogar é apagar a linha”
- `contexto/slack/arquitetura.md` (2021-02-17 10:30, Rafael Lima): “fechado: REST, /api/v1, Sanctum com um token por dispositivo”
- `contexto/slack/arquitetura.md` (2021-02-18 15:20, Rafael Lima): “no schema da clínica. o app manda o slug da clínica no login e no header X-Clinica”
