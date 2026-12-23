# ADR-005: Lembretes por SMS via Twilio

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Helena Duarte, Rafael Lima, Juliana Prado, Marcos Teixeira
- **Relações:** amended by [ADR-014](ADR-014-whatsapp-como-canal-principal.md); depends on [ADR-006](ADR-006-interface-canal-lembrete.md)

## Contexto

Os lembretes de consulta saíam só por e-mail. Helena, a CEO, ouviu seis clínicas numa semana, “e todas falam a mesma coisa: paciente não lê e-mail” (`contexto/slack/arquitetura.md`, 2020-03-10 10:02, Helena Duarte). Uma clínica, a Odonto Vila Mariana, mediu as faltas dos pacientes: “faltas subiram pra 22% em fevereiro” (`contexto/slack/arquitetura.md`, 2020-03-10 10:03, Helena Duarte).

As clínicas pediam SMS, e muitas também WhatsApp.

## Opções consideradas

- **SMS pelo Twilio**, a opção escolhida (`contexto/slack/arquitetura.md`, 2020-03-10 10:18, Rafael Lima).
- **Continuar só no e-mail, melhorando o texto e o horário.** Marcos sugeriu enviar 24 horas antes e de novo 2 horas antes. Descartada: “acho que não resolve. o paciente não abre o e-mail, não é questão de horário” (`contexto/slack/arquitetura.md`, 2020-03-10 10:14, Helena Duarte).
- **WhatsApp.** Ficou para depois: “whatsapp oficial hoje é bem burocrático. sms dá pra fazer rápido” (`contexto/slack/arquitetura.md`, 2020-03-10 10:10, Juliana Prado).
- **Outros provedores de SMS:** Needs Input. O Twilio é o único citado (`contexto/slack/arquitetura.md`, 2020-03-10 10:18, Rafael Lima).

## Decisão

Enviar os lembretes por SMS, porque “ficar só no e-mail não resolve as faltas” (`contexto/slack/arquitetura.md`, 2020-03-10 10:15, Rafael Lima).

O envio fica com um provedor externo: “não vou inventar nada”. O escolhido é o Twilio, pela “API simples e tem número brasileiro” (`contexto/slack/arquitetura.md`, 2020-03-10 10:18, Rafael Lima). A aplicação chama a API dele por HTTP. O SMS entra como uma implementação da interface definida na [ADR-006](ADR-006-interface-canal-lembrete.md) (`8aad430`).

## Consequências

### Positivas

- O canal novo entrou rápido, como previsto. Seis dias depois da conversa, o SMS estava “em produção nas 3 parceiras primeiro” (`contexto/slack/arquitetura.md`, 2020-03-16 11:45, Marcos Teixeira). São as três clínicas que usavam o sistema desde o MVP (`contexto/slack/arquitetura.md`, 2019-07-01 09:00, Rafael Lima).

### Negativas

- Cada lembrete passou a ter custo. Três anos depois, a avaliação foi que o SMS “é caro por mensagem e paciente lê muito menos que whatsapp” (`contexto/slack/geral.md`, 2023-09-12 10:18, Rafael Lima).
- O envio depende da disponibilidade do provedor. Em março de 2024, o Twilio ficou instável, “estourando timeout direto”, e houve jobs presos e lembretes repetidos (`contexto/slack/arquitetura.md`, 2024-03-12 09:50, Thiago Fonseca). A repetição foi atribuída aos limites de tempo da fila, tratados na [ADR-004](ADR-004-fila-no-redis-com-worker-dedicado.md).
- O envio depende do telefone cadastrado. Paciente sem telefone não recebe o SMS (`8aad430`), e números sem DDD precisaram de uma correção seis meses depois (`13eb367`).

## Needs Input

- Outros provedores de SMS foram comparados com o Twilio?
- Quanto o SMS reduziu as faltas em relação ao e-mail? Nenhuma fonte mede esse efeito. Os 18% de faltas com SMS citados em 2023 (`contexto/slack/geral.md`, 2023-09-12 10:18, Rafael Lima) são das 40 clínicas do piloto do WhatsApp (`contexto/slack/geral.md`, 2023-09-12 10:02, Rafael Lima), e os 22% de 2020 são de uma clínica só. Não dá para comparar os dois.
- Qual era o custo por mensagem? Helena perguntou no dia seguinte à decisão, e a resposta foi “uns centavos, te mando a planilha” (`contexto/slack/arquitetura.md`, 2020-03-11 14:15, Marcos Teixeira). A planilha não está no material.
- Como o SMS foi ligado primeiro só nas três clínicas parceiras, se o canal era um só para todas, definido na configuração (`config/lembretes.php`)?

## Evidências

### Commits

- `8aad430` (2020-03-12): envio de SMS pela API do Twilio
- `ecca671` (2020-03-16): SMS passa a ser o canal padrão
- `13eb367` (2020-09-09): correção para telefone sem DDD

### Arquivos

- `app/Lembretes/Canais/SmsTwilio.php`: envio pelo Twilio
- `app/Lembretes/Telefone.php`: formatação do número
- `config/lembretes.php`: canal e credenciais

### Rastros

- `contexto/slack/arquitetura.md` (2020-03-10 10:06, Helena Duarte): “SMS. e muitas pedem WhatsApp, mas sei que isso é mais complicado”
- `contexto/slack/arquitetura.md` (2020-03-10 10:12, Marcos Teixeira): “não dá pra continuar só no e-mail e melhorar o texto/horário?”
- `contexto/slack/arquitetura.md` (2020-03-10 10:15, Rafael Lima): “ficar só no e-mail não resolve as faltas. vamos de SMS”
- `contexto/slack/arquitetura.md` (2020-03-10 10:18, Rafael Lima): “provedor externo, não vou inventar nada. olhei o Twilio, API simples e tem número brasileiro”
- `contexto/slack/arquitetura.md` (2020-03-11 14:12, Helena Duarte): “quanto custa cada sms mesmo?”
- `contexto/slack/arquitetura.md` (2024-03-12 09:50, Thiago Fonseca): “o provedor de SMS ficou instável”
- `contexto/slack/geral.md` (2023-09-12 10:18, Rafael Lima): avaliação do SMS depois de três anos
