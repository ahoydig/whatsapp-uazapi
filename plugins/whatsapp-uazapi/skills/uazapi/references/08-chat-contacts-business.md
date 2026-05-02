# UAZAPI — Chat, Contacts, Labels, Business & Admin

Reference for chat actions, contacts CRUD, labels, quick replies, calls, Chatwoot integration, WhatsApp Business profile/catalog, and the admin restart endpoint.

**Base URL:** `https://YOUR_INSTANCE.uazapi.com`

**Authentication:**
- `token` header — instance token (used on all endpoints except `/admin/*`)
- `admintoken` header — server admin token (used ONLY on `/admin/*` endpoints)

**JID formats:**
- Individual: `<number>@s.whatsapp.net` (ex: `5511999999999@s.whatsapp.net`)
- Group: `<group-id>@g.us` (ex: `120363123456789012@g.us`)

---

## 1. Chat actions

### POST /chat/block — Block / unblock contact

Blocks or unblocks a WhatsApp contact. Blocked contacts cannot send messages to the instance and vice-versa.

**Auth:** `token`

| Field  | Type    | Required | Description |
|--------|---------|----------|-------------|
| number | string  | yes      | Phone in international format (ex: `5511999999999`) |
| block  | boolean | yes      | `true` to block, `false` to unblock |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/block" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "block": true
  }'
```

**Success (200):**
```json
{
  "response": "Blocked successfully",
  "blockList": [
    "5511999999999@s.whatsapp.net",
    "5511888888888@s.whatsapp.net"
  ]
}
```

**Errors:** `401` invalid token · `404` contact not found · `500` server error.

---

### GET /chat/blocklist — List blocked contacts

Returns the full list of JIDs blocked by the instance. Updated in real time as blocks change.

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/chat/blocklist" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):**
```json
{
  "blockList": [
    "5511999999999@s.whatsapp.net",
    "5511888888888@s.whatsapp.net"
  ]
}
```

**Errors:** `401` invalid token · `500` server error / instance offline.

---

### POST /chat/labels — Manage chat labels

Three mutually exclusive operations per request. Non-existent labels are rejected. Label IDs come from `GET /labels` (use the numeric id, NOT the label name).

**Auth:** `token`

| Field          | Type     | Required | Description |
|----------------|----------|----------|-------------|
| number         | string   | yes      | Chat phone or group JID |
| labelids       | string[] | one-of   | Replace full label set with this list |
| add_labelid    | string   | one-of   | Add a single label (preserves others) |
| remove_labelid | string   | one-of   | Remove a single label (preserves others) |

**Gotcha:** Only send ONE of `labelids`, `add_labelid`, `remove_labelid` per request.

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/labels" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "add_labelid": "10"
  }'
```

**Success (200):**
```json
{
  "response": "Label added to chat"
}
```

When using `labelids` the response also includes `editions: []` with per-label operation strings.

**Errors:** `400` multiple operations specified · `404` chat not found.

---

### POST /chat/delete — Delete / clear chat

Deletes or clears a chat and/or its messages from WhatsApp and/or the DB. Any combination allowed. If both `clearChatWhatsApp` and `deleteChatWhatsApp` are true, clear wins.

**Auth:** `token`

| Field              | Type    | Required | Default | Description |
|--------------------|---------|----------|---------|-------------|
| number             | string  | yes      | —       | Chat phone or full group JID |
| deleteChatDB       | boolean | no       | false   | Delete chat from local DB |
| deleteMessagesDB   | boolean | no       | false   | Delete all chat messages from local DB |
| deleteChatWhatsApp | boolean | no       | false   | Delete chat on WhatsApp (clears only for groups) |
| clearChatWhatsApp  | boolean | no       | false   | Clear conversation on WhatsApp (keeps chat) |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/delete" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "deleteChatDB": true,
    "deleteMessagesDB": true,
    "deleteChatWhatsApp": true
  }'
