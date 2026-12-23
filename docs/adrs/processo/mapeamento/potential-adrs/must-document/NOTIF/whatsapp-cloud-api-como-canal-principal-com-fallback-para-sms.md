# Potential ADR: WhatsApp pela Cloud API da Meta como canal principal de lembrete, com fallback para SMS

**Module**: NOTIF
**Category**: Technology / Architecture
**Priority**: Must Document (Score: 120)
**Date Identified**: 2026-12-22

---

## What Was Identified

Desde setembro de 2023 o lembrete sai por WhatsApp, chamando diretamente a Cloud API da Meta com um template aprovado, e cai para SMS (Twilio) quando o paciente não deu aceite, não pode receber pelo canal ou o envio falha. A cadeia é montada por `FabricaDeCanais` a partir de `config('lembretes.canais') = ['whatsapp', 'sms']` e executada por `CanalComFallback`, ambos implementações da interface `CanalLembrete`, que o job recebe por injeção. O aceite fica em `pacientes.aceita_whatsapp` (padrão `false`).

Introduzida com commits `174d1ba`, `e1dc55f`, `16d93d2` e `0e38e8f` (2023-09-05 a 2023-09-19), anunciada no #geral em 2023-09-12. Substitui o modelo de 2020 de um único canal para todos, escolhido por `LEMBRETES_CANAL`. O canal de e-mail deixou de ser alcançável em `16d93d2` e foi apagado em `5b4aca3` (2023-12-05).

A interface `CanalLembrete` nasceu em 2020-03-10 (`850b301`), já com o WhatsApp no horizonte (Helena: "um dia vai ter WhatsApp, deixa preparado"). Está consolidada aqui por ser o mecanismo desta estratégia, e não uma decisão separada.

## Why This Might Deserve an ADR

- **Impact**: dependência de dois provedores externos que recebem telefone, nome do paciente, clínica, data, profissional e, quando houver, o link da teleconsulta.
- **Trade-offs**: WhatsApp reduz faltas e custa menos que SMS, mas exige template aprovado e aceite; manter o SMS preserva a entrega e mantém o segundo contrato.
- **Complexity**: regras de elegibilidade por canal (`aceita`) somadas ao fallback por exceção.
- **Team Knowledge**: sem o registro, a pergunta "por que não só SMS" e "por que não um BSP" volta, como voltou no próprio dia do anúncio.
- **Future Implications**: trocar de provedor é escrever outra implementação da interface; a versão da Graph API (`v18.0` por padrão) envelhece e precisa de manutenção.
- **Temporal Context**: estável há mais de 2 anos; a interface atravessou três gerações de canal desde 2020.

Pontuação: base 75 (infraestrutura de domínio crítica, mensageria ao paciente) + escopo 10 + custo de mudança 15 + conhecimento do time 20 = 120.

## Evidence Found in Codebase

### Key Files
- [`app/Lembretes/Canais/WhatsAppCloud.php`](../../../../../../../app/Lembretes/Canais/WhatsAppCloud.php) - Linhas 19-52
  - Aceite, chamada direta a `graph.facebook.com` e template `pt_BR`
- [`app/Lembretes/CanalComFallback.php`](../../../../../../../app/Lembretes/CanalComFallback.php) - Linhas 32-59
- [`app/Lembretes/FabricaDeCanais.php`](../../../../../../../app/Lembretes/FabricaDeCanais.php) - Linhas 12-34
- [`app/Lembretes/CanalLembrete.php`](../../../../../../../app/Lembretes/CanalLembrete.php) - Linhas 7-14
- [`config/lembretes.php`](../../../../../../../config/lembretes.php) - Linhas 7-22
- [`database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`](../../../../../../../database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php)

### Code Evidence
```php
// config/lembretes.php
'canais' => ['whatsapp', 'sms'],

// app/Lembretes/Canais/WhatsAppCloud.php
public function aceita(Paciente $paciente): bool
{
    return $paciente->aceita_whatsapp && ! empty($paciente->telefone);
}
```

### Impact Analysis
- Introduced: 2023-09-05 (`174d1ba`)
- Modified: `WhatsAppCloud.php` com 2 commits, ambos em setembro de 2023
- Last change: 2023-12-05 (`5b4aca3`, remoção do e-mail)
- Affects: `app/Lembretes`, `config/lembretes.php`, cadastro de pacientes, `AppServiceProvider`
- Recent themes: "canal principal", "fallback", "opt-in"

### Alternatives (if observable)
- **Ficar só com SMS**: rejeitado. "É caro por mensagem e paciente lê muito menos que whatsapp" (Slack #arquitetura, 2023-09-12).
- **BSP (intermediário)**: dois avaliados e rejeitados, por cobrarem por mensagem acima da Meta e serem mais um intermediário guardando dado de paciente (mesma data).
- Resultado do piloto (40 clínicas, julho e agosto de 2023): faltas de 18% para 11% (Slack #geral, 2023-09-12). Número relatado em chat, sem a base de cálculo.

## Questions to Address in ADR (if created)

- Quais dados do paciente podem ser enviados a cada provedor e com que base de consentimento?
- Por que o SMS não exige aceite?
- A lista e a ordem de canais devem ser globais (hoje fixas no código) ou por clínica?
- Por que o e-mail foi removido em vez de mantido como último recurso?

## Related Potential ADRs
- [Fila Redis com worker dedicado](./fila-redis-com-worker-dedicado-para-envio-de-lembretes.md)
- [SMS via Twilio no lugar do e-mail](../../consider/NOTIF/sms-via-twilio-no-lugar-do-e-mail-nos-lembretes.md) (decisão que esta substitui em parte)

## Additional Notes
- O motivo da remoção do e-mail (`5b4aca3`) não aparece no commit nem nos rastros examinados.
- O piloto (julho e agosto) é anterior ao primeiro commit do canal (2023-09-05): o código usado no piloto não está identificado no histórico.
- O aceite só é gravado na criação do paciente (`PacienteController::store`); `routes/web.php` não tem rota de edição e a API não expõe o campo, apesar de "no app entra na próxima versão". Pacientes anteriores à coluna ficam em `false` pelo código atual.
- Paciente sem telefone: nenhum canal aceita e `CanalComFallback::enviar` lança `FalhaNoEnvioDoLembrete`, o que faz o job falhar (inferência pela leitura do código).
- O driver padrão é `log`. Sem as variáveis `LEMBRETES_*_DRIVER`, o job registra telefone e mensagem no log e marca o lembrete como enviado. Interessa ao módulo PRIVACY.
