# Diário do processo

Registro do trabalho com a IA, tarefa por tarefa: prompts, erros, como foram percebidos e a correção. É a fonte do `README.md` da entrega. Só entra aqui o que aconteceu.

Ferramenta principal: Claude Code. "Eu" é o Washigton; "a IA" é o Claude Code.

## Planejamento (2026-12-22)

Antes de escrever qualquer arquivo, a IA leu o enunciado, os rastros e o histórico e me entrevistou até o plano ficar sem decisão em aberto. O plano virou a issue-mãe e 11 tarefas no fork.

### Prompts

Abertura, com a skill de entrevista `grill-with-docs`:

```text
/grill-with-docs o repositório atual faz parte de um desafio do MBA em Engenharia de Software
com IA da FullCycle e preciso planejar, tarefa a tarefa, as entregas para cumprir rigorosamente
os requisitos do desafio. O enunciando do desafio está em @README.md .
```

Quando a IA apresentou a lista de decisões candidatas:

```text
Baseado em quais informações você decidiu essas ADRs?
```

```text
O que é a regra dos 3 Es?
```

Regras que acrescentei ao plano:

```text
Prefiro usar branchs e PRs
```

```text
Um detalhe que preciso adicionar na validação das tarefas: sempre revisar o que foi construido
usando um subagente sem o contexto da conversa principal
```

```text
A auditoria final deverá executar 5 subagentes para validar se todos os critérios, um a um,
foram entregues da forma correta.
```

### Erros da IA

#### Disse que toda decisão tinha um commit que a provava