```

**Success (200):**
```json
{
  "response": "Chat deletion process completed",
  "actions": [
    "Chat deleted from WhatsApp",
    "Chat deleted from database",
    "Messages associated with chat deleted from database: 42"
  ],
  "errors": []
}
```

**Errors:** `400` missing number · `401` invalid token · `404` chat not found · `500` server error.

---

### POST /chat/archive — Archive / unarchive

Toggles WhatsApp archive state. Syncs across devices. Does not affect messages.

**Auth:** `token`

| Field   | Type    | Required | Description |
|---------|---------|----------|-------------|
| number  | string  | yes      | Phone (E.164) or group JID |
| archive | boolean | yes      | `true` to archive, `false` to unarchive |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/archive" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "archive": true
  }'
```

**Success (200):**
```json
{ "response": "Chat updated successfully" }
```

**Errors:** `400` invalid phone · `401` invalid token · `500` server error.

---

### POST /chat/read — Mark chat as read / unread

Sets the read state of a chat. Read zeroes the unread counter and (if enabled) sends read receipts.

**Auth:** `token`

| Field  | Type    | Required | Description |
|--------|---------|----------|-------------|
| number | string  | yes      | Full JID (`...@s.whatsapp.net` or `...@g.us`) |
| read   | boolean | yes      | `true` read, `false` unread |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/read" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "read": true
  }'
```

**Success (200):**
```json
{ "response": "Chat read status updated successfully" }
```

**Errors:** `401` invalid token · `404` chat not found · `500` server error.

---

### POST /chat/mute — Mute chat

Silences notifications. Allowed durations (hours): `0` unmute, `8` 8h, `168` 1 week, `-1` permanent.

**Auth:** `token`

| Field       | Type    | Required | Description |
|-------------|---------|----------|-------------|
| number      | string  | yes      | Full JID (`...@s.whatsapp.net` or `...@g.us`) |
| muteEndTime | integer | yes      | `0` / `8` / `168` / `-1` |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/mute" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "muteEndTime": 8
  }'
```

**Success (200):**
```json
{ "response": "Chat mute settings updated successfully" }
```

**Errors:** `400` invalid duration/format · `401` invalid token · `404` chat not found.

---

### POST /chat/pin — Pin / unpin chat

Pins or unpins a chat to the top of the conversations list.

**Auth:** `token`

| Field  | Type    | Required | Description |
|--------|---------|----------|-------------|
| number | string  | yes      | Phone or group JID |
| pin    | boolean | yes      | `true` pin, `false` unpin |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/pin" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "pin": true
  }'
```

**Success (200):**
```json
{ "response": "Chat pinned" }
```

**Errors:** `400` unparseable phone · `401` invalid token.

---

## 2. Chat info (find, details, check, notes, lead)

### POST /chat/find — Search chats with filters

Paginated chat search with filters on any Chat field and custom sort.

**Auth:** `token`

**Filter operators** prefixed on the value:
- `~` LIKE (contains) — also the default when no operator is given
- `!~` NOT LIKE
- `!=` different
- `>=`, `>`, `<=`, `<` numeric comparisons

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| operator | `AND`\|`OR` | no (default `AND`) | Logical operator between filters |
| sort | string | no | Order field with `+`/`-` prefix (ex: `-wa_lastMsgTimestamp`) |
| limit | integer | no (default 20) | Max rows |
| offset | integer | no (default 0) | Pagination offset |
| wa_fastid | string | no | Filter by fastid |
| wa_chatid | string | no | Filter by chatid |
| wa_archived | boolean | no | Archived state |
| wa_contactName | string | no | Contact name (device) |
| wa_name | string | no | WhatsApp name |
| name | string | no | Unified name |
| wa_isBlocked | boolean | no | Blocked flag |
| wa_isGroup | boolean | no | Group flag |
| wa_isGroup_admin | boolean | no | Is admin of group |
| wa_isGroup_announce | boolean | no | Announce-only group |
| wa_isGroup_member | boolean | no | Still a member |
| wa_isPinned | boolean | no | Pinned flag |
| wa_label | string | no | Label **id** (not name) — value from `/labels` |
| wa_notes | string | no | Chat notes content |
| lead_tags | string | no | Lead tag filter |
| lead_isTicketOpen | boolean | no | Ticket open flag |
| lead_assignedAttendant_id | string | no | Assigned attendant |
| lead_status | string | no | Lead funnel status |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/find" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "operator": "AND",
    "sort": "-wa_lastMsgTimestamp",
    "limit": 50,
    "offset": 0,
    "wa_isGroup": true,
    "lead_status": "~novo",
    "wa_label": "10",
    "wa_notes": "~vip"
  }'
```

