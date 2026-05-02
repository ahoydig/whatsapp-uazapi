# UAZAPI — Enviar Mensagem (Send Messages)

Reference for every endpoint under the **Enviar Mensagem** tag in the UAZAPI OpenAPI spec. Covers text, media, contact, location, status (stories), interactive menus, carousels, location request, payment request, PIX button, and chat presence.

- **Base URL**: `https://YOUR_INSTANCE.uazapi.com`
- **Auth header**: `token: <INSTANCE_TOKEN>` (raw value — not `Bearer ...`)
- **Content-Type**: `application/json`

The `number` field accepts:
- International phone (`5511999999999`)
- Group JID (`1203...@g.us`)
- User JID (`...@s.whatsapp.net` or `...@lid`)
- Newsletter/channel JID (`120363...@newsletter`) — supported by `/send/text` and `/send/media`

---

## Common optional fields (shared by `/send/*` endpoints)

These fields are documented once in the spec and available across the send endpoints (except where noted). Not every endpoint accepts every field — see each endpoint for specifics.

| Field | Type | Description |
|---|---|---|
| `delay` | integer (ms) | Delay before sending. During the wait, WhatsApp shows "Digitando..." (or "Gravando áudio..." for audio). For `/message/presence`, it's the presence duration (max 300000 ms = 5 min). |
| `readchat` | boolean | Mark the conversation as read after sending. |
| `readmessages` | boolean | Mark the most recent received messages as read. |
| `replyid` | string | Message ID to reply to (quotes the original). |
| `mentions` | string | Comma-separated phone numbers to mention in the message. |
| `forward` | boolean | Tags the message as "Encaminhada" in WhatsApp. |
| `track_source` | string | Origin tag for tracking (e.g. `chatwoot`, `crm-interno`). |
| `track_id` | string | Tracking ID (accepts duplicate values). |
| `async` | boolean | If `true`, message is enqueued in the internal async send queue. Useful for high-volume sends. |
| `linkPreview` | boolean | (text only) Enable/disable URL preview. If `true`, auto-generates from the first link. |
| `linkPreviewTitle` | string | (text only) Custom preview title. |
| `linkPreviewDescription` | string | (text only) Custom preview description. |
| `linkPreviewImage` | string | (text only) URL or Base64 of the preview image. |
| `linkPreviewLarge` | boolean | (text only) `true` = large preview (image uploaded); `false` = small preview. |

Placeholders like `{{name}}`, `{{company}}`, etc. are supported in `text` fields and auto-substituted by the server.

### Common HTTP errors

| Code | Meaning |
|---|---|
| 400 | Bad request — missing/invalid fields (e.g. `Missing number or text`, `Invalid coordinates`, `Invalid media type or file format`). |
| 401 | Invalid or missing instance `token`. |
| 413 | (media) File exceeds the upload size limit. |
| 415 | (media) Unsupported media format. |
| 429 | Rate limit exceeded. |
| 500 | Internal server error (e.g. `Failed to send message`, `Failed to upload media`). |

---

## POST `/send/text`

Sends a text message to a contact, group, or channel/newsletter. Supports link previews (automatic or custom), basic formatting, and dynamic placeholder substitution.

**Auth**: `token` header (instance token).

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID (phone, group `@g.us`, user `@s.whatsapp.net`/`@lid`, or `@newsletter`). |
| `text` | string | yes | Message text (accepts placeholders). |
| `linkPreview` | boolean | no | Enable preview. `true` finds first link and previews it. |
| `linkPreviewTitle` | string | no | Custom preview title. |
| `linkPreviewDescription` | string | no | Custom preview description. |
| `linkPreviewImage` | string | no | URL or Base64 for preview image. |
| `linkPreviewLarge` | boolean | no | `true` = large preview with uploaded image. |
| `replyid` | string | no | Message ID to reply to. |
| `mentions` | string | no | Comma-separated numbers to mention. |
| `readchat` | boolean | no | Mark chat as read after send. |
| `readmessages` | boolean | no | Mark last received messages as read. |
| `delay` | integer | no | Delay in ms (shows "Digitando..."). |
| `forward` | boolean | no | Mark as forwarded. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |
| `async` | boolean | no | Enqueue async. |

