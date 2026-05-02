# UAZAPI — Newsletters e Canais

Reference for all `/newsletter/*` endpoints. Newsletters (also called "Canais" / "Channels" in WhatsApp) are broadcast-style feeds.

**Base URL:** `https://YOUR_INSTANCE.uazapi.com`

## Common conventions

- **Auth header:** every request requires the instance `token` header.
- **JID format:** newsletter JIDs use the `@newsletter` suffix, e.g. `120363123456789012@newsletter`. You can pass either:
  - `id` — bare numeric ID (e.g. `"120363123456789012"`); the backend appends `@newsletter` automatically.
  - `jid` — full JID with the `@newsletter` suffix.
- **`serverid` vs `messageid`:** posts in a channel are addressed by either an integer `serverid` (sequential, WhatsApp-assigned) or a string `messageid` (logical ID like `3EB0B4302B3A8A52F7A1`).
- **Pictures:** `picture` fields accept HTTP/HTTPS URL, raw base64, or data URI. Images above **1 MB** are rejected.
- **Common error body:** `{ "error": "<message>" }`. Typical 401: `client not found` (instance not authenticated). Typical 500: `connection closed`.

---

## POST /newsletter/create

Create a new WhatsApp channel/newsletter owned by the authenticated instance.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `name` | string | yes | Channel display name. |
| `description` | string | no | Channel description/bio. |
| `picture` | string | no | URL, raw base64 or data URI of the channel picture. Max 1 MB. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/create" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Canal de Promoções",
    "description": "Ofertas e novidades da loja",
    "picture": "https://example.com/newsletter.png"
  }'
```

**Success (200)**

```json
{ "response": { "id": "120363123456789012", "jid": "120363123456789012@newsletter", "name": "Canal de Promoções" } }
```

`response` is the raw channel metadata returned by WhatsApp (opaque object).

**Errors:** `400` (`name is required`), `401` (`client not found`), `500`.

---

## GET /newsletter/list

List channels the instance is currently subscribed to.

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/newsletter/list" \
  -H "token: INSTANCE_TOKEN"
```

**Success (200)**

```json
{ "response": [ { "id": "120363123456789012", "jid": "120363...@newsletter", "name": "Canal X" } ] }
```

Array of opaque channel metadata objects.

**Errors:** `401`, `500`.

---

## POST /newsletter/info

Fetch details of a single channel by `id` or `jid`.

**Request body** (one of the two is required)

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID; backend converts to `@newsletter`. |
| `jid` | string | one-of | Full JID, e.g. `120363123456789012@newsletter`. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/info" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": { ... } }` — opaque channel metadata.

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/link

Resolve a channel from its invite key (the slug that appears in a channel invite link).

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `key` | string | yes | Invite key of the channel. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/link" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "key": "AbCdEfGhIjKlMn" }'
```

**Success (200):** `{ "response": { ... } }` — opaque channel metadata.

**Errors:** `400` (`key is required`), `401`, `500`.

---

## POST /newsletter/subscribe

Subscribe temporarily to a channel's internal live updates stream (views/reactions). **This does NOT create a webhook event** — it only returns the duration of the temporary subscription. For channel views/reactions you still need to poll `/newsletter/updates`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/subscribe" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "id": "120363123456789012" }'
```

**Success (200)**

```json
{ "response": "5m0s" }
```

The string is a Go duration (temporary subscription TTL).

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/messages

Fetch posts of a channel directly from WhatsApp. Does not depend on locally stored messages — useful to load recent history or paginate backwards using `beforeid`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `count` | integer | no | How many posts to return (min 1). |
| `beforeid` | integer | no | Paginate backwards from this `serverid`. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/messages" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "count": 20,
    "beforeid": 12345
  }'
```

**Success (200)**

```json
{
  "response": [
    {
      "serverid": 12345,
      "messageid": "3EB0B4302B3A8A52F7A1",
      "type": "text",
      "timestamp": "2026-03-24T18:20:00Z",
      "viewsCount": 1200,
      "reactionCounts": { "👍": 22, "🔥": 7 },
      "message": { "conversation": "Post do canal" }
    }
  ]
}
```

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/messages/edit