**Success (200):**
```json
{
  "chats": [ { "wa_chatid": "...", "...": "..." } ],
  "totalChatsStats": { },
  "pagination": {
    "totalRecords": 123,
    "limit": 50,
    "offset": 0
  }
}
```

**Gotcha:** Use the numeric label **id**, not its name, in `wa_label`.

---

### POST /chat/notes — Get chat internal notes (local)

Returns `wa_notes` from locally persisted data. Works even while the WhatsApp session is reconnecting. To force a fresh read from WhatsApp, use `/chat/notes/refresh`.

**Auth:** `token`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| number | string | yes      | Full chat JID |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/notes" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net"
  }'
```

**Success (200):**
```json
{
  "chat": { "wa_chatid": "5511999999999@s.whatsapp.net", "wa_notes": "Cliente prefere contato no período da tarde" },
  "wa_notes": "Cliente prefere contato no período da tarde",
  "source": "local"
}
```

**Errors:** `400` missing `number` · `404` chat not found · `500` DB error.

---

### POST /chat/notes/refresh — Reload chat notes from WhatsApp

Forces a fresh read of the chat notes from WhatsApp app state. Try with `force=false` first; only use `force=true` when the default reload doesn't update correctly (heavier reload).

**Auth:** `token`

| Field  | Type    | Required | Default | Description |
|--------|---------|----------|---------|-------------|
| number | string  | yes      | —       | Full chat JID |
| force  | boolean | no       | false   | `true` = heavier full-resync reload |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/notes/refresh" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "force": false
  }'
```

**Success (200):**
```json
{
  "chat": { "wa_chatid": "...", "wa_notes": "..." },
  "wa_notes": "...",
  "source": "appstate_reload"
}
```

**Errors:** `400` invalid payload · `404` chat not found · `409` history sync still in progress · `500` fetch error.

---

### POST /chat/notes/edit — Update chat internal notes

Updates `wa_notes` via WhatsApp app state and persists locally. Send empty string to clear.

**Auth:** `token`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| number | string | yes      | Full chat JID |
| notes  | string | yes      | Note content (empty string clears) |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/notes/edit" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999@s.whatsapp.net",
    "notes": "Cliente prefere contato no período da tarde"
  }'
