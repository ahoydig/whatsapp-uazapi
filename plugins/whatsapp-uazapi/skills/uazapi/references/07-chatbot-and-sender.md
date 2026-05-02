# UAZAPI — Chatbot and Sender Reference

This file documents the UAZAPI endpoints for the built-in WhatsApp chatbot system and the bulk sender (mass messaging campaigns).

## How the Chatbot System Works (Concept)

UAZAPI ships with a small chatbot runtime that lives inside each WhatsApp instance. The pieces fit together like this:

1. **Agent** (`/agent/edit`, `/agent/list`) — an AI persona. An Agent has a `name`, a `provider` (openai/anthropic/gemini/deepseek), a `model`, an `apikey`, a `basePrompt` and generation tuning (`temperature`, `maxTokens`, etc.). It also has conversation behavior settings: typing delay, max message length, context window. The Agent is the "brain" that receives incoming messages and produces replies.
2. **Knowledge** (`/knowledge/edit`, `/knowledge/list`) — RAG-style documents attached to the agent. Content can be raw text, a public URL, base64, or an uploaded file (PDF, CSV, TXT, HTML). UAZAPI automatically vectorizes the content; the agent retrieves relevant chunks when answering.
3. **Functions** (`/function/edit`, `/function/list`) — tool-calling definitions (like OpenAI functions). Each function describes an external HTTP endpoint (`method`, `endpoint`, `headers`, `body`, `parameters`). The agent can call these functions during a conversation. Placeholders use `{{variable}}` syntax and must map to declared parameters.
4. **Triggers** (`/trigger/edit`, `/trigger/list`) — the activation layer. A trigger decides WHEN and FOR WHOM an agent runs: by keyword (`wordsToStart`), by lead field condition (`lead_field` + `lead_operator` + `lead_value`), with optional `priority`, `ignoreGroups`, and `responseDelay_seconds`. A single trigger binds to one `agent_id` (or `flow_id` / `quickReply_id`).

So the full chain is: **incoming WhatsApp message → trigger evaluates conditions → matched trigger activates an agent → agent uses basePrompt + knowledge (RAG) + functions (tools) → response sent back**.

## How Sender Works (Concept)

**Sender** is a completely separate subsystem for **outbound mass messaging campaigns**. It has nothing to do with the chatbot. You submit a list of numbers and message(s), UAZAPI queues them into a "folder" (campaign) and dispatches them with randomized delays between `delayMin` and `delayMax`. You can pause, resume, delete, list, and inspect campaigns.

- `/sender/simple` — one message template, many recipients.
- `/sender/advanced` — many different messages to many recipients in one queue.
- `/sender/edit` — stop/continue/delete a campaign.
- `/sender/cleardone`, `/sender/clearall` — cleanup.
- `/sender/listfolders`, `/sender/listmessages` — inspection.

## Auth

Every request in this file requires the instance token header:

```
token: YOUR_INSTANCE_TOKEN
```

Base URL throughout: `https://YOUR_INSTANCE.uazapi.com`.

---

## 1. Chatbot Agents

### POST /agent/edit — Create or Update Agent

Creates a new AI agent when `id` is empty, updates an existing one when `id` is set, deletes when `delete: true`.

**Request body fields**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | no | Agent ID. Empty to create, set to update/delete. |
| `delete` | boolean | no | If `true`, deletes the agent referenced by `id`. |
| `agent` | object | yes | Agent configuration (see below). |

**`agent` object**

