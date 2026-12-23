# ADR-013: Schema único com `tenant_id` e escopo global

- **Status:** Accepted
- **Data:** 2022-05-20
- **Decisores:** Rafael Lima, Juliana Prado, Marcos Teixeira, Thiago Fonseca, Beatriz Nogueira
- **Relações:** supersedes [ADR-003](ADR-003-um-schema-por-clinica.md); depends on [ADR-012](ADR-012-criptografia-de-campo-e-hash-do-cpf.md)

## Contexto

Cada clínica tinha o seu schema no PostgreSQL ([ADR-003](ADR-003-um-schema-por-clinica.md)), e uma mudança de tabela, a migration, precisava rodar em todos eles, um por um. Em 2022-04-12, um deploy passou por 380 schemas e levou cerca de 5h30. Enquanto isso, as clínicas ainda não atualizadas recebiam erro 500 (`docs/postmortems/2022-04-12-deploy-travado.md`).

O postmortem pediu a revisão do modelo. Na reunião, Rafael apontou os dois problemas que qualquer opção teria de resolver (`contexto/atas/2022-05-20-reuniao-tenancy.md`):

1. “o tempo de migration cresce com o número de clínicas (hoje 380, a previsão comercial é passar de 600 até o fim de 2023)”;
2. “durante o deploy existe um estado misto, com parte das clínicas no schema novo e parte no antigo”.

## Opções consideradas

- **Um schema só, com a coluna `tenant_id` e um filtro automático na aplicação**, a opção escolhida, proposta por Rafael e Marcos (`contexto/atas/2022-05-20-reuniao-tenancy.md`).
- **Manter um schema por clínica e rodar as migrations em paralelo.** Num teste de Juliana com cópia do banco, 8 processos “reduziriam o tempo de 5h30 para algo perto de 50 minutos”. Descartada: “Só reduz o tempo; não muda a natureza do problema.” O tempo continuaria crescendo, e o estado misto também continuaria (`contexto/atas/2022-05-20-reuniao-tenancy.md`).
- **Um banco por clínica.** Descartada: “Piora o problema de migração” e complica o custo e a gestão de conexões (`contexto/atas/2022-05-20-reuniao-tenancy.md`).
- **Um schema só, com Row Level Security (RLS)**, em que o próprio PostgreSQL filtra as linhas por clínica. Descartada por dois motivos: com conexões reaproveitadas, uma requisição poderia herdar a clínica da anterior, e “ninguém do time domina RLS”. Rafael registrou que a ideia “não é ruim em si e pode ser revisitada se o time ganhar experiência” (`contexto/atas/2022-05-20-reuniao-tenancy.md`).

## Decisão

Guardar os dados de todas as clínicas nas mesmas tabelas, com a coluna `tenant_id` indicando a clínica de cada linha. O motivo é o deploy: “A migration passa a rodar uma vez só, independentemente do número de clínicas, e o deploy deixa de ter estado misto” (`contexto/atas/2022-05-20-reuniao-tenancy.md`).

- Os models ganham um escopo global, um filtro por `tenant_id` aplicado sozinho nas consultas deles quando há uma clínica definida (`396964c`).
- Um middleware identifica a clínica do usuário logado, ou do dono do token na API (`e75b0d0`, `9356b12`).

A unificação só começaria com a criptografia da [ADR-012](ADR-012-criptografia-de-campo-e-hash-do-cpf.md) em produção e os dados existentes convertidos (`contexto/atas/2022-05-20-reuniao-tenancy.md`).

## Consequências

### Positivas

- O comando que passava por todos os schemas deixou de existir, e vale o `migrate` comum do Laravel (`827b1b7`).
- A migração dos dados terminou num sábado, com “contagens batendo em todas as tabelas” (`contexto/slack/arquitetura.md`, 2022-06-27 09:10, Thiago Fonseca).
- A conta de infraestrutura “caiu bastante depois disso” (`contexto/slack/geral.md`, 2023-10-17 15:04, Thiago Fonseca). A ata previa o efeito e registra que ele não motivou a escolha.

### Negativas

- Risco discutido na reunião: “uma consulta que fuja do escopo global (SQL cru, `DB::table`, `withoutGlobalScopes`) pode trazer dados de outra clínica”. O time combinou testes de isolamento e revisão obrigatória desses usos (`contexto/atas/2022-05-20-reuniao-tenancy.md`). Os primeiros testes estão em `f61f605`. O mesmo risco tinha levado o time a descartar em 2019 um banco único com uma coluna da clínica: “basta uma consulta sem o filtro para mostrar dados de outra clínica” (`contexto/atas/2019-04-02-kickoff-tecnico.md`).
- Outro risco discutido: “a separação física deixa de existir, o que aumenta o peso dos dados sensíveis em texto claro” (`contexto/atas/2022-05-20-reuniao-tenancy.md`).
- O filtro automático só age quando há uma clínica definida (`app/Tenancy/TenantScope.php`), o que o código faz nas rotas que exigem login, menos a de sair do painel (`app/Http/Middleware/IdentificarTenant.php`, `routes/web.php`, `routes/api.php`) e no login do app (`app/Http/Controllers/Api/V1/AuthController.php`). Os comandos e o job de lembrete, a tarefa em segundo plano que envia cada mensagem, rodam sem ele. O `app/Console/Commands/EnfileirarLembretes.php` e o `app/Console/Commands/RelatorioFaltas.php` filtram a clínica à mão.
- Os tokens do app, da [ADR-008](ADR-008-sanctum-com-token-opaco.md), ficaram fora da cópia dos dados, e os pacientes precisariam entrar de novo (`f60eb60`).
- O comando de lembretes foi reescrito na unificação (`827b1b7`) e passou a comparar horários em fusos diferentes. Os lembretes saíram três horas adiantados até novembro, quando três clínicas reclamaram (`contexto/slack/geral.md`, 2022-11-08 21:12 a 21:15, Helena Duarte, e 21:53, Juliana Prado). A correção está em `81c9949`.

