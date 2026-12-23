# Potential ADR: Anexos em armazenamento de objetos (S3) com download por URL temporária

**Module**: FILES
**Category**: Architecture
**Priority**: Must Document (Score: 115)
**Date Identified**: 2026-12-22

---

## What Was Identified

Os anexos dos agendamentos (exames e documentos enviados pela recepção) ficam em um bucket S3. A aplicação recebe o upload, grava o objeto com a chave `tenants/{tenant}/agendamentos/{agendamento}/{uuid}.{extensão}` e guarda só os metadados na tabela `anexos`. No download, `GET /anexos/{id}` passa pelos middlewares `auth` e `tenant`, gera uma URL temporária de 10 minutos e redireciona o navegador para ela: o conteúdo não volta pela aplicação.

A decisão substitui o desenho original. De 2019-06-07 (`33e9bfb`) a 2021-08-11, os anexos ficavam no disco local do servidor (`storage/app/anexos`, disco `anexos`) e o download era entregue pelo próprio Laravel. Em 2021-08-09 a aplicação ganhou uma segunda instância atrás de um balanceador; no dia seguinte, um exame enviado em uma instância respondia 404 quando o pedido caía na outra. A equipe voltou a uma instância, decidiu pelo S3 com URL pré-assinada no mesmo dia, implementou em `72295a3`, `1eec607` e `220dd2e` (2021-08-10 a 12), copiou cerca de 41 mil arquivos e religou as duas instâncias em 2021-08-18 (`contexto/slack/arquitetura.md`, linhas 113 a 134). A sessão foi para o Redis no mesmo movimento, pela mesma causa (decisão fora deste módulo).

O comando de cópia e o disco `anexos` foram removidos em `d7a7363` (2022-08-09). No HEAD não resta caminho de gravação em disco local para anexos.

## Why This Might Deserve an ADR

- **Impact**: cria a dependência de um serviço externo de armazenamento e é o que permite rodar mais de uma instância sem perder arquivos. Envolve aplicação, ambiente local (emulador S3 no compose) e produção (bucket e role).
- **Trade-offs**:
  - A autorização é conferida na emissão da URL. Depois disso, quem tiver o link baixa o arquivo até ele expirar, sem login.
  - A URL é gerada sem `ResponseContentDisposition`. Pela leitura do código, o arquivo baixado deixa de receber o nome original que o `download()` anterior enviava (inferência; não executado).
  - O navegador precisa alcançar o endpoint do S3, o que exigiu `AWS_PUBLIC_ENDPOINT` e um segundo disco montado em tempo de execução para assinar URLs no ambiente local.
  - O upload continua passando pela aplicação (limite de 10 MB na validação).
- **Complexity**: baixa no código (91 linhas entre serviço e controlador), maior na operação: bucket, permissões e migração dos arquivos existentes.
- **Team Knowledge**: quem mexer em anexos ou na infraestrutura precisa saber por que nada pode ser gravado em disco local e por que o bucket não é público.
- **Future Implications**: nenhum código apaga objetos do bucket. Não há rota de exclusão de anexo e o `onDelete('cascade')` de `agendamentos` remove só a linha do banco. O Slack descreve a role da aplicação apenas com put/get. Retenção e exclusão de dados de saúde ficam em aberto.
- **Temporal Context**: estável desde 2021-08 (mais de quatro anos até o último commit do código, 2025-11-18).

## Evidence Found in Codebase

### Key Files
- [`app/Anexos/ArmazenamentoAnexos.php`](../../../../../../../app/Anexos/ArmazenamentoAnexos.php) - Linhas 14-58
  - Disco `s3` fixo em constante (não depende de `FILESYSTEM_DISK`), validade de 10 minutos, chave com prefixo por clínica e URL temporária.
- [`app/Http/Controllers/AnexoController.php`](../../../../../../../app/Http/Controllers/AnexoController.php) - Linhas 13-31
  - Validação do upload e redirecionamento no download.
- [`config/filesystems.php`](../../../../../../../config/filesystems.php) - Linhas 47-58
  - Disco `s3`, `endpoint_publico` e `throw => true`.
