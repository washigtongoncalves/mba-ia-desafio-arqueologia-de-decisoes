# Base de evidências

O que as fontes provam sobre cada decisão, reunido antes de escrever as ADRs. O diff de cada commit listado foi aberto.

Convenções:

- Texto entre aspas é cópia literal da fonte citada no mesmo item. O `docs/adrs/processo/verificar.sh` confere as aspas, os hashes, os caminhos, as datas dos commits e os horários do Slack.
- Arquivo que não existe mais no HEAD traz o commit que o removeu.
- **Lacunas** são perguntas que as fontes não respondem. Viram `Needs Input` nas ADRs.
- A data da decisão é a da discussão que a fechou. As exceções são a 001, a 009 e a 014, explicadas em cada uma.

`contexto/LEIA-ME.md` avisa que o material está incompleto: “Há decisões que aparecem só depois de tomadas, sem a discussão que levou até elas.”

## Decisões

### 001 PostgreSQL como banco de dados

Data: 2019-04-01, a do commit inicial. Nenhuma fonte registra a discussão, e a ata do dia seguinte já trata o banco como configurado.

#### Commits

- `c5c258b` (2019-04-01): projeto inicial, com `DB_CONNECTION=pgsql` e o serviço `postgres:11` no compose

#### Arquivos

- `config/database.php`: conexão padrão `pgsql`
- `docker-compose.yml`: serviço `postgres`, hoje na versão 16
- `.env.example`

#### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): “Banco: Postgres (o Rafael já deixou configurado)”
- `docs/ARQUITETURA.md`: “O banco é PostgreSQL.”

#### Lacunas

- Por que PostgreSQL. A ata registra motivos para PHP, Laravel e Blade, mas nenhum para o banco.
- Que outros bancos foram considerados, se algum foi.
- Que consequências a escolha teve. Nenhuma fonte a avalia. O que o código mostra é que a 003 se apoiou num recurso do PostgreSQL, o `search_path` (`7a4da6a`).

### 002 Monólito Laravel com telas em Blade

Data: 2019-04-02, a da ata.

#### Commits

- `c5c258b` (2019-04-01): projeto Laravel 5.8
- `92b00f0` (2019-04-01): “remove frontend do skeleton, vamos de blade puro”; saem Vue, Sass e Laravel Mix

#### Arquivos

- `composer.json`: Laravel como framework
- `routes/web.php`: rotas do painel
- `resources/views/layouts/painel.blade.php`: layout das telas
- `package.json` (removido em `92b00f0`)

#### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02), decisão: “um monólito em **PHP com Laravel**, com as telas renderizadas no servidor em **Blade**. Sem front-end separado.”
- `contexto/atas/2019-04-02-kickoff-tecnico.md`, motivos: “o time (Rafael e Juliana) domina PHP e Laravel e já entregou projetos assim”; “não há espaço para aprender stack nova nem para manter dois projetos (API + front)”; “as telas do MVP são formulários e listagens, sem necessidade de interface muito dinâmica”
- `contexto/atas/2019-04-02-kickoff-tecnico.md`, alternativa: “back-end em Node com uma SPA em React”, descartada “porque ninguém do time tem experiência real com essa combinação e o prazo do MVP não comporta a curva de aprendizado”
- `contexto/slack/arquitetura.md` (2021-02-17 10:02, Beatriz Nogueira), consequência que apareceu com o app: “vou precisar de uma API. hoje tudo é Blade, né?”
- `docs/ARQUITETURA.md`, plano que não aconteceu: “Separar a agenda num microsserviço em 2020, quando o número de clínicas justificar.”

#### Divergências

- Os dois commits são de 2019-04-01, um dia antes da reunião que registra a decisão. A ata é a única fonte com motivos e alternativa.

#### Lacunas

- Por que o microsserviço da agenda, previsto para 2020, não foi feito. O código continua num monólito. É um plano posterior, escrito em `fd9a487` (2019-06-14), e não parte da decisão: não entra na ADR.

### 003 Um schema do PostgreSQL por clínica

Data: 2019-04-02, a da ata. Substituída pela 013.

#### Commits

- `3b304c1` (2019-05-06): tabela `tenants` com a coluna `schema`
- `7a4da6a` (2019-05-08): migrations da clínica em pasta própria e troca do `search_path` no middleware
- `797ec44` (2019-05-10): comando `tenants:migrate`
- `47031f4` (2019-05-17): comando `tenants:criar`, que cria a clínica, o schema e o usuário admin
- `827b1b7` (2022-06-28): remoção do modelo

#### Arquivos

- `app/Tenancy/GerenciadorSchemas.php` (removido em `827b1b7`)
- `app/Http/Middleware/DefinirSchemaTenant.php` (removido em `827b1b7`)
- `app/Console/Commands/TenantsMigrate.php` (removido em `827b1b7`)
- `database/migrations/tenant` (removido em `08fab1a`)

#### Rastros

- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02), decisão: “isolamento por **um schema por clínica** no banco”
- `contexto/atas/2019-04-02-kickoff-tecnico.md`, motivo: o advogado “recomendou que os dados de cada clínica fiquem isolados uns dos outros da forma mais forte que for viável, para que um erro de programação não exponha pacientes de uma clínica para outra”
- `contexto/atas/2019-04-02-kickoff-tecnico.md`, alternativa: “banco único com uma coluna `clinica_id` em cada tabela, filtrando por ela nas consultas”, descartada “pelo risco de vazamento de dados entre clínicas”
- `contexto/atas/2019-04-02-kickoff-tecnico.md`, consequência prevista: “vai ser preciso um jeito de rodar as migrations em todos os schemas e de criar o schema quando uma clínica nova entrar”
- `contexto/slack/arquitetura.md` (2019-05-14 10:07, Juliana Prado): “o middleware de clínica tá setando o search_path certinho, testei com dois schemas aqui”
- `docs/postmortems/2022-04-12-deploy-travado.md`, consequência que apareceu depois: “O tempo total é a soma do tempo de cada schema, e cresce com o número de clínicas.”

