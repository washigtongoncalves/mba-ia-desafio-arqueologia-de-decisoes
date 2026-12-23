# ADR-010: Anexos no S3 com URL pré-assinada

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima, Thiago Fonseca
- **Relações:** depends on [ADR-009](ADR-009-migracao-da-vps-para-a-aws.md); relates to [ADR-011](ADR-011-sessoes-no-redis.md)

## Contexto

Os exames e documentos que a recepção envia ficavam no disco do servidor da aplicação (`33e9bfb`). Em agosto de 2021, já na AWS ([ADR-009](ADR-009-migracao-da-vps-para-a-aws.md)), a aplicação passou a rodar em duas instâncias atrás de um balanceador, cada uma com o seu disco.

No dia seguinte, uma clínica reclamou que um exame enviado de manhã dava erro 404 ao abrir. A causa: “upload caiu numa instância e o download na outra” (`contexto/slack/arquitetura.md`, 2021-08-10 10:45, Juliana Prado). O time voltou para uma instância até resolver.

## Opções consideradas

- **Guardar os anexos no S3**, o serviço de arquivos da AWS, a opção escolhida (`contexto/slack/arquitetura.md`, 2021-08-10 11:05, Rafael Lima).
- **Ficar com uma instância só.** Foi a medida imediata, e provisória: “tira a segunda instância por enquanto” (`contexto/slack/arquitetura.md`, 2021-08-10 10:50, Rafael Lima).
- **Outras formas de compartilhar os arquivos entre as instâncias:** Needs Input. Nenhuma aparece na conversa (`contexto/slack/arquitetura.md`, 2021-08-10 11:05, Rafael Lima).

## Decisão

Guardar os anexos no S3 e entregar cada download por uma URL pré-assinada, um link temporário que a aplicação gera para um arquivo: “expirando em poucos minutos. o arquivo nunca fica público” (`contexto/slack/arquitetura.md`, 2021-08-10 11:05, Rafael Lima). O código usa 10 minutos (`1eec607`).

Thiago ficou de criar o bucket, o espaço onde os arquivos ficam, com “bloqueio de acesso público e criptografia”, e de dar à aplicação só a permissão de gravar e ler nele (`contexto/slack/arquitetura.md`, 2021-08-10 11:08, Thiago Fonseca). Dois dias depois, os dois estavam “prontos em produção” (`contexto/slack/arquitetura.md`, 2021-08-12 10:15, Thiago Fonseca).

## Consequências

### Positivas

- A segunda instância voltou ao balanceador, com cerca de 41 mil arquivos copiados (`contexto/slack/arquitetura.md`, 2021-08-18 08:50, Thiago Fonseca). O teste alternando entre as duas instâncias passou: “testei upload e download alternando instância, tudo ok” (`contexto/slack/arquitetura.md`, 2021-08-18 10:02, Marcos Teixeira).

### Negativas

- Os arquivos existentes precisaram ser copiados por um comando feito só para isso (`220dd2e`), removido um ano depois (`d7a7363`).
- Duas semanas depois, o envio precisou de uma correção para informar o tipo do arquivo ao S3 (`6ac7756`). O commit não descreve o problema que havia.
- O link é gerado só com o caminho do arquivo no S3, sem o nome original, que o download anterior usava (`33e9bfb`, `1eec607`).
- O ambiente de desenvolvimento ganhou mais um serviço, que imita o S3 (`72295a3`).
- Desvantagens discutidas na época: Needs Input. As anteriores vêm do código.

## Divergências entre fontes

- **Hora da decisão.** O commit que prepara o S3, `72295a3`, é das 10:40 de 2021-08-10, e a decisão no Slack é das 11:05 do mesmo dia. A data não muda, e só o Slack traz o motivo.

## Needs Input

- Que outras formas de compartilhar os arquivos foram avaliadas?
- Alguma desvantagem do S3 ou do link temporário foi discutida?

## Evidências

### Commits

- `33e9bfb` (2019-06-07): anexos no disco local, a situação anterior
- `72295a3` (2021-08-10): dependência do S3 e serviço local no Docker Compose
- `1eec607` (2021-08-11): envio para o S3 e download por link de 10 minutos
- `220dd2e` (2021-08-12): comando que copia os anexos existentes
- `6ac7756` (2021-08-24): tipo do arquivo informado no envio
- `d7a7363` (2022-08-09): remoção do comando de cópia

### Arquivos

- `app/Anexos/ArmazenamentoAnexos.php`: envio e geração do link
- `app/Http/Controllers/AnexoController.php`: rotas de envio e download
- `config/filesystems.php`: configuração do S3
- `docker-compose.yml`: serviço `s3` local
- `app/Console/Commands/MigrarAnexosParaS3.php` (removido em `d7a7363`): cópia dos anexos

### Rastros

- `contexto/slack/arquitetura.md` (2021-08-10 09:12, Thiago Fonseca): “subi ontem no fim do dia a segunda instância da aplicação atrás do balanceador”
- `contexto/slack/arquitetura.md` (2021-08-10 10:40, Marcos Teixeira): “o exame que a recepção subiu de manhã dá 404 quando abre”
- `contexto/slack/arquitetura.md` (2021-08-10 11:05, Rafael Lima): “anexos vão pro S3. download por URL pré-assinada”
- `contexto/slack/arquitetura.md` (2021-08-10 11:08, Thiago Fonseca): “uma role pra aplicação só com put/get nele”
- `contexto/slack/arquitetura.md` (2021-08-12 10:15, Thiago Fonseca): “bucket e role prontos em produção”
- `contexto/slack/arquitetura.md` (2021-08-18 08:50, Thiago Fonseca): “anexos copiados (uns 41 mil arquivos), sessão no redis, duas instâncias de volta no balanceador”
- `contexto/slack/arquitetura.md` (2021-08-19 11:40, Juliana Prado), sobre os arquivos do disco local: “conferido e apagado”
