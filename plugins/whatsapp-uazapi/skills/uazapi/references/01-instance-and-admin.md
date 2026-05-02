# UAZAPI — Instance, Admin, Profile & Proxy Reference

Covers endpoints from the **Administração**, **Instancia**, **Perfil**, and **Proxy** tags (plus a few tag-adjacent endpoints declared under the same URL paths: CRM `updateFieldsMap` and Chatbot `updatechatbotsettings`).

**Base URL:** `https://YOUR_INSTANCE.uazapi.com`

**Auth headers:**
- `token: <raw-instance-token>` — per-instance operations (raw value, no `Bearer` prefix)
- `admintoken: <raw-admin-token>` — admin-only operations

**Instance states:** `disconnected`, `connecting`, `connected`

---

## Administração

### POST /instance/create

Create a new WhatsApp instance (disconnected). Returns a unique instance token used for all subsequent per-instance calls.

- **Auth:** `admintoken`
- **Notes:** Store the returned `token` — required for every other instance operation. `adminField01/02` are visible to the instance owner via token but only the admin can edit them.

| Field | Type | Req | Description |
|---|---|---|---|
| `name` | string | yes | Instance name (not required to be unique) |
| `systemName` | string | no | System name (default `uazapiGO`) |
| `adminField01` | string | no | Admin metadata slot 1 |
| `adminField02` | string | no | Admin metadata slot 2 |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/create \
  -H "admintoken: ADMIN_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"name":"minha-instancia","systemName":"apilocal","adminField01":"clientId_456"}'
```

**Responses:** `200` success (returns instance + token) · `401` invalid/expired token · `404` not found · `500` internal error.

---

### GET /instance/all

List all instances in the system (admin view).

- **Auth:** `admintoken`
- Returns id, name, token, status, profile info, created/updated timestamps, last disconnect info.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/instance/all \
  -H "admintoken: ADMIN_TOKEN_HERE"
```

**Responses:** `200` list returned · `401` unauthorized · `403` invalid admintoken · `500` internal error.

---

### POST /instance/updateAdminFields

Update the admin metadata fields (`adminField01/02`) of an instance.

- **Auth:** `admintoken`
- **Notes:** Only admin can edit these fields. They persist in the DB and are viewable by the instance owner.

| Field | Type | Req | Description |
|---|---|---|---|
| `id` | string | yes | Instance ID |
| `adminField01` | string | no | Admin metadata slot 1 |
| `adminField02` | string | no | Admin metadata slot 2 |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/updateAdminFields \
  -H "admintoken: ADMIN_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"id":"inst_123456","adminField01":"clientId_456","adminField02":"integration_xyz"}'
```

**Responses:** `200` updated · `401` invalid admintoken · `404` instance not found · `500` internal error.

---

## Instancia

### POST /instance/connect

Start the connection flow to WhatsApp. Returns QR code (no `phone`) or pairing code (with `phone`).

- **Auth:** `token`
- **Notes:**
  - QR code timeout: 2 minutes. Pairing-code timeout: 5 minutes.
  - Status moves to `connecting` while pending.
  - After connection, messages from the last 7 days are stored and accessible via `POST /message/find` and `POST /chat/find`. Older messages are purged overnight.
  - Monitor progress via `GET /instance/status`.
  - History-sync messages are emitted to the `history` webhook event.

| Field | Type | Req | Description |
|---|---|---|---|
| `phone` | string | no | E.164 digits only (10–15 chars). If present, returns pairing code; if omitted, returns QR code. |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/connect \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"phone":"5511999999999"}'
```

**Responses:** `200` success (returns `connected`, `loggedIn`, `jid`, `instance`) · `401` invalid token · `404` instance not found · `429` concurrent connection limit reached · `500` internal error.

---

### POST /instance/disconnect

Fully disconnect the instance from WhatsApp. A new QR code/pairing code will be required to reconnect.