#### Divergências

- `docs/ARQUITETURA.md` atribui o modelo ao advogado: “Essa foi a orientação do advogado da empresa.” Pela ata, ele pediu o isolamento mais forte que fosse viável, e o schema por clínica foi a forma decidida na reunião. A ata é a fonte mais próxima da decisão. A frase do outro documento já está na primeira versão, `fd9a487` (2019-06-14); `dd800dc` (2019-07-03) só acrescenta comandos e muda a data.

#### Lacunas

- Se um banco por clínica foi considerado em 2019. A opção só aparece na ata de 2022-05-20.

### 004 Fila no Redis com worker dedicado

Data: 2020-02-12, a da conversa que fechou a escolha.

#### Commits

- `e4cf1d5` (2020-02-12): serviços `redis` e `worker` no compose e o worker no supervisor da VPS
- `2fb26b9` (2020-02-13): job `EnviarLembreteAgendamento` na fila `notificacoes`; a conexão padrão da fila passa a ser o Redis
- `d79772d` (2020-02-17): `lembretes:enviar` vira `lembretes:enfileirar`, com `withoutOverlapping`
- `6252025` (2020-02-19): tabela `failed_jobs`, no PostgreSQL. É dela que o `queue:retry` usado no incidente de 2022 lê os jobs que falharam
- `8142e75` (2020-02-27): trava no cache contra o mesmo lembrete enfileirado duas vezes
- `2187466` (2019-06-04): ponto de partida, lembrete por e-mail enviado dentro do comando
- `83763e2` (2024-03-12): ajuste de tempo limite e tentativas, depois dos lembretes repetidos

#### Arquivos

- `app/Jobs/EnviarLembreteAgendamento.php`
- `app/Console/Commands/EnfileirarLembretes.php`
- `config/queue.php`
- `docker-compose.yml`: serviço `worker`
- `app/Console/Commands/EnviarLembretes.php` (removido em `d79772d`)

#### Rastros

- `contexto/slack/arquitetura.md` (2020-02-11 09:14, Marcos Teixeira), problema: “a Clínica Movimento ligou de novo reclamando que paciente recebeu o lembrete duas vezes, às vezes três”
- `contexto/slack/arquitetura.md` (2020-02-11 09:16, Marcos Teixeira), causa: “a próxima execução começa antes da anterior acabar e as duas pegam os mesmos agendamentos”
- `contexto/slack/arquitetura.md` (2020-02-11 09:22, Juliana Prado), causa da lentidão: “o envio é síncrono, uma conexão smtp por e-mail, e o smtp da VPS fica lento de tarde”
- `contexto/slack/arquitetura.md` (2020-02-11 09:31, Juliana Prado), sobre só usar `withoutOverlapping`: “resolve a duplicação, não o tempo”
- `contexto/slack/arquitetura.md` (2020-02-12 10:15, Rafael Lima), contra o driver database: “o worker fica fazendo polling e lock na tabela jobs o tempo todo, isso pesaria no Postgres, que já fica apertado na VPS de tarde”
- `contexto/slack/arquitetura.md` (2020-02-12 10:16, Rafael Lima): “ainda tem a dúvida de em qual schema essa tabela ficaria”
- `contexto/slack/arquitetura.md` (2020-02-12 10:19, Rafael Lima), contra o SQS: “não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê”
- `contexto/slack/arquitetura.md` (2020-02-12 10:25, Rafael Lima), decisão: “fechado: redis + worker dedicado”
- `contexto/slack/arquitetura.md` (2020-02-17 11:20, Juliana Prado), resultado: “o enfileirar tá rodando em 3 segundos agora”
- `contexto/slack/arquitetura.md` (2020-02-18 09:05, Marcos Teixeira), resultado: “nenhuma reclamação de duplicado desde ontem”
- `docs/postmortems/2022-04-12-deploy-travado.md`, consequência positiva: “Os jobs de lembrete ficaram no Redis e puderam ser reprocessados.”
- `contexto/slack/arquitetura.md` (2024-03-12 09:52, Thiago Fonseca), consequência negativa: “o worker matava o job antes, ele voltava pra fila, e às vezes o SMS já tinha saído”

#### Divergências

- Em 2020-02-17 o Slack dá a fila como no ar às 09:40 e o `lembretes:enfileirar` rodando às 11:20. O commit que cria o comando, `d79772d`, é das 16h10. O dia coincide.
- O Slack fala em worker num contêiner. O arquivo do supervisor criado em `e4cf1d5` roda o `artisan` direto na VPS. As duas fontes concordam que o worker é um processo separado, que é o que a decisão define.

#### Lacunas

- Se o SQS foi reavaliado depois da ida para a AWS, em 2021. O HEAD continua com Redis.

### 005 Lembretes por SMS, pelo Twilio

Data: 2020-03-10, a da conversa. Emendada pela 014.

#### Commits

- `8aad430` (2020-03-12): canal de SMS com chamada HTTP ao Twilio
- `ecca671` (2020-03-16): SMS passa a ser o canal padrão
- `13eb367` (2020-09-09): correção para telefone sem DDD

#### Arquivos

- `app/Lembretes/Canais/SmsTwilio.php`
- `config/lembretes.php`

#### Rastros