## Divergências entre fontes

- **O motivo da unificação.** Em 2023, Helena, a CEO, escreveu enquanto montava “a apresentação pro conselho”: “a unificação do banco foi pra economizar no RDS”, o serviço de banco gerenciado da AWS (`contexto/slack/geral.md`, 2023-10-17 15:00, Helena Duarte). A ata diz o contrário sobre a economia: “**Não foi motivo da escolha**; Rafael pediu para não vender a mudança internamente como economia, porque o motivo é o deploy.” (`contexto/atas/2022-05-20-reuniao-tenancy.md`) Esta ADR adota a ata. Ela foi escrita no dia da decisão (`contexto/slack/arquitetura.md`, 2022-05-20 12:30, Rafael Lima), por um participante, e o postmortem que originou a reunião aponta o mesmo problema. A mensagem é de 17 meses depois, de quem não participou da reunião. A resposta de Thiago confirma que a conta caiu, e não que esse foi o motivo.
- **A clínica nos jobs.** A ata prevê que “os jobs carregam o `tenant_id` no payload”, os dados que vão com cada job (`contexto/atas/2022-05-20-reuniao-tenancy.md`). No código, o job de lembrete levava a clínica e deixou de levar na unificação (`827b1b7`). Hoje ele leva só o agendamento. Motivo: Needs Input.
- **Os testes de isolamento.** A ata pede para “garantir que nenhuma rota, consulta ou job de uma enxergue dados da outra” (`contexto/atas/2022-05-20-reuniao-tenancy.md`). Os testes cobrem rotas e consultas (`tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`, `tests/Feature/Tenancy/IdentificarTenantTest.php`). Nenhum cobre o job com duas clínicas.

## Needs Input

- Por que o job de lembrete ficou sem o `tenant_id` que a ata previa, e sem teste com duas clínicas?
- A condição da criptografia estava cumprida por inteiro quando os dados foram unificados? A lacuna está descrita na [ADR-012](ADR-012-criptografia-de-campo-e-hash-do-cpf.md).

## Evidências

### Commits

- `396964c` (2022-06-07): escopo global nos models
- `e75b0d0` (2022-06-08): middleware que identifica a clínica
- `08fab1a` (2022-06-09): coluna `tenant_id` em sete tabelas, no schema `public`
- `f60eb60` (2022-06-14): comando que copia os dados dos schemas
- `f61f605` (2022-06-21): testes de isolamento entre clínicas
- `827b1b7` (2022-06-28): remoção do modelo de um schema por clínica
- `9356b12` (2022-07-12): na API, a clínica vem do dono do token
- `81c9949` (2022-11-08): correção dos lembretes adiantados
- `e5cb391` (2024-09-10): teste do middleware e do filtro automático

### Arquivos

- `app/Tenancy/BelongsToTenant.php`: ligação de cada model com a clínica
- `app/Tenancy/TenantScope.php`: filtro automático
- `app/Tenancy/TenantContext.php`: clínica da requisição atual
- `app/Http/Middleware/IdentificarTenant.php`: identificação da clínica
- `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`: coluna `tenant_id`
- `app/Jobs/EnviarLembreteAgendamento.php`: job sem a clínica
- `app/Console/Commands/UnificarSchemas.php` (removido em `d7a7363`): cópia dos dados. Avisa: “Os tokens do app não são copiados: os pacientes vão precisar entrar de novo.”

### Rastros

- `contexto/atas/2022-05-20-reuniao-tenancy.md` (2022-05-20): problemas, quatro opções, decisão, riscos e condição
- `docs/postmortems/2022-04-12-deploy-travado.md`: “precisou passar por 380 schemas e levou cerca de 5h30 para terminar”
- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): “banco único com uma coluna `clinica_id` em cada tabela, filtrando por ela nas consultas”, descartado na época
- `contexto/slack/arquitetura.md` (2022-05-20 12:30, Rafael Lima): “ata da reunião de hoje tá no Notion, com os responsáveis”
- `contexto/slack/arquitetura.md` (2022-06-27 09:10, Thiago Fonseca): “janela de sábado concluída, contagens batendo em todas as tabelas. Sentry tranquilo até agora”
- `contexto/slack/geral.md` (2022-11-08 21:12, Helena Duarte): “a recepção da Clínica Movimento me ligou: os lembretes estão saindo 3 horas adiantados”
- `contexto/slack/geral.md` (2022-11-08 21:15, Helena Duarte): “e outras duas clínicas mandaram msg parecida à tarde”
- `contexto/slack/geral.md` (2022-11-08 21:53, Juliana Prado): “a consulta usa o `now()` do Postgres, que roda em UTC, e o horário do agendamento tá gravado no horário de Brasília”
- `contexto/slack/geral.md` (2022-11-08 21:55, Marcos Teixeira): “isso veio na reescrita do comando na unificação, em junho? como ninguém reclamou antes?”
- `contexto/slack/geral.md` (2023-10-17 15:04, Thiago Fonseca): “sim, a conta caiu bastante depois disso”
