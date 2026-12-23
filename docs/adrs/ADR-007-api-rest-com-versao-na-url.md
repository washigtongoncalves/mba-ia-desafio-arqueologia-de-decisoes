# ADR-007: API REST com versão na URL

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima, Beatriz Nogueira, Marcos Teixeira
- **Relações:** depends on [ADR-002](ADR-002-monolito-laravel-com-blade.md)

## Contexto

Rafael e Beatriz tinham fechado o escopo do aplicativo de celular do paciente: ver horários livres, marcar, consultar e cancelar agendamentos (`contexto/slack/arquitetura.md`, 2021-02-17 10:00, Rafael Lima). O sistema só tinha as telas em Blade, e o app precisava de uma API (`contexto/slack/arquitetura.md`, 2021-02-17 10:02, Beatriz Nogueira).

Quem atualiza o app é o paciente, e não a empresa: “app de loja não dá pra forçar atualização, tem paciente que vai ficar meses com a versão velha instalada” (`contexto/slack/arquitetura.md`, 2021-02-17 10:10, Beatriz Nogueira). Versões antigas e novas do app usariam a API ao mesmo tempo.

## Opções consideradas

- **REST com a versão na URL**, `/api/v1/...`, a opção escolhida (`contexto/slack/arquitetura.md`, 2021-02-17 10:10, Beatriz Nogueira).
- **Versão num cabeçalho HTTP.** Marcos perguntou: “versão no header não seria mais "correto"?” (`contexto/slack/arquitetura.md`, 2021-02-17 10:13, Marcos Teixeira). Descartada: “até seria, mas na URL é mais fácil de enxergar no log e de rotear” (`contexto/slack/arquitetura.md`, 2021-02-17 10:15, Beatriz Nogueira).
- **GraphQL.** Era o plano de 2019 para o app (`docs/ARQUITETURA.md`). A conversa de 2021 já parte de REST e não cita esse plano. Motivo do abandono: Needs Input.

## Decisão

Criar uma API REST com a versão no caminho, `/api/v1`: “vai de URL. simples” (`contexto/slack/arquitetura.md`, 2021-02-17 10:16, Rafael Lima). Ela fica no mesmo monólito do painel, em `routes/api.php` (`contexto/slack/arquitetura.md`, 2021-02-17 10:03, Rafael Lima).

O contrato da versão publicada não deve quebrar: “se mudar muito, vira /api/v2 e a v1 continua viva até o pessoal atualizar” (`contexto/slack/arquitetura.md`, 2021-02-17 10:11, Beatriz Nogueira).

## Consequências

### Positivas

- A versão aparece no log e nas rotas, e no app “é só a base url” (`contexto/slack/arquitetura.md`, 2021-02-17 10:15, Beatriz Nogueira).
- Dois anos depois, a primeira versão ainda bastava: “o app 3.0 continua usando /api/v1, não precisou de v2” (`contexto/slack/arquitetura.md`, 2023-08-01 14:30, Beatriz Nogueira).

### Negativas

- O time ficou preso ao contrato publicado: “então a gente não pode quebrar contrato” (`contexto/slack/arquitetura.md`, 2021-02-17 10:11, Beatriz Nogueira).
- Uma mudança grande obriga a manter duas versões no ar até os pacientes atualizarem o app (`contexto/slack/arquitetura.md`, 2021-02-17 10:11, Beatriz Nogueira).

## Divergências entre fontes

- **A v1 mudou depois de publicada.** A conversa diz que o contrato não pode quebrar. No código, a lista de agendamentos passou a vir em páginas de 20 (`1cd87ff`), os campos `profissional_id` e `servico_id` deram lugar a objetos (`5da94bb`), e dois códigos de erro mudaram: horário ocupado passou de 422 para 409 (`7be0a67`), e cancelar agendamento de outro paciente passou de 403 para 404 (`c982411`). Dois pedidos antes aceitos passaram a ser recusados com 422: marcar fora da agenda do profissional (`8cd4f7d`) e consultar horários de uma data passada (`9b91cf8`). A URL continuou `/api/v1`. O código do app não está no repositório, e nenhuma fonte diz se essas mudanças o afetaram.

## Needs Input

- Por que o GraphQL previsto em 2019 foi abandonado?
- As mudanças na v1 foram combinadas com o app antes de ir ao ar?

## Evidências

### Commits

- `e75f608` (2021-03-04): prefixo `v1` nas rotas e login do paciente
- `c1f87bc` (2021-03-09): horários livres
- `5d1b376` (2021-03-11): agendamentos do paciente
- `7be0a67` (2021-04-06): resposta 409 para horário ocupado
- `1cd87ff` (2021-07-13): paginação da lista de agendamentos
- `5da94bb` (2021-10-05): objetos `profissional` e `servico` na resposta
- `c982411` (2024-10-08): resposta 404 para agendamento de outro paciente
- `8cd4f7d` (2025-02-18): recusa de marcação fora da agenda
- `9b91cf8` (2025-06-10): recusa de data passada na consulta de horários

### Arquivos

- `routes/api.php`: rotas com o prefixo `v1`
- `app/Http/Controllers/Api/V1/AgendamentoController.php`: agendamentos do paciente
- `app/Http/Controllers/Api/V1/HorarioController.php`: horários livres
- `app/Http/Resources/AgendamentoResource.php`: formato da resposta

### Rastros

- `contexto/slack/arquitetura.md` (2021-02-17 10:00, Rafael Lima): “primeira versão: ver horários livres, marcar, ver os agendamentos e cancelar”
- `contexto/slack/arquitetura.md` (2021-02-17 10:03, Rafael Lima): “a api mora no mesmo monolito, em routes/api.php”
- `contexto/slack/arquitetura.md` (2021-02-17 10:10, Beatriz Nogueira): “proposta: REST com a versão na URL”
- `contexto/slack/arquitetura.md` (2021-02-17 10:13, Marcos Teixeira): “versão no header não seria mais "correto"?”
- `contexto/slack/arquitetura.md` (2021-02-17 10:16, Rafael Lima): “vai de URL. simples”
- `contexto/slack/arquitetura.md` (2021-03-24 10:05, Beatriz Nogueira): “/api/v1 em produção. app enviado pras lojas”
- `docs/ARQUITETURA.md`: “App do paciente em React Native, consumindo uma API GraphQL.”