### Examples from spec

Basic:
```json
{
  "number": "5511999999999",
  "text": "Olá! Como posso ajudar?"
}
```

With automatic link preview:
```json
{
  "number": "5511999999999",
  "text": "Confira: https://exemplo.com",
  "linkPreview": true
}
```

Custom link preview:
```json
{
  "number": "5511999999999",
  "text": "Confira nosso site! https://exemplo.com",
  "linkPreview": true,
  "linkPreviewTitle": "Título Personalizado",
  "linkPreviewDescription": "Uma descrição personalizada do link",
  "linkPreviewImage": "https://exemplo.com/imagem.jpg",
  "linkPreviewLarge": true
}
```

With placeholders:
```json
{
  "number": "5511999999999",
  "text": "Olá {{name}}! Sua empresa {{company}} está cadastrada."
}
```

Newsletter/channel:
```json
{
  "number": "120363123456789012@newsletter",
  "text": "Post publicado no canal"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/text" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "text": "Olá! Confira: https://exemplo.com",
    "linkPreview": true,
    "delay": 1500,
    "readchat": true
  }'
```

### Response (200)

Extends the standard `Message` schema with a `response` object:
```json
{
  "response": {
    "status": "success",
    "message": "Message sent successfully"
  }
}
```

### Notes / gotchas
- For newsletter sends, use the full `@newsletter` JID in `number`.
- If partial custom preview fields are supplied, server combines them with auto-fetched metadata as fallback.
- Related: `/send/media` (text with attached file).

---

## POST `/send/media`

Sends image, video, audio, document, sticker, PTT voice, or PTV video. Accepts URL or base64 file sources. Supports caption, custom document name, thumbnails, and automatic compression.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID (phone, group, user, or `@newsletter`). |
| `type` | string (enum) | yes | One of `image`, `video`, `videoplay`, `document`, `audio`, `myaudio`, `ptt`, `ptv`, `sticker`. |
| `file` | string | yes | URL or base64 of the file. |
| `text` | string | no | Caption (accepts placeholders). |
| `docName` | string | no | File name (for `document` type). |
| `thumbnail` | string | no | URL or base64 for custom thumbnail (videos/documents). |
| `mimetype` | string | no | MIME type override (normally auto-detected). |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Comma-separated mentions. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound messages as read. |
| `delay` | integer | no | Delay in ms (shows "Digitando..." / "Gravando áudio..."). |
| `forward` | boolean | no | Mark as forwarded. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |
| `async` | boolean | no | Enqueue async. |

### Media type notes
- `image`: prefer JPG
- `video`: MP4 only
- `videoplay`: MP4 with autoplay/loop visual behavior in WhatsApp
- `document`: PDF, DOCX, XLSX, etc.
- `audio`: MP3 or OGG (normal audio)
- `myaudio`: voice message alternative
- `ptt`: Push-to-Talk voice message
- `ptv`: Push-to-Video message
- `sticker`: WebP sticker

### Examples from spec

Image:
```json
{
  "number": "5511999999999",
  "type": "image",
  "file": "https://exemplo.com/foto.jpg"
}
```

Image with caption:
```json
{
  "number": "5511999999999",
  "type": "image",
  "file": "https://exemplo.com/foto.jpg",
  "text": "Veja esta foto!"
}
```

Document with custom name:
```json
{
  "number": "5511999999999",
  "type": "document",
  "file": "https://exemplo.com/contrato.pdf",
  "docName": "Contrato.pdf",
  "text": "Segue o documento solicitado"
}
```

Voice note (PTT):
```json
{
  "number": "5511999999999",
  "type": "ptt",
  "file": "https://exemplo.com/audio.ogg"
}
```

