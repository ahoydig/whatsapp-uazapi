# UAZAPI Reference — Message Async & Actions

Endpoints for managing the async send queue and for acting on existing messages (download, find, history sync, mark read, react, delete, edit).

- **Base URL:** `https://YOUR_INSTANCE.uazapi.com`
- **Auth header:** `token: <INSTANCE_TOKEN>` (raw value, no `Bearer` prefix)
- **Content-Type:** `application/json`

> Distinction from `/send/*` endpoints (file `02`): the `/send/*` family actually dispatches new messages. The endpoints here either **inspect/control the async send queue** (`/message/async`) or **act on messages that already exist** (download, search, react, delete, edit, mark read, request history).

---

## Mensagem Async

The `async=true` queue is an internal per-instance queue used when you submit sends with the async flag enabled. These endpoints only affect **that** queue — they do **not** touch `/sender/*` campaigns or successfully delivered messages.

### GET /message/async — Consultar fila async de envio direto

Returns a simple summary of the current async send queue for the authenticated instance. Use it to check whether the queue is idle, processing, or waiting for a WhatsApp session before dispatching more async sends.

**Request body:** none.

**Success response (`200`):**

```json
{
  "response": "Async queue status",
  "instanceId": "inst_abc123",
  "queue": {
    "status": "waiting_connection",
    "pending": 3,
    "processingNow": true,
    "acceptingNewMessages": true,
    "sessionReady": false,
    "resetting": false
  }
}
```

| Field | Type | Description |
|-------|------|-------------|
| `queue.status` | string | `idle`, `queued`, `processing`, `waiting_connection`, or `resetting` |
| `queue.pending` | integer | Estimated total pending messages |
| `queue.processingNow` | boolean | Worker is currently handling a job |
| `queue.acceptingNewMessages` | boolean | Queue accepts new async sends |
| `queue.sessionReady` | boolean | WhatsApp session ready to dispatch |
| `queue.resetting` | boolean | Queue paused by a reset/clear |

**curl:**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/message/async" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Errors:** `401` invalid/missing token · `500` internal error (body contains `error`, `instanceId`).

**Gotchas**
- Scope is limited to the *direct async send queue*. Bulk sender campaigns are reported elsewhere.
- `sessionReady=false` combined with a large `pending` value means queued messages are blocked until WhatsApp reconnects.

---

### DELETE /message/async — Limpar fila async de envio direto

Cancels the entire async send queue for the instance and marks every pending async message as `Canceled`. Use it to abort a stuck backlog without touching already-delivered messages or sender campaigns.

Flow executed server-side:
1. Pause the internal worker.
2. Drain in-memory and overflow jobs.
3. Mark persisted `Queued` backlog as `Canceled`.
4. Re-open the queue for new sends.

**Request body:** none.

**Success response (`200`):**

```json
{
  "response": "Async queue cleared",
  "instanceId": "inst_abc123",
  "stats": {
    "trackedJobsCleared": 3,
    "bufferedJobsMarkedCanceled": 2,
    "drainedChannelJobs": 1,
    "clearedOverflowJobs": 1,
    "persistedQueuedCanceled": 5
  }
}
```

| `stats` field | Meaning |
|---------------|---------|
| `trackedJobsCleared` | Tracked IDs removed from in-memory queue |
| `bufferedJobsMarkedCanceled` | In-memory jobs flipped to `Canceled` |
| `drainedChannelJobs` | Jobs removed from the main queue channel |
| `clearedOverflowJobs` | Jobs removed from the overflow backlog |
| `persistedQueuedCanceled` | DB rows moved from `Queued` to `Canceled` |

**curl:**