Edit a recent post (text or media caption) in a channel. Only `text`, `image`, `video`, `document` types are editable. Does not depend on local storage — the backend scans the recent channel history to locate the target post.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `messageid` | string | one-of | Logical message ID of the target post. |
| `serverid` | integer | one-of | Sequential server ID of the target post. |
| `text` | string | **yes** | New text or new caption. |
| `count` | integer | no | Messages per page while searching for the target post. |
| `maxpages` | integer | no | Max pages to scan while searching for the target post. |

At least one of `messageid` or `serverid` is required in addition to `text`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/messages/edit" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "messageid": "3EB0B4302B3A8A52F7A1",
    "text": "Post atualizado"
  }'
```

**Success (200)**

```json
{
  "response": {
    "jid": "120363123456789012@newsletter",
    "targetmessageid": "3EB0B4302B3A8A52F7A1",
    "targetserverid": 12345,
    "messageid": "3EB01234567890ABCDEF",
    "serverid": 12346
  }
}
```

**Errors:** `400` (`text is required`, invalid payload), `401`, `404` (`newsletter message not found in recent history`), `500`.

---

## POST /newsletter/messages/delete

Delete (revoke) a recent post in a channel directly on WhatsApp. Does not depend on local storage.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `messageid` | string | one-of | Logical message ID of the post. |
| `serverid` | integer | one-of | Sequential server ID of the post. |
| `count` | integer | no | Messages per page while searching for the post. |
| `maxpages` | integer | no | Max pages to scan while searching for the post. |

At least one of `messageid` or `serverid` is required.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/messages/delete" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "id": "120363123456789012", "serverid": 12345 }'
```

**Success (200)**

```json
{
  "response": {
    "jid": "120363123456789012@newsletter",
    "targetmessageid": "3EB0B4302B3A8A52F7A1",
    "targetserverid": 12345,
    "messageid": "3EB01234567890ABCDEF",
    "serverid": 12346
  }
}
```

**Errors:** `400` (`messageid or serverid is required`), `401`, `404`, `500`.

---

## POST /newsletter/updates

Fetch **updates** (views/reactions) for channel posts that already exist. Different from `/newsletter/messages`:

- `/newsletter/messages` returns post **content**.
- `/newsletter/updates` returns later **changes** (metrics).

There is NO `newsletter_messages_update` webhook event — poll this route on demand for views/reactions.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `count` | integer | no | Max updates to return. |
| `afterid` | integer | no | Only return updates after this `serverid`. |
| `since` | integer | no | Cutoff timestamp. If > `1000000000000` treated as milliseconds, otherwise seconds. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/updates" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "count": 50,
    "afterid": 12345
  }'
```

**Success (200)**

```json
{
  "response": [
    {
      "serverid": 12345,
      "messageid": "3EB0B4302B3A8A52F7A1",
      "type": "text",
      "timestamp": "2026-03-24T19:00:00Z",
      "viewsCount": 1540,
      "reactionCounts": { "👍": 35, "🔥": 11 },
      "message": {}
    }
  ]
}
```

The `message` field may be absent on many live updates.

**Errors:** `400`, `401`, `500`.

---

## POST /newsletter/viewed

Mark one or more posts as viewed via their `serverids`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `serverids` | integer[] | yes | List of post server IDs to mark as viewed. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/viewed" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "serverids": [12345, 12346]
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`serverids is required`), `401`, `500`.

---

## POST /newsletter/reaction

React to a channel post. Send an empty `reaction` to remove the reaction.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `serverid` | integer | yes | Target post server ID. |
| `reaction` | string | yes | Emoji reaction. Empty string removes the reaction. |
| `reactionmessageid` | string | no | Optional custom reaction message ID; WhatsApp auto-generates if omitted. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/reaction" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "serverid": 12345,
    "reaction": "🔥"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`serverid is required`), `401`, `500`.

---

## POST /newsletter/follow

Follow a channel.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/follow" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/unfollow

Unfollow a channel.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/unfollow" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400`, `401`, `500`.

---

## POST /newsletter/mute

Mute notifications from a channel.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/mute" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400`, `401`, `500`.

---

## POST /newsletter/unmute

Unmute a channel.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/unmute" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400`, `401`, `500`.

---

## POST /newsletter/delete

Delete a channel (owner-only). Irreversible on WhatsApp.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/delete" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400`, `401`, `500`.

---

## POST /newsletter/picture

