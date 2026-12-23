# Potential ADR: Horários livres calculados sob demanda por um serviço de disponibilidade compartilhado

**Module**: AGENDA
**Category**: Architecture
**Priority**: Must Document (Score: 120)
**Date Identified**: 2026-12-22

---

## What Was Identified

O Horalis não grava horários (slots) no banco. A cada consulta, `App\Agenda\Disponibilidade` monta os horários a partir das faixas semanais do profissional (`disponibilidades`), descarta o dia se houver feriado ou bloqueio (do profissional ou da clínica) e retira o que se sobrepõe a agendamentos não cancelados. A grade começa no início de cada faixa e avança pela duração do serviço; o `fim` do agendamento também vem dessa duração (regra que substituiu o campo `hora_fim` digitado, `bb17563`, 2019-06-11).

A centralização é recente. A regra nasceu dentro dos controladores: bloqueio no painel em 2019 (`594b7f2`) e o cálculo de horários na API em 2021 (`c1f87bc`). As cópias divergiram: a API só passou a respeitar bloqueios em 2022-11-22 (`0ff7246`) e a ignorar cancelados em 2023-02-07 (`70931e1`). Em 2025-01 o serviço foi extraído para o painel (`e3b2252`, com testes em `a09664a`) e em 2025-02-18 a API passou a usá-lo (`8cd4f7d`), inclusive para recusar marcação fora da grade.

A unificação é parcial: a API valida pela grade (`horariosLivres`), o painel valida apenas `diaBloqueado` e `conflita`. A recepção pode marcar fora das faixas do profissional, fora da grade ou em horário passado.

## Why This Might Deserve an ADR

- **Impact**: é o núcleo do produto; define o que o paciente vê no app e o que a API aceita.
- **Trade-offs**: sem tabela de slots não há sincronização nem geração antecipada; o custo é recalcular a cada requisição e manter a grade presa à duração do serviço.
- **Complexity**: combina faixas, bloqueios por intervalo, feriados, ocupação, reagendamento (`$ignorarId`) e o momento atual.
- **Team Knowledge**: quem mexer em agenda precisa saber que a regra mora no serviço e que o painel aplica só parte dela.
- **Future Implications**: encaixes, intervalos entre consultas, mais de um paciente por horário ou slots materializados mudam esse contrato.
- **Temporal Context**: cálculo sob demanda desde 2021 na API; serviço compartilhado desde 2025-02.

## Evidence Found in Codebase

### Key Files
- [`app/Agenda/Disponibilidade.php`](../../../../../../../app/Agenda/Disponibilidade.php) - linhas 17-59 (grade), 61-70 (conflito), 72-87 (bloqueio e feriado)
- [`app/Http/Controllers/Api/V1/HorarioController.php`](../../../../../../../app/Http/Controllers/Api/V1/HorarioController.php) - linha 29
- [`app/Http/Controllers/Api/V1/AgendamentoController.php`](../../../../../../../app/Http/Controllers/Api/V1/AgendamentoController.php) - linhas 54-63
- [`app/Http/Controllers/AgendamentoController.php`](../../../../../../../app/Http/Controllers/AgendamentoController.php) - linhas 44-55: painel sem checagem de grade
- [`config/feriados.php`](../../../../../../../config/feriados.php) - feriados em arquivo, iguais para todas as clínicas
- [`tests/Feature/Agenda/DisponibilidadeTest.php`](../../../../../../../tests/Feature/Agenda/DisponibilidadeTest.php)

### Code Evidence
```php
// app/Agenda/Disponibilidade.php:43
while ($inicio->addMinutes($servico->duracao_minutos)->lte($limite)) {
    $fim = $inicio->addMinutes($servico->duracao_minutos);
```

### Impact Analysis
- Introduced: 2019 (regras no painel); 2021-03-09 (cálculo na API, `c1f87bc`); 2025-01-21 (serviço, `e3b2252`)
- Modified: o serviço tem 1 commit; o `HorarioController`, 8
- Last change: 2025-06-10 (`9b91cf8`, rejeita data passada na busca)
- Affects: AGENDA, API, WEB
- Recent themes: extração do serviço, correções de divergência

### Alternatives (if observable)
- Lógica duplicada em cada controlador: estado anterior, substituído em 2025.
- Agenda como microsserviço: `docs/ARQUITETURA.md` (2019) previa separar em 2020. Não aconteceu; o que existe é uma classe no monólito. Não há registro da decisão de desistir.

## Questions to Address in ADR (if created)

- Por que calcular sob demanda em vez de materializar slots? Sem registro nos rastros.
- O painel pode marcar fora da grade de propósito (encaixe) ou é lacuna? Sem registro.
- Feriados devem ser configuração em código? As datas móveis em `config/feriados.php` param em 2020, então Carnaval, Sexta-feira Santa e Corpus Christi não bloqueiam a agenda desde 2021.

## Related Potential ADRs
- [Prevenção de conflito por lock no profissional](./prevencao-de-conflito-por-lock-no-profissional.md)
- [Horários em hora local da clínica](./horarios-em-hora-local-da-clinica.md)

## Additional Notes
Não há tela nem rota para cadastrar disponibilidades ou bloqueios; no repositório, só os seeds criam esses registros. A nota usa base 70 (infraestrutura de domínio central do produto).