- `contexto/slack/arquitetura.md` (2020-03-10 10:02, Helena Duarte), problema: “conversei com 6 clínicas essa semana e todas falam a mesma coisa: paciente não lê e-mail”
- `contexto/slack/arquitetura.md` (2020-03-10 10:03, Helena Duarte): “a Odonto Vila Mariana mediu, faltas subiram pra 22% em fevereiro”
- `contexto/slack/arquitetura.md` (2020-03-10 10:12, Marcos Teixeira), alternativa: “não dá pra continuar só no e-mail e melhorar o texto/horário?”
- `contexto/slack/arquitetura.md` (2020-03-10 10:14, Helena Duarte), descarte: “acho que não resolve. o paciente não abre o e-mail, não é questão de horário”
- `contexto/slack/arquitetura.md` (2020-03-10 10:10, Juliana Prado), sobre o WhatsApp naquele momento: “whatsapp oficial hoje é bem burocrático. sms dá pra fazer rápido”
- `contexto/slack/arquitetura.md` (2020-03-10 10:15, Rafael Lima), decisão: “ficar só no e-mail não resolve as faltas. vamos de SMS”
- `contexto/slack/arquitetura.md` (2020-03-10 10:18, Rafael Lima), provedor: “provedor externo, não vou inventar nada. olhei o Twilio, API simples e tem número brasileiro”
- `contexto/slack/geral.md` (2023-09-12 10:18, Rafael Lima), consequência vista depois: “é caro por mensagem e paciente lê muito menos que whatsapp”

#### Lacunas

- Se outros provedores de SMS foram comparados com o Twilio.
- Quanto o SMS reduziu as faltas em relação ao e-mail. Os 22% de 2020 são de uma clínica, e os 18% de 2023 são do piloto do WhatsApp. Não são comparáveis.
- O custo por mensagem. Em 2020-03-11 14:15, Marcos responde “uns centavos, te mando a planilha”, que não está no material.
- Como o SMS foi ligado “nas 3 parceiras primeiro” (`contexto/slack/arquitetura.md`, 2020-03-16 11:45), se o canal era um só para todas as clínicas, definido no arquivo de ambiente.

### 006 Interface CanalLembrete entre o job e os provedores

Data: 2020-03-10, a mesma conversa da 005. É outra decisão: o SMS poderia ter entrado com o job chamando o Twilio direto.

#### Commits

- `850b301` (2020-03-10): interface `CanalLembrete` e o e-mail como primeira implementação
- `8aad430` (2020-03-12): o SMS entra como segunda implementação
- `174d1ba` (2023-09-05): o WhatsApp entra como mais uma
- `8e6ba6a` (2020-07-08): canal de log para desenvolvimento, também como implementação
- `16d93d2` (2023-09-12): a interface ganha o método `aceita`, e todas as implementações mudam. O job não é tocado
- `5b4aca3` (2023-12-05): remove o canal de e-mail

O diff de `850b301` mostra um efeito que nenhuma conversa comenta: o job deixa de conferir se o paciente tem e-mail, o canal retorna sem enviar quando não há contato, e o job marca o lembrete como enviado mesmo assim. O SMS repete isso em `8aad430`.

#### Arquivos

- `app/Lembretes/CanalLembrete.php`
- `app/Providers/AppServiceProvider.php`
- `app/Lembretes/Canais/EmailCanal.php` (removido em `5b4aca3`)

#### Rastros

- `contexto/slack/arquitetura.md` (2020-03-10 10:22, Helena Duarte), motivo: “e um dia vai ter WhatsApp, deixa preparado”
- `contexto/slack/arquitetura.md` (2020-03-10 10:24, Rafael Lima), decisão: “então o job não chama o Twilio direto. cria uma interface `CanalLembrete` com `enviar($paciente, $mensagem)`, e o e-mail vira só uma implementação dela”
- `contexto/slack/arquitetura.md` (2020-03-10 10:27, Rafael Lima), limite aceito: “por enquanto simples: um canal pra todo mundo, configurado no .env”
- `contexto/slack/geral.md` (2023-09-12 10:05, Marcos Teixeira), resultado: “entrou como mais uma implementação do `CanalLembrete`, com uma cadeia que tenta o whatsapp e cai pro sms. quase não mexemos no job”
- `contexto/slack/geral.md` (2023-09-12 10:06, Juliana Prado): “a interface de 2020 se pagou”

#### Lacunas

- Nenhuma fonte registra uma desvantagem discutida na época, além do limite de um canal para todas as clínicas.

### 007 API REST com a versão na URL

Data: 2021-02-17, a da conversa.

#### Commits

- `e75f608` (2021-03-04): prefixo `v1` nas rotas da API
- `c1f87bc` (2021-03-09): horários livres
- `5d1b376` (2021-03-11): agendamentos do paciente

#### Arquivos

- `routes/api.php`
- `app/Http/Controllers/Api/V1/AgendamentoController.php`
- `app/Http/Controllers/Api/V1/HorarioController.php`

#### Rastros

- `contexto/slack/arquitetura.md` (2021-02-17 10:03, Rafael Lima): “a api mora no mesmo monolito, em routes/api.php”
- `contexto/slack/arquitetura.md` (2021-02-17 10:10, Beatriz Nogueira), motivo: “app de loja não dá pra forçar atualização, tem paciente que vai ficar meses com a versão velha instalada”
- `contexto/slack/arquitetura.md` (2021-02-17 10:11, Beatriz Nogueira), consequência: “se mudar muito, vira /api/v2 e a v1 continua viva até o pessoal atualizar”
- `contexto/slack/arquitetura.md` (2021-02-17 10:11, Beatriz Nogueira), restrição assumida: “então a gente não pode quebrar contrato”
- `contexto/slack/arquitetura.md` (2021-02-17 10:13, Marcos Teixeira), alternativa: “versão no header não seria mais "correto"?”
- `contexto/slack/arquitetura.md` (2021-02-17 10:15, Beatriz Nogueira), descarte: “até seria, mas na URL é mais fácil de enxergar no log e de rotear”
- `contexto/slack/arquitetura.md` (2021-02-17 10:16, Rafael Lima), decisão: “vai de URL. simples”
- `contexto/slack/arquitetura.md` (2023-08-01 14:30, Beatriz Nogueira), resultado: “o app 3.0 continua usando /api/v1, não precisou de v2”

