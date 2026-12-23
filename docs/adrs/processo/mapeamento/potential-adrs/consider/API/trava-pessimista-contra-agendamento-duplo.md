# Potential ADR: Trava pessimista no profissional contra agendamento duplo pela API

**Module**: API
**Category**: Architecture
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

Na marcação pelo app, a API abre uma transação, bloqueia a linha do profissional (`SELECT ... FOR UPDATE`), verifica sobreposição e só então grava. Requisições simultâneas da API para o mesmo profissional passam a ser atendidas em série. Se o horário já foi tomado, a resposta é 409 "Esse horário acabou de ser ocupado.".

A trava foi introduzida em `7be0a67` (2021-04-06, "retorna 409 quando o horário já foi ocupado"), duas semanas depois de a v1 ir ao ar. Antes, verificação e gravação não eram atômicas. A verificação foi movida para `App\Agenda\Disponibilidade::conflita` em `8cd4f7d` (2025-02-18). Nenhum rastro em `contexto/` discute a escolha.

## Why This Might Deserve an ADR

- **Impact**: protege a regra central da agenda, declarada em `docs/ARQUITETURA.md`: não há dois agendamentos sobrepostos do mesmo profissional.
- **Trade-offs**: a garantia está na aplicação e em um único caminho de escrita, não no banco.
- **Complexity**: depende de todo escritor de agendamentos travar a mesma linha.
- **Team Knowledge**: quem criar outro caminho de marcação precisa saber disso.
- **Future Implications**: o painel já não segue a regra (ver abaixo).

Temporal Context: estável desde abril de 2021.

## Evidence Found in Codebase

### Key Files
- [`app/Http/Controllers/Api/V1/AgendamentoController.php`](../../../../../../../app/Http/Controllers/Api/V1/AgendamentoController.php) - linhas 51-56
- [`app/Agenda/Disponibilidade.php`](../../../../../../../app/Agenda/Disponibilidade.php) - linhas 61-70: `conflita`
- [`app/Http/Controllers/AgendamentoController.php`](../../../../../../../app/Http/Controllers/AgendamentoController.php) - linhas 53-57: o painel verifica e grava sem transação nem trava
- [`tests/Feature/Api/AgendamentosTest.php`](../../../../../../../tests/Feature/Api/AgendamentosTest.php) - linhas 73-90: testa o 409 com agendamento prévio, não com concorrência

### Code Evidence
```php
// app/Http/Controllers/Api/V1/AgendamentoController.php:51
return DB::transaction(function () use (...) {
    $profissional = Profissional::where('ativo', true)->lockForUpdate()->findOrFail($dados['profissional_id']);

    if ($disponibilidade->conflita($profissional->id, $inicio, $fim, $anterior?->id)) {
        return response()->json(['message' => 'Esse horário acabou de ser ocupado.'], 409);
    }
```

### Impact Analysis
- Introduced: 2021-04-06 (`7be0a67`)
- Modified: ajustes em 2024-01-16 (`09c6423`, reagendamento) e 2025-02-18 (`8cd4f7d`)
- Affects: marcação e reagendamento pela API
- Não há restrição de unicidade ou de exclusão sobre `agendamentos` nas migrations

### Alternatives (if observable)
Nenhuma registrada. Uma restrição de exclusão no PostgreSQL seria a alternativa no banco, mas não há indício de que tenha sido avaliada.

## Questions to Address in ADR (if created)

- A garantia deve valer para o painel também?
- Por que na aplicação e não no banco?

## Related Potential ADRs
- [API REST com versão na URL](../../must-document/API/api-rest-versionada-na-url.md)

## Additional Notes
- Pontuação: pela soma só das três dimensões (máximo 75) o item ficaria abaixo do corte. Foi aplicada a base 70 de decisão crítica ao domínio (nota "Domain-Specific Infrastructure"): 70 + escopo 10 + custo de mudança 5 + conhecimento 10. É um julgamento, a confirmar na consolidação. Pode ser absorvido por uma ADR do módulo AGENDA.
- Observações de leitura estática, não executadas: o painel pode colidir com a API ou consigo mesmo; `$anterior` é lido antes da transação (linhas 43-45), então dois reagendamentos simultâneos do mesmo agendamento poderiam criar dois novos.
