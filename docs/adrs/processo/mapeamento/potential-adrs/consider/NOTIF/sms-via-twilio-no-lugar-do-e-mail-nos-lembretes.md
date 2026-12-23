# Potential ADR: SMS via Twilio no lugar do e-mail como canal de lembrete (substituída em parte)

**Module**: NOTIF
**Category**: Technology
**Priority**: Consider (Score: 95)
**Date Identified**: 2026-12-22

---

## What Was Identified

O lembrete nasceu por e-mail (ata de 2019-04-02; `2187466`, 2019-06-04, por SMTP do provedor da VPS). Em março de 2020 a equipe trocou o canal de todas as clínicas para SMS pelo Twilio: criou a interface `CanalLembrete` (`850b301`), acrescentou `SmsTwilio` (`8aad430`) e mudou o padrão de `LEMBRETES_CANAL` para `sms` (`ecca671`, 2020-03-16), com implantação começando pelas três clínicas parceiras.

Em setembro de 2023 o SMS passou a ser o fallback do WhatsApp (`16d93d2`) e em dezembro o canal de e-mail foi apagado (`5b4aca3`). A escolha do Twilio como provedor de SMS continua em vigor; a de SMS como canal principal não.

## Why This Might Deserve an ADR

- **Impact**: introduziu o primeiro provedor externo de mensageria, pago por mensagem.
- **Trade-offs**: custo por envio em troca de alcance que o e-mail não tinha.
- **Complexity**: baixa; uma chamada HTTP e normalização de telefone para E.164 (`13eb367`).
- **Team Knowledge**: explica por que o e-mail do paciente não é mais usado em lembretes e por que há um contrato com o Twilio.
- **Future Implications**: é o degrau intermediário da cadeia de substituição e-mail, SMS, WhatsApp.
- **Temporal Context**: SMS foi canal único por cerca de 3 anos e meio; segue como fallback.

Pontuação: base 70 (infraestrutura de domínio) + escopo 10 + custo de mudança 10 + conhecimento do time 5 = 95.

## Evidence Found in Codebase

### Key Files
- [`app/Lembretes/Canais/SmsTwilio.php`](../../../../../../../app/Lembretes/Canais/SmsTwilio.php) - Linhas 19-37
- [`app/Lembretes/Telefone.php`](../../../../../../../app/Lembretes/Telefone.php) - Linhas 7-24
- [`config/lembretes.php`](../../../../../../../config/lembretes.php) - Linhas 17-22
- `app/Lembretes/Canais/EmailCanal.php` - removido em `5b4aca3` (ver `git show 5b4aca3`)

### Code Evidence
```php
// config/lembretes.php em ecca671 (2020-03-16)
'canal' => env('LEMBRETES_CANAL', 'sms'),
```

### Impact Analysis
- Introduced: 2020-03-12 (`8aad430`)
- Modified: `SmsTwilio.php` com 5 commits entre 2020-03 e 2023-09
- Last change: 2023-09-12 (`16d93d2`, passa a fallback)
- Affects: `app/Lembretes`, `config/lembretes.php`, `.env.example`
- Recent themes: "fallback", "telefone sem ddd"

### Alternatives (if observable)
Slack #arquitetura, 2020-03-10:
- **Continuar só no e-mail, melhorando texto e horário** (24h e 2h antes): rejeitado porque o paciente não abria o e-mail. Helena citou faltas de 22% em fevereiro na Odonto Vila Mariana.
- **WhatsApp**: pedido pelas clínicas, adiado por ser "bem burocrático" na época.
- **Canal configurável por clínica**: adiado; um canal para todos via `.env`.

## Questions to Address in ADR (if created)

- Vale um ADR próprio, marcado como substituído, ou basta o contexto no ADR do WhatsApp?
- Que critérios levaram ao Twilio além de "API simples e tem número brasileiro"? Houve comparação com outro provedor? Não há registro.

## Related Potential ADRs
- [WhatsApp Cloud API como canal principal](../../must-document/NOTIF/whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)
- [Fila Redis com worker dedicado](../../must-document/NOTIF/fila-redis-com-worker-dedicado-para-envio-de-lembretes.md)

## Additional Notes
- A mudança de padrão para `sms` está no código e no exemplo de ambiente; o valor usado em produção não está no repositório.