- **Auth:** `token`
- **Notes:** Disconnect differs from hibernate — disconnect ends the session completely. Use when you need to force re-authentication or clear credentials.

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/disconnect \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` disconnected · `401` invalid token · `404` instance not found · `500` internal error.

---

### POST /instance/reset

Request a controlled runtime reset of the current instance (useful when the session is stuck or queue is not progressing). Does NOT delete the instance record.

- **Auth:** `token`
- **Notes:** Response indicates one of: reset started, reset already running, or cooldown active. Always returns `instanceId`, `resetting`, `queuedRecoveryAttempted`.

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/reset \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` reset accepted / in progress / cooldown · `401` token missing or client not found · `403` blocked by reconnection policy · `409` session not reconnectable by reset · `500` internal error.

---

### GET /instance/status

Return the current status of the instance — connection state, QR/pairing code (if connecting), last-disconnect info, full instance object.

- **Auth:** `token`
- **Notes:** Use during connection to poll QR/pairing codes and detect handshake completion.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/instance/status \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` returns `instance` + `status{connected,loggedIn,jid}` · `401` invalid/expired token · `404` instance not found · `500` internal error.

---

### POST /instance/updateInstanceName

Rename an existing instance. Name does NOT need to be unique.

- **Auth:** `token`

| Field | Type | Req | Description |
|---|---|---|---|
| `name` | string | yes | New instance name |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/updateInstanceName \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"name":"Minha Nova Instancia 2024"}'
```

**Responses:** `200` updated · `401` invalid token · `404` not found · `500` internal error.

---

### DELETE /instance

Permanently delete the instance from the system (also disconnects the device).

- **Auth:** `token`

```bash
curl -X DELETE https://YOUR_INSTANCE.uazapi.com/instance \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` deleted · `401` auth failure · `404` not found · `500` internal error.

---

### GET /instance/privacy

Fetch the current WhatsApp privacy settings for the instance.

- **Auth:** `token`
- **Notes:**
  - **Status** here means the personalized tagline under the user's name (e.g., "Disponível"), NOT stories/reels.
  - **Broadcast** (stories/reels) privacy settings cannot be changed via API.
  - Returns: `groupadd`, `last`, `status`, `profile`, `readreceipts`, `online`, `calladd`.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/instance/privacy \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` settings returned · `401` invalid token / client not found · `500` internal error.

---

### POST /instance/privacy

Update one or multiple WhatsApp privacy settings. Only fields sent are updated.

- **Auth:** `token`
- **Notes:** `minProperties: 1`, no additional properties allowed. Same status/broadcast caveats as GET.

| Field | Type | Req | Allowed values |
|---|---|---|---|
| `groupadd` | string | no | `all`, `contacts`, `contact_blacklist`, `none` |
| `last` | string | no | `all`, `contacts`, `contact_blacklist`, `none` |
| `status` | string | no | `all`, `contacts`, `contact_blacklist`, `none` |
| `profile` | string | no | `all`, `contacts`, `contact_blacklist`, `none` |
| `readreceipts` | string | no | `all`, `none` |
| `online` | string | no | `all`, `match_last_seen` |
| `calladd` | string | no | `all`, `known` |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/privacy \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"groupadd":"contacts","last":"none","status":"contacts"}'
```

**Responses:** `200` updated (returns full settings) · `400` invalid payload / invalid type or value · `401` client not found · `500` `No session` or WhatsApp error.

---

### POST /instance/presence

Update the global presence status (online/offline) for the instance.

- **Auth:** `token`
- **Notes:**
  - `unavailable` + API as only active device → delivery/read receipts (ticks) are NOT sent/received, and `message_update` events may not fire. Workaround: keep WhatsApp Web/mobile active, or use `available`.
  - Internal API operations may temporarily flip presence to `available`, which may also update last-seen.