Update the channel picture. Accepts URL, raw base64 or data URI. Images above 1 MB are rejected.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `picture` | string | yes | New picture source (URL, base64, data URI). |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/picture" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "picture": "https://example.com/newsletter.png"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`empty image source`), `401`, `500`.

---

## POST /newsletter/name

Update the channel display name.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `name` | string | yes | New channel name. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/name" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "name": "Canal de Promoções VIP"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`name is required`), `401`, `500`.

---

## POST /newsletter/description

Update the channel description.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `description` | string | no | New description. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/description" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "description": "Atualizações, ofertas e novidades"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/settings

Update channel settings. Currently only controls `reactionCodes`.

**Accepted `reactionCodes` values:** `all`, `basic`, `none`, `blocklist`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `reactionCodes` | string | yes | One of `all`, `basic`, `none`, `blocklist`. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/settings" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "reactionCodes": "basic"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`invalid reactionCodes`), `401`, `500`.

---

## POST /newsletter/search

Search public channels in WhatsApp's channel directory. Supports pagination via cursor (`after`).

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `limit` | integer | no | Page size. |
| `view` | string | no | View filter, e.g. `RECOMMENDED`. |
| `countryCodes` | string[] | no | Country code filters (e.g. `["BR"]`). |
| `searchText` | string | no | Free-text search query. |
| `after` | string | no | Cursor from a previous response's `response.after` for pagination. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/search" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "limit": 20,
    "view": "RECOMMENDED",
    "countryCodes": ["BR"],
    "searchText": "promo"
  }'
```

**Success (200)**

```json
{
  "response": {
    "after": "YXJyYXljb25uZWN0aW9uOjIw",
    "data": [ { "id": "120363...", "name": "...", "description": "..." } ]
  }
}
```

`after` is `null` when there are no more pages.

**Errors:** `400` (`invalid payload`), `401`, `500`.

---

## POST /newsletter/admin/invite

Invite a phone number to become admin of the channel.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `phone` | string | yes | Phone number (E.164 without `+`, e.g. `5511999999999`). |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/admin/invite" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "phone": "5511999999999"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`phone is required`), `401`, `500`.

---

## POST /newsletter/admin/accept

Accept a pending admin invite.

**Request body:** `id` or `jid`.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/admin/accept" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "jid": "120363123456789012@newsletter" }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`invalid newsletter id`), `401`, `500`.

---

## POST /newsletter/admin/remove

Remove an administrator from the channel, by phone.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `phone` | string | yes | Phone number of the admin to remove. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/admin/remove" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "phone": "5511999999999"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`phone is required`), `401`, `500`.

---

## POST /newsletter/admin/revoke

Revoke a pending admin invite, identified by the invitee's phone.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `phone` | string | yes | Phone number of the invitee whose invite should be revoked. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/admin/revoke" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "phone": "5511999999999"
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`phone is required`), `401`, `500`.

---

## POST /newsletter/owner/transfer

Transfer channel ownership to another phone. Optionally remove the previous owner from the admin role with `quitAdmin: true`.

**Request body**

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | one-of | Numeric channel ID. |
| `jid` | string | one-of | Full `@newsletter` JID. |
| `phone` | string | yes | Phone number of the new owner. |
| `quitAdmin` | boolean | no | If `true`, remove the previous owner from admin after transfer. Default `false`. |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/newsletter/owner/transfer" \
  -H "token: INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "jid": "120363123456789012@newsletter",
    "phone": "5511999999999",
    "quitAdmin": false
  }'
```

**Success (200):** `{ "response": true }`

**Errors:** `400` (`phone is required`), `401`, `500`.

---

## Gotchas

- **No webhook event for channel metrics.** There is no `newsletter_messages_update` webhook. The only channel-related webhook event is `newsletter_messages` (new posts). For views/reactions, poll `/newsletter/updates`.
- **`/newsletter/subscribe` is a local live-update subscription** — it does not create a webhook, it only enables internal streaming for a few minutes. Resubscribe periodically if you need continuous live metrics.
- **Edit/delete scan a window.** `/newsletter/messages/edit` and `/newsletter/messages/delete` do not use stored data — they scan recent channel history. If a target post is outside the `count * maxpages` window you'll get `404 newsletter message not found in recent history`. Raise `count` and/or `maxpages` to widen the scan.
- **Images >1 MB are rejected** in both `create` and `picture`.
- Always prefer passing `jid` when you already have it — it avoids an extra conversion on the backend.