```bash
curl -X DELETE "https://YOUR_INSTANCE.uazapi.com/message/async" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Errors:**
- `401` invalid/missing token.
- `409` queue could not be cleared because the instance is resetting or an in-flight send did not drain in time (`error: "async queue did not drain before reset"`).
- `500` internal error.

**Gotchas**
- Only affects async=true sends. Already-delivered messages and `/sender/*` campaigns remain untouched.
- If you see `409`, retry after the reset finishes; do not loop aggressively.

---

## Ações na mensagem e Buscar

Every endpoint below operates on **existing** messages (messages already sent by or received in the instance). Message IDs can be obtained from webhooks/SSE events, from `/message/find`, or from the response of a previous `/send/*` call.

### POST /message/download — Baixar arquivo de uma mensagem

Downloads the media asset (image, video, audio, document, sticker) attached to a message. Can also transcribe audio via OpenAI and/or fetch the quoted-message media instead of the main one.

**Request body fields:**

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `id` | string | yes | — | Message ID containing the media |
| `return_base64` | boolean | no | `false` | Return file content encoded as base64 |
| `generate_mp3` | boolean | no | `true` | For audio, `true`=MP3, `false`=OGG |
| `return_link` | boolean | no | `true` | Save and return a public URL to the file |
| `transcribe` | boolean | no | `false` | Transcribe audio to text (requires OpenAI key) |
| `openai_apikey` | string | no | — | OpenAI key for transcription (persisted on instance for later calls) |
| `download_quoted` | boolean | no | `false` | Download the media of the quoted message instead of the main one (useful for WhatsApp status replies) |

**curl:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/download" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "7EB0F01D7244B421048F0706368376E0",
    "generate_mp3": true,
    "transcribe": true,
    "return_link": true
  }'
```

**Success response (`200`):**

```json
{
  "fileURL": "https://api.exemplo.com/files/arquivo.mp3",
  "mimetype": "audio/mpeg",
  "base64Data": "UklGRkj...",
  "transcription": "Texto transcrito"
}
```

Only `mimetype` is guaranteed; `fileURL`, `base64Data`, `transcription` appear depending on the flags you sent.

**Errors:** `400` unsupported media / no media in message · `401` invalid token · `404` message not found / no quoted message found · `500` failed to download media.

**Gotchas**
- **Media retention:** files stay in UAZAPI storage for ~2 days. After that, the returned URL expires and the next download call is pulled from Meta's CDN (slower).
- Setting `openai_apikey` once persists it on the instance; later calls can just use `transcribe: true`.
- `download_quoted=true` is the idiomatic way to fetch the original WhatsApp status a customer replied to — it gives you the context of the conversation (e.g., which promotion they asked about).
- Audio defaults to MP3; flip `generate_mp3` to `false` if you need the original OGG/Opus.

---

### POST /message/find — Buscar mensagens em um chat

Searches stored messages with multiple filters. Use it to fetch a conversation window, look up a specific ID, or find messages tagged by a tracking system (Chatwoot, custom CRM, etc.). Results are ordered by date (newest first).

**Request body fields (all optional — combine as needed):**

| Field | Type | Description |
|-------|------|-------------|
| `id` | string | Exact message ID (e.g. `user123:r3EB0538`) |
| `chatid` | string | Chat JID (e.g. `5511999999999@s.whatsapp.net`) |
| `track_source` | string | Tracking source tag (e.g. `chatwoot`) |
| `track_id` | string | Tracking ID inside that source |
| `limit` | integer | Max messages to return. Min `1`, default `100` |
| `offset` | integer | Pagination offset. Default `0` (newest first) |

**curl — fetch last 20 messages of a chat:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/find" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "chatid": "5511999999999@s.whatsapp.net",
    "limit": 20,
    "offset": 0
  }'
```

**curl — lookup by exact ID:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/find" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "id": "user123:r3EB0538" }'
```

**curl — tracking lookup with pagination:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/find" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "track_source": "chatwoot",
    "track_id": "conv_123456",
    "limit": 50,
    "offset": 100
  }'
```

**Success response (`200`):**

```json
{
  "returnedMessages": 20,
  "messages": [ { "...Message schema..." } ],
  "limit": 20,
  "offset": 0,
  "nextOffset": 20,
  "hasMore": true
}
```

`messages[]` follows the shared `Message` schema from the spec.

**Errors:** `400` invalid params · `401` invalid/expired token · `404` chat not found · `500` internal error.

**Gotchas**
- Pagination is index-based via `offset`/`limit`. Use the returned `nextOffset` and `hasMore` to walk history.
- You can pass several filters together (e.g. `chatid` + `track_source`) to AND them.
- The message ID format `owner:messageid` (e.g. `user123:r3EB0538`) is canonical — both halves are persisted, and callers that only have the short `messageid` from a webhook can still pass it directly.

---

### POST /message/history-sync — Solicitar histórico sob demanda de um chat

Asks WhatsApp to resync older messages from a specific chat. Messages don't come back synchronously; instead they arrive asynchronously via webhook/SSE events of type `history` and also become available via `/message/find`.

**Request body fields:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `number` | string | yes | Full chat JID (e.g. `5511999999999@s.whatsapp.net`) |
| `messageid` | string | no | Reference message ID — history is fetched **backwards** from it |
| `count` | integer | no | Desired message count, `1`–`100` |

**curl — history before a specific anchor:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/history-sync" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "messageid": "3EB01234567890ABCDEF",
    "count": 20
  }'
```

**curl — reuse the locally stored anchor:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/history-sync" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "count": 50
  }'
```

**Success response (`200`):**

```json
{
  "success": true,
  "message": "History sync request sent. Messages will be received as history sync events.",
  "details": { }
}
```

**Errors:** `400` invalid payload / missing anchor (`error: "number is required"`) · `500` internal error (e.g. `Failed to request history: connection closed`).

**Gotchas**
- **Recovery is not guaranteed instantly** — WhatsApp may only actually deliver the history after the owner opens WhatsApp on the phone or keeps it running in the background.
- `messageid` is an **anchor**, not a target. The API fetches messages **older** than it. To grab exactly one specific message `X`, pass the ID of the message immediately after `X` with `count=1`.
- If you omit `messageid`, UAZAPI uses the oldest message it already knows about for that chat as the anchor.
- `count` is capped at `100`.
- Consume the resulting messages via your webhook/SSE handler for `history` events or by polling `/message/find`.

---

### POST /message/markread — Marcar mensagens como lidas

Marks one or more messages as read, syncing the read receipt with WhatsApp and other paired devices.

**Request body fields:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string[] | yes | Array of message IDs to mark as read |

**curl:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/markread" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": [
      "62AD1AD844E518180227BF68DA7ED710",
      "ECB9DE48EB41F77BFA8491BFA8D6EF9B"
    ]
  }'
```

**Success response (`200`):**

```json
{
  "results": [
    { "message_id": "62AD1AD844E518180227BF68DA7ED710", "status": "success" },
    { "message_id": "ECB9DE48EB41F77BFA8491BFA8D6EF9B", "status": "error", "error": "Message not found" }
  ]
}
```

Each entry reports `status: "success" | "error"` independently, so a 200 does not mean every ID succeeded — iterate over `results`.

**Errors:** `400` missing/empty `id` list (`error: "Missing Id in Payload"`) · `401` unauthorized · `500` internal error.

**Gotchas**
- Always pass an **array**, even for a single ID.
- Partial failures are reported in the `results` array, not via HTTP status.

---

### POST /message/react — Enviar reação a uma mensagem

Adds or removes an emoji reaction on a specific message. Pass an empty string in `text` to clear the current reaction.

**Request body fields:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `number` | string | yes | Chat JID (e.g. `5511999999999@s.whatsapp.net`) |
| `text` | string | yes | Unicode emoji (single codepoint/sequence), or empty string `""` to remove the reaction |
| `id` | string | yes | ID of the message to react to |

**curl — add reaction (thumbs-up):**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/react" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "text": "\ud83d\udc4d",
    "id": "3EB0538DA65A59F6D8A251"
  }'
```

**curl — remove reaction:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/react" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "text": "",
    "id": "3EB0538DA65A59F6D8A251"
  }'
```

**Success response (`200`):**

```json
{
  "id": "owner:generated_message_id",
  "messageid": "generated_message_id",
  "content": { },
  "messageTimestamp": 1672531200000,
  "messageType": "reaction",
  "status": "Pending",
  "owner": "instance_owner"
}
```

**Errors:** `400` missing fields / unsupported emoji (`error: "Missing Id in Payload"`) · `401` no session · `404` message not found · `500` internal error.

**Gotchas**
- `text` must be a **single Unicode emoji**. Multi-emoji strings are not supported.
- Only messages **sent by other users** can be reacted to (you cannot react to your own messages in WhatsApp).
- Messages older than **7 days** cannot receive new reactions.
- Each user can only have **one active reaction per message** — sending a second one replaces the first.

---

### POST /message/delete — Apagar Mensagem Para Todos

Deletes a message for all participants in the conversation (WhatsApp's "delete for everyone"). Works in 1:1 chats and groups, for messages you sent or received. Emits a `messages_update` webhook event and flips the stored status to `Deleted`.

**Request body fields:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string | yes | ID of the message to delete. Accepts either the full `owner:messageid` form or the short `messageid` |

**curl:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/delete" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "3EB0538DA65A59F6D8A251"
  }'
```

**Success response (`200`):**

```json
{
  "timestamp": "2026-04-07T14:22:00Z",
  "id": "3EB0538DA65A59F6D8A251"
}
```

**Errors:** `400` invalid payload / invalid chat or sender ID · `401` missing token · `404` message not found · `500` internal error or session not started (`error: "No session"`).

**Gotchas**
- If the ID contains `:` it is treated as already fully-qualified (`owner:messageid`); otherwise it is concatenated with the instance owner before the lookup.
- For newsletter/channel messages use `POST /newsletter/messages/delete` instead — this endpoint is only for regular chats and groups.
- Deletion fires a `messages_update` webhook so downstream systems can mirror the state.

---

### POST /message/edit — Edita uma mensagem enviada

Edits the content of a message previously sent **by this instance** using WhatsApp's native edit feature. Triggers SSE/webhook events automatically.

**Request body fields:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string | yes | ID of the message to edit. Accepts `owner:messageid` or just `messageid` |
| `text` | string | yes | New text content |

**curl:**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/edit" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "3A12345678901234567890123456789012",
    "text": "Texto editado da mensagem"
  }'
```

**Success response (`200`):**

```json
{
  "id": "5511999999999:3A12345678901234567890123456789012",
  "messageid": "3A12345678901234567890123456789012",
  "content": "Texto editado da mensagem",
  "messageTimestamp": 1704067200000,
  "messageType": "text",
  "status": "Pending",
  "owner": "5511999999999"
}
```

**Errors:** `400` invalid payload · `401` no active session (`error: "No session"`) · `404` message not found · `500` internal error (e.g. `Error fetching message from database`).

**Gotchas**
- **You can only edit messages sent by the instance itself.** Inbound messages or messages from other accounts cannot be edited.
- WhatsApp enforces an **edit time window** (around 15 minutes after the original send). Past that window the edit is rejected by WhatsApp and you will get an error.
- The edit generates a **new message ID**; the response returns the new `id`/`messageid` along with the edited content.
- For newsletter/channel messages use `POST /newsletter/messages/edit` instead.
- Only text content is editable — you cannot swap out media with this endpoint.

---

## Quick reference

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/message/async` | GET | Inspect async send queue status |
| `/message/async` | DELETE | Cancel the async send queue |
| `/message/download` | POST | Download / transcribe media from a message |
| `/message/find` | POST | Search messages by chat, ID, or tracking metadata |
| `/message/history-sync` | POST | Request older WhatsApp history (async, via webhook) |
| `/message/markread` | POST | Mark one or more messages as read |
| `/message/react` | POST | Add or remove an emoji reaction |
| `/message/delete` | POST | Delete a message for everyone |
| `/message/edit` | POST | Edit a text message sent by the instance |
