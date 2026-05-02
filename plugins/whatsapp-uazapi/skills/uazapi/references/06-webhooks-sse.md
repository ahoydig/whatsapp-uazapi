# UAZAPI — Webhooks, Global Webhook e SSE

Reference for `/webhook`, `/webhook/errors`, `/globalwebhook`, `/globalwebhook/errors` and `/sse`.

**Base URL:** `https://YOUR_INSTANCE.uazapi.com`

## Authentication

- `/webhook*` and `/sse` use the **instance `token`** header (or `?token=` query for SSE).
- `/globalwebhook*` uses the **`admintoken`** header (server-wide).

## Webhook event types

The same enum is used by `/webhook`, `/globalwebhook` and (partially) `/sse`:

| Event | Description |
|---|---|
| `connection` | Connection state changes. |
| `history` | Message history being received. |
| `messages` | New incoming messages. |
| `messages_update` | Updates to existing messages. |
| `newsletter_messages` | New posts from WhatsApp channels/newsletters. **Per-instance `/webhook` only**; NOT available on `/globalwebhook` POST schema nor on `/sse`. For channel views/reactions, poll `/newsletter/updates`. |
| `call` | VoIP call events. |
| `contacts` | Contact list updates. |
| `presence` | Presence / typing / online status. |
| `groups` | Group modifications. |
| `labels` | Label management. |
| `chats` | Chat conversation events. |
| `chat_labels` | Labels applied to chats. |
| `blocks` | Block / unblock events. |
| `sender` | Campaign sender status (start, progress, complete). Per-instance `/webhook` only. |

## Message exclusion filters (`excludeMessages`)

Used to prune the `messages` event stream. All values are enum strings.

| Filter | Meaning |
|---|---|
| `wasSentByApi` | Drop messages originated by this API. **Strongly recommended to avoid automation loops.** |
| `wasNotSentByApi` | Drop messages NOT originated by this API. |
| `fromMeYes` | Drop outgoing (from-me) messages. |
| `fromMeNo` | Drop incoming (not-from-me) messages. |
| `isGroupYes` | Drop group messages. |
| `isGroupNo` | Drop 1:1 messages. |

---

## GET /webhook

Return the current webhook configuration for the authenticated instance. Response is **always an array**, even when a single webhook is configured.

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/webhook" \
  -H "token: INSTANCE_TOKEN"
```

**Success (200)**

```json
[
  {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "enabled": true,
    "url": "https://example.com/webhook",
    "events": ["messages", "messages_update"],
    "excludeMessages": ["wasSentByApi", "isGroupNo"],
    "addUrlEvents": true,
    "addUrlTypesMessages": true
  },
  {
    "id": "987fcdeb-51k3-09j8-x543-864297539100",
    "enabled": true,
    "url": "https://outro-endpoint.com/webhook",
    "events": ["connection", "presence"],
    "excludeMessages": [],
    "addUrlEvents": false,
    "addUrlTypesMessages": false
  }
]
```

**Errors:** `401` (`missing token`), `500` (`Failed to process webhook data`).

---

## POST /webhook

Create, update or delete webhooks for the authenticated instance. Supports **two modes**:

### Simple mode (recommended)

Omit `action` and `id`. Manages a single webhook per instance — creates on first call, updates on subsequent calls.

### Advanced mode (multiple webhooks per instance)

Use `action` + (optionally) `id`:

| Action | `id` | Behavior |
|---|---|---|
| `add` | omit | Create new webhook; system generates the `id`. |
| `update` | required | Update all fields of the webhook with that `id`. |
| `delete` | required | Remove the webhook with that `id`; other fields are ignored. |

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `url` | string | **yes** | Destination URL for events. |
| `enabled` | boolean | no | Enable/disable the webhook. |
| `events` | string[] | no | Event types to subscribe to. Values: `connection`, `history`, `messages`, `messages_update`, `newsletter_messages`, `call`, `contacts`, `presence`, `groups`, `labels`, `chats`, `chat_labels`, `blocks`, `sender`. |
| `excludeMessages` | string[] | no | Message filters. Values: `wasSentByApi`, `wasNotSentByApi`, `fromMeYes`, `fromMeNo`, `isGroupYes`, `isGroupNo`. |
| `addUrlEvents` | boolean | no | If `true`, append event type to URL path (e.g. `/webhook/messages`). Default `false`. |
| `addUrlTypesMessages` | boolean | no | If `true`, append message type to URL path (e.g. `/webhook/conversation`). Default `false`. |
| `id` | string | no | Webhook UUID. Required for `update`/`delete` in advanced mode. |
| `action` | string | no | `add` / `update` / `delete`. Omit for simple mode. |

When both `addUrlEvents` and `addUrlTypesMessages` are enabled, URLs become `https://your-endpoint/webhook/{event}/{message_type}` (order: event then message type).