| Field | Type | Required | Description |
|---|---|---|---|
| `name` | string | yes | Display name of the agent. |
| `provider` | string | yes | One of `openai`, `anthropic`, `gemini`, `deepseek`, `custom`. |
| `model` | string | yes | Model ID for the provider (e.g. `gpt-4o-mini`, `claude-3-5-sonnet-latest`, `gemini-1.5-pro`, `deepseek-chat`). |
| `apikey` | string | yes | API key for the chosen provider. |
| `basePrompt` | string | no | System prompt / persona instructions. |
| `maxTokens` | integer | no | Max tokens per reply. |
| `temperature` | integer | no | Creativity 0-100 (0 conservative, 100 very creative). |
| `diversityLevel` | integer | no | Response diversity 0-100. |
| `frequencyPenalty` | integer | no | Repetition penalty 0-100. |
| `presencePenalty` | integer | no | Topic-focus penalty 0-100. |
| `signMessages` | boolean | no | Prefix replies with the agent signature. |
| `readMessages` | boolean | no | Mark incoming messages as read before replying. |
| `maxMessageLength` | integer | no | Max characters per outgoing message. |
| `typingDelay_seconds` | integer | no | Simulated typing delay. |
| `contextTimeWindow_hours` | integer | no | Sliding window of conversation history to keep. |
| `contextMaxMessages` | integer | no | Max messages included as context. |
| `contextMinMessages` | integer | no | Minimum messages required before responding. |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/agent/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "",
    "delete": false,
    "agent": {
      "name": "Sara - Suporte TechShop",
      "provider": "openai",
      "apikey": "sk-proj-XXXXXXXXXXXX",
      "model": "gpt-4o-mini",
      "basePrompt": "Voce e a Sara, atendente de suporte da TechShop. Seja cordial e objetiva.",
      "temperature": 40,
      "maxTokens": 2000,
      "diversityLevel": 50,
      "frequencyPenalty": 30,
      "presencePenalty": 20,
      "signMessages": true,
      "readMessages": true,
      "maxMessageLength": 500,
      "typingDelay_seconds": 3,
      "contextTimeWindow_hours": 24,
      "contextMaxMessages": 50,
      "contextMinMessages": 3
    }
  }'
```

**Response (200 updated / 201 created)** — returns the full `ChatbotAIAgent` object:

```json
{
  "id": "ref2ed7ab21d4ea",
  "name": "Sara - Suporte TechShop",
  "provider": "openai",
  "model": "gpt-4o-mini",
  "apikey": "sk-proj-XXXX",
  "basePrompt": "Voce e a Sara...",
  "temperature": 40,
  "maxTokens": 2000,
  "signMessages": true,
  "readMessages": true,
  "owner": "owner_id",
  "created": "2026-04-07T12:00:00Z",
  "updated": "2026-04-07T12:00:00Z"
}
```

**Errors**

| Code | Meaning |
|---|---|
| 400 | Missing required fields |
| 401 | No session / invalid token |
| 404 | Agent not found (when updating/deleting) |
| 500 | Failed to create agent |

**Gotchas**
- `apikey` is sensitive and belongs to the external provider (OpenAI / Anthropic / etc), not to UAZAPI.
- Temperature is **0-100 scale**, not 0-1 like native LLM SDKs.
- Changing `model` mid-conversation can break context if the new model has a smaller window.

---

### GET /agent/list — List All Agents

Returns every agent configured for the current instance.

**curl example**

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/agent/list \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)** — array of `ChatbotAIAgent`:

```json
[
  {
    "id": "ref2ed7ab21d4ea",
    "name": "Sara - Suporte TechShop",
    "provider": "openai",
    "model": "gpt-4o-mini",
    "temperature": 40,
    "created": "2026-04-07T12:00:00Z"
  }
]
```

**Errors**: 401 No session, 500 Failed to fetch agents.

---

## 2. Triggers

### POST /trigger/edit — Create / Update / Delete Trigger

Triggers decide when a chatbot Agent (or flow / quickreply) fires. Create with empty `id`, update with existing `id`, delete with `delete: true`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | no | Trigger ID. Empty to create; required to update/delete. |
| `delete` | boolean | no | Deletes when true. |
| `trigger` | object | yes | Trigger definition (see below). |

**`trigger` object**

| Field | Type | Required | Description |
|---|---|---|---|
| `active` | boolean | no | Whether the trigger is enabled (default `true`). |
| `type` | string | yes | `agent`, `quickreply`, or `flow`. |
| `agent_id` | string | conditional | Required when `type=agent`. |
| `flow_id` | string | conditional | Required when `type=flow`. |
| `quickReply_id` | string | conditional | Required when `type=quickreply`. |
| `ignoreGroups` | boolean | no | Skip group chats (default `true`). |
| `lead_field` | string | no | Lead field to evaluate: `lead_name`, `lead_fullName`, `lead_email`, `lead_personalid`, `lead_status`, `lead_tags`, `lead_notes`, `lead_isTicketOpen`, `lead_field01`..`lead_field20`. |
| `lead_operator` | string | no | `equals`, `not_equals`, `contains`, `not_contains`, `greater`, `less`, `empty`, `not_empty`. |
| `lead_value` | string | no | Value used with `lead_field` + `lead_operator`. |
| `priority` | integer | no | Higher priority wins when multiple triggers match (default 0). |
| `wordsToStart` | string | no | Pipe-separated keywords that start the trigger, e.g. `ola\|oi\|iniciar`. |
| `responseDelay_seconds` | integer | no | Wait before activating the trigger. |

**curl example — create**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/trigger/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "",
    "delete": false,
    "trigger": {
      "active": true,
      "type": "agent",
      "agent_id": "ref2ed7ab21d4ea",
      "ignoreGroups": true,
      "lead_field": "lead_status",
      "lead_operator": "equals",
      "lead_value": "novo",
      "priority": 10,
      "wordsToStart": "ola|oi|iniciar",
      "responseDelay_seconds": 6
    }
  }'
```