Video with caption:
```json
{
  "number": "5511999999999",
  "type": "video",
  "file": "https://exemplo.com/video.mp4",
  "text": "Confira este vídeo!"
}
```

Videoplay (autoplay/loop):
```json
{
  "number": "5511999999999",
  "type": "videoplay",
  "file": "https://exemplo.com/video.mp4",
  "text": "Confira este vídeo"
}
```

PTV (push-to-video):
```json
{
  "number": "5511999999999",
  "type": "ptv",
  "file": "https://exemplo.com/video.mp4"
}
```

Sticker:
```json
{
  "number": "5511999999999",
  "type": "sticker",
  "file": "https://exemplo.com/sticker.webp"
}
```

Newsletter image:
```json
{
  "number": "120363123456789012@newsletter",
  "type": "image",
  "file": "https://exemplo.com/foto.jpg",
  "text": "Imagem publicada no canal"
}
```

Newsletter document:
```json
{
  "number": "120363123456789012@newsletter",
  "type": "document",
  "file": "https://exemplo.com/contrato.pdf",
  "docName": "Contrato.pdf",
  "text": "Documento publicado no canal"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/media" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "type": "document",
    "file": "https://exemplo.com/contrato.pdf",
    "docName": "Contrato.pdf",
    "text": "Segue o documento solicitado",
    "delay": 1000
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Media sent successfully",
    "fileUrl": "https://mmg.whatsapp.net/..."
  }
}
```

### Notes / gotchas
- Extra HTTP errors: `413 File size exceeds limit`, `415 Unsupported media format`.
- For stickers use WebP; for audio prefer OGG when possible.
- Related: `/send/text` (plain text), `/send/status` (stories with media).

---

## POST `/send/contact`

Sends a vCard contact card to a user or group. Card is clickable in WhatsApp for saving to the address book. Supports multiple phone numbers, organization, email, URL.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `fullName` | string | yes | Contact full name. |
| `phoneNumber` | string | yes | One or more phone numbers separated by comma. |
| `organization` | string | no | Company/organization name. |
| `email` | string | no | Email address. |
| `url` | string | no | Personal or company URL. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `delay` | integer | no | Delay in ms. |
| `forward` | boolean | no | Mark as forwarded. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |
| `async` | boolean | no | Enqueue async. |

### Example from spec

```json
{
  "number": "5511999999999",
  "fullName": "João Silva",
  "phoneNumber": "5511999999999,5511888888888",
  "organization": "Empresa XYZ",
  "email": "joao.silva@empresa.com",
  "url": "https://empresa.com/joao"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/contact" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "fullName": "João Silva",
    "phoneNumber": "5511999999999,5511888888888",
    "organization": "Empresa XYZ",
    "email": "joao@empresa.com",
    "url": "https://empresa.com/joao"
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Contact card sent successfully"
  }
}
```

### Notes
- `phoneNumber` is a CSV string; the generated vCard supports multiple TEL entries.

---

## POST `/send/location`

Sends a static geographic location (pin on map) to a user or group.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `latitude` | number | yes | Latitude (-90 to 90). |
| `longitude` | number | yes | Longitude (-180 to 180). |
| `name` | string | no | Location name (pin label). |
| `address` | string | no | Full address. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `delay` | integer | no | Delay in ms. |
| `forward` | boolean | no | Mark as forwarded. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |
| `async` | boolean | no | Enqueue async. |

### Example from spec

```json
{
  "number": "5511999999999",
  "name": "Maracanã",
  "address": "Av. Pres. Castelo Branco - Maracanã, Rio de Janeiro - RJ",
  "latitude": -22.912982815767986,
  "longitude": -43.23028153499254
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/location" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "name": "MASP",
    "address": "Av. Paulista, 1578 - Bela Vista, São Paulo - SP",
    "latitude": -23.5616,
    "longitude": -46.6562
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Location sent successfully"
  }
}
```

### Notes
- Pure static location. To request the *user's* current location interactively, use `/send/location-button`.

---

## POST `/message/presence`

