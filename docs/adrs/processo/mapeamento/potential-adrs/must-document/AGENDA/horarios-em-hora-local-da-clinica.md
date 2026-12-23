# Potential ADR: Datas e horários gravados em hora local, sem fuso, com "agora" calculado no fuso de cada clínica

**Module**: AGENDA
**Category**: Architecture
**Priority**: Must Document (Score: 130)
**Date Identified**: 2026-12-22

---

## What Was Identified

O Horalis grava `inicio` e `fim` do agendamento como hora de parede, em colunas `timestamp` sem fuso, e não em UTC. O fuso global da aplicação foi trocado de `UTC` para `America/Sao_Paulo` em 2019-04-03 (`9657955`), e a tabela `tenants` nasceu em 2019-05-06 com a coluna `timezone` (padrão `America/Sao_Paulo`). Comparações com o momento atual são feitas em PHP, no fuso da clínica (`Tenant::agora()`), e passadas ao banco como texto (`toDateTimeString()`).

A segunda metade da regra, a de calcular "agora" no fuso da clínica, foi consolidada depois de falhas. Em 2022-03-15 (`a00525b`, "horários livres respeitam o fuso da clínica") a API passou a esconder horários que já passaram. Em 2022-11-08 (`81c9949`, "lembretes saindo 3h adiantados") o enfileiramento de lembretes deixou de usar o `now()` do PostgreSQL, que rodava em UTC. Em 2025-01-21 (`e3b2252`) o cálculo foi reunido em `Tenant::agora()`.

A regra é hoje mista: o fuso é configurável por clínica para calcular "agora", mas os valores são interpretados no fuso global da aplicação, e todos os seeds e testes usam São Paulo.

## Why This Might Deserve an ADR

- **Impact**: afeta disponibilidade, marcação, agenda do dia, lembretes, relatório de faltas e o contrato da API (`inicio` no formato `Y-m-d H:i`, sem fuso).
- **Trade-offs**: leitura direta no banco e nas telas, sem conversão; em troca, toda comparação com o momento atual precisa usar o fuso da clínica, e uma clínica em outro fuso não foi exercitada por seed ou teste.
- **Complexity**: o erro não aparece em teste que não fixe o relógio e o fuso. Já produziu pelo menos um incidente em produção.
- **Team Knowledge**: quem escrever consulta com `now()` do banco repete o defeito de 2022.
- **Future Implications**: atender clínica fora do fuso de Brasília ou migrar para UTC exige converter dados históricos e mudar o contrato da API.
- **Temporal Context**: armazenamento em hora local desde 2019; regra do "agora" estável desde 2022-11.

## Evidence Found in Codebase

### Key Files
- [`app/Models/Tenant.php`](../../../../../../../app/Models/Tenant.php) - linhas 25-28: `agora()`
- [`config/app.php`](../../../../../../../config/app.php) - linha 77: fuso global
- [`database/migrations/2019_05_06_140000_create_tenants_table.php`](../../../../../../../database/migrations/2019_05_06_140000_create_tenants_table.php) - coluna `timezone`
- [`database/migrations/2019_04_18_171000_create_agendamentos_table.php`](../../../../../../../database/migrations/2019_04_18_171000_create_agendamentos_table.php) - `dateTime` sem fuso
- [`app/Console/Commands/EnfileirarLembretes.php`](../../../../../../../app/Console/Commands/EnfileirarLembretes.php) - linhas 22-29: janela calculada por clínica
- [`app/Agenda/Disponibilidade.php`](../../../../../../../app/Agenda/Disponibilidade.php) - linha 50: comparação textual com `$agora`
- [`tests/Feature/Lembretes/EnfileirarLembretesTest.php`](../../../../../../../tests/Feature/Lembretes/EnfileirarLembretesTest.php) - relógio fixo e teste de fuso

### Code Evidence
```php
// app/Models/Tenant.php:25
public function agora(): CarbonImmutable
{
    return CarbonImmutable::now($this->timezone);
}
```

### Impact Analysis
- Introduced: 2019-04-03 (`9657955`) e 2019-05-06 (coluna `timezone`)
- Correções: 2022-03-15 (`a00525b`), 2022-11-08 (`81c9949`)
- Last change: 2025-01-21 (`e3b2252`)
- Affects: AGENDA, NOTIF, API, WEB, DATA
- Rastro em `contexto/slack/geral.md`, 2022-11-08 21:52-23:42: Juliana descreve a causa ("o horário do agendamento tá gravado no horário de Brasília") e a correção.

### Alternatives (if observable)
- UTC: era o padrão do esqueleto e foi trocado em `9657955`. Nenhum motivo registrado.
- Comparar no banco com `now()`: usado até `81c9949` e abandonado.

## Questions to Address in ADR (if created)

- Por que hora local em vez de UTC ou `timestamptz`? Os rastros examinados não registram o motivo.
- O sistema se propõe a atender clínicas em outros fusos? O que `tenants.timezone` garante hoje?
- Como `lembrete_enviado_em` e `avisado_em`, gravados com `now()` no fuso global, se relacionam com a regra?

## Related Potential ADRs
- [Cálculo de horários livres sob demanda](./calculo-de-horarios-livres-sob-demanda.md)

## Additional Notes
Leitura estática; o comportamento com um fuso diferente de São Paulo não foi executado. Há sobreposição com NOTIF (incidente dos lembretes); consolidar em um único ADR.