**curl example — delete**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/trigger/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"id": "r7ab21d4", "delete": true, "trigger": {"type": "agent", "agent_id": "ref2ed7ab21d4ea"}}'
```

**Response (200/201)** — returns the `ChatbotTrigger` object with id, timestamps, owner.

**Errors**: 400 invalid body, 404 trigger not found, 500 server error.

**Gotchas**
- When multiple triggers match the same incoming message, only the one with the **highest `priority`** runs (ties break randomly).
- `wordsToStart` uses `|` as separator (pipe), not comma.
- `ignoreGroups=true` is the default — set to `false` only if you explicitly want the bot to talk in group chats.
- `lead_field01`..`lead_field20` are custom lead fields; use `lead_status`, `lead_tags`, etc. for standard fields.

---

### GET /trigger/list — List Triggers

Returns all triggers for the current instance.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/trigger/list \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)** — array of `ChatbotTrigger`.

**Errors**: 401 No session, 500 Failed to fetch triggers.

---

## 3. Knowledge Base

### POST /knowledge/edit — Create / Update / Delete Knowledge

Adds knowledge chunks the agent can retrieve via semantic search. Content can be raw text, a public URL, base64-encoded file data, or an uploaded file. Supported file formats: PDF, CSV, TXT, HTML. UAZAPI auto-detects format and vectorizes content.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | no | Knowledge ID. Empty to create. |
| `delete` | boolean | no | If true, deletes entry. |
| `knowledge` | object | yes | Knowledge definition (see below). |
| `fileType` | string | no | One of `pdf`, `txt`, `html`, `csv` — only when the file type is not detectable from the URL/extension. |

**`knowledge` object**

| Field | Type | Required | Description |
|---|---|---|---|
| `active` | boolean | no | Enables this knowledge item. |
| `tittle` | string | yes | **Note the spelling `tittle` (not `title`)** — identifier/title. |
| `content` | string | yes | Raw text, public URL, or base64-encoded file payload. |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/knowledge/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "",
    "delete": false,
    "knowledge": {
      "active": true,
      "tittle": "FAQ Horario Atendimento",
      "content": "Atendemos de segunda a sexta, 9h as 18h. Sabado 9h as 13h. Domingo fechado."
    }
  }'
```

**curl example — from a public PDF URL**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/knowledge/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "",
    "delete": false,
    "fileType": "pdf",
    "knowledge": {
      "active": true,
      "tittle": "Catalogo Produtos 2026",
      "content": "https://cdn.example.com/catalogo-2026.pdf"
    }
  }'
