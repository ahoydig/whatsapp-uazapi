---
name: uazapi
description: Envia mensagens WhatsApp via UAZAPI (texto, mídia, contato, localização, presença, leitura, grupos, comunidades, newsletters, status, webhooks, sender em massa, chatbot agents, business profile, catálogo). Use sempre que precisar enviar WhatsApp programaticamente, mandar alerta/notificação por WhatsApp, automatizar mensagens, integrar com bot do WhatsApp, fazer broadcast, enviar template, criar lista interativa/botão, configurar webhook, gerenciar grupos, ou quando o usuário mencionar UAZAPI, uazapi, "manda no zap", "enviar whatsapp", "alerta no whats", "notificação whatsapp", "whatsapp api", "bot whatsapp", "newsletter whatsapp", "canal whatsapp", "grupo whatsapp via api". Suporta multi-instância (cada projeto pode ter seu próprio token + URL).
---

# UAZAPI — WhatsApp REST API

Skill de referência completa pra UAZAPI: a API REST brasileira que conecta a uma instância do WhatsApp e expõe ~120 endpoints organizados em 14 grupos funcionais. Suporta múltiplas instâncias, cada uma com sua URL base, token e número conectado.

## Conceitos Fundamentais

**Instância** = um número WhatsApp Business conectado via QR Code à API. Cada instância tem:
- **URL base** (varia por deploy: `https://your-host.uazapi.com`, `https://free.uazapi.com`, ou self-hosted)
- **Token de instância** (uuid, único por instância)
- **Número conectado** (formato internacional sem `+`, ex: `5511999999999`)

**Auth (2 níveis):**
- Endpoints regulares → header `token: <instance_token>` (apiKey scheme)
- Endpoints administrativos → header `admintoken: <admin_token>` (criar instância, listar tudo, restart)

**Content-Type:** `application/json` em todas as requests.

**JIDs (identificadores de chat):**
- Usuário pessoal: `<numero>@s.whatsapp.net` ou só `<numero>` na maioria dos endpoints
- Grupo: `<id>@g.us`
- Newsletter/canal: `<id>@newsletter`
- LID (privado): `<id>@lid`

## Configuração Multi-Projeto

Toda chamada precisa de 3 informações:
1. **URL base** da instância UAZAPI
2. **Token** da instância (não confunda com admintoken)
3. **Número de destino** em formato internacional sem `+`

**Boas práticas:**
- Cada projeto deve ter suas próprias env vars (`UAZAPI_URL`, `UAZAPI_TOKEN`)
- Nunca hardcode token em código
- Sempre validar URL e token antes de chamar
- Trate falha de rede sem quebrar o fluxo (use fire-and-forget pra alertas não-críticos)
- Logue erro com status + body truncado pra debug
- Valide o número de destino (formato internacional, sem `+`, sem espaço, sem traço)
- Antes de chamar, considere checar `/instance/status` se o uptime importa

## Índice de Referências

A documentação completa de TODOS os endpoints está em `references/`. Cada arquivo cobre uma família funcional com payloads, exemplos curl, response shapes, error codes e gotchas.

| Arquivo | Cobertura | Endpoints |
|---------|-----------|-----------|
| `references/01-instance-and-admin.md` | Instância + Perfil + Proxy + Administração | 20 |
| `references/02-send-messages.md` | Envio de mensagens (texto, mídia, contato, localização, status, menu, carrossel, location-button, payment, pix-button, presence) | 11 |
| `references/03-message-actions.md` | Ações em mensagens (download, find, react, edit, delete, markread, history sync, async queue) | 9 |
| `references/04-groups-communities.md` | Grupos + Comunidades (CRUD, settings, participants, communities) | 16 |
| `references/05-newsletters.md` | Newsletters / Canais WhatsApp | ~25 |
| `references/06-webhooks-sse.md` | Webhooks (per-instance + global) + SSE streaming | ~5 |
| `references/07-chatbot-and-sender.md` | Chatbot Agents + Knowledge + Functions + Triggers + Sender (campanhas em massa) | 15 |
| `references/08-chat-contacts-business.md` | Chat actions, contacts, labels, quick replies, calls, chatwoot, business profile, catalog, admin | 33 |

