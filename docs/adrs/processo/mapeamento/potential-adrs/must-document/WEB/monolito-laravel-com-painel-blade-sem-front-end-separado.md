# Potential ADR: Monólito Laravel com painel renderizado no servidor (Blade), sem front-end separado

**Module**: WEB
**Category**: Architecture
**Priority**: Must Document (Score: 150)
**Date Identified**: 2026-12-22

---

## What Was Identified

O painel da recepção e dos profissionais é parte do próprio monólito Laravel: controladores carregam os dados com Eloquent e devolvem views Blade, a interação é feita com formulários HTML (GET/POST/PATCH) e o visual vem de um único CSS estático, `public/css/painel.css`. Não há `package.json`, bundler, framework de JavaScript nem API consumida pelo painel. O único comportamento no cliente encontrado nas views é um `onchange` com `confirm()` na troca de status (`resources/views/agenda/index.blade.php`, linha 58).

A decisão foi tomada e executada no início. O esqueleto do Laravel trazia Vue, Bootstrap, jQuery e laravel-mix, removidos no mesmo dia da criação do projeto (`92b00f0`, 2019-04-01, "remove frontend do skeleton, vamos de blade puro"). A ata de 2019-04-02 (`contexto/atas/2019-04-02-kickoff-tecnico.md`) registra a escolha, a alternativa e os motivos: o time (Rafael e Juliana) dominava PHP e Laravel; o prazo de três meses não comportava aprender stack nova nem manter dois projetos (API e front); as telas do MVP eram formulários e listagens. A alternativa descartada foi back-end em Node com SPA em React, por falta de experiência do time e pelo prazo, com a ressalva de que poderia ser revista "se houver app ou front mais rico".

Essa condição de revisão apareceu em 2021, com o app do paciente. O painel continuou em Blade e a API REST foi adicionada ao mesmo monólito, em `routes/api.php` (`contexto/slack/arquitetura.md`, 2021-02-17 10:03: "tudo blade. a api mora no mesmo monolito"). Não foi encontrado registro de que a SPA tenha sido reavaliada para o painel.

## Why This Might Deserve an ADR

- **Impact**: define a plataforma de todo o sistema e a forma de construir qualquer tela. A API, os jobs e os comandos vivem na mesma base de código.
- **Trade-offs**: uma só aplicação e uma só linguagem, sem contrato de API para o painel, em troca de recarga de página a cada ação e interface limitada. Como consequência observável (a ligação com a falta de JavaScript é inferência), a tela de novo agendamento carrega todos os pacientes da clínica em um `<select>` (`app/Http/Controllers/AgendamentoController.php`, linha 23), sem paginação nem autocomplete; um rastro de 2023 fala em clínica com cerca de 30 mil pacientes.
- **Complexity**: baixa na construção; alta para reverter, pois exigiria criar uma API para o painel, outra forma de autenticação ou o uso de sessão na API, e reescrever as telas.
- **Team Knowledge**: quem mexe no sistema precisa saber que não há etapa de build de front-end e que o painel não consome `/api/v1`.
- **Future Implications**: regras de negócio tendem a ser implementadas duas vezes, no controlador do painel e no da API. Hoje a marcação pela API usa transação com `lockForUpdate` e a do painel não.

Temporal Context: estável desde abril de 2019 (mais de sete anos), atravessando as atualizações de Laravel 5.8 para 10.

## Evidence Found in Codebase

### Key Files
- [`routes/web.php`](../../../../../../../routes/web.php)
  - Rotas do painel sob os middlewares `auth` e `tenant`, todas apontando para controladores que devolvem HTML ou redirecionamento.
- [`resources/views/layouts/painel.blade.php`](../../../../../../../resources/views/layouts/painel.blade.php)
  - Layout único, com o CSS estático e nenhum script carregado.
- [`app/Http/Controllers/AgendaController.php`](../../../../../../../app/Http/Controllers/AgendaController.php)
  - Consulta Eloquent e `view()` direto; filtros por query string.
- [`contexto/atas/2019-04-02-kickoff-tecnico.md`](../../../../../../../contexto/atas/2019-04-02-kickoff-tecnico.md) - Linhas 32-43
  - Decisão, motivos e alternativa descartada.
- [`docs/ARQUITETURA.md`](../../../../../../../docs/ARQUITETURA.md)
  - Documento de julho de 2019, desatualizado em vários pontos, mas cuja descrição do monólito Blade sem build de JavaScript continua válida.

### Code Evidence
```php
// app/Http/Controllers/PacienteController.php:17-23
$pacientes = Paciente::query()
    ->when($request->filled('q'), fn ($query) => $query->where('nome', 'ilike', '%'.$request->input('q').'%'))
    ->orderBy('nome')
    ->paginate(20)
    ->withQueryString();

return view('pacientes.index', ['pacientes' => $pacientes]);
```

### Impact Analysis
- Introduced: 2019-04-01 (`c5c258b`, `92b00f0`); layout base em 2019-04-04 (`5a498bb`).
- Modified: 38 commits tocam `resources/views` ou `public/css`, de 2019 a 2025.
- Last change: 2025-08-12 ("style: ajustes de layout no painel", `034da54`).
- Affects: 8 views, 7 controladores (incluindo o de login), `routes/web.php`; a escolha do Laravel afeta o repositório inteiro.
- Recent themes: ajustes de layout, lista de espera, extração do serviço de disponibilidade.
- Framework: `5f57d55` (Laravel 6), `2069974` (8), `9cae2ef` (9), `40d1dc9` (10).

### Alternatives (if observable)
- Back-end em Node com SPA em React: considerada e descartada na ata de 2019-04-02.
- Manter dois projetos (API e front): descartado no mesmo registro, pelo prazo.

## Questions to Address in ADR (if created)

- Os motivos de 2019 (experiência do time, prazo de três meses, telas simples) ainda valem? Quem decidiu já não está na empresa.
- Em que condição o painel deixaria de ser renderizado no servidor?
- Qual é o limite aceito de JavaScript nas views (inline, arquivo estático, nenhum)?
- Onde devem morar as regras compartilhadas entre painel e API?
- Separar a escolha do framework (Laravel) da escolha de renderização (Blade) em dois ADRs? A ata tratou as duas como uma decisão.

## Related Potential ADRs
- API REST versionada no mesmo monólito (módulo API).
- Autenticação por sessão no painel e token no app (módulo AUTH).

## Additional Notes
- A aplicação não foi executada; a análise é estática.
- Os rastros são de ata escrita no dia e de chat; o `contexto/LEIA-ME.md` avisa que o material é incompleto.