### curl (simple mode — recommended)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/webhook" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": true,
    "url": "https://webhook.cool/example",
    "events": ["messages", "newsletter_messages", "connection"],
    "excludeMessages": ["wasSentByApi"]
  }'
```

### curl (advanced mode — create new webhook)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/webhook" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "action": "add",
    "enabled": true,
    "url": "https://api.exemplo.com/webhook",
    "events": ["messages", "groups"],
    "excludeMessages": ["wasSentByApi"]
  }'
```

### curl (advanced mode — delete)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/webhook" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "action": "delete",
    "id": "123e4567-e89b-12d3-a456-426614174000"
  }'
```

### Success (200)

Returns an array with the resulting webhook configuration(s).

**Errors:** `400` (`Invalid action`), `401` (`missing token`), `500` (`Could not save webhook`).

**Loop prevention**: always include `"excludeMessages": ["wasSentByApi"]` when your automation sends messages via the API, otherwise your own outgoing messages will be fed back into your pipeline.

**Testing endpoints (quality-ordered):**
1. `https://webhook.cool/` — best (no rate limit)
2. `https://rbaskets.in/` — good
3. `https://webhook.site/` — avoid if possible (aggressive rate limit)

---

## GET /webhook/errors

Return the in-memory last 20 delivery errors for the instance's **local** webhooks. Useful to diagnose failing deliveries without shell access.

**Notes:**
- History lives **in memory only** and is lost on process restart.
- Auth is the instance `token`.
- Only returns failures from the instance's local webhooks. Global webhook failures are under `/globalwebhook/errors` (admin).
- Response header `X-Webhook-Error-Capture-Started-At` tells you when the current capture window began.

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/webhook/errors" \
  -H "token: INSTANCE_TOKEN"
```

**Success (200)**

```json
[
  {
    "created": "2026-03-23T15:04:05Z",
    "url": "https://example.com/webhook/messages",
    "type": "local",
    "event": "messages",
    "message_type": "text",
    "status_code": 502,
    "attempts": 3,
    "error": "webhook returned non-success status: 502 Bad Gateway",
    "payload": { "EventType": "messages", "token": "instance-token" }
  }
]
```

Response headers include:

```
X-Webhook-Error-Capture-Started-At: 2026-03-23T14:50:00Z
```

**Errors:** `401` (`missing token`).

---

## GET /globalwebhook

Return the **server-wide** global webhook configuration. Requires the admin token.

The global webhook receives events from **ALL instances** on the server — use it for multi-tenant ingestion or centralized logging.

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/globalwebhook" \
  -H "admintoken: YOUR_ADMIN_TOKEN"
```

**Success (200)**

```json
{
  "enabled": true,
  "url": "https://example.com/webhook",
  "events": ["messages", "messages_update"],
  "excludeMessages": ["wasSentByApi", "isGroupNo"],
  "addUrlEvents": true,
  "addUrlTypesMessages": true
}
```