| Field | Type | Req | Description |
|---|---|---|---|
| `presence` | string | yes | `available` or `unavailable` |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/presence \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"presence":"available"}'
```

**Responses:** `200` updated · `400` invalid payload/value · `401` client not found · `500` no session.

---

### POST /instance/updateDelaySettings

Configure the delay interval between direct messages (async=true). Does NOT affect campaigns.

- **Auth:** `token`
- **Notes:**
  - `msg_delay_min=0` disables delay.
  - If `msg_delay_max < msg_delay_min`, system auto-adjusts max to equal min.
  - Negative values are coerced to 0.

| Field | Type | Req | Description |
|---|---|---|---|
| `msg_delay_min` | integer (seconds, >=0) | yes | Minimum delay |
| `msg_delay_max` | integer (seconds, >=0) | yes | Maximum delay |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/updateDelaySettings \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"msg_delay_min":0,"msg_delay_max":2}'
```

**Responses:** `200` updated · `400` invalid payload · `401` client not found · `500` failed to update.

---

## Instance-adjacent (Chatbot / CRM tags, same URL prefix)

### POST /instance/updatechatbotsettings

Configure the built-in OpenAI-powered chatbot on this instance.

- **Tag:** Chatbot Configurações
- **Auth:** `token`

| Field | Type | Req | Description |
|---|---|---|---|
| `openai_apikey` | string | no | OpenAI API key (starts with `sk-`) |
| `chatbot_enabled` | boolean | no | Enable/disable chatbot |
| `chatbot_ignoreGroups` | boolean | no | Ignore group messages |
| `chatbot_stopConversation` | string | no | Keyword user can send to pause chatbot |
| `chatbot_stopMinutes` | integer | no | Minutes chatbot stays off after stop keyword |
| `chatbot_stopWhenYouSendMsg` | integer | no | Minutes chatbot stays off after you send a message outside the API (`0` disables this behavior) |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/updatechatbotsettings \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{
    "openai_apikey":"sk-1234567890abcdefghijklmnopqrstuvwxyz",
    "chatbot_enabled":true,
    "chatbot_ignoreGroups":true,
    "chatbot_stopConversation":"stop",
    "chatbot_stopMinutes":30,
    "chatbot_stopWhenYouSendMsg":5
  }'
```

**Responses:** `200` success (returns instance) · `401` invalid token · `404` not found · `500` internal error.

---

### POST /instance/updateFieldsMap

Configure up to 20 custom lead fields (`lead_field01`–`lead_field20`) for CRM integration.

- **Tag:** CRM
- **Auth:** `token`
- **Notes:**
  - Each field <= 255 chars.
  - Only fields included in the payload are updated; omitted fields keep current values.

| Field | Type | Req | Description |
|---|---|---|---|
| `lead_field01` ... `lead_field20` | string (<=255) | no | Custom CRM field mapping/label |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/updateFieldsMap \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{
    "lead_field01":"nome",
    "lead_field02":"email",
    "lead_field03":"telefone",
    "lead_field04":"cidade"
  }'
```

**Responses:** `200` success (returns instance with `fieldsMap`) · `400` invalid fields/payload · `401` invalid token · `404` not found · `500` DB update error.

---

## Perfil

### POST /profile/name

Change the WhatsApp profile display name for the instance.

- **Auth:** `token`
- **Notes:** Instance must be connected. Max 25 chars. WhatsApp may rate-limit name changes.

| Field | Type | Req | Description |
|---|---|---|---|
| `name` | string (<=25) | yes | New profile display name |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/profile/name \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"name":"Minha Empresa - Atendimento"}'
```

**Responses:** `200` updated (returns `profile.name`, `updated_at`) · `400` invalid name · `401` no session · `403` rate limit / account restricted · `500` internal error.

---

### POST /profile/image

Change the WhatsApp profile picture. Accepts URL, base64, or a remove command.

- **Auth:** `token`
- **Notes:**
  - Instance must be connected.
  - Image should be JPEG, 640x640 px.
  - Send `"remove"` or `"delete"` in `image` to clear the picture.

| Field | Type | Req | Description |
|---|---|---|---|
| `image` | string | yes | HTTP(S) URL, base64 data URI, or `remove`/`delete` |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/profile/image \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"image":"https://picsum.photos/640/640.jpg"}'
```

