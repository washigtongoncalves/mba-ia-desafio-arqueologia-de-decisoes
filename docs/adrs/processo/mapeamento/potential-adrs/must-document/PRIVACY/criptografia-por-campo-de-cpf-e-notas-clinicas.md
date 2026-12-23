# Potential ADR: Criptografia por campo de CPF e notas clínicas na aplicação, com índice cego (HMAC) para busca por CPF

**Module**: PRIVACY
**Category**: Security
**Priority**: Must Document (Score: 130)
**Date Identified**: 2026-12-22

---

## What Was Identified

`pacientes.cpf` e `agendamentos.notas_clinicas` são cifrados pela aplicação, com o cast `encrypted` do Laravel (chave `APP_KEY`, `AES-256-CBC`), antes de chegar ao PostgreSQL. Como o texto cifrado não é pesquisável, `pacientes.cpf_hash` guarda um HMAC-SHA256 dos dígitos do CPF com uma chave própria (`CPF_HASH_KEY`). A busca da recepção e a checagem de CPF duplicado comparam esse hash.

A decisão foi introduzida em maio de 2022: casts em `1be1d22` (2022-05-10), hash e busca em `98ff77d` (2022-05-12), comando de conversão dos dados existentes em `1896d92` (2022-05-17) e testes em `0b019de` (2022-05-24). Ela atende à orientação da DPO (e-mail de 2022-05-03) e foi registrada na ata de 2022-05-20 como condição para unificar os bancos das clínicas: sem o isolamento por schema, os dados sensíveis precisavam deixar de ficar em texto claro. Rafael Lima aceitou a orientação em 2022-05-04, antes da reunião que escolheu o schema único.

Não há versão anterior de criptografia que tenha sido substituída: `notas_clinicas` existe como coluna de texto na migration de agendamentos (2019) e só em `1be1d22` passou a ser cifrada e a ter campo na tela de agendamento. O que mudou depois foi o alcance do comando de conversão, que percorria todos os schemas e em `827b1b7` (2022-06-28) passou a operar só nas tabelas do schema único.

## Why This Might Deserve an ADR

- **Impact**: protege dado de saúde (sensível na LGPD) e CPF contra leitura direta do banco. Condiciona qualquer consulta, relatório ou integração que precise desses campos.
- **Trade-offs**:
  - os campos cifrados não admitem busca, ordenação ou filtro em SQL; a busca por CPF é só por igualdade exata;
  - o hash é determinístico: quem tiver o banco e `CPF_HASH_KEY` consegue testar CPFs por força bruta;
  - a criptografia de disco do RDS, já ativa na época, foi considerada insuficiente pela DPO porque não protege contra quem consulta o banco;
  - nome, telefone, e-mail, data de nascimento e convênio continuam em texto claro. Os anexos (exames) não passam por cifra na aplicação (`app/Anexos/ArmazenamentoAnexos.php`); o Slack de 2021-08-10 cita criptografia no bucket, que o repositório não permite conferir.
- **Complexity**: duas chaves com ciclos diferentes, um hash mantido por evento do model e um comando de conversão que escreve com `DB::table`, fora do Eloquent.
- **Team Knowledge**: escrita via `DB::table` ou SQL cru grava texto claro e não atualiza `cpf_hash`. Toda busca por CPF precisa passar por `HashCpf`.
- **Future Implications**: perder ou trocar `APP_KEY` torna os campos ilegíveis; trocar `CPF_HASH_KEY` quebra a busca. Não há procedimento de rotação no repositório.

Temporal Context: em vigor há cerca de quatro anos e meio, sem mudança de desenho desde a introdução.

## Evidence Found in Codebase

### Key Files

- [`app/Models/Paciente.php`](../../../../../../../app/Models/Paciente.php) - Linhas 28-49
  - `cpf` e `cpf_hash` em `$hidden`, cast `encrypted` e recálculo do hash no evento `saving`.
- [`app/Models/Agendamento.php`](../../../../../../../app/Models/Agendamento.php) - Linha 52
  - `notas_clinicas` com cast `encrypted`.
- [`app/Criptografia/HashCpf.php`](../../../../../../../app/Criptografia/HashCpf.php) - Linhas 7-16
  - Normaliza para dígitos e aplica HMAC-SHA256 com `app.cpf_hash_key`.
- [`app/Http/Controllers/PacienteController.php`](../../../../../../../app/Http/Controllers/PacienteController.php) - Linhas 55 e 71
  - Duplicidade de CPF e busca pelo hash.