```

**Success (200):**
```json
{
  "response": "Chat notes updated",
  "chat": { "...": "..." },
  "wa_notes": "Cliente prefere contato no período da tarde",
  "source": "api"
}
```

**Errors:** `400` missing `notes` · `404` chat not found · `409` history sync in progress · `500` not connected.

---

### POST /chat/editLead — Edit lead / CRM data

Updates lead fields of a chat: ticket state, attendant, kanban position, tags, custom fields, contact info. Changes persist immediately and fire webhook/SSE events.

**Auth:** `token`

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | string | yes | `wa_chatid` or `wa_fastid` of the chat |
| chatbot_disableUntil | int64 (unix s) | no | Disable chatbot until timestamp; `0` re-enables |
| lead_isTicketOpen | boolean | no | Ticket open (`true`) / closed (`false`) |
| lead_assignedAttendant_id | string | no | Attendant id; empty string unassigns |
| lead_kanbanOrder | int64 | no | Kanban card position (higher = first) |
| lead_tags | string[] | no | Tags; missing tags are created; `[]` clears all |
| lead_name | string | no | Lead first name |
| lead_fullName | string | no | Lead full name |
| lead_email | string (email) | no | Lead email |
| lead_personalid | string | no | CPF/CNPJ |
| lead_status | string | no | Funnel status |
| lead_notes | string | no | Free-form lead notes |
| lead_field01 … lead_field20 | string | no | 20 custom string fields |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/editLead" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "5511999999999@s.whatsapp.net",
    "lead_isTicketOpen": true,
    "lead_assignedAttendant_id": "att_123456",
    "lead_tags": ["vip", "suporte", "prioridade-alta"],
    "lead_name": "João Silva",
    "lead_status": "qualificado",
    "lead_field01": "valor custom 1"
  }'
```

**Success (200):** full Chat object reflecting the update.

**Errors:** `400` invalid payload · `404` chat not found · `500` server error.

---

### POST /chat/details — Get full chat details

Returns the full Chat model (60+ fields): WhatsApp info, saved contact, lead/CRM, group info, chatbot, mute/pin, common groups, profile image URL. Auto-refreshes stale data. Works for both individuals and groups.

**Auth:** `token`

| Field   | Type    | Required | Default | Description |
|---------|---------|----------|---------|-------------|
| number  | string  | yes      | —       | Phone or group JID |
| preview | boolean | no       | false   | `true` = small preview image URL; `false` = full resolution |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/details" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "preview": false
  }'
```

**Success (200):** Full Chat object extended with:
- `common_groups` — CSV of `name(groupJID)` entries
- `imagePreview` — small image URL (only when `preview=true`)
- `image` — full-resolution image URL (only when `preview=false`)

**Errors:** `400` invalid payload/number · `401` missing token · `500` no session.

---

### POST /chat/check — Verify numbers on WhatsApp

Batch verification: checks if numbers are on WhatsApp and returns verified name / group info. Also handles community → announce subgroup resolution.

**Auth:** `token`

| Field   | Type     | Required | Description |
|---------|----------|----------|-------------|
| numbers | string[] | yes      | Phones and/or group JIDs |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/chat/check" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "numbers": ["5511999999999", "123456789@g.us"]
  }'
```

**Success (200):**
```json
[
  {
    "query": "5511999999999",
    "jid": "5511999999999@s.whatsapp.net",
    "lid": "",
    "isInWhatsapp": true,
    "verifiedName": "João Silva",
    "groupName": ""
  },
  {
    "query": "123456789@g.us",
    "jid": "123456789@g.us",
    "isInWhatsapp": true,
    "groupName": "Community Announce"
  }
]
```

Each item may also carry an `error` field when a single lookup fails.

**Errors:** `400` missing numbers · `401` no session · `500` client not connected.

---

## 3. Contacts

### GET /contacts — List saved contacts

Returns contacts saved on the device that are on WhatsApp. Full list (no pagination).

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/contacts" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):**
```json
[
  {
    "jid": "5511999999999@s.whatsapp.net",
    "contactName": "João Silva",
    "contact_FirstName": "João"
  }
]
```

**Errors:** `401` no session · `500` server error.

---

### POST /contacts/list — List contacts (paginated)

Paginated variant of `GET /contacts`. Prefer this for large address books.

**Auth:** `token`

| Field  | Type    | Required | Default | Description |
|--------|---------|----------|---------|-------------|
| limit  | integer | no       | 100     | Page size (max 1000) |
| offset | integer | no       | 0       | Zero-based offset |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/contacts/list" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "limit": 100,
    "offset": 0
  }'
