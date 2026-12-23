# Potential ADR: Horários de agenda gravados em hora local da clínica, sem fuso

**Module**: DATA
**Category**: Architecture
**Priority**: Must Document (Score: 125)
**Date Identified**: 2026-12-22

---

## What Was Identified

`agendamentos.inicio` e `fim` são colunas `dateTime` (não `dateTimeTz`) que guardam a hora de relógio da clínica, sem deslocamento. Painel e API leem e devolvem o texto `Y-m-d H:i` sem fuso. O fuso fica em `tenants.timezone` (desde 2019-05-06, padrão `America/Sao_Paulo`) e a aplicação usa `America/Sao_Paulo` como fuso global desde 2019-04-03 (`9657955`). Para comparar com "agora", o código calcula o instante no fuso da clínica (`Tenant::agora()`) e compara as representações em texto.

Não há registro de discussão sobre essa escolha. O que há são duas correções causadas por ela: `a00525b` (2022-03-15, horários livres da API respeitam o fuso da clínica) e `81c9949` (2022-11-08, lembretes saindo 3 horas adiantados). No segundo caso, a reescrita do comando na unificação comparava `inicio` com o `now()` do Postgres, em UTC (`contexto/slack/geral.md`, 2022-11-08). A correção passou a calcular o "agora" em PHP, clínica por clínica.

## Why This Might Deserve an ADR

- **Impact**: afeta disponibilidade, conflito de horário, lembretes, relatório de faltas, painel e contrato da API.
- **Trade-offs**: leitura e exibição simples, contra a obrigação de nunca usar o relógio do banco ou o fuso global em comparações; o dado sozinho não identifica um instante.
- **Complexity**: mudar exige converter dados históricos e o contrato de `/api/v1`, cujos clientes não se atualizam à força.
- **Team Knowledge**: regra implícita que já causou incidente em produção.
- **Future Implications**: clínicas em fusos diferentes dependem de cada consulta usar `tenant->timezone`; outros carimbos (`lembrete_enviado_em`, `avisado_em`) usam o `now()` da aplicação, no fuso global, o que mistura duas convenções no mesmo registro.

Temporal Context: convenção presente desde 2019; regra de comparação consolidada desde 2022-11.

## Evidence Found in Codebase

### Key Files
- [`database/migrations/2019_04_18_171000_create_agendamentos_table.php`](../../../../../../../database/migrations/2019_04_18_171000_create_agendamentos_table.php) - Linhas 21-22
- [`app/Models/Tenant.php`](../../../../../../../app/Models/Tenant.php) - `agora()`
- [`app/Console/Commands/EnfileirarLembretes.php`](../../../../../../../app/Console/Commands/EnfileirarLembretes.php) - Linhas 22-29
- [`app/Agenda/Disponibilidade.php`](../../../../../../../app/Agenda/Disponibilidade.php) - Linhas 50, 67-68
- [`app/Http/Resources/AgendamentoResource.php`](../../../../../../../app/Http/Resources/AgendamentoResource.php) - Linhas 14-15
- [`config/app.php`](../../../../../../../config/app.php) - Linha 77

### Code Evidence
```php
// app/Console/Commands/EnfileirarLembretes.php
$agora = $tenant->agora();
$limite = $agora->addHours(config('lembretes.antecedencia_horas'));
// ...
->whereBetween('inicio', [$agora->toDateTimeString(), $limite->toDateTimeString()])
```

### Impact Analysis
- Introduced: 2019-04-18 (`fb963ec`, tabela de agendamentos)
- Modified: correções de fuso em 2022-03-15 (`a00525b`) e 2022-11-08 (`81c9949`)
- Last change: a lógica de comparação foi levada para o serviço de disponibilidade em 2025-01-21 (`e3b2252`)
- Affects: AGENDA, API, NOTIF, WEB, DATA
- Recent themes: fuso da clínica, lembretes adiantados

### Alternatives (if observable)
Nenhuma alternativa (`timestamptz`, UTC no banco) foi registrada como considerada. A forma anterior, comparar no SQL com `now()`, aparece no diff de `81c9949` e foi abandonada.

## Questions to Address in ADR (if created)

- Hora local sem fuso foi intencional ou padrão do esqueleto? Não há fonte.
- Existe clínica fora de `America/Sao_Paulo`? Seeds e factories só usam esse fuso.
- Qual a regra para novas consultas e para carimbos de sistema?

## Related Potential ADRs
- [PostgreSQL como banco relacional único](./postgresql-como-banco-relacional-unico.md)

## Additional Notes
- Pontuação: tratada como infraestrutura de domínio central de um produto de agendamento (base 70, mais escopo 15, custo 20, conhecimento 20). Sem essa base, pela fórmula estrita, ficaria abaixo do corte. A classificação é um julgamento a confirmar.
- A decisão é implícita: um ADR deve registrá-la como tal, sem inventar motivação.
- Pode sobrepor AGENDA ou NOTIF; consolidar se esses módulos a tiverem levantado.