```

**Response (200/201)** — returns a `ChatbotAIKnowledge` object:

```json
{
  "id": "r1a2b3c4",
  "active": true,
  "tittle": "FAQ Horario Atendimento",
  "content": "Atendemos de segunda a sexta...",
  "vectorStatus": "processing",
  "isVectorized": false,
  "lastVectorizedAt": 0,
  "priority": 0,
  "created": "2026-04-07T12:00:00Z",
  "updated": "2026-04-07T12:00:00Z"
}
```

**Errors**: 400 invalid request, 404 not found, 500 internal error.

**Gotchas**
- The field is literally spelled **`tittle`** in the API — typo is baked into the schema.
- Public URLs must be reachable by UAZAPI's servers (no intranet URLs).
- Base64 payloads should include the full encoded file.
- `isVectorized=false` right after creation is normal — processing is async, check `vectorStatus` / `lastVectorizedAt` later.
- Knowledge is shared per instance and all agents in that instance can access it.

---

### GET /knowledge/list — List Knowledge

Returns all knowledge items stored for the current instance.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/knowledge/list \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)** — array of `ChatbotAIKnowledge`.

**Errors**: 401 missing/invalid token, 500 internal error.

---

## 4. Functions (Tool Calling)

Functions let the agent make HTTP calls to your own APIs during a conversation. The agent decides when to invoke them and fills placeholder parameters from user conversation.

### POST /function/edit — Create / Update / Delete Function

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | yes | Empty to create, set to update/delete. |
| `delete` | boolean | yes | Deletes when true. |
| `function` | object | yes | Function definition (see below). |

**`function` object**

| Field | Type | Required | Description |
|---|---|---|---|
| `name` | string | yes | Unique, no spaces or special chars (e.g. `createProduct`). |
| `description` | string | yes | What the function does — used by the LLM to decide when to call it. |
| `active` | boolean | no | Default `false`. Auto-disables on validation errors. |
| `method` | string | yes | `GET`, `POST`, `PUT`, `DELETE`, `PATCH`. |
| `endpoint` | string | yes | Full URL. Supports `{{variable}}` placeholders. |
| `headers` | object | no | Request headers. Supports placeholders. |
| `body` | object | no | Request body for POST/PUT/PATCH. Supports placeholders. |
| `parameters` | array of `Parameter` | no | Parameter definitions (see below). |

**`parameter` object**

| Field | Type | Required | Description |
|---|---|---|---|
| `name` | string | yes | Parameter name (matches `{{name}}` placeholders). |
| `type` | string | yes | `string`, `number`, `integer`, `boolean`, `array`, `object`. |
| `description` | string | yes | Describes what the param is (fed to LLM). |
| `required` | boolean | no | Whether param is mandatory. |
| `enum` | string | no | Comma-separated allowed values (for `string` type). |
| `minimum` | number | no | Min value for numeric types. |
| `maximum` | number | no | Max value for numeric types. |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/function/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "",
    "delete": false,
    "function": {
      "name": "createProduct",
      "description": "Cria um novo produto no catalogo com nome, preco e categoria",
      "active": true,
      "method": "POST",
      "endpoint": "https://api.store.com/v1/products",
      "headers": {
        "Authorization": "Bearer {{apiKey}}",
        "Content-Type": "application/json"
      },
      "body": {
        "name": "{{productName}}",
        "price": "{{price}}",
        "category": "{{category}}"
      },
      "parameters": [
        {"name": "apiKey", "type": "string", "description": "API key", "required": true},
        {"name": "productName", "type": "string", "description": "Nome do produto", "required": true},
        {"name": "price", "type": "number", "description": "Preco em reais", "required": true, "minimum": 0.01},
        {"name": "category", "type": "string", "description": "Categoria", "required": true, "enum": "electronics,clothing,books"}
      ]
    }
  }'
```

**Response (200/201)** — returns a `ChatbotAIFunction` object:

```json
{
  "id": "fn_abc123",
  "name": "createProduct",
  "description": "Cria um novo produto...",
  "active": true,
  "method": "POST",
  "endpoint": "https://api.store.com/v1/products",
  "headers": "{\"Authorization\":\"Bearer {{apiKey}}\"}",
  "body": "{...}",
  "parameters": "[...]",
  "undocumentedParameters": "",
  "header_error": false,
  "body_error": false,
  "created": "2026-04-07T12:00:00Z"
}
```

**Errors**: 400 validation error, 404 function not found, 500 internal error.

**Gotchas**
- Placeholders in `endpoint`/`headers`/`body` are **case-sensitive** — `{{apiKey}}` and `{{apikey}}` are different.
- Every placeholder **must** have a matching parameter in `parameters`, or the function auto-deactivates and the placeholder shows up in `undocumentedParameters`.
- Validation errors set `header_error` / `body_error` flags and flip `active=false` automatically.
- The `description` and parameter `description` fields are consumed by the LLM — write them as if documenting for another developer.
- `enum` is a single comma-separated string, NOT an array (e.g. `"electronics,clothing,books"`).
- In the response, `headers`/`body`/`parameters` come back as stringified JSON, not nested objects.