Total documentado: ~134 endpoints.

## Como usar essa skill

1. **Identifique a categoria** do que você quer fazer (enviar mensagem? gerenciar grupo? configurar webhook?)
2. **Abra a reference correspondente** do índice acima
3. **Copie o curl/payload** e adapte com seus valores reais
4. **Sempre passe a URL e token via env var**, nunca hardcoded

## Padrão de uso (TypeScript / Node)

```typescript
async function sendText(
  number: string,
  text: string,
  config: { url: string; token: string },
): Promise<boolean> {
  const url = config.url.replace(/\/$/, '');
  try {
    const res = await fetch(`${url}/send/text`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        token: config.token,
      },
      body: JSON.stringify({ number, text }),
    });
    if (!res.ok) {
      console.error(`[uazapi] ${res.status}: ${(await res.text()).slice(0, 200)}`);
      return false;
    }
    return true;
  } catch (err) {
    console.error('[uazapi] network error:', err);
    return false;
  }
}
```

Veja `references/02-send-messages.md` para todos os endpoints de envio com payloads completos.

## Padrão de uso (curl)

```bash
curl -X POST "https://your-host.uazapi.com/send/text" \
  -H "Content-Type: application/json" \
  -H "token: SEU_TOKEN_AQUI" \
  -d '{
    "number": "5511999999999",
    "text": "Mensagem de teste"
  }'
```

## ⚠️ AVISO CRÍTICO · AGENDAMENTO DE MENSAGENS

**🚨 NÃO USAR `scheduled_for` ou `scheduledFor` em `/send/text`** — esse parâmetro é **silenciosamente ignorado** e a mensagem é enviada IMEDIATAMENTE, mesmo retornando `status: "Pending"`.

**REGRA INVIOLÁVEL pra agendar:**

1. **NUNCA confiar em `scheduled_for` no payload** sem testar primeiro com mensagem dummy pro próprio número de dev.
2. **NUNCA mandar pra cliente real** sem ter validado o agendamento.
3. **`delay` (em ms) é confiável** mas só pra atrasos curtos (segundos a minutos). Pra horário fixo no futuro, use:
   - **`/sender/simple` com payload de campanha** (formato `scheduled_for` em ms unix epoch + `info` array). Ler `references/07-chatbot-and-sender.md` antes.
   - **OU pg_cron / cron Claude Code** disparando `/send/text` no horário certo (mais confiável).
4. **Antes de enviar pra terceiro**, fazer dry-run com mensagem teste pro próprio número primeiro.

**Incidente registrado (2026-04-29):** mensagem disparada pra cliente em horário inadequado (madrugada) por confiar cegamente no `scheduled_for` no `/send/text`. UAZAPI ignorou. Lição: **TESTE ANTES**.

**Padrão seguro pra agendamento simples:**
```bash
# Testa primeiro pro próprio número com delay 60s
curl -X POST $UAZAPI_URL/send/text -H "token: $TOKEN" \
  -d '{"number":"<meu_numero>","text":"teste","delay":60000}'
# Se chegar em ~60s → delay funciona. Se chegar imediatamente → problema.
```

## Campos opcionais comuns (todos os endpoints `/send/*`)

| Campo | Tipo | Uso |
|-------|------|-----|
| `delay` | int (ms) | Atraso confiável até alguns minutos. Aparece "digitando..." durante o atraso antes de enviar. **Pra agendamento de horas/dias, use sender campaigns ou cron externo, NÃO `scheduled_for` no /send/text** |
| `readchat` | bool | Marca o chat como lido após envio |
| `readmessages` | bool | Marca últimas msgs recebidas como lidas |
| `replyid` | string | ID da msg para responder (citação) |
| `mentions` | string | Números separados por vírgula para mencionar |
| `forward` | bool | Marca como mensagem encaminhada |
| `track_source` | string | Tag de origem (ex: `chatwoot`, `crm`) |
| `track_id` | string | ID livre de rastreamento |
| `async` | bool | Envio assíncrono via fila interna (alto volume) |
| `linkPreview` | bool | Gera preview do primeiro link no texto |