**Responses:** `200` updated (returns `image_updated`, `image_removed`, `updated_at`) · `400` invalid format / URL unreachable · `401` no session · `403` rate limit / account restricted · `413` image too large · `500` internal error.

---

## Proxy

### GET /instance/proxy

Retrieve the current proxy configuration and last connectivity test result.

- **Auth:** `token`
- **Notes:**
  - uazapiGO defaults to an internal Brazilian proxy.
  - You may switch to your own proxy (`proxy_url`) or use the silver_proxy Android app (https://github.com/uazapi/silver_proxy_apk).
  - `proxy_url` is masked in the response.

```bash
curl -X GET https://YOUR_INSTANCE.uazapi.com/instance/proxy \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Response fields:** `enabled` (bool), `proxy_url` (masked string), `last_test_at` (ms timestamp), `last_test_error` (string), `validation_error` (bool).

**Responses:** `200` config returned · `401` unauthorized · `500` internal error.

---

### POST /instance/proxy

Enable, switch, or disable the proxy. URL is validated before save; connection may auto-restart to apply.

- **Auth:** `token`
- **Notes:** If `enable=false`, the existing proxy is removed and the instance falls back to the default internal proxy.

| Field | Type | Req | Description |
|---|---|---|---|
| `enable` | boolean (default `true`) | yes | `true` to enable/set proxy; `false` to remove |
| `proxy_url` | string | conditional | Required when `enable=true` and you want a custom proxy |

```bash
curl -X POST https://YOUR_INSTANCE.uazapi.com/instance/proxy \
  -H "token: INSTANCE_TOKEN_HERE" \
  -H "Content-Type: application/json" \
  -d '{"enable":true,"proxy_url":"http://usuario:senha@ip:porta"}'
```

**Responses:** `200` configured (returns `details`, `proxy{...}`, `restart_requested`) · `400` invalid payload / validation failed · `401` unauthorized · `500` internal error.

---

### DELETE /instance/proxy

Remove the custom proxy and revert to the default internal proxy. May restart the connection to apply.

- **Auth:** `token`

```bash
curl -X DELETE https://YOUR_INSTANCE.uazapi.com/instance/proxy \
  -H "token: INSTANCE_TOKEN_HERE"
```

**Responses:** `200` removed (returns `details`, `proxy.enabled`, `restart_requested`) · `401` unauthorized · `500` internal error.

---

## Quick summary — endpoints in this reference

| # | Method | Path | Tag | Auth |
|---|---|---|---|---|
| 1 | POST | `/instance/create` | Administração | admintoken |
| 2 | GET | `/instance/all` | Administração | admintoken |
| 3 | POST | `/instance/updateAdminFields` | Administração | admintoken |
| 4 | POST | `/instance/connect` | Instancia | token |
| 5 | POST | `/instance/disconnect` | Instancia | token |
| 6 | POST | `/instance/reset` | Instancia | token |
| 7 | GET | `/instance/status` | Instancia | token |
| 8 | POST | `/instance/updateInstanceName` | Instancia | token |
| 9 | DELETE | `/instance` | Instancia | token |
| 10 | GET | `/instance/privacy` | Instancia | token |
| 11 | POST | `/instance/privacy` | Instancia | token |
| 12 | POST | `/instance/presence` | Instancia | token |
| 13 | POST | `/instance/updateDelaySettings` | Instancia | token |
| 14 | POST | `/instance/updatechatbotsettings` | Chatbot Configurações | token |
| 15 | POST | `/instance/updateFieldsMap` | CRM | token |
| 16 | POST | `/profile/name` | Perfil | token |
| 17 | POST | `/profile/image` | Perfil | token |
| 18 | GET | `/instance/proxy` | Proxy | token |
| 19 | POST | `/instance/proxy` | Proxy | token |
| 20 | DELETE | `/instance/proxy` | Proxy | token |
