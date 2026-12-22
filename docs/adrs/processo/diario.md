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

O revisor considerou atendidos os seis critérios que avaliou, com furos no script, e trouxe 13 apontamentos e 4 dúvidas. Conferi cada um nas fontes antes de aceitar. Todos os 13 procediam.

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