- [`routes/web.php`](../../../../../../../routes/web.php) - Linhas 30-31
  - Rotas de anexo dentro do grupo `auth` + `tenant`.
- [`docker-compose.yml`](../../../../../../../docker-compose.yml) - serviço `s3`
  - `adobe/s3mock:4.7.0` com o bucket `horalis-anexos`.
- [`tests/Feature/Painel/AnexoTest.php`](../../../../../../../tests/Feature/Painel/AnexoTest.php) e [`tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`](../../../../../../../tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php) (linhas 61-70)
  - Gravação no S3, redirecionamento para URL temporária e 404 para anexo de outra clínica.

### Code Evidence
```php
// app/Http/Controllers/AnexoController.php
$anexo = Anexo::findOrFail($id);   // escopo global de tenant

return redirect()->away($armazenamento->urlTemporaria($anexo));
```

```php
// versão anterior (33e9bfb, 2019-06-07), substituída em 1eec607
return Storage::disk('anexos')->download($anexo->caminho, $anexo->nome_original);
```

### Impact Analysis
- Introduced: 2021-08-10 (`72295a3`, disco S3) e 2021-08-11 (`1eec607`, uso pelo código). Anexos em disco local desde 2019-06-07.
- Modified: `ArmazenamentoAnexos.php` tem 5 commits: criação, `6ac7756` (content-type, 2021-08-24), `827b1b7` (fim do schema por clínica, 2022-06-28), `d83fcc2` (Flysystem 3, 2022-09-15) e `97ab0bf` (formatação, 2023-01-10).
- Last change: 2023-01-10 ("style: aplica o pint em todo o código"). No módulo, o controlador e o model ainda mudaram em 2023-07-13 (tipos de retorno).
- Affects: serviço, controlador, model, duas views (`agenda/index`, `pacientes/show`), configuração e compose.
- Recent themes: atualização de dependências e manutenção; a escolha em si não foi revista.
- Ambiente local: MinIO desde 2021-08-10, trocado por `adobe/s3mock` em `23ac85a` (2025-07-08). O motivo da troca não aparece nos rastros examinados.

### Alternatives (if observable)
- Disco local com download pela aplicação: era o desenho em uso, abandonado porque não funciona com mais de uma instância.
- Ficar com uma única instância: adotado só como contorno entre 2021-08-10 e 2021-08-18.
- Não há registro de discussão sobre outras opções (volume compartilhado, afinidade de sessão no balanceador, anexos no banco ou download passando pela aplicação a partir do S3).

## Questions to Address in ADR (if created)

- O que motivou a saída do disco local? (respondido no Slack de 2021-08-10)
- Por que redirecionar para URL temporária em vez de transmitir o arquivo pela aplicação? Rafael registrou apenas "o arquivo nunca fica público".
- Por que 10 minutos de validade? O Slack diz só "poucos minutos".
- Bloqueio de acesso público, criptografia do bucket e role com put/get são combinados do Slack sem infraestrutura como código no repositório. Estão em vigor?
- Como se trata a exclusão e a retenção de anexos?
- A perda do nome original no download é aceita?

## Related Potential ADRs
- Sessão no Redis (decidida na mesma conversa, para permitir várias instâncias): módulos INFRA/AUTH.
- Substituição do schema por clínica por `tenant_id` (define o isolamento dos registros de `anexos`): módulo TENANT.

## Additional Notes
- A URL temporária, o prefixo por clínica na chave e o emulador local foram tratados como partes desta decisão, não como ADRs separadas.
- O e-mail da DPO (2022-05-03) pede criptografia de campo para CPF e notas clínicas e não menciona os anexos. A proteção dos arquivos depende do bucket.
- `docs/ARQUITETURA.md` (julho de 2019) ainda descreve o disco local.
- A produção na AWS é conhecida apenas pelos rastros.
- A data do commit `72295a3` (2021-08-10 10:40) é anterior à mensagem em que a decisão aparece no Slack (11:05) e coincide com o relato do problema. Os rastros não explicam a diferença; as datas não devem ser usadas para ordenar fatos com precisão de horas.