Detalhes completos em `references/02-send-messages.md`.

## Quando usar cada categoria

| Quero... | Vai em... |
|----------|-----------|
| Enviar texto, imagem, áudio, vídeo, documento, contato, localização, status, menu interativo, carrossel, botão de pagamento PIX | `references/02-send-messages.md` |
| Reagir, editar, deletar, marcar como lido, baixar mídia, buscar mensagens, sincronizar histórico | `references/03-message-actions.md` |
| Criar/listar/sair de grupo, mudar nome/foto/descrição, adicionar/remover membros, promover admin, criar comunidade | `references/04-groups-communities.md` |
| Criar newsletter/canal, postar mensagem, ver inscritos, gerenciar admins | `references/05-newsletters.md` |
| Receber eventos (mensagem nova, status, ack) via webhook ou stream SSE | `references/06-webhooks-sse.md` |
| Construir chatbot com agente IA, knowledge base, function calling, triggers automáticos | `references/07-chatbot-and-sender.md` |
| Disparar campanha de envio em massa pra lista de números | `references/07-chatbot-and-sender.md` (seção Sender) |
| Bloquear contato, arquivar/silenciar/fixar chat, gerenciar labels, contatos, chamadas, perfil business, catálogo | `references/08-chat-contacts-business.md` |
| Criar nova instância, conectar QR Code, mudar nome da instância, configurar proxy, mudar privacidade, alterar foto/nome do perfil | `references/01-instance-and-admin.md` |

## Erros comuns

| Status | Causa | Solução |
|--------|-------|---------|
| 400 | Missing campo obrigatório / payload mal formado | Verifique payload contra a reference |
| 401 | Token inválido ou expirado | Confirme que está usando token da instância (não admintoken) |
| 403 | Operação não permitida (ex: bot não é admin do grupo) | Cheque permissões |
| 404 | Recurso não encontrado (chat, mensagem, grupo) | Verifique JID/ID |
| 413 | Payload muito grande (mídia base64) | Use URL ao invés de base64 |
| 415 | Mídia em formato não suportado | Veja formatos aceitos na reference de send-messages |
| 429 | Rate limit excedido | Implemente backoff ou use `async: true` |
| 500 | Erro interno do servidor | Cheque status da instância em `/instance/status` |
| Network error | Instância desconectada do WhatsApp | Reconecte via QR Code (`/instance/connect`) |

## Status da instância

Antes de assumir que tudo funciona, checar conexão:
```bash
curl "https://your-host.uazapi.com/instance/status" \
  -H "token: SEU_TOKEN_AQUI"
```
Resposta esperada: `{"state": "open"}` ou `{"state": "connected"}`. Qualquer outra coisa significa que a instância caiu e precisa reconectar via `/instance/connect`.

Detalhes em `references/01-instance-and-admin.md`.

## Checklist antes de implementar

- [ ] Tem URL base, token e número conectado da instância?
- [ ] Token e URL estão em env vars (nunca hardcoded)?
- [ ] Tratei falha de rede sem quebrar o fluxo?
- [ ] Logo conta status + body truncado em caso de erro?
- [ ] Validei o número de destino (formato internacional sem `+`)?
- [ ] A mensagem não vai vazar dado sensível em texto plano?
- [ ] Se for alta frequência, usei `async: true` ou implementei rate limit?
- [ ] Se for grupo, o bot tem permissão de admin (quando necessário)?
- [ ] Se for webhook, configurei o URL público + secret antes de assinar?
- [ ] Se for catalogo/business, a conta é WhatsApp Business com catálogo?

## Teste rápido de saúde

```bash
# 1. Status da instância
curl "https://your-host.uazapi.com/instance/status" \
  -H "token: SEU_TOKEN"

# 2. Envio de texto pra você mesmo
curl -X POST "https://your-host.uazapi.com/send/text" \
  -H "Content-Type: application/json" \
  -H "token: SEU_TOKEN" \
  -d '{"number": "5511999999999", "text": "teste uazapi"}'
```