Sends an asynchronous presence update (typing / recording / paused) to a chat. Handled in background and automatically refreshed every 10 seconds until the duration expires or a message is sent to the same chat.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Recipient chat (international format). |
| `presence` | string (enum) | yes | `composing` (typing), `recording` (recording audio), `paused` (cancel current presence). |
| `delay` | integer | no | Duration in ms. Max `300000` (5 min). If omitted, defaults to the 5-minute limit. Ticks every 10 s. |

### Examples from spec

Type for 30 seconds:
```json
{
  "number": "5511999999999",
  "presence": "composing",
  "delay": 30000
}
```

Record audio for 1 minute:
```json
{
  "number": "5511999999999",
  "presence": "recording",
  "delay": 60000
}
```

Cancel current presence:
```json
{
  "number": "5511999999999",
  "presence": "paused"
}
```

Default maximum (5 minutes):
```json
{
  "number": "5511999999999",
  "presence": "composing"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/message/presence" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "presence": "composing",
    "delay": 30000
  }'
```

### Response (200)

```json
{
  "response": "Chat presence sent successfully"
}
```

### Notes / gotchas
- Execution is **non-blocking** — API returns immediately while presence is handled in background.
- Sending any message to the same chat **cancels** the active presence automatically.
- Max duration is 5 min; higher `delay` values are clamped.

---

## POST `/send/status`

Publishes a Story (Status) to your own WhatsApp status feed. Supports text (with background color + font), image, video, or audio.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `type` | string (enum) | yes | `text`, `image`, `video`, `audio`, `myaudio`, `ptt`. |
| `text` | string | no | Main text (for `text` type) or caption (for media). Max 656 chars. |
| `background_color` | integer 1–19 | no | Background color code (see palette below). Used for `type=text`. |
| `font` | integer 0–8 | no | Font style code (`type=text` only). `0` = default. |
| `file` | string | no | URL or Base64 of media file (image/video/audio). |
| `thumbnail` | string | no | URL or Base64 of video thumbnail. |
| `mimetype` | string | no | MIME type override. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `delay` | integer | no | Delay in ms. |
| `forward` | boolean | no | Mark as forwarded. |
| `async` | boolean | no | Enqueue async. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |

### Background color palette

| Range | Shade |
|---|---|
| 1–3 | Yellow tones |
| 4–6 | Green tones |
| 7–9 | Blue tones |
| 10–12 | Lilac tones |
| 13 | Magenta |
| 14–15 | Pink tones |
| 16 | Light brown |
| 17–19 | Gray tones (**19** = default) |

### Format limits
- Text: max **656** characters
- Image: JPG, PNG, GIF
- Video: MP4, MOV
- Audio: MP3, OGG, WAV (converted server-side to OGG/OPUS)

### Examples from spec

```json
{
  "type": "text",
  "text": "Novidades chegando!",
  "background_color": 7,
  "font": 1
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/status" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "type": "text",
    "text": "Novidades chegando!",
    "background_color": 7,
    "font": 1
  }'
```

Image status example:
```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/status" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "type": "image",
    "file": "https://exemplo.com/promo.jpg",
    "text": "Promoção de hoje!"
  }'
```

### Response (200)

```json
{
  "Id": "ABCD1234",
  "content": { },
  "messageTimestamp": 1672531200000,
  "status": "Pending"
}
```

### Errors
- `400 Text too long`
- `401 No session`
- `500 Failed to upload media`

### Notes
- There is **no `number` field** — status goes to your own feed.
- `type=text` is the simplest form; for media, provide `file`.

---

## POST `/send/menu`

Unified endpoint for 4 kinds of interactive messages: **buttons**, **lists**, **polls**, and **carousels**. Choose via `type`.

**Auth**: `token` header.