#### Divergências

- `docs/ARQUITETURA.md` previa “App do paciente em React Native, consumindo uma API GraphQL.” A conversa de 2021 propõe REST sem mencionar esse plano.
- A conversa de 2021-02-17 assume que o contrato não pode quebrar. Em `5da94bb` (2021-10-05), a resposta da v1 perde os campos `profissional_id` e `servico_id`, trocados por objetos `profissional` e `servico`. Em `1cd87ff` (2021-07-13), a lista de agendamentos passa a ser paginada. Também mudaram respostas de erro: horário ocupado passa de 422 para 409 em `7be0a67` (2021-04-06), cancelar agendamento alheio passa de 403 para 404 em `c982411` (2024-10-08), marcar fora da agenda do profissional, antes aceito, passa a dar 422 em `8cd4f7d` (2025-02-18), e consultar horários de data passada, antes aceito, também, em `9b91cf8` (2025-06-10). A URL continuou `/api/v1`. O app não está no repositório, então o efeito nele não dá para conferir.

#### Lacunas

- Por que o GraphQL previsto em 2019 foi abandonado.

### 008 Autenticação da API com Sanctum e token opaco

Data: 2021-02-17, a da conversa.

#### Commits

- `4381c6b` (2021-03-02): instala o Sanctum e cria a tabela de tokens
- `e75f608` (2021-03-04): login do paciente devolve o token
- `9356b12` (2022-07-12): a clínica passa a vir do dono do token, e o header `X-Clinica` sai

#### Arquivos

- `config/sanctum.php`
- `app/Http/Controllers/Api/V1/AuthController.php`
- `database/migrations/2019_12_14_000001_create_personal_access_tokens_table.php`
- `app/Http/Middleware/IdentificarTenantPorCabecalho.php` (removido em `9356b12`)

#### Rastros

- `contexto/slack/arquitetura.md` (2021-02-17 10:20, Beatriz Nogueira), alternativa: “pensei em JWT com tymon/jwt-auth, que eu usava no meu emprego anterior”
- `contexto/slack/arquitetura.md` (2021-02-17 10:24, Juliana Prado), objeção: “jwt stateless é chato de revogar. paciente perde o celular, clínica bloqueia o paciente, como derruba o token?”
- `contexto/slack/arquitetura.md` (2021-02-17 10:25, Beatriz Nogueira), como contornar com JWT: “blacklist no cache, ou token curto com refresh”
- `contexto/slack/arquitetura.md` (2021-02-17 10:27, Rafael Lima), motivo: “aí a gente reinventa sessão em cima de jwt. o Sanctum resolve: token opaco guardado no banco, revogar é apagar a linha”
- `contexto/slack/arquitetura.md` (2021-02-17 10:28, Beatriz Nogueira): “é oficial do laravel, menos uma dependência de terceiro”
- `contexto/slack/arquitetura.md` (2021-02-17 10:30, Rafael Lima), decisão: “fechado: REST, /api/v1, Sanctum com um token por dispositivo”
- `contexto/slack/arquitetura.md` (2021-02-18 15:12, Beatriz Nogueira), dificuldade no modelo de schemas: “a tabela personal_access_tokens fica em qual schema? o paciente loga antes de a gente saber a clínica”
- `contexto/slack/arquitetura.md` (2021-02-18 15:20, Rafael Lima), solução: “o app manda o slug da clínica no login e no header X-Clinica, e o middleware ajusta o search_path antes do sanctum”

#### Divergências

- A facilidade de revogar foi o motivo da escolha, mas não há código que revogue tokens no HEAD, e `config/sanctum.php` define `expiration` como nulo. Isso vai para os riscos do HLD, não para a ADR.
- A conversa fecha em “Sanctum com um token por dispositivo” (`contexto/slack/arquitetura.md`, 2021-02-17 10:30). `app/Http/Controllers/Api/V1/AuthController.php` cria um token a cada login, com o nome do dispositivo, e não apaga o anterior do mesmo aparelho.
- Na unificação, os tokens não foram copiados e os pacientes tiveram de entrar de novo. Ver a 013.

### 009 Produção sai da VPS e vai para a AWS

Data: 2021-06-07, a da mensagem que anuncia a conclusão. A data em que a decisão foi tomada não está em nenhuma fonte.

#### Commits

- `69b2887` (2021-05-11): confia em qualquer proxy e manda o log para `stderr`; a mensagem fala em rodar atrás do load balancer. `40d1dc9` (2023-07-11), o upgrade para o Laravel 10, desfez a parte do proxy
- `cad4e26` (2021-06-08): remove o script de deploy, o crontab e o supervisor da VPS

Nenhum dos dois cita a AWS. A ligação com a migração vem do Slack.

#### Arquivos

- `app/Http/Middleware/TrustProxies.php`: existe no HEAD, mas sem proxy confiável definido desde `40d1dc9`
- `scripts/deploy.sh` (removido em `cad4e26`)
- `scripts/crontab` (removido em `cad4e26`)
- `scripts/supervisor/horalis-worker.conf` (removido em `cad4e26`)

#### Rastros