---

### GET /function/list — List Functions

Returns all functions configured for the current instance.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/function/list \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)** — array of `ChatbotAIFunction`.

**Errors**: 500 internal error.

---

## 5. Sender (Mass Campaigns)

Sender endpoints are a **separate subsystem** from the chatbot. They queue outbound messages with randomized delays.

### POST /sender/simple — Create Simple Campaign

Creates a campaign where the **same message** is sent to many recipients.

**Request body (top-level)**

| Field | Type | Required | Description |
|---|---|---|---|
| `numbers` | string[] | yes | Recipient JIDs or numbers, e.g. `5511999999999@s.whatsapp.net`. |
| `type` | string | yes | Message type: `text`, `image`, `video`, `videoplay`, `audio`, `document`, `contact`, `location`, `list`, `button`, `poll`, `carousel`. |
| `delayMin` | integer | yes | Min delay between sends (seconds, >=1). |
| `delayMax` | integer | yes | Max delay between sends (seconds, >=1). |
| `scheduled_for` | integer | yes | Unix timestamp in **milliseconds**, OR minutes from now. |
| `folder` | string | no | Campaign/folder name. |
| `info` | string | no | Campaign description/info. |
| `delay` | integer | no | Fixed delay (overrides min/max). |
| `mentions` | string | no | JSON string of mentions. |
| `text` | string | no | Text body / media caption. |
| `linkPreview` | boolean | no | Enable link preview on text. |
| `linkPreviewTitle` | string | no | Custom preview title. |
| `linkPreviewDescription` | string | no | Custom preview description. |
| `linkPreviewImage` | string | no | Preview image URL or base64. |
| `linkPreviewLarge` | boolean | no | Large preview toggle. |
| `file` | string | no | Media URL (for image/video/audio/document). |
| `docName` | string | no | Filename (for document). |
| `fullName` | string | no | Contact full name. |
| `phoneNumber` | string | no | Contact phone. |
| `organization` | string | no | Contact organization. |
| `email` | string | no | Contact email. |
| `url` | string | no | Contact URL. |
| `latitude` | number | no | Location latitude. |
| `longitude` | number | no | Location longitude. |
| `name` | string | no | Location name. |
| `address` | string | no | Location address. |
| `footerText` | string | no | Footer for list/button/poll/carousel. |
| `buttonText` | string | no | Button label for list/button/poll/carousel. |
| `listButton` | string | no | List button text (list type). |
| `selectableCount` | integer | no | Selectable options count (poll type). |
| `choices` | string[] | no | Options for list/button/poll/carousel. Carousel uses `[text]`, `{image}`, `label\|action` format. |
| `imageButton` | string | no | Button image URL (button type). |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/sender/simple \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "numbers": ["5511999999999@s.whatsapp.net", "5511888888888@s.whatsapp.net"],
    "type": "text",
    "folder": "Campanha Abril 2026",
    "info": "Promocao de Pascoa",
    "delayMin": 10,
    "delayMax": 30,
    "scheduled_for": 1712534400000,
    "text": "Oi! Aproveite 30% OFF na nossa loja ate domingo: https://loja.example.com"
  }'