```

**Success (200):**
```json
{
  "contacts": [
    {
      "jid": "5511999999999@s.whatsapp.net",
      "contact_name": "Joao Silva",
      "contact_FirstName": "Joao"
    }
  ],
  "totalDeviceContacts": 850,
  "pagination": {
    "totalRecords": 830,
    "limit": 100,
    "offset": 0
  }
}
```

**Errors:** `401` no session · `500` server error.

---

### POST /contact/add — Add contact to address book

Adds a contact to the device address book via WhatsApp. The `name` value is used both as first name and full name. Rejects `@lid` and `@g.us`.

**Auth:** `token`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| number | string | yes      | International format (with or without `+`, parentheses, dashes); also accepts `...@s.whatsapp.net` |
| name   | string | yes      | Full name |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/contact/add" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "+55 11 99999-9999",
    "name": "João Silva"
  }'
```

**Success (200):**
```json
{
  "success": true,
  "message": "Contato adicionado com sucesso",
  "contact": {
    "jid": "5511999999999@s.whatsapp.net",
    "name": "João Silva",
    "phone": "5511999999999"
  }
}
```

**Errors:** `400` invalid number · `401` no session · `500` server error.

---

### POST /contact/remove — Remove contact

Removes a contact from the address book via AppState.

**Auth:** `token`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| number | string | yes      | International format or `...@s.whatsapp.net` |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/contact/remove" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999"
  }'
```

**Success (200):**
```json
{
  "success": true,
  "message": "Contato removido com sucesso",
  "removed_contact": {
    "jid": "5511999999999@s.whatsapp.net",
    "phone": "5511999999999"
  }
}
```

**Errors:** `400` invalid number · `401` no session · `404` contact not in address book · `500` server error.

---

## 4. Labels

### POST /label/edit — Create, edit, or delete label

Single endpoint for create/edit/delete. Rules:
- Edit existing: send the real `labelid`.
- Create new: send `labelid: "new"` with `delete: false`. Backend generates the next numeric id. To learn the new id, call `GET /labels` afterward.
- Delete existing: send the real `labelid` with `delete: true`.

**Auth:** `token`

| Field   | Type    | Required | Description |
|---------|---------|----------|-------------|
| labelid | string  | yes      | Real id, or `"new"` to create |
| name    | string  | no*      | Label name (required on create/edit) |
| color   | integer | no*      | Color code 0–19 (required on create/edit) |
| delete  | boolean | no       | `true` to delete existing label |

```bash
# Create
curl -X POST "https://YOUR_INSTANCE.uazapi.com/label/edit" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "labelid": "new",
    "name": "responder editado",
    "color": 2,
    "delete": false
  }'

# Delete
curl -X POST "https://YOUR_INSTANCE.uazapi.com/label/edit" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "labelid": "25",
    "name": "",
    "color": 0,
    "delete": true
  }'
```

**Success (200):**
```json
{ "response": "Label created" }
```
or `"Label edited"`.

**Errors:** `400` invalid payload · `500` session error.

---

### GET /labels — List all labels

Returns all labels registered in the instance.

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/labels" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):** Array of Label objects.

**Errors:** `500` failed to fetch labels.

---

### POST /labels/refresh — Reload labels from WhatsApp

Forces a fresh read of labels from WhatsApp. Try `force=false` first; `force=true` triggers a heavier reload.

**Auth:** `token`

| Field | Type    | Required | Default | Description |
|-------|---------|----------|---------|-------------|
| force | boolean | no       | false   | `true` = heavier full reload |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/labels/refresh" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "force": false }'
```

**Success (200):** Array of Label objects.

**Errors:** `409` history sync still in progress · `500` reload failed.

---

## 5. Quick replies

### POST /quickreply/edit — Create / update / delete quick reply

Manages reply templates (text or media).
- Create: omit `id`.
- Update: include existing `id`.
- Delete: include `id` and set `delete: true`.

**Gotcha:** Templates originating from WhatsApp (`onWhatsApp=true`) cannot be modified or deleted (returns 403).