- `contexto/slack/arquitetura.md` (2021-06-07 09:35, Rafael Lima): “a migração da VPS pra AWS terminou na sexta. RDS, ElastiCache, aplicação e worker rodando lá. a VPS desliga dia 30”
- `docs/postmortems/2022-04-12-deploy-travado.md`, estado em 2022: “Postgres gerenciado na AWS (RDS), uma instância”; “Duas instâncias da aplicação Laravel atrás de um balanceador.”; “Redis gerenciado (ElastiCache) para fila e sessões.”
- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02), ponto de partida: “Hospedagem: uma VPS contratada pelo Rafael; ele cuida do servidor e dos backups.”
- `contexto/slack/arquitetura.md` (2020-05-06 14:20, Marcos Teixeira), situação da VPS um ano antes: “o disco da VPS tá em 85%, quem cuida dos backups?”
- `contexto/slack/arquitetura.md` (2020-05-11 09:10, Rafael Lima), desfecho: “limpei, 52% agora”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03), estado em 2022: “o banco na AWS já está com criptografia de disco ativada”
- `contexto/slack/arquitetura.md` (2021-08-10 09:12, Thiago Fonseca), o que veio dois meses depois: “subi ontem no fim do dia a segunda instância da aplicação atrás do balanceador”

#### Divergências

- Backup na VPS: a ata de 2019 diz que Rafael cuidava deles, e `docs/ARQUITETURA.md` fala em “backup diário do banco feito pelo provedor”. Não afeta a decisão.
- A configuração de proxy feita para o balanceador não está mais no código, e nenhuma fonte diz se produção ainda depende dela. É candidata a risco no HLD.

#### Lacunas

- Por que a produção saiu da VPS. Em 2020 há queixas de Postgres apertado e de disco cheio, e o disco foi resolvido cinco dias depois. Ninguém liga nenhuma das duas à migração.
- Que alternativas foram avaliadas.
- Quando a decisão foi tomada e por quem.
- Que desvantagens foram consideradas na escolha. Registros posteriores mostram duas dificuldades: anexos e sessões ainda no disco do servidor quando a segunda instância entrou (Slack de 2021-08-10) e o limite de conexões do RDS (`contexto/atas/2022-05-20-reuniao-tenancy.md`).

### 010 Anexos no S3 com URL pré-assinada

Data: 2021-08-10, a da conversa.

#### Commits

- `33e9bfb` (2019-06-07): situação anterior, anexos no disco local
- `72295a3` (2021-08-10): dependência do S3 e serviço local no compose
- `1eec607` (2021-08-11): upload para o S3 e download por URL temporária de 10 minutos
- `220dd2e` (2021-08-12): comando que copia os anexos locais
- `6ac7756` (2021-08-24): o envio passa a informar o tipo do arquivo. O commit não descreve o problema
- `d7a7363` (2022-08-09): remove o comando de cópia

Em `33e9bfb`, o download usava o nome original do arquivo. Em `1eec607`, o link é gerado só com o caminho, que tem um identificador no lugar do nome.

#### Arquivos

- `app/Anexos/ArmazenamentoAnexos.php`
- `app/Http/Controllers/AnexoController.php`
- `config/filesystems.php`
- `app/Console/Commands/MigrarAnexosParaS3.php` (removido em `d7a7363`)

#### Rastros

- `contexto/slack/arquitetura.md` (2021-08-10 09:12, Thiago Fonseca), gatilho: “subi ontem no fim do dia a segunda instância da aplicação atrás do balanceador”
- `contexto/slack/arquitetura.md` (2021-08-10 10:45, Juliana Prado), causa: “upload caiu numa instância e o download na outra”
- `contexto/slack/arquitetura.md` (2021-08-10 11:05, Rafael Lima), decisão: “anexos vão pro S3. download por URL pré-assinada (`temporaryUrl`), expirando em poucos minutos. o arquivo nunca fica público”
- `contexto/slack/arquitetura.md` (2021-08-10 11:08, Thiago Fonseca): “eu crio o bucket com bloqueio de acesso público e criptografia, e uma role pra aplicação só com put/get nele”
- `contexto/slack/arquitetura.md` (2021-08-18 08:50, Thiago Fonseca), resultado: “anexos copiados (uns 41 mil arquivos), sessão no redis, duas instâncias de volta no balanceador”

#### Divergências

- O commit `72295a3` é das 10h40, e a decisão no Slack é das 11h05 do mesmo dia. O dia coincide, e só o Slack traz o porquê.

#### Lacunas

- Que alternativas ao S3 foram avaliadas. A única medida discutida foi voltar para uma instância (2021-08-10 10:50, em `contexto/slack/arquitetura.md`), e era provisória: “tira a segunda instância por enquanto”.
- Que desvantagens foram consideradas. Nenhuma fonte cita uma. O código mostra que o ambiente local ganhou mais um serviço (`72295a3`).

### 011 Sessões do painel no Redis

Data: 2021-08-10, a mesma conversa da 010. É outra decisão: outro dado, outro destino e outro commit.

#### Commits

- `e4cf1d5` (2020-02-12): Redis entra no sistema, para a fila da 004. É a conexão que a sessão reaproveita
- `4e96d46` (2021-08-17): sessão e cache passam de arquivo para Redis

#### Arquivos

- `config/session.php`
- `config/cache.php`
- `.env.example`

#### Rastros

- `contexto/slack/arquitetura.md` (2021-08-10 10:46, Thiago Fonseca), problema: “gente sendo deslogada do nada”
- `contexto/slack/arquitetura.md` (2021-08-10 10:47, Juliana Prado), causa: “trocou de instância, perdeu a sessão”
- `contexto/slack/arquitetura.md` (2021-08-10 11:06, Rafael Lima), decisão: “no mesmo movimento a sessão vai pro Redis, que a gente já tem no ElastiCache”
- `contexto/slack/arquitetura.md` (2021-08-10 11:13, Rafael Lima): “sessão é só SESSION_DRIVER=redis, usa a conexão que já existe”
- `contexto/slack/arquitetura.md` (2021-08-18 10:02, Marcos Teixeira), resultado: “testei upload e download alternando instância, tudo ok”

#### Lacunas

- Que alternativas foram avaliadas para a sessão.
- Que desvantagens foram consideradas. Nenhuma fonte cita uma. O postmortem de 2022 mostra a fila e as sessões no mesmo Redis.
- Por que o cache foi para o Redis no mesmo commit. A conversa só fala da sessão.

