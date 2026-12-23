# ADR-002: Monólito Laravel com telas em Blade

- **Status:** Accepted
- **Data:** 2019-04-02
- **Decisores:** Helena Duarte, Rafael Lima, Juliana Prado
- **Relações:** nenhuma

## Contexto

O MVP tinha de estar em produção em três meses, para três clínicas parceiras, com um prazo que a CEO tratou como inegociável. O escopo era agenda, cadastro de pacientes, marcação pela recepção, lembrete por e-mail e um relatório mensal. O app para o paciente ficou de fora (`contexto/atas/2019-04-02-kickoff-tecnico.md`).

O código ficaria com duas pessoas, Rafael e Juliana. O esqueleto do Laravel já estava no repositório desde a véspera (`c5c258b`), e o front-end que vem com ele já tinha sido removido (`92b00f0`). A data desta ADR é a da reunião de kickoff, o primeiro registro da decisão com os motivos e a alternativa.

## Opções consideradas

- **Monólito em Laravel com telas em Blade**, a opção escolhida (`contexto/atas/2019-04-02-kickoff-tecnico.md`). Os motivos estão na decisão.
- **Back-end em Node com uma SPA em React.** Descartada “porque ninguém do time tem experiência real com essa combinação e o prazo do MVP não comporta a curva de aprendizado” (`contexto/atas/2019-04-02-kickoff-tecnico.md`).

## Decisão

Construir “um monólito em **PHP com Laravel**, com as telas renderizadas no servidor em **Blade**. Sem front-end separado.” (`contexto/atas/2019-04-02-kickoff-tecnico.md`)

Motivos registrados na ata:

- o time “domina PHP e Laravel e já entregou projetos assim”;
- em três meses, “não há espaço para aprender stack nova nem para manter dois projetos (API + front)”;
- “as telas do MVP são formulários e listagens, sem necessidade de interface muito dinâmica”.

## Consequências

### Positivas

- Um projeto só para manter, sem API e front-end separados (`contexto/atas/2019-04-02-kickoff-tecnico.md`).
- Nenhum build de JavaScript: “cada tela é uma view Blade” (`docs/ARQUITETURA.md`).
- O prazo que pesou na escolha foi cumprido: “MVP no ar pras três parceiras” (`contexto/slack/arquitetura.md`, 2019-07-01 09:00, Rafael Lima). Nenhuma fonte avalia quanto a escolha contribuiu para isso.

### Negativas

- Quando o app do paciente entrou em pauta, não havia API para ele: “vou precisar de uma API. hoje tudo é Blade, né?” (`contexto/slack/arquitetura.md`, 2021-02-17 10:02, Beatriz Nogueira). A API foi construída dentro do mesmo monólito.
- O limite da escolha foi admitido na própria reunião. Rafael comentou “que pode fazer sentido rever no futuro se houver app ou front mais rico, mas não agora” (`contexto/atas/2019-04-02-kickoff-tecnico.md`).

## Evidências

### Commits

- `c5c258b` (2019-04-01): projeto inicial em Laravel 5.8
- `92b00f0` (2019-04-01): “remove frontend do skeleton, vamos de blade puro”

### Arquivos

- `composer.json`: Laravel como framework
- `routes/web.php`: rotas do painel
- `resources/views/layouts/painel.blade.php`: layout das telas
- `package.json` (removido em `92b00f0`)

### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): decisão, motivos e alternativa
- `docs/ARQUITETURA.md`: “É um monólito Laravel (5.8) com as telas renderizadas no servidor em Blade.”
- `contexto/slack/arquitetura.md` (2019-07-01 09:00, Rafael Lima): “MVP no ar pras três parceiras”
- `contexto/slack/arquitetura.md` (2021-02-17 10:02, Beatriz Nogueira): “hoje tudo é Blade, né?”
- `contexto/slack/arquitetura.md` (2021-02-17 10:03, Rafael Lima): “a api mora no mesmo monolito, em routes/api.php”
