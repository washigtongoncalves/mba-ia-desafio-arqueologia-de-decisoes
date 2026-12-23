# ADR-014: WhatsApp como canal principal, com SMS de fallback

- **Status:** Accepted
- **Data:** 2023-09-12
- **Decisores:** Rafael Lima, Juliana Prado
- **Relações:** amends [ADR-005](ADR-005-lembretes-por-sms-via-twilio.md); depends on [ADR-006](ADR-006-interface-canal-lembrete.md)

## Contexto

Desde 2020, os lembretes de consulta saíam por SMS ([ADR-005](ADR-005-lembretes-por-sms-via-twilio.md)). As clínicas já pediam WhatsApp naquela época, e o time adiou porque o “whatsapp oficial hoje é bem burocrático” (`contexto/slack/arquitetura.md`, 2020-03-10 10:10, Juliana Prado).

Em julho e agosto de 2023, um piloto com 40 clínicas testou o canal: “faltas caíram de 18% pra 11%” (`contexto/slack/geral.md`, 2023-09-12 10:02, Rafael Lima).

A data desta ADR é a do anúncio, que é também a do commit que muda o canal principal (`16d93d2`). A decisão pode ser anterior, e nenhuma fonte diz quando ela foi tomada.

## Opções consideradas

- **WhatsApp como canal principal, direto na Cloud API, a API do WhatsApp oferecida pela Meta, com o SMS de reserva**, a opção escolhida (`contexto/slack/geral.md`, 2023-09-12 10:00, Rafael Lima).
- **Ficar só no SMS.** Descartada pela taxa de faltas e pelo custo: “o SMS é o 18% do piloto. é caro por mensagem e paciente lê muito menos que whatsapp” (`contexto/slack/geral.md`, 2023-09-12 10:18, Rafael Lima).
- **WhatsApp por um BSP** (Business Solution Provider), uma empresa que intermedeia o acesso ao WhatsApp. O time olhou dois. Descartada: “cobram por mensagem em cima do que a meta já cobra, e seria mais um intermediário guardando dado de paciente” (`contexto/slack/geral.md`, 2023-09-12 10:24, Juliana Prado). Quais foram: Needs Input.

## Decisão

Enviar os lembretes por WhatsApp em todas as clínicas e manter o SMS como reserva, o fallback: “a partir de hoje o WhatsApp é o canal principal dos lembretes em todas as clínicas. SMS fica de fallback” (`contexto/slack/geral.md`, 2023-09-12 10:00, Rafael Lima).

O WhatsApp só vai para o paciente que aceitou: “sem aceite, ou se a mensagem falhar, sai SMS como antes” (`contexto/slack/geral.md`, 2023-09-12 10:01, Rafael Lima). A aplicação chama a Cloud API da Meta sem intermediário (`174d1ba`).

Esta decisão emenda a ADR-005: o SMS pelo Twilio continua em uso, mas deixa de ser o canal principal.

## Consequências

### Positivas

- O canal entrou como mais uma implementação da interface da [ADR-006](ADR-006-interface-canal-lembrete.md), sem mudança no job que envia cada lembrete (`174d1ba`, `16d93d2`).
- A integração “ficou simples: template aprovado no gerenciador da Meta e uma chamada HTTP por lembrete” (`contexto/slack/geral.md`, 2023-09-12 10:25, Rafael Lima).
- Quando a chamada à API do WhatsApp falha, o SMS é tentado em seguida (`16d93d2`).

### Negativas

- O envio depende do aceite de cada paciente. O campo nasceu desmarcado para quem já estava cadastrado, e a tela só permite marcá-lo ao cadastrar um paciente novo (`e1dc55f`). Beatriz disse que “no app entra na próxima versão” (`contexto/slack/geral.md`, 2023-09-12 10:09, Beatriz Nogueira), e a API do repositório não recebe esse campo (`routes/api.php`).
- A interface dos canais ganhou o método `aceita`, e as implementações que já existiam tiveram de mudar (`16d93d2`).
- O texto depende de um modelo de mensagem aprovado pela Meta (`contexto/slack/geral.md`, 2023-09-12 10:25, Rafael Lima).
- O sistema passou a ter dois provedores de mensagem para configurar e manter, a Meta e o Twilio (`16d93d2`).
- Desvantagens discutidas na época: Needs Input. As anteriores vêm do código e da descrição da integração.

## Divergências entre fontes

- **Piloto e código.** O piloto é de julho e agosto de 2023, e o primeiro commit do canal, `174d1ba`, é de 2023-09-05. O repositório não mostra o que rodou no piloto.
- **Hora da mudança.** O anúncio é das 10:00 de 2023-09-12, e o commit que muda o canal principal, `16d93d2`, é das 16:00 do mesmo dia. A data não muda.

## Needs Input

- Como o piloto rodou em 40 clínicas antes de o canal existir no repositório?
- Quais BSPs foram avaliados?
- Quando a decisão foi tomada, e quem mais participou?
- Os 18% de faltas são de antes do piloto ou de um grupo que continuou no SMS?
- As faltas caíram também depois da adoção em todas as clínicas? Os números são só do piloto.
- Que desvantagens foram discutidas?

## Evidências

### Commits

- `174d1ba` (2023-09-05): canal de WhatsApp pela Cloud API
- `e1dc55f` (2023-09-06): aceite do paciente no cadastro
- `16d93d2` (2023-09-12): WhatsApp primeiro e SMS em seguida
- `0e38e8f` (2023-09-19): testes da troca de canal

### Arquivos

- `app/Lembretes/Canais/WhatsAppCloud.php`: envio pela Cloud API
- `app/Lembretes/CanalComFallback.php`: tentativa do canal seguinte
- `app/Lembretes/FabricaDeCanais.php`: montagem da lista de canais
- `config/lembretes.php`: ordem dos canais
- `database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`: campo de aceite

### Rastros

- `contexto/slack/geral.md` (2023-09-12 10:00, Rafael Lima): “a partir de hoje o WhatsApp é o canal principal dos lembretes em todas as clínicas. SMS fica de fallback”
- `contexto/slack/geral.md` (2023-09-12 10:01, Rafael Lima): “o whatsapp só vai pra paciente com `aceita_whatsapp` marcado”
- `contexto/slack/geral.md` (2023-09-12 10:02, Rafael Lima): “números do piloto (40 clínicas, julho e agosto): faltas caíram de 18% pra 11%”
- `contexto/slack/geral.md` (2023-09-12 10:09, Beatriz Nogueira): “o aceite fica no cadastro do paciente no painel. no app entra na próxima versão”
- `contexto/slack/geral.md` (2023-09-12 10:18, Rafael Lima): “o SMS é o 18% do piloto. é caro por mensagem e paciente lê muito menos que whatsapp”
- `contexto/slack/geral.md` (2023-09-12 10:24, Juliana Prado): “olhamos dois BSPs”
- `contexto/slack/arquitetura.md` (2020-03-10 10:06, Helena Duarte): “SMS. e muitas pedem WhatsApp, mas sei que isso é mais complicado”