### 012 Criptografia de campo e hash do CPF

Data: 2022-05-04, a do aceite de Rafael ao pedido que a DPO fez na véspera.

#### Commits

- `1be1d22` (2022-05-10): `cpf` e `notas_clinicas` com o cast `encrypted`
- `98ff77d` (2022-05-12): coluna `cpf_hash` com HMAC-SHA256 e busca por CPF
- `1896d92` (2022-05-17): comando que converte os dados existentes
- `0b019de` (2022-05-24): testes
- `827b1b7` (2022-06-28): comando de conversão adaptado às tabelas unificadas
- `f29ed12` (2019-04-16), `fb963ec` (2019-04-18) e `81630eb` (2020-04-15), a situação anterior: CPF em texto claro, coluna de notas clínicas que a tela só passa a preencher em `1be1d22`, e busca só por nome

#### Arquivos

- `app/Models/Paciente.php`
- `app/Models/Agendamento.php`
- `app/Criptografia/HashCpf.php`
- `app/Console/Commands/CriptografarDadosPacientes.php`
- `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`

#### Rastros

- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03, Paula Mendes), pedido: “Notas clínicas e CPF precisam de criptografia em nível de campo.”
- `contexto/emails/2022-05-03-dpo-criptografia.md`, alternativa descartada: “A criptografia em repouso do banco gerenciado não basta.”
- `contexto/emails/2022-05-03-dpo-criptografia.md`, motivo: “Não protege contra acesso pela aplicação nem contra consultas”; “Com tudo numa base só, é exatamente esse cenário que precisamos reduzir.”
- `contexto/emails/2022-05-03-dpo-criptografia.md`, consequência negativa e razão do hash: “Como o CPF criptografado não pode ser pesquisado diretamente”
- `contexto/emails/2022-05-03-dpo-criptografia.md`, ordem: “Não recomendo fazer as duas coisas ao mesmo tempo nem "criptografar depois".”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-04, Rafael Lima), decisão: “Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação, com o hash para a busca por CPF do jeito que você descreveu.”
- `contexto/atas/2022-05-20-reuniao-tenancy.md` (2022-05-20): “Os casts e o `cpf_hash` já estão em produção desde 17/05 (Rafael e Juliana). Falta confirmar que o comando de conversão rodou em todos os schemas sem pendência.”

#### Divergências

- `contexto/emails/2022-05-03-dpo-criptografia.md` diz: “Sei que a recepção busca paciente por CPF o tempo todo.” No código, a busca por CPF aparece pela primeira vez em `98ff77d`, junto com o hash. Antes, o painel só buscava por nome. Nenhuma fonte explica.

#### Lacunas

- Se outras formas de criptografar campos foram comparadas com o cast do Laravel.
- Se a conversão terminou em todos os schemas antes da unificação. Era uma tarefa com prazo em 2022-05-27, e nenhuma fonte registra a conclusão. Há um indício de que o comando ainda era útil: `827b1b7` o adaptou ao schema único, e `d7a7363`, que remove comandos já executados, não o removeu.

### 013 Schema único com tenant_id e escopo global

Data: 2022-05-20, a da ata. Substitui a 003.

#### Commits

- `396964c` (2022-06-07): trait `BelongsToTenant` e escopo global
- `e75b0d0` (2022-06-08): middleware `IdentificarTenant`
- `08fab1a` (2022-06-09): coluna `tenant_id` em sete tabelas, no schema `public`
- `f60eb60` (2022-06-14): comando que copia os dados dos schemas
- `f61f605` (2022-06-21): testes de isolamento entre clínicas
- `827b1b7` (2022-06-28): remove o modelo de schema por clínica
- `9356b12` (2022-07-12) e `e5cb391` (2024-09-10): testes de isolamento na API e do escopo na consulta

#### Arquivos

- `app/Tenancy/BelongsToTenant.php`
- `app/Tenancy/TenantScope.php`
- `app/Tenancy/TenantContext.php`
- `app/Http/Middleware/IdentificarTenant.php`
- `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`
- `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`
- `app/Console/Commands/UnificarSchemas.php` (removido em `d7a7363`)

#### Rastros

