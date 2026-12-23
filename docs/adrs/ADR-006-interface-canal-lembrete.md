# ADR-006: Interface `CanalLembrete` entre o job e os canais de envio

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Helena Duarte, Rafael Lima, Juliana Prado
- **Relações:** relates to [ADR-004](ADR-004-fila-no-redis-com-worker-dedicado.md)

## Contexto

O envio de cada lembrete é uma tarefa, um job, que o worker executa. Esse job, criado um mês antes, montava e mandava o e-mail ele mesmo (`2fb26b9`). O time acabava de decidir que os lembretes sairiam por SMS, e Helena, a CEO, avisou que haveria outro canal: “um dia vai ter WhatsApp, deixa preparado” (`contexto/slack/arquitetura.md`, 2020-03-10 10:22, Helena Duarte).

Faltava definir como o job falaria com canais diferentes.

## Opções consideradas

- **Uma interface comum, com uma implementação por canal**, a opção escolhida (`contexto/slack/arquitetura.md`, 2020-03-10 10:24, Rafael Lima).
- **O job chamar o Twilio diretamente.** Descartada por causa do WhatsApp previsto: “então o job não chama o Twilio direto” (`contexto/slack/arquitetura.md`, 2020-03-10 10:24, Rafael Lima).
- **Cada clínica escolher o seu canal**, uma questão ligada à interface: quem define a implementação em uso. Juliana perguntou se ficaria nas configurações da clínica. Não entrou: “por enquanto simples: um canal pra todo mundo, configurado no .env” (`contexto/slack/arquitetura.md`, 2020-03-10 10:27, Rafael Lima).

## Decisão

Criar a interface `CanalLembrete`, com um método de envio que recebe o paciente e a mensagem pronta. O job monta o texto e chama a interface, sem saber por qual canal ele sai (`850b301`).

O e-mail “vira só uma implementação dela”, o SMS é outra, e “quando vier whatsapp é só mais uma” (`contexto/slack/arquitetura.md`, 2020-03-10 10:24, Rafael Lima). O canal em uso seria um só para todas as clínicas, definido na configuração (`8aad430`).

## Consequências

### Positivas

- O WhatsApp entrou em 2023 sem alterar o job: `174d1ba` e `16d93d2` não tocam em `app/Jobs/EnviarLembreteAgendamento.php`. Marcos escreveu “quase não mexemos no job” (`contexto/slack/geral.md`, 2023-09-12 10:05, Marcos Teixeira), mas os commits não mostram mudança nele. Na avaliação de Juliana, “a interface de 2020 se pagou” (`contexto/slack/geral.md`, 2023-09-12 10:06, Juliana Prado).
- Outros canais entraram e saíram do mesmo jeito. O canal que só grava em log, para desenvolvimento, é mais uma implementação (`8e6ba6a`), e o e-mail, que deixou de ser o canal padrão em `ecca671` e de ser selecionável em `16d93d2`, saiu com a remoção do arquivo dele (`5b4aca3`).

### Negativas

- As clínicas não podiam escolher o canal, um limite aceito na própria conversa (`contexto/slack/arquitetura.md`, 2020-03-10 10:27, Rafael Lima). Em 2023, com a [ADR-014](ADR-014-whatsapp-como-canal-principal.md), o canal único da configuração deu lugar a uma sequência de dois canais, também igual para todas as clínicas (`16d93d2`).
- A primeira versão da interface não informava se o canal podia atender o paciente. Sem e-mail ou telefone cadastrado, o canal não enviava nada, e o job marcava o lembrete como enviado mesmo assim (`850b301`, `8aad430`). O método `aceita`, que responde a essa pergunta, só veio com o WhatsApp, e todas as implementações tiveram de mudar (`16d93d2`).
- Todos os canais recebem o mesmo texto simples. O modelo de e-mail em HTML foi removido quando a interface entrou (`850b301`).
- Desvantagens discutidas na época, além do canal único: Needs Input. Os dois itens anteriores vêm do código, e não de uma conversa.

## Needs Input

- Além do canal único para todas as clínicas, alguma desvantagem da interface foi discutida em 2020?

## Evidências

### Commits

- `2fb26b9` (2020-02-13): job que enviava o e-mail diretamente
- `850b301` (2020-03-10): interface e e-mail como primeira implementação
- `8aad430` (2020-03-12): SMS como segunda implementação e escolha do canal pela configuração
- `ecca671` (2020-03-16): SMS no lugar do e-mail como canal padrão
- `8e6ba6a` (2020-07-08): canal de log para desenvolvimento
- `174d1ba` (2023-09-05): WhatsApp como mais uma implementação
- `16d93d2` (2023-09-12): método `aceita` na interface e encadeamento de canais
- `5b4aca3` (2023-12-05): remoção do canal de e-mail

### Arquivos

- `app/Lembretes/CanalLembrete.php`: a interface
- `app/Jobs/EnviarLembreteAgendamento.php`: job que usa a interface
- `app/Providers/AppServiceProvider.php`: ligação entre a interface e o canal em uso
- `app/Lembretes/Canais/EmailCanal.php` (removido em `5b4aca3`): primeira implementação
- `resources/views/emails/lembrete.blade.php` (removido em `850b301`): modelo de e-mail anterior

### Rastros

- `contexto/slack/arquitetura.md` (2020-03-10 10:22, Helena Duarte): “e um dia vai ter WhatsApp, deixa preparado”
- `contexto/slack/arquitetura.md` (2020-03-10 10:24, Rafael Lima): “cria uma interface `CanalLembrete` com `enviar($paciente, $mensagem)`, e o e-mail vira só uma implementação dela”
- `contexto/slack/arquitetura.md` (2020-03-10 10:25, Juliana Prado): “e quem escolhe o canal? a clínica nas configurações?”
- `contexto/slack/arquitetura.md` (2020-03-10 10:27, Rafael Lima): “por enquanto simples: um canal pra todo mundo, configurado no .env”
- `contexto/slack/geral.md` (2023-09-12 10:05, Marcos Teixeira): “entrou como mais uma implementação do `CanalLembrete`, com uma cadeia que tenta o whatsapp e cai pro sms. quase não mexemos no job”