```

**Response (200)**

```json
{
  "folder_id": "folder_abc123",
  "count": 2,
  "status": "queued"
}
```

**Errors**: 400 bad params, 401 auth, 409 campaign already exists, 500 internal error.

---

### POST /sender/advanced — Create Advanced Campaign

Queue a list of **different** messages to different recipients in one campaign. Each message object defines its own type and content.

**Request body (top-level)**

| Field | Type | Required | Description |
|---|---|---|---|
| `messages` | array of Message | yes | List of messages to enqueue. |
| `delayMin` | integer | no | Min delay between sends (seconds). |
| `delayMax` | integer | no | Max delay between sends (seconds). |
| `info` | string | no | Campaign info/description. |
| `scheduled_for` | integer | no | Unix ms timestamp or minutes-from-now. |

**`messages[]` item fields**

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Recipient number or JID. |
| `type` | string | yes | `text`, `image`, `document`, `audio`, `ptt`, `myaudio`, `sticker`, `video`, `videoplay`, `contact`, `location`, `poll`, `list`, `button`, `carousel`. |
| `text` | string | no | Text or media caption. |
| `file` | string | no | Media URL. |
| `docName` | string | no | Document filename. |
| `linkPreview`, `linkPreviewTitle`, `linkPreviewDescription`, `linkPreviewImage`, `linkPreviewLarge` | various | no | Link preview controls (text type). |
| `fullName`, `phoneNumber`, `organization`, `email`, `url` | string | no | Contact-type fields. |
| `latitude`, `longitude`, `name`, `address` | various | no | Location-type fields. |
| `footerText`, `buttonText`, `listButton`, `selectableCount`, `choices`, `imageButton` | various | no | Interactive message fields (list/button/poll/carousel). |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/sender/advanced \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "delayMin": 3,
    "delayMax": 6,
    "info": "Lancamento novo produto",
    "scheduled_for": 1,
    "messages": [
      {
        "number": "5511999999999",
        "type": "text",
        "text": "Oi Joao! Temos novidade pra voce."
      },
      {
        "number": "5511999999999",
        "type": "button",
        "text": "Promocao Especial! Confira nossas ofertas",
        "footerText": "Valido ate 30/04/2026",
        "imageButton": "https://example.com/banner.jpg",
        "choices": [
          "Ver Ofertas|https://loja.example.com/ofertas",
          "Falar com Vendedor|reply:vendedor",
          "Copiar Cupom|copy:PROMO2026"
        ]
      },
      {
        "number": "5511888888888",
        "type": "document",
        "file": "https://example.com/catalogo.pdf",
        "docName": "Catalogo.pdf"
      }
    ]
  }'
```

**Response (200)**

```json
{
  "folder_id": "folder_xyz789",
  "count": 3,
  "status": "queued"
}
```

**Errors**: 400 bad params (e.g. invalid number format), 401 invalid/missing token, 500 internal error.

**Gotchas**
- `scheduled_for: 1` means "1 minute from now"; large values (e.g. `1712534400000`) are interpreted as Unix ms timestamps.
- Interactive message `choices` use the format `Label|action` where action can be a URL, `reply:text`, or `copy:text`. Carousel uses `[text]`, `{image}`, `label|action` per card.
- Use `ptt` for WhatsApp voice-note style; `audio`/`myaudio` for regular audio file.

---

### POST /sender/edit — Control Campaign (stop / continue / delete)

Pause, resume, or delete a campaign. Operates by `folder_id`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `folder_id` | string | yes | Campaign ID (returned by `/sender/simple` or `/sender/advanced`). |
| `action` | string | yes | `stop` (pause), `continue` (resume), `delete`. |

**Action semantics**

- **stop** — pauses an active or scheduled campaign. Status → `paused`. Already-sent messages unaffected.
- **continue** — resumes a paused campaign. Status → `scheduled`. Does NOT work on `done` campaigns.
- **delete** — removes the campaign. Only UNSENT (`scheduled`) messages are deleted; sent messages stay in history. Runs async, status → `deleting`.

**Campaign statuses**: `scheduled`, `sending`, `paused`, `done`, `deleting`.

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/sender/edit \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"folder_id": "folder_abc123", "action": "stop"}'
```

**Response (200)** — shape depends on action:

```json
// stop
{"status": "paused"}

// continue
{"status": "scheduled", "message": "Folder resumed successfully"}

// delete
{"status": "deleting", "message": "Folder deletion has been initiated"}
```

**Errors**: 400 `folder_id is required`.

---

### POST /sender/cleardone — Clear Old Sent Messages

Starts a cleanup of messages that have already been delivered. By default removes messages older than 7 days (168 hours).

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `hours` | integer | no | How many hours of messages to keep. Older ones are removed. Default `168` (7 days). |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/sender/cleardone \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"hours": 72}'
```

**Response (200)**

```json
{"status": "cleanup started"}
```

**Gotchas**: runs async — the response just acknowledges the cleanup was started.

---

### DELETE /sender/clearall — Clear Entire Queue

Removes **ALL** messages from the mass-send queue, including pending and already-sent messages. **Irreversible**.

**curl example**