**Auth:** `token`

| Field    | Type    | Required | Description |
|----------|---------|----------|-------------|
| id       | string  | on update/delete | Existing quick reply id |
| delete   | boolean | no (default false) | `true` to delete |
| shortCut | string  | yes      | Quick access shortcut (ex: `saudacao1`) |
| type     | enum    | yes      | `text` \| `audio` \| `myaudio` \| `ptt` \| `document` \| `video` \| `image` |
| text     | string  | required for `text` | Message body |
| file     | string  | required for media types | URL or Base64 |
| docName  | string  | no       | File name for `document` type |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/quickreply/edit" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "shortCut": "saudacao1",
    "type": "text",
    "text": "Olá! Como posso ajudar hoje?"
  }'
```

**Success (200):**
```json
{
  "message": "Operação concluída com sucesso",
  "quickReplies": [ { "id": "rb...", "shortCut": "saudacao1", "type": "text", "text": "..." } ]
}
```

**Errors:** `400` validation · `403` cannot modify WhatsApp-origin template · `404` template not found · `500` server error.

---

### GET /quickreply/showall — List all quick replies

Returns all registered quick replies for the authenticated instance.

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/quickreply/showall" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):** Array of QuickReply objects.

**Errors:** `500` server error.

---

## 6. Calls

### POST /call/make — Start voice call (ring only)

Starts a voice call to a contact. **The phone rings but no audio is actually transmitted** — this is a ring-and-drop mechanism, not a real voice channel. Use `call_duration` to auto-end after N seconds (avoids needing `/call/reject`).

**Auth:** `token`

| Field         | Type    | Required | Description |
|---------------|---------|----------|-------------|
| number        | string  | yes      | International phone format (ex: `5511999999999`) |
| call_duration | integer | no       | Seconds before auto-end |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/call/make" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "number": "5511999999999",
    "call_duration": 15
  }'
```

**Success (200):**
```json
{ "response": "Call successful" }
```

**Errors:** `400` missing/invalid number or invalid `call_duration` · `401` invalid token · `500` network/server error.

---

### POST /call/reject — Reject incoming call

Rejects an incoming WhatsApp call. Body may be empty `{}`. Optional fields let you target a specific call.

**Auth:** `token`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| number | string | no       | Caller phone in international format |
| id     | string | no       | Specific call id |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/call/reject" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{}'
```

**Success (200):**
```json
{ "response": "Call rejected" }
```

**Errors:** `400` invalid number · `401` invalid token · `500` server error.

---

## 7. Chatwoot integration

### GET /chatwoot/config — Get Chatwoot configuration

Returns the current Chatwoot integration config for this instance, including credentials. Useful for inspecting state before updating.

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/chatwoot/config" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):**
```json
{
  "chatwoot_enabled": true,
  "chatwoot_url": "https://app.chatwoot.com",
  "chatwoot_account_id": 1,
  "chatwoot_inbox_id": 5,
  "chatwoot_access_token": "pXXGHHHyJPYHYgWHJHYHgJjj",
  "chatwoot_ignore_groups": false,
  "chatwoot_sign_messages": true,
  "chatwoot_create_new_conversation": false
}
```

**Errors:** `401` invalid token · `500` server error.

---

### PUT /chatwoot/config — Update Chatwoot configuration

Enables/updates Chatwoot integration. Returns a webhook URL to configure in the Chatwoot inbox settings. Re-initializes the Chatwoot client automatically.

**Auth:** `token`

**Notes / gotchas:**
- **BETA** integration — test in non-production first.
- No historical sync — only NEW messages are synced after activation.
- Contact names starting with `~` are auto-updated from WhatsApp; without `~` they stay fixed.
- LID→PN migration is automatic (no duplicated conversations).

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| enabled | boolean | yes | Enable/disable integration |
| url | string | yes | Chatwoot base URL (no trailing slash) |
| access_token | string | yes | Chatwoot API token (Profile Settings > Access Token) |
| account_id | int64 | yes | Chatwoot account id |
| inbox_id | int64 | yes | Chatwoot inbox id |
| ignore_groups | boolean | no | Skip WhatsApp groups in sync |
| sign_messages | boolean | no | Sign outgoing WA messages with agent identification |
| create_new_conversation | boolean | no | Always create new conv instead of reusing existing |

```bash
curl -X PUT "https://YOUR_INSTANCE.uazapi.com/chatwoot/config" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": true,
    "url": "https://app.chatwoot.com",
    "access_token": "pXXGHHHyJPYHYgWHJHYHgJjj",
    "account_id": 1,
    "inbox_id": 5,
    "ignore_groups": false,
    "sign_messages": true,
    "create_new_conversation": false
  }'