- **O que afirmou:** que cada uma das decisões da lista inicial tinha um commit comprovando.
- **Como apareceu:** perguntei em que informações a lista se baseava. Ao refazer o caminho, a IA viu que a ida para a AWS não tinha essa prova.
- **Evidência:** `69b2887` só configura proxy e log, `cad4e26` só remove os scripts da VPS, e nenhum dos dois cita a AWS. Quem liga os commits à migração é a mensagem de 2021-06-07 09:35 em `contexto/slack/arquitetura.md`.
- **Correção:** os dois commits ficaram como indício indireto na [base de evidências](evidencias.md#009-produção-sai-da-vps-e-vai-para-a-aws), e motivo, alternativas e data real viraram lacunas.

#### Apontou o enunciado para um arquivo que seria substituído

- **O que fez:** na issue-mãe, o link do enunciado ia para o `README.md` da `main`, que a T10 vai trocar pelo relato do processo.
- **Como apareceu:** na releitura da issue, antes de encerrar o planejamento.
- **Correção:** o link passou a apontar para o arquivo no commit base, `683762f`.

## T1: base de evidências e verificador (2026-12-22)

### O que foi feito

1. Releitura de todos os rastros e abertura do diff de cada commit que sustenta uma decisão ou um descarte.
2. `docs/adrs/processo/verificar.sh`, com um autoteste que introduz um erro por vez num clone temporário e exige a mensagem certa. Começou com 50 casos e terminou com 72, depois da revisão.
3. [evidencias.md](evidencias.md), conferido pelo próprio script: aspas, hashes, caminhos, datas e horários.

### Prompt

```text
Sim, pode começar a T1
```

### O que os diffs mostraram e o plano não dizia

- `72295a3` (S3) é das 10h40 de 2021-08-10, e a decisão no Slack é das 11h05 do mesmo dia.
- `4e96d46` leva para o Redis a sessão e também o cache. A conversa só fala da sessão.
- O Slack fala em worker num contêiner na VPS, e o supervisor de `e4cf1d5` roda o `artisan` direto.
- A pasta de anexos do disco local nunca foi versionada. Citada como caminho numa ADR, reprovaria no critério de evidências.

### Compilação dos diagramas

Sem Java na máquina, o `-checkonly` roda na imagem oficial `plantuml/plantuml:1.2026.10`, sem rede. Um diagrama mínimo com `!include <C4/C4_Context>` termina com 0. O mesmo diagrama com um parêntese a menos termina com 200, e com uma biblioteca inexistente também.

### Revisão por subagente sem contexto

Prompt, resumido nos quatro pontos pedidos:

```text
Você é o revisor independente de uma entrega. [...] Objetivo: descobrir o que está errado, sem prova
ou faltando, antes de estes arquivos servirem de base para as ADRs.
1. Critérios da issue: para cada um, diga atende, não atende ou não dá para verificar, com a evidência.
2. evidencias.md: confira cada decisão contra as fontes. Abra os diffs. [...]
3. verificar.sh: procure falso negativo e falso positivo. Teste de verdade, num clone temporário [...]
4. diario.md: confira o que for verificável no repositório.
Não invente problema para preencher a lista.
```

O revisor considerou atendidos os seis critérios que avaliou, com furos no script, e trouxe 13 apontamentos e 4 dúvidas. A IA conferiu cada um nas fontes antes de aceitar. Todos os 13 procediam.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | 009: a configuração de proxy de `69b2887` foi desfeita em `40d1dc9` | Corrigido. Candidato a risco no HLD |
| 2 | O script reprovava rascunho em `docs/adrs/`, que o enunciado permite | Corrigido, com caso de teste |
| 3 | `--final` aprovava HLD, README e descartados ocos | Corrigido, com casos. O cabeçalho declara o que continua sendo leitura humana |
| 4 | 013: faltavam duas consequências, tokens perdidos e lembretes adiantados | Acrescentadas |
| 5 | O script aceitava como data da decisão um prazo citado na ata | Corrigido, com caso de teste |
| 6 | 009: disco em 85% citado sem o desfecho, 52% cinco dias depois | Corrigido |
| 7 | 012 sem o motivo, e falta de lacuna para consequências negativas | Motivo e lacunas acrescentados |
| 8 | Descarte dos upgrades com citação fora de contexto | Citação removida e ressalva sobre `40d1dc9` |
| 9 | Outros falsos negativos do script | Corrigidos, com casos. Exceções abaixo |
| 10 | Falsos positivos do script | Nomes do C4 e exemplo de erro no README corrigidos. Os demais são padrão da casa, declarados no cabeçalho |
| 11 | Sem Docker, o script quebrava | Corrigido |
| 12 | A data da 014 também é exceção | Corrigido, com a lacuna |
| 13 | Horários divergentes na 004 e na 014 | Registrados |

Ficaram de fora do item 9: hash com menos de 7 caracteres, por gerar falso alarme, e caminho inventado fora da seção Arquivos quando não tem extensão nem começa por uma pasta conhecida.

Dúvidas: Sentry, VPS e scheduler continuam descartados, mas a justificativa antiga se apoiava na falta de motivo registrado, que pede `Needs Input` e não descarte. Agora ela se apoia no que o código mostra. O indício sobre a conversão da criptografia e a divergência sobre backup entraram na base.

### Erros da IA

#### Citou como atual uma configuração já desfeita

- **O que afirmou:** listou `app/Http/Middleware/TrustProxies.php` como prova atual de que a aplicação confia no balanceador.
- **Como apareceu:** o revisor comparou o commit citado com o HEAD.
- **Evidência:** `40d1dc9` troca `$proxies = '*'` por `$proxies` sem valor, dentro de um upgrade de framework.
- **Correção:** a base diz o que o commit fez e quando foi desfeito.

#### Usou uma resposta fora de contexto

- **O que afirmou:** que os upgrades eram “nada, só dependência”.
- **Como apareceu:** o revisor leu a pergunta anterior, que era se a API tinha mudado para fora.
- **Evidência:** `contexto/slack/arquitetura.md`, 2023-07-05 10:04 e 10:05. O próprio `40d1dc9` muda também a imagem Docker.
- **Correção:** a citação saiu, e a ressalva entrou.

#### Contou metade de um episódio

- **O que afirmou:** que o disco da VPS estava em 85%, perto da lacuna sobre o motivo da migração.
- **Como apareceu:** o revisor leu as mensagens seguintes do canal.
- **Evidência:** `contexto/slack/arquitetura.md`, 2020-05-11 09:10: “limpei, 52% agora”.
- **Correção:** o desfecho entrou junto.

#### Errou o horário de uma mensagem

- **O que afirmou:** que uma mensagem de Thiago era das 09:53 de 2024-03-12. É das 09:52.
- **Como apareceu:** o script reprovou, já com a conferência de autor e horário que a revisão pediu.
- **Correção:** horário corrigido.

## T2: segunda opinião do plugin (2026-12-22)

### O que foi feito

1. Clone isolado no commit base, `683762f`, com o histórico completo e a pasta `contexto/`, mas sem `docs/adrs/processo/`. Se o plugin lesse a nossa lista, deixaria de ser uma segunda opinião.
2. `/adr-map` no clone, com `contexto/` como contexto: 10 módulos.
3. `/adr-identify` nos 10 módulos, um agente por módulo, em paralelo: 24 sugestões.
4. Conferência automática de hashes, datas, caminhos e texto das citações dos 25 arquivos gerados (sem o canal nem o horário de cada mensagem), e leitura das fontes para cada sugestão fora da lista.

A saída está em [mapeamento/](mapeamento/potential-adrs-index.md), sem correções. Só o índice foi montado à parte.

### Prompts

```text
/adr-map --project-dir=<clone> --context-dir=<clone>/contexto --output-dir=<clone>/docs/adrs/processo/mapeamento
```

```text
/adr-identify TENANT PRIVACY NOTIF AUTH API FILES INFRA AGENDA DATA WEB
  --output-dir=<clone>/docs/adrs/processo/mapeamento
```

Instruções que a IA acrescentou ao pedido de cada agente do `/adr-identify`:

```text
Work only inside it: read nothing outside it [...] The root README.md at HEAD is a course assignment,
not system documentation: do not use it. Use the full git history (the project starts in 2019) and
contexto/, and consider decisions later reversed or replaced as well as those visible at HEAD.
```

O `/adr-map` rodou antes dessa ressalva e leu o enunciado. Ele mesmo avisou e usou o README do sistema na versão de `dafd64b`.

Regras que acrescentei durante a tarefa:

```text
Um detalhe para as próximas PRs: utilize a skill /pr
```

```text
Outro ponto, antes de fechar uma issue, confira cada critério de aceite e só feche se todos forem
atendidos e marcados.
```

A segunda veio porque o merge da T1 fechou a issue #2 com as caixas desmarcadas. Os sete critérios foram conferidos depois, e a prova de cada um está num comentário da issue.

### Comparação com a lista aprovada

O plugin chegou a 13 das 14 decisões. Cada sugestão tem um destino:

| Módulo | Sugestão do plugin | Nota | Destino |
|---|---|---|---|
| DATA | PostgreSQL | 145 | Já coberta: 001 |
| WEB | Monólito Laravel com Blade | 150 | Já coberta: 002 |
| TENANT | Um schema por clínica | 135 | Já coberta: 003 |
| NOTIF | Fila no Redis com worker | 125 | Já coberta: 004 |
| NOTIF | SMS via Twilio | 95 | Já coberta: 005 |
| API | REST com versão na URL | 120 | Já coberta: 007 |
| AUTH | Token opaco do Sanctum | 125 | Já coberta: 008 |
| INFRA | Migração da VPS para a AWS | 140 | Já coberta: 009 |
| FILES | Anexos no S3 com URL temporária | 115 | Já coberta: 010 |
| AUTH | Sessões do painel no Redis | 95 | Já coberta: 011 |
| PRIVACY | Criptografia de campo e hash do CPF | 130 | Já coberta: 012 |
| TENANT | Schema único com `tenant_id` | 150 | Já coberta: 013 |
| NOTIF | WhatsApp com SMS de fallback | 120 | Já coberta: 014 |
| INFRA | Aplicação sem estado local | 130 | Já coberta: 009, 010 e 011. O plugin junta numa regra o que a conversa de 2021-08-10 decidiu em duas partes. Nenhum rastro enuncia a regra geral |
| WEB | Busca sem motor dedicado | 95 | Já descartada: Meilisearch |
| DATA | Busca sem motor dedicado | 95 | Já descartada: Meilisearch (repetida) |
| INFRA | Sentry | 115 | Já descartada |
| AGENDA | Horários livres calculados sob demanda | 120 | Já descartada: serviço `Disponibilidade`, com a justificativa ampliada para o cálculo sob demanda |
| AGENDA | Lock no profissional contra conflito de horário | 115 | Novo descarte |
| API | Trava contra agendamento duplo | 95 | Novo descarte (repetida) |
| AGENDA | Horários em hora local da clínica | 130 | Novo descarte |
| DATA | Horários em hora local, sem fuso | 125 | Novo descarte (repetida) |
| DATA | Eloquent como acesso a dados | 140 | Novo descarte |
| INFRA | Docker Compose com a mesma imagem | 95 | Novo descarte |

A decisão que o plugin não separou foi a 006, a interface `CanalLembrete`. Ele a pôs dentro da ADR do WhatsApp. Ela continua à parte: foi combinada em `contexto/slack/arquitetura.md` em 2020-03-10, três anos antes do WhatsApp, e a 005 e a 014 dependem dela.

Resultado: as 14 ADRs não mudam, e os descartados passam de 11 para 15. Aprovei a mudança depois da revisão, incluindo a hora local. A justificativa de cada um está na [base de evidências](evidencias.md#candidatos-descartados).

O caso mais próximo de virar ADR é o da hora local: passa em evidente e em estável, e fica fora por estrutural. É a mudança mais discutível da lista.

### O que a comparação acrescentou à base

- **007:** `5da94bb` tirou campos da resposta da v1, e `1cd87ff` passou a paginar a lista, embora a conversa dissesse que o contrato não podia quebrar.
- **008:** o combinado era um token por dispositivo, e o código cria um a cada login sem apagar o anterior.
- **013:** a ata pede que o teste de isolamento cubra jobs, e nenhum teste do HEAD faz isso. O escopo por clínica também não filtra nada no job e nos comandos.
- **Candidatos a risco no HLD, para decidir na T8:** o painel grava agendamento sem a trava que a API usa; voltar um agendamento cancelado para agendado não confere conflito; os feriados móveis de `config/feriados.php` param em 2020; o aceite de WhatsApp só é gravado no cadastro do paciente, sem tela para mudar depois; sem as variáveis de ambiente, os canais usam o driver `log`, que grava telefone e mensagem e deixa o lembrete como enviado; não há tela nem comando para criar clínica, disponibilidade ou bloqueio.

### Erros do plugin

#### Descreveu como atual uma configuração já desfeita

- **O que afirmou:** no [mapeamento](mapeamento/mapping.md), que o `TrustProxies` “confia em qualquer proxy (`69b2887`)”.
- **Como apareceu:** é o mesmo engano que a revisão da T1 pegou, então foi conferido primeiro. O agente de INFRA também o apontou.
- **Evidência:** em `app/Http/Middleware/TrustProxies.php`, no HEAD, `$proxies` não tem valor desde `40d1dc9`.
- **Consequência:** os agentes de AUTH e API repetiram a afirmação na resposta final, que não ficou guardada. Os arquivos deles não a trazem.

#### Deu notas diferentes à mesma decisão

- **O que fez:** a trava contra conflito recebeu 115 em AGENDA (prioridade alta) e 95 em API (média). A hora local recebeu 130 em AGENDA e 125 em DATA.
- **Como apareceu:** na comparação das 24 sugestões lado a lado.
- **Evidência:** fora das categorias fixas, a soma chega no máximo a 75, justamente a nota de corte. O plugin permite partir de 70 a 75 quando o item é infraestrutura crítica do negócio, a critério do agente. Os agentes aplicaram essa base a uma trava e a uma convenção de horário. Os arquivos de API e de DATA dizem que, sem ela, os dois ficariam abaixo do corte.
- **Correção:** a nota não foi usada como critério. Cada destino saiu dos 3 Es e das fontes.

#### Tratou uso como decisão

- **O que fez:** marcou Eloquent e Sentry como prioridade alta por pertencerem a uma categoria fixa (ORM, serviço externo).
- **Como apareceu:** na busca pelo motivo. Nenhum rastro discute a escolha de um ou de outro, e os próprios arquivos do plugin dizem isso.
- **Correção:** os dois ficam entre os descartados, com o que o código mostra.

#### Citou o canal errado

- **O que afirmou:** que o motivo para não ficar só no SMS está no “Slack #arquitetura, 2023-09-12”. O descarte dos BSPs remete à mesma fonte.
- **Como apareceu:** o revisor abriu os dois canais. A conferência automática comparava só o texto.
- **Evidência:** as mensagens são de `contexto/slack/geral.md`, 2023-09-12 10:18 e 10:24. O outro canal não tem mensagem nesse dia.
- **Correção:** a base de evidências já citava o canal certo, e é dela que a 014 vai sair.

### Revisão por subagente sem contexto

O revisor recebeu a issue, os arquivos e o repositório. Prompt, resumido:

```text
Você é o revisor independente de uma entrega. Não participou dela e não há conclusões prévias a
confirmar. [...]
2. Comparação no diário: confira se as 24 sugestões do plugin estão todas na tabela [...] Para cada um
dos descartes [...], julgue pela regra dos 3 Es se deveria ser ADR, e diga com franqueza se discorda.
3. Procure decisões ou achados relevantes nos arquivos do plugin que a comparação deixou de aproveitar.
```

Ele não mudaria nenhuma das 14 ADRs e concorda com os quatro descartes novos. Trouxe 7 apontamentos, um detalhe e 4 dúvidas. A IA conferiu cada um nas fontes, e todos procediam.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | Regra de pontuação do plugin descrita errado | Corrigido. Ver o erro da IA abaixo |
| 2 | Faltava um erro do plugin, o canal trocado | Acrescentado |
| 3 | Afirmação sobre AUTH e API sem prova no repositório | Corrigido: diz onde apareceu |
| 4 | Docker Compose sem o commit que cria a imagem única | `40d1dc9` acrescentado |
| 5 | Hora local reduzida a configuração do Laravel | Justificativa refeita, com o fuso por clínica e a API |
| 6 | O descarte de `Disponibilidade` não respondia ao cálculo sob demanda | Ampliado |
| 7 | Achados do plugin sem aproveitamento | 007, 008 e 013 completadas; os demais viraram candidatos a risco. Papéis sem verificação e Redis concentrado já estavam na lista aprovada da T8 |
| Detalhe | O teste do escopo no model fica em outro arquivo | Corrigido |

Dúvidas: o descarte da hora local agora admite que ela passa em dois dos três Es. Os descartes novos se apoiam só nos 3 Es, e não na falta de discussão, que pediria `Needs Input`. O do Meilisearch responde também a “manter a busca no PostgreSQL”. A interface `CanalLembrete` saiu dos erros do plugin, porque ele justifica a junção: é diferença de critério.

### Erros da IA

#### Descreveu mal a regra do plugin

- **O que afirmou:** que os agentes tinham inventado a nota de base por conta própria.
- **Como apareceu:** o revisor leu o prompt do plugin.
- **Evidência:** `adr-analyzer`, passo 0: “If it's foundational infrastructure critical to the project's core value proposition, treat as Step 0 with base score 70-75”.
- **Correção:** o texto diz que a base é permitida e que o problema foi onde ela foi aplicada.

#### Simplificou um caso para caber no descarte

- **O que afirmou:** que a hora local era só um valor de configuração e o tipo padrão da coluna, “sem mudar componente nem integração”.
- **Como apareceu:** o revisor abriu os commits que o próprio plugin citava.
- **Evidência:** `3b304c1` cria a coluna `timezone` por clínica, e a API troca datas sem fuso com o app.
- **Correção:** a justificativa mostra os pontos contra e continua pelo critério estrutural.

## T3: ADRs 001 a 003 (2026-12-22)

### O que foi feito

1. Releitura da ata de 2019, de `docs/ARQUITETURA.md`, do postmortem de 2022 e dos diffs de cada commit citado.
2. Escrita das três ADRs a partir da [base de evidências](evidencias.md#001-postgresql-como-banco-de-dados), no formato que o `docs/adrs/processo/verificar.sh` confere.
3. Releitura do texto contra a base antes da revisão.

O status Superseded da 003 e o link para a 013 entram na T6, quando a 013 existir.

### Prompt

```text
Pode seguir para a T3
```

### Revisão por subagente sem contexto

O revisor recebeu a issue, os arquivos e o repositório. Prompt, resumido:

```text
Você é o revisor independente de uma entrega. [...]
3. Confira frase por frase de cada ADR contra as fontes. Abra os diffs. Procure: motivo, alternativa ou
consequência inventada ou atribuída à fonte errada; inferência apresentada como fato; citação fora de
contexto; lacuna que deveria ser Needs Input; Needs Input onde a fonte responde; opinião ou decisão nova;
duas decisões numa ADR.
5. Leia o texto como alguém que nunca viu o projeto [...]
```

Ele não achou motivo nem alternativa inventados. Trouxe 3 erros, 5 pontos de precisão e 6 dúvidas. A IA conferiu cada um nas fontes, e todos procediam.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | 002: fala do Rafael endurecida | Corrigido, com a citação literal. Ver abaixo |
| 2 | 003: justificativa fraca da fonte adotada e data errada do outro documento | Corrigido. Ver abaixo |
| 3 | 002: o plano do microsserviço é de junho, e não de três meses depois | Trecho retirado, pelo item 10 |
| 4 | 001: “conexão padrão do Laravel” sugeria um motivo | Corrigido: padrão da aplicação |
| 5 | 002: o prazo cumprido aparecia como efeito da escolha | Fato mantido, com a ressalva de que nenhuma fonte avalia a relação |
| 6 | 003: faltavam a avaliação da DPO e a dúvida sobre tabelas compartilhadas | Acrescentadas |
| 7 | 003: o erro 500 dependeu também da ordem do deploy | Corrigido |
| 8 | 003: `public` e `search_path` sem explicação | Explicados |
| 9 | 003: um banco por clínica foi cogitado em 2019? | Virou `Needs Input` |
| 10 | 002: o microsserviço é um segundo assunto dentro da ADR | Retirado. Fica na base de evidências |
| 11 | 002: a data não estava justificada | Justificada |
| 12 | Critério para decisores | Registrado abaixo |
| 13 | 001 sem relação, embora a 003 dependa dela | Sem mudança: o enunciado só pede os dois lados em substituição e emenda |
| 14 | Repetições e evidências faltando na lista | Corrigido |

Critério para decisores: com ata, os participantes da reunião; em conversa, quem propôs, contestou ou fechou; sem discussão registrada, o autor do commit. A 001 é este último caso.

A base de evidências ganhou `47031f4`, `fd9a487`, `dd800dc` e a lacuna da 003.

### Erros da IA

#### Transformou uma possibilidade em exigência

- **O que afirmou:** que um app ou uma interface mais rica “exigiria” rever a escolha do monólito, atribuindo a frase ao Rafael.
- **Como apareceu:** o revisor comparou o texto com a ata.
- **Evidência:** `contexto/atas/2019-04-02-kickoff-tecnico.md`: “pode fazer sentido rever no futuro se houver app ou front mais rico, mas não agora”. O app veio em 2021, e a API foi feita no mesmo monólito.
- **Correção:** a ADR cita a frase da ata.
- **Repetição:** ao aplicar as correções da revisão, a IA escreveu na 003 que a proteção “se perderia” com os dados juntos. A DPO diz que ela “muda”. A releitura pegou, e a frase dela entrou literal.

#### Datou um documento pela última atualização

- **O que afirmou:** que `docs/ARQUITETURA.md` era de julho de 2019, e usou a autoria para preferir a ata.
- **Como apareceu:** o revisor abriu o histórico do arquivo.
- **Evidência:** a frase sobre o advogado já está em `fd9a487`, de 2019-06-14. O autor, Rafael, também estava na reunião, então a autoria não separa as duas fontes.
- **Correção:** a preferência pela ata se apoia na data e em ela separar a recomendação da decisão.

## T4: ADRs de 2020 (004 a 006)

A escrita saiu da base de evidências, com os diffs dos commits citados abertos de novo. Dois fatos que a base não tinha apareceram nessa leitura:

- em `850b301`, o job deixa de conferir se o paciente tem e-mail e marca o lembrete como enviado mesmo quando o canal não envia nada;
- em `16d93d2`, a interface ganha um método e todas as implementações mudam, sem que o job mude.

Os dois entraram na 006 como consequências vindas do código, com um `Needs Input` que diz que nenhuma conversa as comenta.

A 005 recebe o link para a 014 na T6, quando a 014 existir.

### Prompt

```text
Sim, pode começar a T4
```

### Revisão por subagente sem contexto

O revisor recebeu a issue, os arquivos e o repositório. Prompt, resumido:

```text
Você é o revisor independente de uma entrega. Não participou da produção. [...]
3. Confira frase por frase de cada ADR contra as fontes. Abra os diffs de todos os commits citados. Leia as
conversas inteiras, não só a linha citada. Procure: motivo, alternativa ou consequência inventada [...];
fala endurecida ou suavizada; citação cortada de modo a mudar o sentido; efeito que o código não produz [...]
4. Procure o que falta: fato relevante nas fontes que a ADR deveria trazer e não traz.
```

Ele não achou motivo, alternativa nem decisão inventados. Trouxe 1 erro, 9 imprecisões ou omissões e 7 dúvidas. A IA conferiu cada um nas fontes.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | 006: e-mail “fora de uso desde `16d93d2`” | Corrigido. Ver abaixo |
| 2 | 004: faltava a causa da lentidão | Fala da Juliana acrescentada |
| 3 | 004: fim das duplicações apresentado como definitivo | Corrigido. Ver abaixo |
| 4 | 004: ida para a AWS sem fonte, e faltava o destino do Redis | Fontes acrescentadas. A lacuna sobre o SQS continua |
| 5 | 004: os jobs que falham vão para uma tabela, e não ficam no Redis | Corrigido, com `6252025` |
| 6 | 004: fato de 2022 generalizado no presente | Corrigido. Ver abaixo |
| 7 | 005: faltava o motivo para usar um provedor externo | Acrescentado |
| 8 | 005: faltavam os 18% de faltas de 2023 | Acrescentados, com o motivo de não serem comparáveis aos 22% |
| 9 | 004 e 005 contavam cada uma metade do incidente de 2024 | Uma aponta para a outra |
| 10 | 006: “quase não mexemos no job” contra commits que não tocam no job | A diferença foi registrada |
| D1 | 006: o canal por clínica é outra pergunta | Fica, como questão ligada à interface |
| D2 | 006: a interface tem dois métodos, e o canal único é passado | Corrigido |
| D3 | 005: fala da Helena sem o “acho que” | Corrigido. Ver abaixo |
| D4 | 005: a clínica que mediu as faltas pode não ser uma das seis | Corrigido |
| D5 | 005: não dizia por que depende da 006 | Acrescentado |
| D6 | 004: diagnóstico de 2024 apresentado como fato | Atribuído ao Thiago. A dúvida do revisor sobre a causa técnica fica fora, porque nenhuma fonte do projeto a levanta |
| D7 | Termos e pessoas sem explicação | Explicados na primeira menção |

### Erros da IA

#### Datou o fim do e-mail pelo commit errado

- **O que afirmou:** que o canal de e-mail estava fora de uso desde setembro de 2023.
- **Como apareceu:** o revisor comparou a 006 com o diff de `ecca671`, citado na 005.
- **Evidência:** `ecca671` (2020-03-16) já troca o padrão para SMS. O que `16d93d2` tira, em 2023, é a possibilidade de escolher o e-mail.
- **Correção:** a 006 traz os dois momentos.

#### Generalizou o que as fontes dizem de um momento

- **O que afirmou:** que as duplicações “pararam de ser relatadas”, e que o worker “continua consumindo a fila durante um deploy”.
- **Como apareceu:** o revisor conferiu a data de cada fonte.
- **Evidência:** a primeira se apoia numa mensagem do dia seguinte à entrada no ar (2020-02-18 09:05), e houve repetição em 2024. A segunda descreve o deploy de abril de 2022, e o postmortem lista uma ação para mudar isso.
- **Correção:** as duas frases trazem a data do que descrevem.

#### Cortou a ressalva de uma fala

- **O que afirmou:** citou a Helena a partir de “o paciente não abre o e-mail”.
- **Como apareceu:** o revisor leu a mensagem inteira.
- **Evidência:** `contexto/slack/arquitetura.md`, 2020-03-10 10:14: “acho que não resolve. o paciente não abre o e-mail, não é questão de horário”.
- **Correção:** a citação começa em “acho que não resolve”. O corte já vinha da base de evidências. É o mesmo tipo de erro da T3, uma fala que fica mais firme do que era.

## T5: ADRs de 2021 (007 a 011)

A escrita saiu da base de evidências, com os diffs abertos de novo. A 009 é a ADR com mais lacunas: a decisão só aparece depois de pronta, sem motivo, alternativas, data nem decisor. O campo de decisores dela diz `Needs Input` e quem fez o anúncio, em vez do autor do commit, que era o critério da T3 para decisão sem discussão. Os commits que sobraram não são o registro da decisão.

A 008 recebe o link para a 013 na T6, quando a 013 existir.

### Prompt

```text
fiz o merge da PR, pode seguir para a T5
```

### Revisão por subagente sem contexto

O revisor recebeu a issue, os arquivos e o repositório, com o mesmo pedido da T4 e um item a mais: “fato de um momento generalizado”. Ele não achou motivo nem alternativa inventados. Trouxe 2 erros, 9 imprecisões e 5 dúvidas. A IA conferiu nas fontes, e todos procediam. A exceção é o comportamento da biblioteca do S3, no item 2: não foi conferido, e a correção não depende dele.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | 009: fala da DPO cortada antes da ressalva | Corrigido. Ver abaixo |
| 2 | 010: efeito que o commit não prova | Corrigido. Ver abaixo |
| 3 | 007: um pedido antes aceito descrito como mudança de código de erro, e faltava `9b91cf8` | Corrigido |
| 4 | 008: no login, o app ainda informa a clínica | Corrigido |
| 5 | 010: plano para o bucket apresentado como estado | Corrigido, com a confirmação de 2021-08-12 |
| 6 | 009: `e4cf1d5` não prova o Redis na VPS | Trocado pelas mensagens do Slack |
| 7 | 010 e 011: só a segunda instância tinha saído | Corrigido |
| 8 | 009: faltavam o indício de data em `69b2887` e o dia da conclusão | Acrescentados |
| 9 | 007: quem fechou o escopo do app | Corrigido, com a fonte certa |
| 10 | 008: “sessão no navegador” contradiz a 011 | Corrigido |
| 11 | 009: há um terceiro registro de aperto em 2020 | Acrescentado |
| 12 | 009: faltava a fala de 2020 sobre ir para a AWS | Acrescentada |
| 13 | 008: destino da tabela de tokens na unificação | Acrescentado |
| 14 | 009: “pôde ser ligada” sugere causa | Corrigido |
| 15 | 010: faltava o fim da cópia dos arquivos | Acrescentado nos rastros |
| 16 | Termos sem explicação | Explicados ou ligados à ADR que explica |

### Erros da IA

#### Cortou a ressalva de uma fala, de novo

- **O que afirmou:** que a DPO avaliou a criptografia de disco com “Isso é bom e deve continuar”.
- **Como apareceu:** o revisor leu o item inteiro do e-mail.
- **Evidência:** `contexto/emails/2022-05-03-dpo-criptografia.md`: o item se chama “A criptografia em repouso do banco gerenciado não basta”, e a frase segue com “mas protege contra outro tipo de risco (alguém levar o disco ou um backup)”.
- **Correção:** a citação vai até a ressalva. É a terceira tarefa seguida com esse tipo de erro. A partir da T6, cada citação é relida na mensagem inteira antes da revisão.

#### Deduziu um problema a partir de um commit

- **O que afirmou:** que o tipo do arquivo “passou a ter de ser informado” no S3.
- **Como apareceu:** o revisor abriu o diff e a biblioteca usada na época.
- **Evidência:** `6ac7756` acrescenta o tipo do arquivo ao envio, e a mensagem é só “fix: content-type dos anexos”. Nada diz qual era o sintoma.
- **Correção:** a 010 diz o que o commit faz e que ele não descreve o problema.

## T6: ADRs de 2022 e 2023 (012 a 014)

Com estas três, as 14 ADRs existem. A 003 passou a `Superseded`, e a 003, a 005 e a 008 receberam os links que esperavam pela 013 e pela 014.

A abertura dos diffs mostrou duas coisas que a base não tinha. O e-mail da DPO diz que a recepção buscava por CPF “o tempo todo” (`contexto/emails/2022-05-03-dpo-criptografia.md`), e o código só ganhou essa busca junto com o hash (`98ff77d`). O aceite do WhatsApp só pode ser marcado ao cadastrar um paciente novo (`e1dc55f`).

### Prompt

```text
fiz o merge da PR, pode seguir para a T6
```

### Revisão por subagente sem contexto

O revisor recebeu a issue, os arquivos e o repositório. Além das três ADRs, conferiu as relações das 14 e se a mudança de status deixou alguma frase errada nas antigas. Nada ficou errado nelas. Ele não achou motivo, alternativa nem data inventados. Trouxe 6 imprecisões, 4 omissões, 3 dúvidas e uma lista de termos sem explicação. A IA conferiu nas fontes, e todos procediam. As correções não passaram por uma segunda revisão.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | 013: três clínicas reclamaram dos lembretes, não uma | Corrigido. Ver abaixo |
| 2 | 013: só um comando é agendado, e o filtro não vale em toda requisição | Corrigido com outro texto: “os comandos”, porque o relatório de faltas também filtra à mão |
| 3 | 013: teste de Juliana contado como resultado | Corrigido. Ver abaixo |
| 4 | 014: a interface dos canais mudou, e a ADR só dizia que o job não mudou | Acrescentado nas consequências negativas |
| 5 | 012: a DPO orientou, e quem decidiu foi Rafael | Corrigido: os dois nomes ficam, com o papel de cada um |
| 6 | 013: os testes de isolamento vieram em três commits | Corrigido, com `e5cb391` nas evidências |
| 7 | 012: faltava dizer que o pedido dependia da unificação | Acrescentado, com a frase da DPO |
| 8 | 013: faltavam o contexto da mensagem de Helena e a prova de que a ata é do dia | Acrescentados |
| 9 | 013: a opção escolhida é a descartada em 2019 | Acrescentado no risco de vazamento |
| 10 | 014: faltava a promessa do aceite pelo app | Acrescentada |
| 11 | 014: o SMS só entra quando a chamada à API falha | Corrigido |
| 12 | 014: frase confusa sobre os 18% | Trocada pela citação inteira, e a origem do número virou `Needs Input` |
| 13 | 012: “Ela” ambíguo | Corrigido |
| 14 | Termos sem explicação | Explicados |

### Erros da IA

#### Contou uma clínica onde havia três

- **O que afirmou:** que os lembretes saíram adiantados “até novembro, quando uma clínica reclamou”.
- **Como apareceu:** o revisor leu a conversa desde o começo. A ADR citava a mensagem das 21:53, que explica a causa.
- **Evidência:** `contexto/slack/geral.md`, 2022-11-08 21:15, Helena Duarte: “e outras duas clínicas mandaram msg parecida à tarde”.
- **Correção:** a ADR diz três clínicas e cita as mensagens de Helena.

#### Transformou uma estimativa em resultado

- **O que afirmou:** que 8 processos “levaram” o tempo de 5h30 para perto de 50 minutos.
- **Como apareceu:** o revisor comparou o tempo do verbo com o da ata.
- **Evidência:** `contexto/atas/2022-05-20-reuniao-tenancy.md`: “8 processos em paralelo reduziriam o tempo de 5h30 para algo perto de 50 minutos”.
- **Correção:** a frase agora é a da ata, entre aspas.

A promessa da T5, de reler cada citação na mensagem inteira, funcionou para o que estava entre aspas: o verificador pegou uma citação alterada, e nenhuma chegou errada à revisão. Os dois erros estavam em frases que resumem a fonte. Da T7 em diante, a releitura vale também para números e verbos desses resumos.

## T7: índice e linha do tempo

O índice junta o que as tarefas anteriores deixaram pronto: os metadados das 14 ADRs, as 14 relações e os 15 descartados aprovados. Os commits dos descartados foram abertos de novo antes da escrita, porque o texto da base era um resumo da T2.

O diagrama foi renderizado com o `mermaid-cli` 12.0.0 na horizontal e na vertical. Ficou a horizontal, que cabe na largura da página.

### Prompt

```text
fiz o merge da PR, pode seguir para a T7
```

### Revisão por subagente sem contexto

O revisor comparou a tabela e o diagrama com as ADRs por script, abriu os commits e as mensagens citadas e percorreu os commits de 2024 e 2025. Não achou erro nem candidato obrigatório faltando. Trouxe 5 imprecisões, 3 omissões e 2 dúvidas. A IA conferiu nas fontes, e todas procediam. As correções não passaram por uma segunda revisão.

| Nº | Apontamento | Destino |
|---|---|---|
| I1 | Hora local: o incidente veio da comparação com UTC, e não só da convenção | Corrigido |
| I2 | `Disponibilidade`: o cálculo só existia na API, e o que se repetia eram as checagens | Corrigido no índice e na base |
| I3 | Compose: a imagem única só existe desde `40d1dc9` | Acrescentado |
| I4 | Resumo da 009: parecia que o servidor antigo tinha banco e Redis gerenciados | Corrigido |
| I5 | Resumo da 014: faltava o SMS quando o envio falha | Corrigido |
| O1 | Hora local: faltavam os pontos contra o descarte e o commit das colunas | Corrigido. Ver abaixo |
| O2 | A sigla ADR não era explicada | Explicada na abertura |
| O3 | Diário sem a T7 | Esta seção |
| D1 | O descarte da hora local é o mais frágil dos 15 | Mantido, como aprovado em 2026-12-22, com os pontos contra à vista |
| D2 | VPS: a 010 e a 011 vieram da segunda instância, e não da saída da VPS | Corrigido |

O revisor também citou, como opcional, o plano de 2019 de separar a agenda num microsserviço (`docs/ARQUITETURA.md`). Ficou fora do índice: é um plano que não aconteceu, e não uma decisão tomada.

### Erros da IA

#### Repetiu uma simplificação que a T2 já tinha corrigido

- **O que afirmou:** que a hora local “não define componentes nem como eles se ligam”, sem dizer que ela aparece no fuso de cada clínica e nas datas da API.
- **Como apareceu:** o revisor comparou o índice com a base e com o erro registrado na T2 neste diário.
- **Evidência:** `3b304c1` cria a coluna de fuso por clínica, e `app/Http/Resources/AgendamentoResource.php` devolve as datas sem fuso.
- **Correção:** os pontos contra voltaram ao texto, com o commit que cria as colunas (`fb963ec`). O caso continua fora, pelo critério estrutural.

#### Escreveu na T2 que o sistema não dependia da VPS

- **O que afirmou:** na base, que sair da VPS não tocou na aplicação.
- **Como apareceu:** na releitura das fontes antes de escrever o índice.
- **Evidência:** `contexto/slack/arquitetura.md`, 2021-08-10 10:45, Juliana Prado: “upload caiu numa instância e o download na outra”. As sessões também ficavam em arquivo, e as duas coisas tiveram de mudar com a segunda instância.
- **Correção:** a justificativa agora cita a 009, a 010 e a 011. O revisor ainda ajustou a ordem dos fatos (D2).

## T8: HLD do estado atual

O código do HEAD foi lido de novo antes da escrita: aplicação, rotas, migrations, telas, configuração e Docker. O comportamento do framework foi conferido no Laravel 10.50.3 que está dentro da imagem da aplicação, e não de memória.

A issue trazia 12 riscos aprovados. As tarefas anteriores tinham deixado outros candidatos anotados. Cada um foi conferido no código e apresentado com o arquivo que o comprova, e 8 foram aprovados. O HLD ficou com 20 riscos, agrupados por assunto e com numeração própria.

Na escrita apareceu mais um fato: pela API, o paciente pode cancelar uma consulta já marcada como falta ou realizada. Ele entrou como complemento do risco de mudança de status, sem virar item novo.

### Prompts

```text
pode seguir para a T8
```

```text
sim, pode
```

O segundo respondeu à lista dos 8 riscos novos.

### Revisão por subagente sem contexto

O revisor conferiu cada afirmação no código e executou a aplicação em containers descartáveis, sem rede. Trouxe 3 erros, 8 imprecisões, 6 omissões, 3 dúvidas e 4 trechos confusos. A IA conferiu as fontes e repetiu os testes do `/health` e do cabeçalho `Accept`. Todos os apontamentos procediam. As correções não passaram por uma segunda revisão.

| Nº | Apontamento | Destino |
|---|---|---|
| E1 | O `/health` responde 500, e não ok, com o Redis fora | Corrigido |
| E2 | Um dos comandos percorre todas as clínicas, sem filtro | Corrigido |
| E3 | Havia números de volume nas fontes | Tabela acrescentada, e `Needs Input` reduzido |
| I4 | 401 e 422 dependem do cabeçalho `Accept` | Corrigido |
| I5 | O lembrete que falha volta para a fila depois de 1 hora | Corrigido |
| I6 | O diagrama de dados mostrava a clínica como obrigatória | Corrigido |
| I7 | Havia registro de onde ficavam as credenciais em 2020 | Acrescentado, com data |
| I8 | Faltava o último deploy conhecido | Acrescentado, com data |
| I9 | Risco 8 sem o arquivo da API | Corrigido |
| I10 | Sem a variável do WhatsApp, o SMS também não sai | Acrescentado |
| I11 | O limite por IP só vale no login da API | Corrigido |
| O12 | Tabela `password_resets`, sem uso | Acrescentada |
| O13 | Regras da marcação pelo painel | Acrescentadas |
| O14 | Migrations e seeders na subida do container | Acrescentado |
| O15 | Proteções do banco e do bucket citadas nos rastros | Acrescentadas, com data |
| O16 | A API aceita qualquer origem | Acrescentado |
| O17 | Índice de convênio, trava do agendador e rota inicial | Acrescentados. A rota `GET /sanctum/csrf-cookie` ficou de fora: vem do pacote, e o app usa token |
| D18 | O balanceador pode ter mais de um endereço | Texto ajustado |
| D19 | O comando de criar clínica existiu e foi removido | Acrescentado, com o commit `827b1b7` |
| D20 | O aceite no app foi prometido em 2023 | Acrescentado, com a mensagem |
| Texto | 4 trechos confusos | Reescritos |

Na releitura final, o título do risco 12 foi reescrito: ele dizia que o SMS só entra quando o WhatsApp falha, e o SMS também é o canal de quem não aceita WhatsApp.

### Erros da IA

#### Afirmou que a verificação de vida ignorava o Redis

- **O que afirmou:** que o `/health` responde ok mesmo com o banco ou o Redis fora do ar. A frase veio da leitura da rota, que devolve um texto fixo.
- **Como apareceu:** o revisor executou a rota com o Redis inacessível.
- **Evidência:** a resposta foi 500. A rota está no grupo `web`, que abre a sessão no Redis antes de chegar nela (`app/Providers/RouteServiceProvider.php` e `app/Http/Kernel.php`). A IA repetiu o teste, com o mesmo resultado. Só com o banco fora, a resposta é 200.
- **Correção:** o risco 17 separa os dois casos. O teste do projeto não mostra a diferença, porque o `phpunit.xml` troca a sessão para memória.

#### Generalizou o que valia para dois comandos

- **O que afirmou:** que os comandos atuais filtram por clínica à mão.
- **Como apareceu:** o revisor abriu os três comandos.
- **Evidência:** `app/Console/Commands/CriptografarDadosPacientes.php` percorre pacientes e agendamentos de todas as clínicas.
- **Correção:** o risco 1 cita cada comando pelo nome.

#### Marcou como sem resposta o que as fontes respondiam em parte

- **O que afirmou:** que não havia medição de uso nas fontes.
- **Como apareceu:** o revisor procurou números nas conversas.
- **Evidência:** `contexto/slack/geral.md`, 2023-06-06 10:32, Thiago Fonseca: “a maior clínica tem uns 30 mil pacientes”. O próprio HLD já citava as 900 clínicas.
- **Correção:** os números entraram com a data de cada um, e o `Needs Input` ficou só com o que falta.

Lição para as próximas tarefas: antes de escrever `Needs Input`, buscar de novo nas fontes. E, quando der, executar o que se afirma sobre comportamento, porque a leitura de um arquivo só não mostra o que roda antes dele.

## T9: diagramas C4 (2026-12-22)

Os três diagramas estão em `docs/c4/`, um por nível: `docs/c4/horalis-c1.puml`, `docs/c4/horalis-c2.puml` e `docs/c4/horalis-c3.puml`. O HLD ganhou uma frase com os links.

### Como foi feito

1. Pessoas, sistemas externos, containers e componentes vieram do HLD.
2. As setas do C3 vieram de uma nova leitura do código: controllers, middleware, listeners, comandos, job, models e rotas.
3. O C1 foi compilado antes de escrever os outros dois.
4. Depois de cada mudança, os três foram compilados, renderizados em PNG e abertos para leitura.

O gerador de C4 do professor não foi usado. Ele parte de um FDD, que não existe aqui, e também gera o nível 4 e um arquivo de análise, que o desafio não pede. O prompt dele foi lido como referência de formato.

### Prompt

```text
Fiz o merge, pode seguir com a T9
```

O plano dos diagramas já estava aprovado desde o planejamento: containers lógicos no C2 e 11 componentes no C3, com uma nota sobre onde cada um roda.

### Prompt da revisão

```text
Confira cada elemento e CADA relação dos três diagramas contra o código no HEAD [...]. Uma seta
existe se o código mostra a dependência, no sentido desenhado e com o rótulo e a tecnologia certos.
Procure também relações, pessoas, containers, sistemas externos ou componentes que existem hoje
e faltam.
```

### Revisão por subagente sem contexto

O revisor conferiu todas as setas e não encontrou nenhuma invertida, nem nada que deixou de existir. Apontou 4 omissões, 4 imprecisões, 4 dúvidas e 7 pontos de legibilidade. A IA conferiu cada um no código e, quando dependia do framework, no Laravel instalado na imagem da aplicação. As correções não passaram por uma segunda revisão.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | C3 sem a seta dos comandos para o PostgreSQL | Acrescentada |
| 2 | C3 sem a gravação dos jobs que falharam, que o C2 mostra | Acrescentada |
| 3 | O limite de requisições também vale no login do paciente | Rótulo corrigido |
| 4 | Faltava a trava do agendador no Redis | Acrescentada no C2 e no C3 |
| 5 | A nota do C2 dizia que toda versão vinha do compose | Nota reescrita |
| 6 | A fronteira do C3 não dizia a que containers do C2 corresponde | Os três containers entraram no nome |
| 7 | O login do paciente também busca a clínica | Rótulo corrigido |
| 8 | O hash do CPF também recusa cadastro repetido | Rótulo corrigido |
| 9 | No ambiente local, os lembretes só vão para o log | Acrescentado na nota do C2 |
| 10 | O `/health` não aparece no C3 | Mantido fora: é uma rota de texto fixo, sem componente. Está no HLD |
| 11 | O HLD cita o token na API v1 e na Autenticação | Mantido: a rota é da API, e o C3 a mostra no componente que faz o trabalho |
| 12 | As validações do painel consultam o banco sem passar pelos models | Mantido fora: é detalhe da validação do Laravel, e a seta do painel já diz que ele lê dados |
| 13 a 15 | Setas do C3 cruzadas e rótulos ambíguos | O C3 passou a ser lido da esquerda para a direita |
| 16 e 17 | Rótulos do C2 cortados por uma seta ou sobre a borda | Mantidos: continuam legíveis |
| 18 | A nota geral do C2 parecia falar só do S3 | Nota solta |
| 19 | Legenda em inglês | Traduzida |

### Erros da IA

#### Desenhou os models como único caminho até o banco

- **O que afirmou:** no C3, a única seta que chegava ao PostgreSQL saía dos models.
- **Como apareceu:** o revisor comparou o C3 com o C2 e abriu o comando de criptografia.
- **Evidência:** `app/Console/Commands/CriptografarDadosPacientes.php` lê e grava com `DB::table`, sem model. A fila do Laravel também grava direto na tabela `failed_jobs`, definida em `config/queue.php`.
- **Correção:** entraram as duas setas. O primeiro caso importa mais, porque uma consulta fora dos models não recebe o filtro por clínica, assunto do risco 1 do HLD.

#### Deu uma única fonte para informações de vários arquivos

- **O que afirmou:** uma nota no C2 dizia que versões e protocolos vinham do `docker-compose.yml`.
- **Como apareceu:** o revisor procurou cada versão no arquivo.
- **Evidência:** o PHP 8.2 está em `docker/Dockerfile`, o Laravel 10 em `composer.json`, o FastCGI em `docker/nginx/default.conf` e o HTTPS dos canais em `app/Lembretes/Canais/`.
- **Correção:** a nota agora só diz o que é próprio do ambiente do repositório.

## T10: README do processo (2026-12-22)

O `README.md` da raiz deixou de ser o enunciado e passou a contar o processo. Ele saiu deste diário: os quatro prompts e os quatro erros são cópias ou resumos do que está aqui.

### Prompt

```text
fiz o merge da PR, pode seguir para a T10
```

### Prompt da revisão

```text
Confira frase por frase contra o diário, os arquivos da entrega, o git e os PRs do fork. Procure:
afirmação sem fonte, número errado, papel atribuído à ferramenta ou pessoa errada (quem percebeu cada
erro, quem escreveu cada prompt), prompt que não está igual ao do diário, ordem de trabalho errada,
motivo inventado, generalização, algo descrito como feito que não foi.
```

### Revisão por subagente sem contexto

O revisor comparou os blocos de prompt com o diário por script, abriu os commits dos quatro erros, executou os comandos do README e repetiu o teste do `/health`. Trouxe 2 erros, 5 imprecisões, 3 omissões, 2 dúvidas e 5 pontos de texto. A IA conferiu cada um, e todos procediam. As correções não passaram por uma segunda revisão.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | O link do risco 17 levava a outra seção com o mesmo título | Corrigido. O verificador não conhecia a regra do GitHub para títulos repetidos e ganhou dois casos de teste |
| 2 | README e diário divergiam sobre quem confere os apontamentos | Corrigido no diário. Ver abaixo |
| 3 | A saída do plugin apontava para o único arquivo montado à parte | O link vai para a pasta |
| 4 | O prompt do revisor parecia literal, e o diário o resume | Corrigido |
| 5 | Nem toda tarefa de ADR registra a releitura das conversas | Texto reduzido ao que está registrado |
| 6 | O fecho dos erros omitia o problema deduzido na T5 | Acrescentado |
| 7 | O verificador só confere links internos | Corrigido |
| 8 | A auditoria final não aparecia | Acrescentada, como pendente |
| 9 | O diário não tinha a T10 | Esta seção |
| 10 | O terceiro erro não dizia em que ADR aconteceu | Acrescentado |
| 11 | Momento em que a regra de revisão foi escrita | Texto igual ao deste diário |
| 12 | Quem redigiu os pedidos aos revisores | Confirmado: foi a IA. O README já dizia |
| 13 a 17 | Siglas e termo sem explicação, caminho repetido, pasta de execução, expressão inexata | Corrigidos |

### Erros da IA

#### Contou como minha uma conferência que foi dela

- **O que afirmou:** da T1 à T9, este diário dizia, em primeira pessoa, que os apontamentos dos revisores foram conferidos por mim. A abertura define que "eu" é o Washigton.
- **Como apareceu:** o revisor comparou o diário com o README, que dizia que a conferência era da IA.
- **Evidência:** a conferência nas fontes foi feita pela IA na conversa principal, antes de cada entrega. O que eu fiz foi aprovar as escolhas, revisar e fazer o merge.
- **Correção:** as frases agora dizem que a IA conferiu. Uma frase da base de evidências tinha o mesmo problema.

## T11: auditoria final (2026-12-22)

Cinco subagentes, sem o contexto da conversa principal, refizeram o fluxo do avaliador ao mesmo tempo. Cada um recebeu um clone novo e completo do fork, o enunciado e só os critérios da sua parte.

### Prompt

```text
fiz o merge da PR, pode seguir para a T11
```

### Prompts dos auditores

A IA redigiu os pedidos. As regras comuns, em resumo:

```text
Para cada critério da sua parte, um a um, responda atende, não atende ou não dá para verificar, com
evidência: comando e saída resumida, ou arquivo e linha. "Parece bom" não é evidência. [...]
Seja rigoroso e tente reprovar. Mas só chame de "não atende" o que você confirmou abrindo a fonte.
Não invente defeito para mostrar serviço: se está certo, diga que está certo.
```

A lista do avaliador não é divulgada. Por isso, o auditor do conteúdo montou a própria lista antes de ver as ADRs:

```text
Fase A, sem ver a entrega: trabalhe só [no commit do base]. Leia todos os rastros inteiros e percorra o
histórico completo, abrindo os diffs relevantes. Monte e salve [...] a lista. Fase B: só depois de salvar
a lista, abra [as ADRs] e compare. Não ajuste a lista para casar com a entrega; se mudar de ideia sobre
um item, diga.
```

### Primeira rodada

| Auditor | Critérios | Atende | Não atende |
|---|---|---|---|
| 1. Forma das ADRs e restrições | 7 | 7 | 0 |
| 2. Conteúdo das ADRs | 5 | 4 | 1 |
| 3. Índice e README | 8 | 8 | 0 |
| 4. HLD | 3 | 3 | 0 |
| 5. C4 | 3 | 3 | 0 |

A lista do auditor 2 também tem 14 decisões, mas não as mesmas. Ela junta o SMS e a interface de canal, que aqui são a 005 e a 006, e inclui o evento `AgendamentoStatusAlterado`, a única sem ADR. É um caso que eu tinha aprovado como descarte no planejamento. Ele continua descartado, com a explicação ampliada no índice.

A IA conferiu cada apontamento na fonte:

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | Faltava a relação da ADR-011 com a ADR-004 (reprovou o critério das relações) | Corrigido na ADR e no diagrama do índice. Ver abaixo |
| 2 | HLD: o 422 dependeria sempre do cabeçalho `Accept` | Corrigido. Só o de validação depende |
| 3 | HLD: condições do reenvio do lembrete e da lista de espera, e de onde o app tira os ids | Corrigidos |
| 4 | HLD: o app do paciente faltava na tabela de sistemas externos | Acrescentado |
| 5 | C3: comando manual desenhado como agendado | O componente virou "Comandos Artisan", no C3 e no HLD, e as setas dizem "comando manual" |
| 6 | C3: a nota não dizia que um comando manual também usa o Hash do CPF | Corrigido |
| 7 | C3: um limite para três containers | O limite agora diz "uma imagem, três containers" |
| 8 | C2: a nota omitia o Sentry desligado e o HTTP sem TLS do ambiente local | Corrigido |
| 9 | C3: duas setas com o mesmo rótulo, "Envia" | Cada uma diz o canal |
| 10 | C2 e C3: algumas linhas passam sobre rótulos | Mantido. A posição é do PlantUML, e tudo continua legível |
| 11 | ADR-006: o canal único foi trocado em 2023, e a ADR não dizia | Acrescentado, com link para a 014 |
| 12 | ADRs 009, 011 e 012: exemplos de alternativas que nenhuma fonte cita, mesmo marcados `Needs Input` | Exemplos retirados |
| 13 | ADR-011: “que a gente já tem” virou "porque ele já existia" | Ficou só a citação |
| 14 | ADR-012: faltava dizer que o comando de conversão foi adaptado depois da unificação | Acrescentado ao `Needs Input` |
| 15 | ADR-013: o filtro valeria em toda consulta, e em toda rota autenticada | Corrigido. Só com clínica definida, e não na rota de sair |
| 16 | ADR-013: arquivo de código na lista de rastros | Movido para Arquivos |
| 17 | README: a ADR-009 seria a que tem mais perguntas sem resposta | Corrigido. A 014 tem seis, e a 009, cinco |
| 18 | README: link do PR da T10 e o que `cad4e26` remove | Corrigidos |
| 19 | Índice: não apontava para o HLD | Link acrescentado |
| 20 | O plano do microsserviço de agenda não aparece nos descartes | Mantido fora, pelo motivo registrado na T7 |

### Segunda rodada

Um auditor novo repetiu a parte 2, com uma lista feita de novo a partir das fontes. Os 5 critérios atendem, e as 14 decisões da lista dele têm ADR. Outro revisor conferiu todas as correções da primeira rodada. Não achou erro factual, e trouxe 6 imprecisões, 1 dúvida e 6 pontos de texto.

| Nº | Apontamento | Destino |
|---|---|---|
| 1 | O README dizia que nenhuma alternativa inventada foi achada, e a auditoria tinha retirado exemplos sem fonte | Corrigido |
| 2 | HLD: o texto novo sobre os ids sugeria que as fontes explicam parte do caso | Corrigido |
| 3 | HLD: faltava o paciente sem telefone nas tentativas do lembrete | Acrescentado |
| 4 | C3: a nota se contradizia sobre onde os comandos rodam, e o limite dizia "container" | Corrigidos |
| 5 | Base de evidências: ainda tinha os exemplos de alternativas, e faltava `827b1b7` na 012 | Corrigidos |
| 6 | ADR-006: a mudança de 2023 estava na Decisão | Passou para as consequências |
| 7 | README, C2 e este diário: frases ambíguas ou incompletas | Corrigidas |
| 8 | C3: uma seta passa sobre o título do limite | Mantido. A posição é do PlantUML, e o título continua legível |
| 9 | A 014 poderia declarar `amends` também com a 006 | Mantido `depends on`. A 006 decidiu a interface, e o WhatsApp “entrou como mais uma implementação do `CanalLembrete`” (`contexto/slack/geral.md`, 2023-09-12 10:05, Marcos Teixeira) |
| 10 | 008 com 003 e 009 com 004 poderiam ter `relates to` | Mantido. As ADRs já se citam no texto, e o critério pede substituição, emenda e dependência |
| 11 | ADR-010: não explicava a dependência da 009 | Acrescentado |
| 12 | ADR-009: "no mesmo dia" era ambíguo | Corrigido |

As correções desta segunda rodada não passaram por um terceiro revisor.

Durante essa rodada, pedi também as imagens dos três diagramas, que ficaram em `docs/c4/`.

### Erros da IA

#### Deixou uma dependência fora do grafo desde o plano

- **O que afirmou:** a ADR-011, das sessões no Redis, dependia só da migração para a AWS.
- **Como apareceu:** o auditor do conteúdo montou as relações a partir das fontes, sem ver as nossas, e comparou.
- **Evidência:** Rafael escreveu “usa a conexão que já existe” (`contexto/slack/arquitetura.md`, 2021-08-10 11:13, Rafael Lima). O Redis entrou no sistema em `e4cf1d5`, para a fila da ADR-004. A própria ADR-011 dizia que o Redis era o mesmo da fila.
- **Correção:** a relação está nos metadados, no texto e no diagrama. As revisões anteriores partiam da lista de relações do plano, que já vinha sem ela.

#### Generalizou uma regra da API

- **O que afirmou:** no HLD, todo 422 virava redirecionamento sem o cabeçalho `Accept: application/json`.
- **Como apareceu:** o auditor do HLD chamou a API sem o cabeçalho.
- **Evidência:** `app/Http/Controllers/Api/V1/AuthController.php` e `app/Http/Controllers/Api/V1/AgendamentoController.php` devolvem dois desses 422 direto em JSON.
- **Correção:** o HLD separa os casos.

## Depois da auditoria: enunciado no próprio repositório (2026-12-23)

O README levava ao enunciado no repositório de origem. Pedi uma cópia local:

```text
O README está apontando para o enunciado no repositório de origem, mas prefiro que o enunciado seja
copiado para um arquivo DESAFIO.md e o README.md apenas faça referência a esse arquivo sem depender
do repositório original
```

O arquivo [DESAFIO.md](DESAFIO.md) é o `README.md` de `683762f`, sem alterações. Ele fica nesta pasta, e não na raiz, porque o desafio só aceita mudanças em `docs/adrs/`, `docs/HLD.md`, `docs/c4/` e `README.md`.
