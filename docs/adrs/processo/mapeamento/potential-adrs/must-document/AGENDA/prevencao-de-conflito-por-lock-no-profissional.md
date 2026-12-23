# Potential ADR: Conflito de horário evitado na aplicação, com lock pessimista no profissional apenas na API

**Module**: AGENDA
**Category**: Architecture
**Priority**: Must Document (Score: 115)
**Date Identified**: 2026-12-22

---

## What Was Identified

A regra de que um profissional não tem dois agendamentos sobrepostos é garantida pela aplicação: uma consulta de sobreposição (`inicio < fim_novo` e `fim > inicio_novo`, ignorando cancelados) antes de inserir. O banco não tem constraint que impeça a sobreposição; há só um índice em `(profissional_id, inicio)`.

Na API, a checagem e a inserção ocorrem numa transação que primeiro trava a linha do profissional (`lockForUpdate`), serializando marcações concorrentes, e responde 409 em caso de conflito. Isso entrou em 2021-04-06 (`7be0a67`, "retorna 409 quando o horário já foi ocupado"), pouco depois de a API ir ao ar; antes, havia a consulta sem transação e resposta 422. O painel faz a checagem sem transação nem lock desde 2019 (`0c9512e`), então duas recepcionistas, ou a recepção e o app, ainda podem gravar o mesmo horário.

## Why This Might Deserve an ADR

- **Impact**: integridade do dado central da agenda.
- **Trade-offs**: lock simples e portável no Eloquent, ao custo de serializar as marcações de um profissional e de depender de todo caminho de escrita segui-lo.
- **Complexity**: a proteção só vale entre escritores que travam a mesma linha.
- **Team Knowledge**: todo novo caminho de escrita precisa da transação e do lock.
- **Future Implications**: uma constraint de exclusão no PostgreSQL ou um lock no Redis seriam caminhos diferentes, e a constraint exigiria limpar sobreposições já existentes.
- **Temporal Context**: estável na API desde 2021-04; painel inalterado nesse ponto.

## Evidence Found in Codebase

### Key Files
- [`app/Http/Controllers/Api/V1/AgendamentoController.php`](../../../../../../../app/Http/Controllers/Api/V1/AgendamentoController.php) - linhas 51-56
- [`app/Agenda/Disponibilidade.php`](../../../../../../../app/Agenda/Disponibilidade.php) - linhas 61-70
- [`app/Http/Controllers/AgendamentoController.php`](../../../../../../../app/Http/Controllers/AgendamentoController.php) - linhas 53-67: sem lock
- [`app/Models/Agendamento.php`](../../../../../../../app/Models/Agendamento.php) - linhas 75-87: mudança de status sem checagem
- [`database/migrations/2019_04_18_171000_create_agendamentos_table.php`](../../../../../../../database/migrations/2019_04_18_171000_create_agendamentos_table.php) - só índice

### Code Evidence
```php
// app/Http/Controllers/Api/V1/AgendamentoController.php:52
$profissional = Profissional::where('ativo', true)->lockForUpdate()->findOrFail($dados['profissional_id']);

if ($disponibilidade->conflita($profissional->id, $inicio, $fim, $anterior?->id)) {
    return response()->json(['message' => 'Esse horário acabou de ser ocupado.'], 409);
}
```

### Impact Analysis
- Introduced: 2019-04-23 (checagem, `0c9512e`); 2021-04-06 (lock, `7be0a67`)
- Modified: reagendamento passou a ignorar o próprio agendamento em 2024-01-16 (`09c6423`); checagem movida para o serviço em 2025 (`e3b2252`, `8cd4f7d`)
- Affects: AGENDA, API, WEB
- `docs/ARQUITETURA.md` (2019) enuncia a regra: "Não deixamos dois agendamentos do mesmo profissional se sobreporem."

### Alternatives (if observable)
Nenhuma alternativa registrada em código, commits ou `contexto/`.

## Questions to Address in ADR (if created)

- Por que lock no profissional e não constraint de exclusão no banco?
- O painel ficou sem lock por escolha ou por esquecimento?
- Voltar um agendamento `cancelado` para `agendado` não passa por `conflita`; isso é aceito?

## Related Potential ADRs
- [Cálculo de horários livres sob demanda](./calculo-de-horarios-livres-sob-demanda.md)

## Additional Notes
Sem teste de concorrência na suíte. O reagendamento cria um novo registro e cancela o anterior na mesma transação (linhas 65-75), o que também dispara o aviso à lista de espera. Há sobreposição com o módulo API; consolidar. A nota usa base 70 (integridade do domínio central).