```

**Success (200):**
```json
{
  "message": "Chatwoot config updated successfully, put this URL in Chatwoot inbox webhook settings:",
  "chatwoot_inbox_webhook_url": "https://YOUR_INSTANCE.uazapi.com/chatwoot/webhook/inst_abc123"
}
```

After receiving the URL, set it as webhook on the Chatwoot inbox.

**Errors:** `400` invalid body · `401` invalid token · `500` save failed.

---

## 8. Business profile

> Business endpoints require a WhatsApp Business account on the instance.

### POST /business/get/profile — Get business profile

Returns the business profile of the target JID.

**Auth:** `token`

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| jid   | string | no       | Business profile JID to query |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/get/profile" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "5511999999999@s.whatsapp.net"
  }'
```

**Success (200):**
```json
{
  "response": {
    "tag": "string",
    "description": "string",
    "address": "string",
    "email": "string",
    "websites": ["https://..."],
    "categories": [ { "id": "123", "localized_display_name": "Loja" } ]
  }
}
```

**Errors:** `400` invalid payload/JID · `401` client not found · `500` server error.

---

### GET /business/get/categories — List business categories

Returns the list of WhatsApp Business categories (id + localized name) available for use in profile updates.

**Auth:** `token`

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/business/get/categories" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success (200):**
```json
{
  "response": [
    { "id": "123", "localized_display_name": "Loja de eletrônicos" }
  ]
}
```

**Errors:** `401` client not found · `500` server error.

---

### POST /business/update/profile — Update business profile

Updates profile fields of the instance's business account. All fields are optional — only the ones sent get updated. At least one of `description`, `address`, `email` is required.

**Auth:** `token`

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| description | string | no | New business description |
| address | string | no | New address |
| email | string | no | New email |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/update/profile" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "description": "Loja de eletrônicos e acessórios",
    "address": "Rua das Flores, 123 - Centro",
    "email": "contato@empresa.com"
  }'
```

**Success (200):** All requested fields updated.
```json
{
  "response": {
    "description": { "status": "updated" },
    "address": { "status": "updated" },
    "email": { "status": "updated" }
  },
  "updated": 3,
  "failed": 0
}
```

**Partial success (207):** At least one field failed.
```json
{
  "response": {
    "description": { "status": "updated" },
    "address": { "status": "error", "error": "upstream unavailable" }
  },
  "updated": 1,
  "failed": 1
}
```

**Errors:** `400` invalid payload or no fields · `401` client not found · `500` all fields failed.

---

## 9. Business catalog

> All catalog endpoints require a WhatsApp Business account with a configured catalog.

### POST /business/catalog/list — List catalog products (paginated)

Lists a page of products from the business catalog. Pagination uses the opaque `after` cursor.

**Pagination rules:**
- First call: send only `jid`.
- Next pages: copy `response.Paging.After` exactly into `after` on the next request.
- `after` is opaque — do not modify/decode.
- Current integration returns up to 10 products per call.
- Response field names come directly from `whatsmeow` structs (PascalCase).

**Auth:** `token`

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| jid   | string | yes | Catalog JID to query |
| after | string | no | Pagination cursor from previous response |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/catalog/list" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "5511999999999@s.whatsapp.net"
  }'
```