Unlike `/webhook`, the response is **a single object**, not an array (only one global webhook exists).

**Errors:** `401` (`Unauthorized`), `403` (`This is a public demo server. This endpoint has been disabled.`), `404` (`Global webhook not found`).

---

## POST /globalwebhook

Configure the server-wide global webhook. Admin-only.

### Differences vs per-instance `/webhook`

| Aspect | `/webhook` | `/globalwebhook` |
|---|---|---|
| Scope | Single instance | ALL instances on the server |
| Auth | `token` (instance) | `admintoken` (server) |
| Multiple entries | Yes (advanced mode) | No — single global webhook |
| Response shape | Array | Single object |
| `newsletter_messages` event | Available | **NOT in schema** |
| `sender` event | Available | **NOT in schema** |
| `action` field | Yes | No |
| Required fields | `url` | `url`, `events` |

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `url` | string (URI) | **yes** | Destination URL. |
| `events` | string[] | **yes** | Event types. Values: `connection`, `history`, `messages`, `messages_update`, `call`, `contacts`, `presence`, `groups`, `labels`, `chats`, `chat_labels`, `blocks`. (No `newsletter_messages` / `sender`.) |
| `excludeMessages` | string[] | no | Same enum as per-instance webhook. |
| `addUrlEvents` | boolean | no | Append event type to URL path. Default `false`. |
| `addUrlTypesMessages` | boolean | no | Append message type to URL path. Default `false`. |

### curl (recommended)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/globalwebhook" \
  -H "admintoken: YOUR_ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "url": "https://webhook.cool/global",
    "events": ["messages", "connection"],
    "excludeMessages": ["wasSentByApi"]
  }'
```

### curl (full configuration)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/globalwebhook" \
  -H "admintoken: YOUR_ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "url": "https://webhook.cool/api",
    "events": ["messages", "connection", "groups", "chats"],
    "excludeMessages": ["wasSentByApi", "isGroupNo"],
    "addUrlEvents": true
  }'
```

**Success (200):** returns the saved global webhook configuration object.

**Errors:** `400` (`Invalid payload`), `401` (`Unauthorized`), `403` (`This is a public demo server. This endpoint has been disabled.`), `500` (`Failed to save global webhook to database`).

**Loop prevention (global scope):** the global webhook receives events from every instance — always include `"excludeMessages": ["wasSentByApi"]` or your automations on any instance will cause loops.

---

## GET /globalwebhook/errors

Return the in-memory last 20 delivery errors for the **global** webhook. Admin-only.

**Notes:**
- History lives in memory only and is lost on process restart.
- Requires `admintoken`.
- Useful for diagnosing global webhook failures without exposing data to instance tokens.
- Response header `X-Webhook-Error-Capture-Started-At` marks the start of the current capture window.

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/globalwebhook/errors" \
  -H "admintoken: YOUR_ADMIN_TOKEN"
