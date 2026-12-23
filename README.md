# Arqueologia de decisões da Horalis

A Horalis é um sistema de agendamento para clínicas, no ar desde 2019. As decisões de arquitetura que a moldaram nunca foram registradas. Este repositório as reconstrói a partir do código, do histórico do git e dos rastros que sobraram: atas, um e-mail, conversas do Slack, um documento de arquitetura e um postmortem. Também descreve como o sistema é hoje.

É a minha entrega de um desafio do MBA em Engenharia de Software com IA da FullCycle. O [enunciado original](https://github.com/devfullcycle/mba-ia-desafio-arqueologia-de-decisoes/blob/683762ff17c93179b597bb06c703a80d82d82d06/README.md) está no repositório base.

A entrega tem três partes:

- **ADRs** (Architecture Decision Records): um registro por decisão, com o contexto, as opções, o motivo e as consequências;
- **HLD** (High-Level Design): a descrição da arquitetura atual;
- **diagramas C4:** a mesma arquitetura desenhada em três níveis, do contexto aos componentes.

A regra do trabalho foi não inventar: o que as fontes não respondem está marcado como `Needs Input`.

## Onde está cada parte

Esta é a ordem de leitura que sugiro:

| Ordem | O que ler | O que tem |
|---|---|---|
| 1 | [Índice das ADRs](docs/adrs/README.md) | Linha do tempo das 14 decisões, as relações entre elas e os 15 candidatos que ficaram sem ADR, com o motivo |
| 2 | [ADRs](docs/adrs/) | Uma decisão por arquivo, com contexto, alternativas, consequências e evidências |
| 3 | [HLD](docs/HLD.md) | O sistema como está hoje: containers, fluxos, dados, interfaces e 20 riscos |
| 4 | Diagramas C4: [contexto](docs/c4/horalis-c1.puml), [containers](docs/c4/horalis-c2.puml) e [componentes](docs/c4/horalis-c3.puml) | O mesmo sistema do HLD, em três níveis |
| 5 | [Processo](docs/adrs/processo/) | Como cheguei aqui: [diário](docs/adrs/processo/diario.md), [base de evidências](docs/adrs/processo/evidencias.md) e [saída do plugin de ADRs](docs/adrs/processo/mapeamento/), sem correções |

Com pouco tempo, leia o índice e três ADRs. A [003](docs/adrs/ADR-003-um-schema-por-clinica.md) e a [013](docs/adrs/ADR-013-schema-unico-com-tenant-id.md) contam a maior mudança de rumo do sistema. A [009](docs/adrs/ADR-009-migracao-da-vps-para-a-aws.md) mostra como tratei o que as fontes não respondem: faltam o motivo, as alternativas e quem decidiu.

O GitHub mostra os arquivos PlantUML como texto. As imagens estão ao lado deles: [contexto](docs/c4/horalis-c1.png), [containers](docs/c4/horalis-c2.png) e [componentes](docs/c4/horalis-c3.png). Se um diagrama mudar, este comando, executado na raiz do repositório, gera as três de novo com Docker:

```bash
docker run --rm -u $(id -u):$(id -g) -v "$PWD/docs/c4:/c4" \
  plantuml/plantuml:1.2026.10 -tpng "/c4/*.puml"
```

## Ferramentas de IA

| Ferramenta | Papel |
|---|---|
| Claude Code | Ferramenta principal. Leu as fontes, escreveu os textos, os diagramas e o script de conferência, e verificou os apontamentos dos revisores |
| Skill `grill-with-docs` | Me entrevistou no planejamento, até não sobrar decisão em aberto |
| Plugin `adrs-management`, do professor | Segunda opinião sobre quais decisões mereciam ADR, com os comandos `/adr-map` e `/adr-identify` |
| Subagentes do Claude Code sem o contexto da conversa | Revisaram cada tarefa contra as fontes e fizeram a auditoria final, sem saber as conclusões de quem escreveu |
| Skill `/pr` | Modelo do texto dos pull requests |

O gerador de C4 do professor não foi usado. Ele parte de um documento de projeto de funcionalidade (FDD), que este repositório não tem.

A IA escreveu, e eu conduzi. Aprovei o plano, a lista de decisões, os descartes e os riscos. Também fiz o merge de cada parte.

## Como organizei o trabalho

O planejamento virou uma [issue principal](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/issues/1) e 11 tarefas, cada uma com os próprios critérios de aceite. Cada tarefa que produz arquivos tem uma branch e um pull request.

| Etapa | Fontes investigadas | O que saiu |
|---|---|---|
| Planejamento | Enunciado, rastros e histórico do git | Lista de decisões candidatas e plano |
| [1. Evidências](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/13) | Todos os rastros de novo e o diff de cada commit citado | Base de evidências e script de conferência |
| [2. Segunda opinião](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/14) | Um clone sem a lista aprovada, analisado pelo plugin | 24 sugestões comparadas com a lista. As 14 ADRs ficaram, e os descartes foram de 11 para 15 |
| 3 a 6. ADRs, em ordem de data: [2019](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/15), [2020](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/16), [2021](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/17), [2022 e 2023](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/18) | Base de evidências, com os diffs dos commits abertos outra vez | As 14 ADRs |
| [7. Índice](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/19) | ADRs prontas e commits dos descartados | Linha do tempo, relações e descartes |
| [8. HLD](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/20) | Código atual, lido de novo | Retrato do sistema de hoje e riscos |
| [9. C4](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/21) | HLD e código atual | Três diagramas |
| [10. README](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/pull/22) | Diário | Este arquivo |
| [11. Auditoria final](https://github.com/washigtongoncalves/mba-ia-desafio-arqueologia-de-decisoes/issues/12) | Toda a entrega, num clone novo | Cinco subagentes conferiram os 26 critérios do enunciado, um a um. Um foi reprovado e corrigido: faltava a relação entre a ADR-011 e a ADR-004 |

As tarefas 1 a 10 seguiram o mesmo ciclo:

1. A IA escreve a partir das fontes.
2. O script confere o que dá para conferir por máquina: hashes, caminhos, datas, links, citações literais e formato.
3. Um subagente sem contexto revisa o resultado contra as fontes.
4. A IA verifica cada apontamento na fonte antes de aceitar, e o destino de cada um vai para o diário.
5. Eu reviso e faço o merge.

## Prompts

Estes são quatro dos que usei. Os outros estão no [diário](docs/adrs/processo/diario.md).

**Abertura.** Escrevi este para pedir o plano antes de qualquer arquivo:

```text
/grill-with-docs o repositório atual faz parte de um desafio do MBA em Engenharia de Software
com IA da FullCycle e preciso planejar, tarefa a tarefa, as entregas para cumprir rigorosamente
os requisitos do desafio. O enunciando do desafio está em @README.md .
```

**A pergunta sobre a origem.** Escrevi quando a IA apresentou a primeira lista de decisões. Ela revelou o primeiro erro da seção seguinte:

```text
Baseado em quais informações você decidiu essas ADRs?
```

**A regra de revisão.** Escrevi para completar o plano, e ela vale para todas as tarefas:

```text
Um detalhe que preciso adicionar na validação das tarefas: sempre revisar o que foi construido
usando um subagente sem o contexto da conversa principal
```

**O pedido ao revisor das ADRs.** A IA o redigiu para cumprir essa regra. Este é um trecho da versão usada nas primeiras ADRs, resumida no diário. As tarefas seguintes acrescentaram o que procurar, como fala endurecida ou suavizada:

```text
Você é o revisor independente de uma entrega. [...]
3. Confira frase por frase de cada ADR contra as fontes. Abra os diffs. Procure: motivo, alternativa ou
consequência inventada ou atribuída à fonte errada; inferência apresentada como fato; citação fora de
contexto; lacuna que deveria ser Needs Input; Needs Input onde a fonte responde; opinião ou decisão nova;
duas decisões numa ADR.
```

## Onde a IA errou

O [diário](docs/adrs/processo/diario.md) registra os erros percebidos em cada tarefa. Aqui estão quatro.

### Disse que toda decisão tinha um commit que a provava

- **O que afirmou:** cada decisão da primeira lista tinha um commit como prova.
- **Como apareceu:** perguntei em que informações a lista se baseava. Ao refazer o caminho, a IA viu que faltava a prova da ida para a AWS.
- **Evidência:** `69b2887` só configura proxy e log, e `cad4e26` só remove os scripts e as instruções de deploy do servidor antigo. Nenhum cita a AWS. Quem conta a migração é uma mensagem em `contexto/slack/arquitetura.md`, de 2021-06-07.
- **Correção:** na [ADR-009](docs/adrs/ADR-009-migracao-da-vps-para-a-aws.md), os commits aparecem só como indício, e o motivo e as alternativas ficaram como `Needs Input`.

### Tratou como atual uma configuração já desfeita

- **O que afirmou:** a aplicação confia no balanceador, porque `69b2887` configurou isso.
- **Como apareceu:** o subagente revisor comparou o commit com o código atual. Na tarefa seguinte, o plugin cometeu o mesmo engano, e já sabíamos onde olhar.
- **Evidência:** `40d1dc9`, um upgrade do Laravel, removeu essa configuração de `app/Http/Middleware/TrustProxies.php`.
- **Correção:** a base de evidências diz o que o commit fez e quando foi desfeito. O efeito disso hoje virou o risco 6 do [HLD](docs/HLD.md#isolamento-e-acesso).

### Cortou a ressalva de uma fala

- **O que afirmou:** no rascunho da ADR-009, a encarregada de dados aprovava a criptografia de disco, sem ressalva.
- **Como apareceu:** o subagente revisor leu o item inteiro do e-mail.
- **Evidência:** a frase completa é “Isso é bom e deve continuar, mas protege contra outro tipo de risco (alguém levar o disco ou um backup)” (`contexto/emails/2022-05-03-dpo-criptografia.md`). O título do item diz que essa criptografia não basta.
- **Correção:** a [ADR-009](docs/adrs/ADR-009-migracao-da-vps-para-a-aws.md) traz a ressalva. Era a terceira tarefa seguida com uma fala mais firme do que a original. Desde então, cada citação é relida na mensagem inteira antes da revisão.

### Leu uma rota e concluiu o comportamento errado

- **O que afirmou:** o `/health` responde ok mesmo com o Redis fora do ar, porque a rota devolve um texto fixo.
- **Como apareceu:** o subagente revisor executou a rota sem Redis.
- **Evidência:** a resposta foi 500. A rota está num grupo que abre a sessão no Redis antes de chegar nela (`app/Providers/RouteServiceProvider.php` e `app/Http/Kernel.php`). A IA repetiu o teste, com o mesmo resultado.
- **Correção:** o risco 17 do [HLD](docs/HLD.md#operação-1) separa o que acontece sem o banco e sem o Redis.

Nas 14 ADRs, os revisores não acharam motivo inventado. A auditoria final tirou de três delas exemplos de alternativas que nenhuma fonte cita, embora estivessem marcados como `Needs Input`. Os outros erros foram mais sutis: uma ressalva perdida, uma estimativa contada como resultado, um problema deduzido de um commit, algo antigo descrito como atual, uma dependência esquecida. Quase todos apareceram quando outro leitor abriu a fonte de novo.

## Como conferir

O script abaixo roda na raiz do repositório e precisa de Python 3, Git e Docker. Ele verifica hashes, caminhos, datas, citações, links internos, a compilação dos diagramas e as restrições do desafio:

```bash
docs/adrs/processo/verificar.sh --final
```

Ele não julga se um texto está certo. Para isso, cada ADR lista os commits, arquivos e rastros que a sustentam.