**Success (200):**
```json
{
  "response": {
    "JID": {
      "User": "5511999999999",
      "RawAgent": 0,
      "Device": 0,
      "Integrator": 0,
      "Server": "s.whatsapp.net"
    },
    "CartEnabled": false,
    "Source": "",
    "Products": [
      {
        "ID": "1234567890",
        "Name": "Produto Exemplo",
        "Description": "Descrição do produto",
        "Price": { "Amount": "1990", "Currency": "BRL" },
        "SalePrice": "",
        "RetailerID": "sku-123",
        "Url": "https://exemplo.com/produto",
        "Availability": "in stock",
        "IsHidden": false,
        "StatusInfo": { "Status": "active", "CanAppeal": false },
        "MaxAvailable": 10,
        "ImageFetchStatus": "success",
        "Images": [
          {
            "ID": "img-1",
            "OriginalDimensions": { "Height": 720, "Width": 720 },
            "RequestImageUrl": "https://mmg.whatsapp.net/v/t62.7118-24/...",
            "OriginalImageUrl": "https://lookaside.whatsapp.net/..."
          }
        ]
      }
    ],
    "Paging": {
      "Before": "",
      "After": "Q1VSU09SX1BST1hJTUFfUEFHSU5B"
    }
  }
}
```

**Errors:** `400` invalid payload/JID · `401` client not found · `500` server error.

---

### POST /business/catalog/info — Get product info

Returns information for a specific catalog product.

**Auth:** `token`

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| jid   | string | yes      | Catalog JID |
| id    | string | yes      | Product ID |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/catalog/info" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "5511999999999@s.whatsapp.net",
    "id": "1234567890"
  }'
```

**Success (200):**
```json
{
  "response": {
    "id": "1234567890",
    "name": "Produto Exemplo",
    "description": "Descrição",
    "price": "1990",
    "currency": "BRL"
  }
}
```

**Errors:** `400` invalid payload/JID · `401` client not found · `500` server error.

---

### POST /business/catalog/delete — Delete catalog product

**Auth:** `token`

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| id    | string | yes      | Product ID |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/catalog/delete" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "1234567890"
  }'
```

**Success (200):**
```json
{ "response": "Deleted product" }
```

**Errors:** `400` invalid payload · `401` client not found · `500` server error.

---

### POST /business/catalog/show — Show (unhide) product

Makes a hidden catalog product visible.

**Auth:** `token`

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| id    | string | yes      | Product ID |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/catalog/show" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "1234567890"
  }'
```

**Success (200):**
```json
{ "response": "Product shown" }
```

**Errors:** `400` invalid payload · `401` client not found · `500` server error.

---

### POST /business/catalog/hide — Hide product

Hides a catalog product (keeps it in the catalog but not visible to customers).

**Auth:** `token`

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| id    | string | yes      | Product ID |

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/business/catalog/hide" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "id": "1234567890"
  }'
```

**Success (200):**
```json
{ "response": "Product hidden" }
```

**Errors:** `400` invalid payload · `401` client not found · `500` server error.

---

## 10. Admin

### POST /admin/restart — Restart the application

Restarts the whole UAZAPI application, forcing all instances to reconnect at once. Use ONLY for general instability / recovery. After restart, numbers enter automatic reconnection and do NOT end up permanently disconnected.

**Auth:** `admintoken` — this endpoint uses the server admin token, NOT an instance token.

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/admin/restart" \
  -H "admintoken: YOUR_SERVER_ADMIN_TOKEN"
```

**Success (202):**
```json
{ "message": "Restart scheduled" }
```

**Errors:** `500` failed to schedule restart.

**Gotcha:** This is a destructive operation affecting EVERY instance on the server. Coordinate with ops before running.