- `docs/postmortems/2022-04-12-deploy-travado.md`, gatilho: “precisou passar por 380 schemas e levou cerca de 5h30 para terminar”
- `contexto/atas/2022-05-20-reuniao-tenancy.md` (2022-05-20), problemas a resolver: “o tempo de migration cresce com o número de clínicas”; “durante o deploy existe um estado misto, com parte das clínicas no schema novo e parte no antigo”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, opção (a), migrations em paralelo: “Só reduz o tempo; não muda a natureza do problema.”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, opção (b), um banco por clínica: “Piora o problema de migração”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, opção (c), RLS: “conflita com o pool de conexões”; “ninguém do time domina RLS”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, opção (d), escolhida: “A migration passa a rodar uma vez só, independentemente do número de clínicas, e o deploy deixa de ter estado misto”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, consequências negativas: “uma consulta que fuja do escopo global (SQL cru, `DB::table`, `withoutGlobalScopes`) pode trazer dados de outra clínica”; “a separação física deixa de existir, o que aumenta o peso dos dados sensíveis em texto claro”
- `contexto/atas/2022-05-20-reuniao-tenancy.md`, condição: “A unificação só começa depois que estiver em produção a criptografia de campos pedida pela DPO”
- `contexto/slack/arquitetura.md` (2022-06-27 09:10, Thiago Fonseca), resultado: “janela de sábado concluída, contagens batendo em todas as tabelas”
- `app/Console/Commands/UnificarSchemas.php`, consequência para o app: “Os tokens do app não são copiados: os pacientes vão precisar entrar de novo.”
- `contexto/slack/geral.md` (2022-11-08 21:55, Marcos Teixeira) e a resposta (2022-11-08 21:56, Juliana Prado), consequência descoberta em novembro: “isso veio na reescrita do comando na unificação, em junho?”; “veio. lembrete de 24h chegando 27h antes ninguém percebe.” O diff de `827b1b7` confirma: a comparação passa a usar o `now()` do PostgreSQL. Corrigido em `81c9949`.
- `contexto/slack/geral.md` (2022-11-08 21:15, Helena Duarte), alcance: além da Clínica Movimento, “outras duas clínicas mandaram msg parecida à tarde”
- `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02), a mesma opção descartada em 2019: “basta uma consulta sem o filtro para mostrar dados de outra clínica”
- `contexto/slack/arquitetura.md` (2022-05-20 12:30, Rafael Lima), prova de que a ata é do dia: “ata da reunião de hoje tá no Notion”

#### Divergências

- **Motivo.** `contexto/slack/geral.md` (2023-10-17 15:00, Helena Duarte): “a unificação do banco foi pra economizar no RDS”. A ata de `contexto/atas/2022-05-20-reuniao-tenancy.md` diz o contrário sobre a economia: “**Não foi motivo da escolha**; Rafael pediu para não vender a mudança internamente como economia, porque o motivo é o deploy.” Adotar a ata: foi escrita no dia, por quem participou, e o postmortem que originou a reunião a confirma. A mensagem é de memória, 17 meses depois, de quem não estava na reunião. Thiago confirma ali que a conta caiu, não que esse foi o motivo.
- **Payload dos jobs.** `contexto/atas/2022-05-20-reuniao-tenancy.md` prevê que “os jobs carregam o `tenant_id` no payload”. Em `827b1b7` o job perde o `tenantId` e passa a levar só o id do agendamento, como está hoje em `app/Jobs/EnviarLembreteAgendamento.php`.
- **Testes de isolamento.** `contexto/atas/2022-05-20-reuniao-tenancy.md` pede testes que garantam “que nenhuma rota, consulta ou job de uma enxergue dados da outra”. `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php` cobre rotas do painel e da API, `tests/Feature/Tenancy/IdentificarTenantTest.php` cobre o escopo no model, e nenhum teste do HEAD verifica o job com duas clínicas.
- **Escopo fora das requisições.** `app/Tenancy/TenantScope.php` só filtra quando há uma clínica no contexto. O job de lembrete e os comandos não definem esse contexto, então o escopo não filtra nada neles; o `app/Console/Commands/EnfileirarLembretes.php` filtra por `tenant_id` à mão. A coluna nasceu anulável em `08fab1a` e continua assim.

#### Lacunas

- Por que o job ficou sem o `tenant_id` que a ata previa.

### 014 WhatsApp como canal principal, com SMS de fallback

Data: 2023-09-12, a do anúncio e do commit que muda o canal principal. É posterior à decisão, porque houve um piloto antes, e nenhuma fonte diz quando ela foi tomada. Emenda a 005.

#### Commits

- `174d1ba` (2023-09-05): canal de WhatsApp pela Cloud API
- `e1dc55f` (2023-09-06): aceite do paciente no cadastro
- `16d93d2` (2023-09-12): WhatsApp primeiro e SMS como fallback
- `5b4aca3` (2023-12-05): remove a classe do canal de e-mail, que já não estava na lista de canais
- `0e38e8f` (2023-09-19): testes da troca de canal

Em `e1dc55f`, o aceite nasce desmarcado para os pacientes já cadastrados, e o painel só permite marcá-lo ao cadastrar um paciente novo.

#### Arquivos

- `app/Lembretes/Canais/WhatsAppCloud.php`
- `app/Lembretes/CanalComFallback.php`
- `app/Lembretes/FabricaDeCanais.php`
- `config/lembretes.php`
- `database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`

#### Rastros

- `contexto/slack/geral.md` (2023-09-12 10:00, Rafael Lima), decisão: “a partir de hoje o WhatsApp é o canal principal dos lembretes em todas as clínicas. SMS fica de fallback”
- `contexto/slack/geral.md` (2023-09-12 10:01, Rafael Lima), regra: “o whatsapp só vai pra paciente com `aceita_whatsapp` marcado. sem aceite, ou se a mensagem falhar, sai SMS como antes”
- `contexto/slack/geral.md` (2023-09-12 10:02, Rafael Lima), motivo: “números do piloto (40 clínicas, julho e agosto): faltas caíram de 18% pra 11%”
- `contexto/slack/geral.md` (2023-09-12 10:18, Rafael Lima), contra ficar só no SMS: “é caro por mensagem e paciente lê muito menos que whatsapp”
- `contexto/slack/geral.md` (2023-09-12 10:24, Juliana Prado), contra um BSP: “cobram por mensagem em cima do que a meta já cobra, e seria mais um intermediário guardando dado de paciente”
- `contexto/slack/geral.md` (2023-09-12 10:25, Rafael Lima), a favor da Cloud API: “template aprovado no gerenciador da Meta e uma chamada HTTP por lembrete”
- `contexto/slack/geral.md` (2023-09-12 10:09, Beatriz Nogueira), aceite: “o aceite fica no cadastro do paciente no painel. no app entra na próxima versão”. Nenhuma rota de `routes/api.php` recebe o campo.

#### Divergências

- O piloto é de julho e agosto de 2023, e o primeiro commit do canal, `174d1ba`, é de 2023-09-05. O repositório não mostra o código usado no piloto.
- O anúncio é das 10h00, e `16d93d2`, que muda o canal principal, é das 16h00 do mesmo dia.

#### Lacunas

- Como o piloto rodou em 40 clínicas antes de o canal existir no repositório.
- Quais BSPs foram avaliados.
- Se as faltas caíram também depois da adoção em todas as clínicas. Os números são do piloto.
- Se os 18% de faltas são de antes do piloto ou de um grupo que continuou no SMS.
- Quando se decidiu fazer do WhatsApp o canal principal e usar a Cloud API. As mensagens de 2023-09-12 explicam as duas escolhas depois de prontas.

## Candidatos descartados

Avaliados pela regra dos 3 Es: **estrutural** (muda como o sistema é construído ou integrado), **evidente** (outros engenheiros vão precisar entender o porquê) e **estável** (dura meses ou anos). O texto final está em `docs/adrs/README.md`.

| Candidato | Evidência | O que falta pelos 3 Es |
|---|---|---|
| Busca com Scout e Meilisearch | `a08461f`, `0494bd3`, `8629f57`; revertido em `a9de541`, `307e564`, `c99efbb`; `contexto/slack/geral.md` (2023-05-09 11:10): “ok, mas é teste. duas semanas e a gente decide” | Estável: durou três semanas e foi desfeito por inteiro. Continuar buscando no PostgreSQL é o estado anterior, já coberto pela 001. |
| Troca do php-cs-fixer pelo Pint | `d179407`, `97ab0bf`; `contexto/slack/geral.md` (2023-01-10 10:00) | Estrutural: só muda a formatação do código. |
| Upgrades de Laravel, PHP, PostgreSQL e Redis | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9`, `ea99585`, `3962b4f`, `c83bd4a`; `contexto/slack/arquitetura.md` (2023-07-05 10:00) | Estrutural: trocam a versão de peças que continuam as mesmas. `40d1dc9` foi além: pôs o código dentro da imagem Docker, versionou o `composer.lock` e desfez a configuração de proxy da 009. Nenhum rastro discute a imagem nem o proxy como decisão. |
| Correção do fuso dos lembretes | `81c9949`; `contexto/slack/geral.md` (2022-11-08 21:52) | Estrutural: correção de bug. A causa fica registrada como consequência da 013. |
| Timeout, tentativas e backoff do job | `83763e2`; `contexto/slack/arquitetura.md` (2024-03-12 09:55) | Estrutural: ajuste de parâmetro dentro da fila que já existia. |
| Evento `AgendamentoStatusAlterado` | `8aad4ed`, `9c5c3ab`, reaproveitado em `3f24942` | Estrutural: organização interna do código, com recurso padrão do Laravel. Nenhum rastro discute. |
| Sentry para erros | `2bc64ae` | Estrutural: captura exceções num ponto só, `app/Exceptions/Handler.php`, e nada mais no sistema depende dela. |
| Serviço `Disponibilidade` e cálculo de horários sob demanda | `c1f87bc`, `e3b2252`, `8cd4f7d`; `app/Agenda/Disponibilidade.php` | Estrutural: calcular os horários livres a cada consulta é a lógica da funcionalidade, e o serviço de 2025 reúne esse cálculo, que estava na API, e as checagens repetidas no painel e na API. |
| Scheduler em contêiner próprio | `d93c79b` | Estrutural: muda só quem dispara o agendador, com onze linhas no compose e nenhuma no código. Nenhuma fonte discute. |
| Remoção do canal de e-mail | `5b4aca3` | Evidente: apaga código que a 014 deixou sem uso. |
| VPS como hospedagem em 2019 | `48fa4b5`; `contexto/atas/2019-04-02-kickoff-tecnico.md` (2019-04-02): “Hospedagem: uma VPS contratada pelo Rafael” | Estrutural: a ata só registra onde o MVP ficou hospedado, e no repositório isso eram scripts e um trecho do README (`cad4e26`). Os anexos e as sessões no disco do servidor só tiveram de mudar com a segunda instância. Entra como contexto da 009, e a mudança está na 010 e na 011. |
| Trava no profissional contra agendamento duplo | `7be0a67`; `app/Http/Controllers/Api/V1/AgendamentoController.php` | Estrutural: correção dentro de um método da API. O painel, em `app/Http/Controllers/AgendamentoController.php`, grava sem ela. A regra que ela protege vem de `docs/ARQUITETURA.md`: “Não deixamos dois agendamentos do mesmo profissional se sobreporem.” |
| Horários gravados em hora local | `9657955`, `fb963ec` (colunas sem fuso), `3b304c1`, `a00525b`, `81c9949`, `e3b2252`; `app/Models/Tenant.php`; `contexto/slack/geral.md` (2022-11-08 21:53): “o horário do agendamento tá gravado no horário de Brasília” | Estrutural, e é o caso mais próximo de virar ADR: passa em evidente (já causou incidente) e em estável (desde 2019). É uma convenção de formato, que aparece também no fuso por clínica (`tenants.timezone`) e nas datas sem fuso da API, mas não define componentes nem como eles se ligam. O incidente está nas consequências da 013. |
| Eloquent como acesso a dados | `c5c258b`; `app/Models/` | Evidente: vem com o Laravel e não teve escolha própria. O porquê é o da 002. O escopo e a criptografia que passam por ele estão na 012 e na 013. |
| Docker Compose com a mesma imagem para app, worker e scheduler | `c5c258b`, `e4cf1d5`, `d93c79b`, `40d1dc9`; `docker-compose.yml` | Estrutural: monta o ambiente de desenvolvimento. Até `40d1dc9`, cada serviço tinha o próprio build do mesmo Dockerfile; só ali passam a usar uma imagem única. O que muda o sistema é o worker separado, que está na 004. |

## Rastros sem código correspondente

- `contexto/slack/arquitetura.md` (2021-11-03 15:30, Beatriz Nogueira): “alguém revisa o PR de push notification do app? toca só na api”. Nenhum commit encontrado tem código de push. Não vira ADR.
- O MinIO citado em `contexto/slack/arquitetura.md` (2021-08-10 11:12) foi trocado pelo S3Mock em `23ac85a`. Só afeta o ambiente local.