```

**Success (200)**

```json
[
  {
    "created": "2026-03-23T15:08:00Z",
    "url": "https://example.com/global/messages",
    "type": "global",
    "event": "messages",
    "message_type": "text",
    "status_code": 502,
    "attempts": 3,
    "error": "webhook returned non-success status: 502 Bad Gateway",
    "payload": { "EventType": "messages", "token": "instance-token" }
  }
]
```

The `type` field is `"global"` here (vs `"local"` on `/webhook/errors`).

**Errors:** `401` (`Unauthorized`), `403` (`This is a public demo server. This endpoint has been disabled.`).

---

## GET /sse

**Server-Sent Events (SSE)** stream for receiving events in real time over a long-lived HTTP connection. Unlike webhooks, SSE is client-initiated and does not require a publicly reachable URL — great for local dev, admin dashboards or browser EventSource consumers.

### How it works

1. Client opens a persistent `GET /sse` request.
2. The server keeps the connection open and writes events as `text/event-stream`.
3. Each event carries a JSON payload in the `data:` field.
4. Client consumes via browser `EventSource`, a Go client, Python `sseclient`, Node `eventsource`, etc.

### Auth

Auth happens via **query string** (not a header) so it's compatible with the browser `EventSource` API:

- `token` (required) — instance token.
- `events` (required) — event types to subscribe to.
- `excludeMessages` (optional) — message filters applied to the `messages` event.

### Query parameters

| Parameter | Required | Description |
|---|---|---|
| `token` | yes | Instance authentication token. |
| `events` | yes | Event types to receive. Supports two formats:<br>• Comma-separated: `?events=chats,messages`<br>• Repeated parameters: `?events=chats&events=messages` |
| `excludeMessages` | no | Message types to exclude from the `messages` event. Supports the same two formats:<br>• `?excludeMessages=poll,reaction`<br>• `?excludeMessages=poll&excludeMessages=reaction` |

### Available events on SSE

Per the spec, SSE lists: `connection`, `history`, `messages`, `messages_update`, `call`, `contacts`, `presence`, `groups`, `labels`, `chats`, `chat_labels`, `blocks`. (No `newsletter_messages`, no `sender`.)

### curl example

```bash
curl -N "https://YOUR_INSTANCE.uazapi.com/sse?token=INSTANCE_TOKEN&events=chats,messages&excludeMessages=poll,reaction"
```

Use `-N` (or `--no-buffer`) so curl does not buffer and you see events live.

### Browser EventSource example

```javascript
const eventSource = new EventSource(
  'https://YOUR_INSTANCE.uazapi.com/sse?token=SEU_TOKEN&events=chats,messages'
);

eventSource.onmessage = function (event) {
  const data = JSON.parse(event.data);
  console.log('Novo evento:', data);
};

eventSource.onerror = function (error) {
  console.error('Erro na conexão SSE:', error);
};
```

### Event payload shape

Each SSE `data:` frame is a JSON object like:

```json
{
  "type": "message",
  "data": {
    "id": "3EB0538DA65A59F6D8A251",
    "from": "5511999999999@s.whatsapp.net",
    "to": "5511888888888@s.whatsapp.net",
    "text": "Olá!",
    "timestamp": 1672531200000
  }
}
```

`type` mirrors the event name; `data` carries the event body (same structure a webhook POST body would carry).

### Gotchas

- **Auth on the query string.** Because `EventSource` cannot set custom headers, SSE authentication uses `?token=...` rather than the `token` header.
- **Long-lived connection.** Make sure your HTTP client / proxy does not apply a short idle-read timeout. On curl use `-N`.
- **No `newsletter_messages`.** To get channel posts in real time, use a per-instance `/webhook` with `events: ["newsletter_messages"]`. SSE does not emit them.
- **Reconnection.** Standard `EventSource` auto-reconnects on connection drop; other clients should implement exponential backoff + resume with the same `token` + `events`.
- **One connection per consumer.** Open a single SSE stream per process; multiplex events in your client code.
- **Filters only apply to `messages`.** `excludeMessages` prunes the `messages` stream — other event types are unaffected.

---

## Summary: when to use which

| Use case | Best fit |
|---|---|
| Production webhook for a single instance, with filtering and URL routing | `/webhook` (simple mode) |
| Multiple destinations per instance (e.g. separate URLs per event) | `/webhook` (advanced mode with `action: add`) |
| Central ingestion across all instances on the server | `/globalwebhook` |
| Local dev, browser dashboards, or ephemeral consumers without a public URL | `/sse` |
| Diagnosing delivery failures (instance webhook) | `/webhook/errors` |
| Diagnosing delivery failures (global webhook) | `/globalwebhook/errors` |

**Always** include `"excludeMessages": ["wasSentByApi"]` on any webhook whose automation sends messages via the API — it is the single biggest source of loops in UAZAPI integrations.
