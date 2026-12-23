# Potential ADR: API REST com versão na URL para o app do paciente

**Module**: API
**Category**: Architecture
**Priority**: Must Document (Score: 120)
**Date Identified**: 2026-12-22

---

## What Was Identified

O app do paciente fala com o sistema por uma API REST/JSON sob `/api/v1`, servida pelo mesmo monólito Laravel do painel. A decisão foi tomada no Slack em 2021-02-17: versão na URL, e não em cabeçalho, porque é mais fácil de ver no log e de rotear, e porque no app é só a base URL (`contexto/slack/arquitetura.md`, linhas 80-87 e 93). Junto veio uma regra de compatibilidade: como app de loja não permite forçar atualização, o contrato não pode quebrar; mudança grande vira `/api/v2` e a v1 continua viva (linhas 83-84).

A implementação vai de `4381c6b` (2021-03-02) a `4f09b9c` (2021-03-23), e a v1 entrou em produção em 2021-03-24. Em 2023-08-01 o app 3.0 ainda usava a v1 (linha 157). Não existe `/api/v2` no HEAD.

Um plano anterior foi substituído: `docs/ARQUITETURA.md` (julho de 2019, linha 69) previa "app do paciente em React Native, consumindo uma API GraphQL". A conversa de 2021 propõe REST sem mencionar GraphQL, e os rastros não registram a comparação. O kickoff de 2019-04-02 deixou o app fora do MVP e descartou uma SPA separada para o painel, o que é a origem de o sistema não ter API até 2021.

## Why This Might Deserve an ADR

- **Impact**: é o único contrato com um consumidor externo ao repositório.
- **Trade-offs**: versões antigas do app ficam instaladas por meses, então a v1 só pode evoluir de forma compatível ou conviver com uma v2.
- **Complexity**: o painel (HTML) e a API (JSON) compartilham models e `App\Agenda\Disponibilidade`; uma mudança interna pode alterar o comportamento externo sem que a rota mude.
- **Team Knowledge**: quem mexe em `AgendamentoResource`, nas validações ou nos códigos de status precisa conhecer a regra de compatibilidade. Ela só está registrada no Slack.
- **Future Implications**: define quando abrir uma v2 e o que conta como quebra de contrato.

Temporal Context: estável desde março de 2021 (cerca de 5 anos e 9 meses).

## Evidence Found in Codebase

### Key Files
- [`routes/api.php`](../../../../../../../routes/api.php) - linhas 8-17: prefixo `v1`, rota pública do token e rotas autenticadas
- [`app/Http/Resources/AgendamentoResource.php`](../../../../../../../app/Http/Resources/AgendamentoResource.php) - linhas 10-30: formato público do agendamento
- [`app/Http/Controllers/Api/V1/AgendamentoController.php`](../../../../../../../app/Http/Controllers/Api/V1/AgendamentoController.php) - namespace por versão; reagendamento como campo opcional `reagendar_de` no `POST`
- [`app/Http/Controllers/Api/V1/HorarioController.php`](../../../../../../../app/Http/Controllers/Api/V1/HorarioController.php) - resposta montada no próprio controlador

### Code Evidence
```php
// routes/api.php:8
Route::prefix('v1')->group(function () {
    Route::post('/auth/token', [AuthController::class, 'store']);
    Route::middleware(['auth:sanctum', 'tenant'])->group(function () {
```

### Impact Analysis
- Introduced: 2021-03-02 (`4381c6b`), primeiros endpoints em 2021-03-04 a 2021-03-17
- Modified: 23 commits em `routes/api.php`, controladores da API e resources
- Last change: 2025-06-10 (`9b91cf8`, "rejeita data no passado na busca de horários")

### Mudanças dentro da v1 que tocam a regra de compatibilidade
O efeito sobre versões instaladas do app não pode ser verificado, porque o app não está no repositório.

| Data | Commit | Mudança no contrato |
|---|---|---|
| 2021-04-06 | `7be0a67` | horário ocupado passa de 422 para 409 |
| 2021-07-13 | `1cd87ff` | `GET /agendamentos` passa a devolver 20 por página; um app que não pagine deixa de ver o restante |
| 2021-10-05 | `5da94bb` | `profissional_id` e `servico_id` saem da resposta, trocados por objetos `profissional` e `servico`: remoção de campos, quebra para quem os lia |
| 2022-07-12 | `9356b12` | o cabeçalho `X-Clinica` deixa de ser exigido (ignorado se enviado) |
| 2024-01-16 | `09c6423` | campo opcional `reagendar_de` (aditivo) |
| 2024-10-08 | `c982411` | cancelar agendamento alheio passa de 403 para 404 |
| 2025-02-18 | `8cd4f7d` | novo 422 "Horário fora da agenda do profissional" |
| 2025-06-10 | `9b91cf8` | novo 422 para data passada em `GET /horarios` |

Há também uma interrupção fora do diff das rotas: o comando de unificação dos schemas (`f60eb60`, 2022-06-14, depois removido) avisava que os tokens do app não seriam copiados e os pacientes teriam de entrar de novo.

### Alternatives (if observable)
- Versão em cabeçalho, descartada em 2021-02-17 (linhas 85-87).
- GraphQL, previsto em 2019 e não construído; sem discussão registrada.

## Questions to Address in ADR (if created)

- O que conta como quebra de contrato e obriga a abrir a v2?
- As mudanças de 2021-07 e 2021-10 foram coordenadas com o app? Nada nos rastros responde.
- Onde está a especificação do contrato? O rascunho ficou num workspace do Postman (Slack, 2021-02-22; link quebrado citado em 2022-01-19) e não há OpenAPI no repositório.
- Até quando uma versão antiga é mantida?

## Related Potential ADRs
- [Token opaco do Sanctum para o app do paciente, em vez de JWT](../AUTH/token-opaco-sanctum-para-o-app-do-paciente.md)
- [Schema único com `tenant_id` e escopo global](../TENANT/schema-unico-com-tenant-id-e-escopo-global.md), que inclui a clínica vinda do dono do token no lugar do cabeçalho `X-Clinica`
- [Trava pessimista contra agendamento duplo](../../consider/API/trava-pessimista-contra-agendamento-duplo.md)

## Additional Notes
- A colocação da API no mesmo monólito foi dita em uma linha (2021-02-17 10:03) sem alternativa registrada. Se houver uma ADR do monólito, este ponto pode ser referenciado lá.
- O rate limit de 60 requisições por minuto, o CORS aberto e a paginação de 20 itens são configuração, sem motivo registrado.
