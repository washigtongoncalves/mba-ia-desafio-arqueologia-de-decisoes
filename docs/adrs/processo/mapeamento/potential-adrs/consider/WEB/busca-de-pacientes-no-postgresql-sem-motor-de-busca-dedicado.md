# Potential ADR: Busca de pacientes por nome no PostgreSQL, sem motor de busca dedicado (Scout e Meilisearch testados e revertidos)

**Module**: WEB
**Category**: Technology
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

A busca por nome do painel é um `ilike '%termo%'` direto no PostgreSQL (`app/Http/Controllers/PacienteController.php`, linha 18), introduzido em 2020-04-15 (`81630eb`). Em maio de 2023 o time testou a troca por Laravel Scout com Meilisearch, para atender à reclamação de que nomes digitados com erro ou sem acento não eram encontrados: `a08461f` (Scout no model `Paciente`), `0494bd3` (contêiner no compose) e `8629f57` (painel usando o Scout).

O teste foi combinado com duração de duas semanas e desfeito em 2023-06-06 por três reverts (`a9de541`, `307e564`, `c99efbb`). O motivo registrado em `contexto/slack/geral.md` (2023-06-06): "é mais um serviço pra manter (índice, reindexação quando falha, backup, alerta), e pro volume atual a diferença foi pequena"; a maior clínica tinha cerca de 30 mil pacientes. Em 2023-05-24 o índice de um cliente havia ficado desatualizado depois de o Meilisearch reiniciar de madrugada.

A decisão que vale hoje não aparece no código do HEAD: só o histórico mostra que a alternativa foi avaliada e rejeitada.

## Why This Might Deserve an ADR

- **Impact**: define que a busca depende apenas do banco, sem índice paralelo a sincronizar.
- **Trade-offs**: menos operação, em troca de não tolerar erro de digitação nem ausência de acento. A queixa que motivou o teste continua sem solução: não há `unaccent` nem `pg_trgm` nas migrations.
- **Complexity**: baixa. A tentativa foi pequena (três commits) e os reverts foram limpos.
- **Team Knowledge**: evita que o mesmo teste seja refeito sem conhecer o resultado anterior.
- **Future Implications**: a condição que justificaria reabrir é o volume; Thiago sugeriu antes melhorar o filtro por nome no próprio banco.

Temporal Context: busca no banco desde abril de 2020, confirmada após o teste de junho de 2023.

Sobre a pontuação: motor de busca é um serviço de infraestrutura (categoria 1), que pela regra mecânica seria `must-document`. Como o serviço foi rejeitado e não faz parte do sistema, a nota foi mantida em 95: base 75, mais 10 (escopo), 5 (custo de mudança) e 5 (conhecimento do time).

## Evidence Found in Codebase

### Key Files
- [`app/Http/Controllers/PacienteController.php`](../../../../../../../app/Http/Controllers/PacienteController.php) - Linhas 15-24
  - Busca atual por nome com `ilike` e paginação.
- [`resources/views/pacientes/index.blade.php`](../../../../../../../resources/views/pacientes/index.blade.php)
  - Formulários separados de busca por nome e por CPF.
- [`contexto/slack/geral.md`](../../../../../../../contexto/slack/geral.md)
  - Mensagens de 2023-05-09 a 2023-06-07 com a proposta, o problema do índice e o resultado.

### Code Evidence
```php
// Trecho removido pelo revert a9de541 (versão do teste, commit 8629f57)
? Paciente::search($request->input('q'))
    ->where('tenant_id', $this->tenant()->id)
    ->paginate(20)
```

### Impact Analysis
- Introduced: 2020-04-15 (`81630eb`, busca no banco).
- Teste: 2023-05-16 a 2023-05-18.
- Reverted: 2023-06-06.
- Affects: tela de pacientes; o teste também alterou `app/Models/Paciente.php`, `composer.json`, `config/scout.php`, `docker-compose.yml` e `.env.example`.

### Alternatives (if observable)
- Laravel Scout com Meilisearch: testado e revertido.
- Melhorar o filtro por nome no banco: citado como caminho futuro, sem implementação no HEAD.
- Busca por CPF: caminho separado, por hash (módulo PRIVACY).

## Questions to Address in ADR (if created)

- A limitação com acentos é aceita ou há um plano (`unaccent`, `pg_trgm`)?
- A partir de que volume ou queixa a decisão deve ser revista?
- Os "números" do teste prometidos no Slack foram registrados em algum lugar? Nos rastros só há a conclusão qualitativa.
- Um índice externo com nome, telefone e e-mail de pacientes teria implicações de LGPD? O código do teste indexava esses campos, mas nenhum rastro cita isso como motivo da rejeição.

## Related Potential ADRs
- Criptografia de CPF com hash para busca (módulo PRIVACY).
- Monólito Laravel com painel Blade (módulo WEB).

## Additional Notes
- A decisão também toca os módulos DATA e INFRA; conferir duplicidade na consolidação do índice.
