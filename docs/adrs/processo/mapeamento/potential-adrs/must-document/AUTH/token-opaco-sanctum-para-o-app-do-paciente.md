# Potential ADR: Token opaco do Sanctum para autenticar o app do paciente (em vez de JWT)

**Module**: AUTH
**Category**: Security
**Priority**: Must Document (Score: 125)
**Date Identified**: 2026-12-22

---

## What Was Identified

O Horalis tem dois mecanismos de autenticação no mesmo monólito. A equipe usa sessão com cookie no painel (guard `web` sobre `User`). O app do paciente usa token Bearer opaco do Laravel Sanctum, guardado em `personal_access_tokens` e ligado ao model `Paciente`, que é uma identidade autenticável separada de `User`.

A decisão foi tomada em 2021-02-17 no canal #arquitetura: a proposta inicial era JWT (`tymon/jwt-auth`), descartada pela dificuldade de revogar um token stateless ("aí a gente reinventa sessão em cima de jwt"), em favor do Sanctum ("token opaco guardado no banco, revogar é apagar a linha"; "oficial do laravel, menos uma dependência de terceiro"), com "um token por dispositivo". Foi implementada entre 2021-03-02 (`4381c6b`) e 2021-03-04 (`e75f608`) e anunciada em produção em 2021-03-24.

O login recebe o slug da clínica, além de e-mail e senha, porque a conta do paciente é um registro por clínica. A resolução da clínica nas demais requisições mudou depois. Em 2021 vinha do cabeçalho `X-Clinica`, necessário porque a tabela de tokens ficava no schema da clínica. Com o schema único (2022), passou a vir do dono do token (`9356b12`, 2022-07-12). O mecanismo de token em si não mudou.

## Why This Might Deserve an ADR

- **Impact**: protege todas as rotas de `/api/v1` menos a emissão do token. É o contrato com um app distribuído em loja, que não se atualiza à força.
- **Trade-offs**: cada requisição consulta o token no banco, em troca de revogação simples e de nenhuma chave de assinatura própria para JWT.
- **Complexity**: identidade do paciente, escopo de clínica (middleware `tenant` depois de `auth:sanctum`) e ordem dos middlewares dependem disso.
- **Team Knowledge**: a razão para não usar JWT só está no Slack.
- **Future Implications**: trocar o esquema exige nova versão do app ou convivência de dois mecanismos.
- **Temporal Context**: estável desde março de 2021.

## Evidence Found in Codebase

### Key Files
- [`routes/api.php`](../../../../../../../routes/api.php) - `POST /auth/token` público; demais rotas em `['auth:sanctum', 'tenant']`
- [`app/Http/Controllers/Api/V1/AuthController.php`](../../../../../../../app/Http/Controllers/Api/V1/AuthController.php) - valida `clinica`, `email`, `senha` e `dispositivo`; emite o token
- [`app/Models/Paciente.php`](../../../../../../../app/Models/Paciente.php) - `Authenticatable` com `HasApiTokens`; `getAuthPassword()` devolve `senha`
- [`config/sanctum.php`](../../../../../../../config/sanctum.php) - `expiration => null`
- [`app/Http/Middleware/IdentificarTenant.php`](../../../../../../../app/Http/Middleware/IdentificarTenant.php) - clínica derivada do usuário autenticado
- `app/Console/Commands/UnificarSchemas.php` no commit `f60eb60` (já removido) - "Os tokens do app não são copiados: os pacientes vão precisar entrar de novo."
- [`contexto/slack/arquitetura.md`](../../../../../../../contexto/slack/arquitetura.md) - 2021-02-17 e 2021-02-18

### Code Evidence
```php
// app/Http/Controllers/Api/V1/AuthController.php
$token = $paciente->createToken($dados['dispositivo'] ?? 'app');
```

### Impact Analysis
- Introduced: 2021-03-02 (`4381c6b`), login em 2021-03-04 (`e75f608`)
- Modified: `AuthController` em `827b1b7` (2022-06-28, fim do schema por clínica) e `97ab0bf` (formatação); `9356b12` (2022-07-12) mudou a ordem e a origem da clínica
- Last change no mecanismo: 2023-07-11 (`40d1dc9`, upgrade para Laravel 10, coluna `expires_at`)
- Affects: API inteira, `Paciente`, TENANT
- Recent themes: upgrades e adaptação ao multi-tenancy

### Alternatives (if observable)
- JWT com `tymon/jwt-auth`, com blacklist em cache ou token curto com refresh: descartado em 2021-02-17.

## Questions to Address in ADR (if created)

- A revogação motivou a escolha, mas não há código que apague tokens, rota de logout na API nem bloqueio de paciente. Como se revoga o acesso de um celular perdido hoje?
- Os tokens não expiram (`expiration => null`; `createToken` sem data). Foi decisão ou padrão mantido? Nenhum rastro examinado trata disso.
- "Um token por dispositivo" não é garantido: cada login cria um token novo e nada remove os anteriores do mesmo `dispositivo`.
- Por que o e-mail do paciente é único por clínica (login exige o slug) e o da equipe é único global (`users.email`)? Não há discussão registrada.

## Related Potential ADRs
- Sessões do painel no Redis (AUTH)
- Multi-tenancy com schema único e `tenant_id` (módulo TENANT)
- REST versionado em `/api/v1` (módulo API), decidido na mesma conversa

## Additional Notes
- O painel usa o login por sessão padrão do Laravel; não foi tratado como decisão separada.
- A `senha` do paciente é definida pela recepção na ficha (`7e10085`, 2021-04-20). Não há rota de autocadastro nem de recuperação de senha.
- O endpoint de token herda o limite de 60 requisições por minuto do grupo `api` (por IP quando anônimo).
- Análise estática; testes não executados.
