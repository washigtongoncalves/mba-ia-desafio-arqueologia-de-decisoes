# ADR-012: Criptografia de campo e hash do CPF

- **Status:** Accepted
- **Data:** 2022-05-04
- **Decisores:** Rafael Lima, por orientação de Paula Mendes, encarregada de dados (DPO) externa
- **Relações:** nenhuma

## Contexto

Em maio de 2022, o time avaliava juntar os dados de todas as clínicas, que ficavam separados em schemas do banco ([ADR-003](ADR-003-um-schema-por-clinica.md)). Rafael, o CTO, e Helena, a CEO, consultaram Paula Mendes, encarregada de dados (DPO) e consultora externa, que respondeu por e-mail. Para a LGPD, juntar os dados “não é proibido, mas muda o nível de proteção que hoje vem "de graça" pela separação” (`contexto/emails/2022-05-03-dpo-criptografia.md`).

O pedido dela partia dessa hipótese: “Se os dados forem unificados, o conteúdo das notas clínicas (dado de saúde, portanto sensível) e o CPF dos pacientes devem ser gravados já criptografados pela aplicação, campo a campo.” (`contexto/emails/2022-05-03-dpo-criptografia.md`)

O CPF dos pacientes era gravado em texto claro (`f29ed12`). O campo de notas clínicas existia no banco desde 2019 (`fb963ec`), e a tela só passou a preenchê-lo no mesmo commit que o criptografou (`1be1d22`).

## Opções consideradas

- **Criptografar CPF e notas clínicas campo a campo, na aplicação, com um hash do CPF para a busca**, a opção escolhida (`contexto/emails/2022-05-03-dpo-criptografia.md`).
- **Ficar só com a criptografia de disco do banco.** Já estava ativa, e a DPO a considerou insuficiente. Essa criptografia protege de quem leva o disco ou um backup, e não “contra acesso pela aplicação nem contra consultas” (`contexto/emails/2022-05-03-dpo-criptografia.md`).
- **Criptografar junto com a unificação ou depois dela.** A DPO não recomendou: “Não recomendo fazer as duas coisas ao mesmo tempo nem "criptografar depois".” (`contexto/emails/2022-05-03-dpo-criptografia.md`)
- **Outras formas de criptografar campos:** Needs Input. Nenhuma aparece nas fontes (`contexto/emails/2022-05-03-dpo-criptografia.md`).

## Decisão

Seguir a orientação da DPO: “Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação, com o hash para a busca por CPF do jeito que você descreveu.” (`contexto/emails/2022-05-03-dpo-criptografia.md`, resposta de Rafael em 2022-05-04)

- Os dois campos usam o cast `encrypted` do Laravel, que criptografa ao gravar e abre ao ler (`1be1d22`).
- Ao lado do CPF fica um hash calculado com uma chave secreta própria (HMAC-SHA256). O mesmo CPF dá sempre o mesmo valor, e a busca compara esse valor (`98ff77d`).

## Consequências

### Positivas

- Quem olha a tabela direto no banco “vê apenas um texto embaralhado, e só a aplicação, com a chave, consegue ler” (`contexto/emails/2022-05-03-dpo-criptografia.md`).
- Os casts e o hash entraram em produção em 2022-05-17, parte da condição que o time pôs para unificar os dados (`contexto/atas/2022-05-20-reuniao-tenancy.md`).

### Negativas

- Gravado assim, “o CPF criptografado não pode ser pesquisado diretamente” (`contexto/emails/2022-05-03-dpo-criptografia.md`). A busca precisa da coluna de hash e só encontra o CPF completo (`98ff77d`).
- A aplicação passou a depender de mais uma chave secreta, guardada fora do banco (`98ff77d`).
- Os dados já gravados precisaram de um comando de conversão (`1896d92`).

## Divergências entre fontes

- **A busca por CPF.** O e-mail da DPO diz: “Sei que a recepção busca paciente por CPF o tempo todo.” (`contexto/emails/2022-05-03-dpo-criptografia.md`) No código, o painel só tinha busca por nome (`81630eb`), e a busca por CPF aparece pela primeira vez junto com o hash (`98ff77d`). Nenhuma fonte explica a diferença. A decisão é a mesma nos dois casos.

## Needs Input

- Outras formas de criptografar os campos foram comparadas com o recurso do Laravel?
- A conversão dos dados existentes terminou em todas as clínicas? Em 2022-05-20 faltava confirmar, com prazo em 2022-05-27 (`contexto/atas/2022-05-20-reuniao-tenancy.md`). Nenhuma fonte registra a confirmação. Em 2022-06-28, o comando de conversão foi adaptado às tabelas unificadas (`827b1b7`), e ele continua no código (`app/Console/Commands/CriptografarDadosPacientes.php`). Isso não mostra se ainda havia dados a converter.

## Evidências

### Commits

- `f29ed12` (2019-04-16): cadastro de pacientes, com CPF em texto claro
- `fb963ec` (2019-04-18): coluna de notas clínicas
- `81630eb` (2020-04-15): busca de pacientes por nome
- `1be1d22` (2022-05-10): criptografia de CPF e notas clínicas
- `98ff77d` (2022-05-12): hash e busca por CPF
- `1896d92` (2022-05-17): comando que converte os dados existentes
- `0b019de` (2022-05-24): testes da criptografia e do hash
- `827b1b7` (2022-06-28): comando de conversão adaptado às tabelas unificadas

### Arquivos

- `app/Models/Paciente.php`: criptografia do CPF e cálculo do hash ao salvar
- `app/Models/Agendamento.php`: criptografia das notas clínicas
- `app/Criptografia/HashCpf.php`: cálculo do hash
- `app/Console/Commands/CriptografarDadosPacientes.php`: conversão dos dados existentes
- `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`: coluna do hash

### Rastros

- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03, Paula Mendes): “Notas clínicas e CPF precisam de criptografia em nível de campo.”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-03, Paula Mendes): “A criptografia em repouso do banco gerenciado não basta.”
- `contexto/emails/2022-05-03-dpo-criptografia.md` (2022-05-04, Rafael Lima): “Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação”
- `contexto/atas/2022-05-20-reuniao-tenancy.md` (2022-05-20): “Falta confirmar que o comando de conversão rodou em todos os schemas sem pendência.”