```bash
curl -X DELETE https://YOUR_INSTANCE.uazapi.com/sender/clearall \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)**

```json
{
  "status": "processed",
  "messages_deleted": 150,
  "folders_deleted": 3
}
```

**Errors**: 401 invalid/missing token, 500 internal error.

**Gotchas**: nuke-all. Use `/sender/cleardone` for routine cleanup instead.

---

### GET /sender/listfolders — List Campaigns

Returns campaigns (folders) for the current instance, newest first. If the instance has no owner, returns an empty list.

**Query params**

| Param | Type | Required | Description |
|---|---|---|---|
| `status` | string | no | `Active` or `Archived`. Current backend may ignore this filter. |

**curl example**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/sender/listfolders?status=Active" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Response (200)** — array of `MessageQueueFolder`:

```json
[
  {
    "id": "folder_abc123",
    "info": "Campanha Abril 2026",
    "status": "scheduled",
    "scheduled_for": 1712534400000,
    "delayMin": 10000,
    "delayMax": 30000,
    "log_total": 250,
    "log_sucess": 180,
    "log_delivered": 175,
    "log_read": 120,
    "log_played": 0,
    "log_failed": 5,
    "created": "2026-04-01T12:00:00Z",
    "updated": "2026-04-07T12:00:00Z"
  }
]
```

**Errors**: 500 `Failed to fetch batches: database error`.

**Note**: `delayMin` / `delayMax` in folder responses are in **milliseconds**, even though the create endpoints accept seconds.

---

### POST /sender/listmessages — List Messages in a Campaign

Fetch messages for a specific campaign, with optional status filter and pagination.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `folder_id` | string | yes | Campaign ID. |
| `messageStatus` | string | no | `Scheduled`, `Sent`, or `Failed`. |
| `limit` | integer | no | Max per page (1-1000, default 1000). |
| `offset` | integer | no | Zero-based pagination offset (default 0). |

**curl example**

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/sender/listmessages \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "folder_id": "folder_abc123",
    "messageStatus": "Failed",
    "limit": 100,
    "offset": 0
  }'
```

**Response (200)**

```json
{
  "messages": [
    {
      "id": "msg_001",
      "sender": "5511999999999@s.whatsapp.net",
      "content": "Oi! Aproveite 30% OFF...",
      "status": "Failed"
    }
  ],
  "pagination": {
    "totalRecords": 5,
    "limit": 100,
    "offset": 0
  }
}
```

**Errors**: 400 `folder_id is required`, 500 `Failed to fetch messages`.

---

## Relationships Cheat Sheet

```
                   +-------------+
                   |   Trigger   |  (conditions: words, lead field, priority)
                   +------+------+
                          | agent_id
                          v
                   +-------------+
                   |    Agent    |  (persona, LLM, prompt, temperature)
                   +------+------+
                          | uses
             +------------+------------+
             v            v            v
       +----------+ +----------+ +----------+
       |Knowledge | |Functions | |  Memory  |
       |  (RAG)   | | (tools)  | | (context)|
       +----------+ +----------+ +----------+

      Sender (separate system):
      /sender/simple or /sender/advanced
            |
            v
       +----------+
       |  Folder  | --- stop / continue / delete --> /sender/edit
       |(campaign)| --- inspect ------------------> /sender/listmessages
       +----------+
```

## Key Conventions & Gotchas (Summary)

- **Auth header**: always `token: <instance_token>` — no `Bearer` prefix.
- **Temperature**: scale is **0-100**, not 0-1.
- **Knowledge field**: spelled `tittle` (sic).
- **Placeholders** in functions use `{{variable}}` and are case-sensitive. Every placeholder must have a matching parameter or the function auto-deactivates.
- **Function `enum`**: a comma-separated string, not an array.
- **Trigger priority**: highest priority wins; ties are random.
- **Trigger keywords**: `wordsToStart` uses `|` as separator.
- **Sender scheduling**: `scheduled_for` is **Unix milliseconds** OR **minutes from now** (small integers).
- **Sender delays**: input is in seconds; folder listing returns them in milliseconds.
- **Sender cleanup**: `/sender/cleardone` is safe (old sent messages only); `/sender/clearall` nukes everything.
- **Campaign delete**: async — only unsent messages are removed, sent history is preserved.
- **Interactive choices**: `Label|action` format, where action can be a URL, `reply:text`, or `copy:text`. Carousel has a special `[text]` + `{image}` format.