### Request body (shared)

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `type` | string (enum) | yes | `button`, `list`, `poll`, or `carousel`. |
| `text` | string | yes | Main message body (accepts placeholders). |
| `choices` | string[] | yes | Options; format varies per `type` (see below). |
| `footerText` | string | no | Footer text (buttons & lists). |
| `listButton` | string | no | Button label that opens the list (list type). |
| `selectableCount` | integer | no | Max selectable options (poll type; default 1). |
| `imageButton` | string | no | URL or base64 of an image to show above buttons (button type). |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `delay` | integer | no | Delay in ms. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |
| `async` | boolean | no | Enqueue async. |

### 1. Buttons (`type: "button"`)

`choices` is an array of button definitions. Each item can use `|` or `\n` as a separator.

Supported button formats:
- Reply: `"texto|id"`, `"texto\nid"`, or just `"texto"` (id = text)
- Copy: `"texto|copy:código"`
- Call: `"texto|call:+5511999999999"`
- URL: `"texto|https://exemplo.com"` or `"texto|url:https://exemplo.com"`

With image header:
```json
{
  "number": "5511999999999",
  "type": "button",
  "text": "Escolha um produto:",
  "imageButton": "https://exemplo.com/produto1.jpg",
  "choices": [
    "Produto A|prod_a",
    "Mais Info|https://exemplo.com/produto-a",
    "Produto B|prod_b",
    "Ligar|call:+5511999999999"
  ],
  "footerText": "Produtos em destaque"
}
```

Full button example:
```json
{
  "number": "5511999999999",
  "type": "button",
  "text": "Como podemos ajudar?",
  "choices": [
    "Suporte Técnico|suporte",
    "Fazer Pedido|pedido",
    "Nosso Site|https://exemplo.com",
    "Falar Conosco|call:+5511999999999"
  ],
  "footerText": "Escolha uma das opções abaixo"
}
```

**Compatibility warning**: Mixing reply buttons with other types (call/url/copy) in the same message triggers the WhatsApp Web fallback notice: *"Não é possível exibir esta mensagem no WhatsApp Web. Abra o WhatsApp no seu celular para visualizá-la."*

### 2. List (`type: "list"`)

`choices` format:
- `"[Título da Seção]"` — starts a new section
- `"texto|id|descrição"` — list item (`id` and description are optional)

```json
{
  "number": "5511999999999",
  "type": "list",
  "text": "Catálogo de Produtos",
  "choices": [
    "[Eletrônicos]",
    "Smartphones|phones|Últimos lançamentos",
    "Notebooks|notes|Modelos 2024",
    "[Acessórios]",
    "Fones|fones|Bluetooth e com fio",
    "Capas|cases|Proteção para seu device"
  ],
  "listButton": "Ver Catálogo",
  "footerText": "Preços sujeitos a alteração"
}
```

### 3. Poll (`type: "poll"`)

`choices` is a flat array of options. `selectableCount` controls how many options users can select (default 1).

```json
{
  "number": "5511999999999",
  "type": "poll",
  "text": "Qual horário prefere para atendimento?",
  "choices": [
    "Manhã (8h-12h)",
    "Tarde (13h-17h)",
    "Noite (18h-22h)"
  ],
  "selectableCount": 1
}
```

### 4. Carousel (`type: "carousel"`)

`choices` is a flat array alternating between:
- `"[Texto do cartão]"` — card body (in brackets)
- `"{URL ou base64 da imagem}"` — image (in curly braces)
- Button lines: `"texto|copy:código"`, `"texto|https://url"`, `"texto|call:+número"`

```json
{
  "number": "5511999999999",
  "type": "carousel",
  "text": "Conheça nossos produtos",
  "choices": [
    "[Smartphone XYZ\nO mais avançado smartphone da linha]",
    "{https://exemplo.com/produto1.jpg}",
    "Copiar Código|copy:PROD123",
    "Ver no Site|https://exemplo.com/xyz",
    "Fale Conosco|call:+5511999999999",
    "[Notebook ABC\nO notebook ideal para profissionais]",
    "{https://exemplo.com/produto2.jpg}",
    "Copiar Código|copy:NOTE456",
    "Comprar Online|https://exemplo.com/abc",
    "Suporte|call:+5511988888888"
  ]
}
```