- [`app/Console/Commands/CriptografarDadosPacientes.php`](../../../../../../../app/Console/Commands/CriptografarDadosPacientes.php)
  - Conversão idempotente dos dados anteriores (detecta o que já está cifrado).
- [`config/app.php`](../../../../../../../config/app.php) - Linhas 129-133
  - `key`, `cipher` e `cpf_hash_key`.
- [`tests/Feature/CriptografiaTest.php`](../../../../../../../tests/Feature/CriptografiaTest.php), [`tests/Unit/HashCpfTest.php`](../../../../../../../tests/Unit/HashCpfTest.php)
  - Verificam texto cifrado no banco, conversão e dependência da chave.
- `database/migrations/2022_05_10_142000_altera_cpf_para_text_em_pacientes.php` e `2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`
  - `cpf` vira `text`; `cpf_hash` é indexado, sem unicidade.
- Rastros: `contexto/emails/2022-05-03-dpo-criptografia.md`, `contexto/atas/2022-05-20-reuniao-tenancy.md` (seção "Condição para a migração").

### Code Evidence

```php
// app/Models/Paciente.php:44
static::saving(function (Paciente $paciente) {
    if ($paciente->isDirty('cpf')) {
        $paciente->cpf_hash = HashCpf::gerar($paciente->cpf);
    }
});

// app/Criptografia/HashCpf.php:15
return hash_hmac('sha256', $digitos, (string) config('app.cpf_hash_key'));
```

### Impact Analysis

- Introduzido: 2022-05-10 a 2022-05-17.
- Modificado depois: `827b1b7` (2022-06-28, conversão sem laço por schema) e `97ab0bf` (2023-01-10, só formatação) nos arquivos próprios da decisão.
- Última mudança no comando e no `HashCpf`: 2023-01-10.
- Afeta: models de paciente e agendamento, cadastro e busca no painel, duas migrations, seeds e configuração de ambiente (PRIVACY, DATA, WEB, TENANT).
- Temas dos commits: "criptografia de cpf e notas clínicas", "busca de paciente por cpf com hash".

### Alternatives (if observable)

- Confiar na criptografia em repouso do banco gerenciado: descartada pela DPO (e-mail de 2022-05-03, item 2).
- Unificar primeiro e criptografar depois, ou ao mesmo tempo: não recomendado pela DPO (item 4) e vedado pela condição da ata.
- Manter o isolamento por schema como proteção: substituído pela decisão de tenancy (módulo TENANT).
- Os rastros não mostram comparação com outros mecanismos (por exemplo `pgcrypto`, KMS ou bibliotecas de criptografia pesquisável).

## Questions to Address in ADR (if created)

- Qual a ameaça coberta e qual fica de fora (aplicação comprometida, quem tem a chave)?
- Por que só CPF e notas clínicas, e não os demais dados pessoais ou os anexos?
- Como se faz backup e rotação de `APP_KEY` e `CPF_HASH_KEY`? `APP_KEY` também protege cookies e outros usos do framework.
- A unicidade de CPF por clínica deve ser garantida no banco?

## Related Potential ADRs

- Multi-tenancy com schema único e `tenant_id` (módulo TENANT), que substituiu o schema por clínica e teve esta criptografia como pré-condição. Título e arquivo definidos pela análise daquele módulo.

## Additional Notes

Observações do código e lacunas, a conferir antes da ADR formal:

- Se `CPF_HASH_KEY` não estiver definida, `(string) config(...)` vira chave vazia e o hash é gerado sem erro.
- `pacientes:criptografar` pula CPF já cifrado, então não serve para recalcular hashes após troca de chave.
- A checagem de duplicidade (acrescentada em `827b1b7`) é só na aplicação; o índice de `cpf_hash` não é único.
- A ata de 2022-05-20 deixa pendente confirmar a conversão em todos os schemas (prazo 2022-05-27); não há registro da confirmação nos rastros.
- As demais recomendações da DPO (atualizar o RIPD, restringir e registrar o acesso direto ao banco) não têm evidência no repositório. Os testes de isolamento, também recomendados, existem (`tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`).
- `.env.example` versiona valores de `APP_KEY` e `CPF_HASH_KEY` de desenvolvimento; as chaves de produção não são verificáveis pelo repositório.
- Aplicação e testes não foram executados; a análise é estática.