> For an alternate carousel payload format with structured button objects, see `/send/carousel`.

### curl (list example)

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/menu" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "type": "list",
    "text": "Catálogo de Produtos",
    "choices": [
      "[Eletrônicos]",
      "Smartphones|phones|Últimos lançamentos",
      "Notebooks|notes|Modelos 2024"
    ],
    "listButton": "Ver Catálogo",
    "footerText": "Preços sujeitos a alteração"
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Menu sent successfully"
  }
}
```

### Notes / gotchas
- Interactive buttons/lists can be **deprecated without notice** by WhatsApp. The spec warns: the API is designed so you can migrate between `type` values quickly if one breaks.
- Spec errors include `400 Missing required fields or invalid menu type` and `429 Rate limit exceeded`.

---

## POST `/send/carousel`

Alternate carousel endpoint — same functionality as `/send/menu` with `type: carousel`, but with a structured JSON payload (card objects instead of `choices` strings). Pick whichever format is easier.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `text` | string | yes | Main message body above the carousel. |
| `carousel` | array | yes | Array of card objects (see below). |
| `delay` | integer | no | Delay in ms. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `forward` | boolean | no | Mark as forwarded. |
| `async` | boolean | no | Enqueue async. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |

**Card object** (inside `carousel[]`):

| Field | Type | Required | Description |
|---|---|---|---|
| `text` | string | yes | Card text (supports `\n`). |
| `image` | string | no | Image URL. |
| `video` | string | no | Video URL (alternative to image). |
| `document` | string | no | Document URL (alternative to image). |
| `filename` | string | no | Filename (when `document` is set). |
| `buttons` | array | yes | Array of button objects. |

**Button object** (inside `buttons[]`):

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | yes | Depends on `type`: see below. |
| `text` | string | yes | Button label shown to the user. |
| `type` | string (enum) | yes | `REPLY`, `URL`, `COPY`, or `CALL`. |

Button type semantics (what `id` should contain):
- `REPLY`: `id` is the text sent back to the chat when clicked.
- `URL`: `id` is the full URL to open.
- `COPY`: `id` is the text copied to clipboard.
- `CALL`: `id` is the phone number to dial.

### Examples from spec

Simple payload skeleton:
```json
{
  "number": "5511999999999",
  "text": "Texto principal",
  "carousel": [
    {
      "text": "Texto do cartão",
      "image": "URL da imagem",
      "buttons": [
        { "id": "resposta1", "text": "Texto do botão", "type": "REPLY" }
      ]
    }
  ],
  "delay": 1000,
  "readchat": true
}
```

Full example:
```json
{
  "number": "5511999999999",
  "text": "Nossos Produtos em Destaque",
  "carousel": [
    {
      "text": "Smartphone XYZ\nO mais avançado smartphone da linha",
      "image": "https://exemplo.com/produto1.jpg",
      "buttons": [
        { "id": "SIM_COMPRAR_XYZ", "text": "Comprar Agora", "type": "REPLY" },
        { "id": "https://exemplo.com/xyz", "text": "Ver Detalhes", "type": "URL" }
      ]
    },
    {
      "text": "Cupom de Desconto\nGanhe 20% OFF em qualquer produto",
      "image": "https://exemplo.com/cupom.jpg",
      "buttons": [
        { "id": "DESCONTO20", "text": "Copiar Cupom", "type": "COPY" },
        { "id": "5511999999999", "text": "Falar com Vendedor", "type": "CALL" }
      ]
    }
  ],
  "delay": 0,
  "readchat": true
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/carousel" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "text": "Nossos Produtos em Destaque",
    "carousel": [
      {
        "text": "Smartphone XYZ\nO mais avançado smartphone da linha",
        "image": "https://exemplo.com/produto1.jpg",
        "buttons": [
          { "id": "SIM_COMPRAR_XYZ", "text": "Comprar Agora", "type": "REPLY" },
          { "id": "https://exemplo.com/xyz", "text": "Ver Detalhes", "type": "URL" }
        ]
      }
    ]
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Carousel sent successfully"
  }
}
```

### Notes
- Cards can swap `image` for `video` or `document` (with `filename`).
- Same WhatsApp interactive-message volatility warning as `/send/menu`.

---

## POST `/send/location-button`

Sends a message with a native **"Share Location"** button. When tapped, WhatsApp opens the location picker so the user can share their current location.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `text` | string | yes | Message text shown above the button. |
| `delay` | integer | no | Delay in ms. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `async` | boolean | no | Enqueue async. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |

### Example from spec

```json
{
  "number": "5511999999999",
  "text": "Para continuar o atendimento, clique no botão abaixo e compartilhe sua localização"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/location-button" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "text": "Por favor, compartilhe sua localização",
    "readchat": true
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Location sent successfully"
  }
}
```

### Notes
- The location-request button is added automatically — you do not specify it.
- Use `/send/location` (no `-button`) to send a *static* pin to the user, not request theirs.

---

## POST `/send/request-payment`

Sends a payment request using WhatsApp's native **"Revisar e pagar"** (Review & pay) interactive flow. Supports PIX (static, dynamic, or disabled), boleto, payment link, and an attached file (e.g. boleto PDF). Combines everything into a single interactive message.

> **Region/availability note**: This endpoint is Brazil-specific (PIX/boleto). `paymentLink` only accepts homologated/approved payment domains. May require an enabled WhatsApp Business payments flow.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `amount` | number (float) | yes | Charge amount (BRL by default). |
| `title` | string | no | Title shown in the flow header. |
| `text` | string | no | Body message inside the flow. |
| `footer` | string | no | Footer text. |
| `itemName` | string | no | Main item/line name in the flow. |
| `invoiceNumber` | string | no | Invoice/order number. |
| `pixKey` | string | no | Static PIX key. Required by default. |
| `pixType` | string | no | PIX key type: `CPF`, `CNPJ`, `PHONE`, `EMAIL`, `EVP` (default `EVP`). |
| `pixName` | string | no | Receiver name shown to the user (defaults to the instance profile name). |
| `paymentLink` | string | no | External checkout URL. Must be from a homologated domain. |
| `fileUrl` | string | no | URL or base64 of document to attach (e.g. boleto PDF). |
| `fileName` | string | no | Attachment file name. |
| `boletoCode` | string | no | Boleto digitable line. Supplying it auto-enables the boleto method. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `delay` | integer | no | Delay in ms. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `async` | boolean | no | Enqueue async. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |

> Spec note: the `additionalNote` field appears in the "PIX + boleto" example but is not declared in the schema properties. Treat it as optional/undocumented.

### Examples from spec

PIX only:
```json
{
  "number": "5511999999999",
  "amount": 199.9,
  "text": "Pedido #123 pronto para pagamento",
  "pixKey": "123e4567-e89b-12d3-a456-426614174000",
  "pixType": "EVP"
}
```

PIX + boleto:
```json
{
  "number": "5511999999999",
  "amount": 349.5,
  "text": "Pedido #457 com boleto",
  "pixKey": "12345678000190",
  "pixType": "CNPJ",
  "pixName": "Loja Exemplo LTDA",
  "boletoCode": "34191.79001 01043.510047 91020.150008 5 91070026000",
  "additionalNote": "Pague via PIX ou utilize o boleto em anexo"
}
```

Full (PIX + boleto + external link + attached PDF):
```json
{
  "number": "5511888888888",
  "title": "Assinatura Premium",
  "text": "Plano anual disponível para pagamento",
  "footer": "footer",
  "invoiceNumber": "INV-789",
  "itemName": "Bolo XYZ",
  "amount": 599,
  "pixKey": "123e4567-e89b-12d3-a456-426614174000",
  "pixType": "EVP",
  "pixName": "Empresa Exemplo",
  "boletoCode": "23793.38128 60000.000123 45670.000012 3 45670000012345",
  "fileUrl": "https://cdn.exemplo.com/boleto-inv-789.pdf",
  "fileName": "Clique para abrir o PDF.pdf",
  "paymentLink": "https://payment-link.pagar.me/checkout/inv-789"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/request-payment" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "amount": 199.9,
    "title": "Detalhes do pedido",
    "text": "Pedido #123 pronto para pagamento",
    "pixKey": "123e4567-e89b-12d3-a456-426614174000",
    "pixType": "EVP",
    "pixName": "Loja Exemplo"
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "Payment request sent successfully"
  }
}
```

### Errors
- `400 Missing pixKey or pixCode`
- `401 Invalid token`
- `500 Failed to send payment request`

### Notes / gotchas
- PIX key is required by default (unless the flow is otherwise configured).
- `fileUrl` is attached as a document (boleto PDF, invoice PDF, etc.) with `fileName` label.
- `paymentLink` must point at an approved/homologated domain — random URLs will be rejected.
- Related: `/send/pix-button` (simpler PIX button without the full Review & pay flow).

---

## POST `/send/pix-button`

Sends a native WhatsApp button that opens the PIX payment flow for the supplied key. The user sees the receiver's name and key details but not a full invoice (no amount field). For a richer flow with amount, items, boleto, etc., use `/send/request-payment`.

> **Region/availability note**: Brazil-specific. Requires WhatsApp Business payments capability on the instance.

**Auth**: `token` header.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `number` | string | yes | Chat ID. |
| `pixType` | string | yes | PIX key type: `CPF`, `CNPJ`, `PHONE`, `EMAIL`, `EVP` (case-insensitive). |
| `pixKey` | string | yes | PIX key value. |
| `pixName` | string | no | Receiver name shown in the card. Defaults to `"Pix"` if empty. |
| `delay` | integer | no | Delay in ms. |
| `readchat` | boolean | no | Mark chat as read. |
| `readmessages` | boolean | no | Mark inbound as read. |
| `replyid` | string | no | Reply target. |
| `mentions` | string | no | Mentions. |
| `async` | boolean | no | Enqueue async. |
| `track_source` | string | no | Tracking origin. |
| `track_id` | string | no | Tracking ID. |

### Example from spec

```json
{
  "number": "5511999999999",
  "pixType": "EVP",
  "pixKey": "123e4567-e89b-12d3-a456-426614174000",
  "pixName": "Loja Exemplo"
}
```

### curl

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/send/pix-button" \
  -H "Content-Type: application/json" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -d '{
    "number": "5511999999999",
    "pixType": "EVP",
    "pixKey": "123e4567-e89b-12d3-a456-426614174000",
    "pixName": "Loja Exemplo"
  }'
```

### Response (200)

```json
{
  "response": {
    "status": "success",
    "message": "PIX button sent successfully"
  }
}
```

### Errors
- `400 Invalid keyType. Allowed: CPF, CNPJ, PHONE, EMAIL, EVP`
- `401 Invalid token`
- `500 Failed to send PIX button`

### Notes
- `pixName` default is literally the string `"Pix"` if omitted.
- Use `/send/request-payment` when you need amount, invoice, attached document, or multiple payment methods in the same message.

---

## Quick endpoint index

| Endpoint | Purpose |
|---|---|
| `POST /send/text` | Plain text (+ link preview, placeholders, newsletter) |
| `POST /send/media` | Image/video/document/audio/sticker/PTT/PTV |
| `POST /send/contact` | vCard contact card |
| `POST /send/location` | Static geographic pin |
| `POST /message/presence` | Typing / recording / paused indicator |
| `POST /send/status` | Story / Status (own feed) |
| `POST /send/menu` | Interactive: button / list / poll / carousel |
| `POST /send/carousel` | Carousel with structured card+button JSON |
| `POST /send/location-button` | Request user's current location |
| `POST /send/request-payment` | Native "Review & pay" flow (PIX+boleto+link) |
| `POST /send/pix-button` | Simple PIX-key button |
