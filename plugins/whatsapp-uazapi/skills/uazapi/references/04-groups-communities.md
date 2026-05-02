# UAZAPI — Grupos e Comunidades

Reference for all group and community management endpoints in the UAZAPI WhatsApp REST API.

**Base URL:** `https://YOUR_INSTANCE.uazapi.com`

**Authentication:** All endpoints require the `token` header containing the instance token.

```
token: YOUR_INSTANCE_TOKEN
```

## JID Format Conventions

- **Group JID:** `<numeric_id>@g.us` (e.g., `120363339858396166@g.us`). All group identifiers end with `@g.us`.
- **User JID:** `<phone>@s.whatsapp.net` (e.g., `5521987654321@s.whatsapp.net`).
- **Phone numbers** (in create/participant payloads): international format, digits only, no `+`, no spaces (e.g., `5521987905995`).
- **Invite codes:** short code (e.g., `IYnl5Zg9bUcJD32rJrDzO7`) or full URL (`https://chat.whatsapp.com/<code>`).

## Admin Requirements

Many endpoints require the connected instance to be an **administrator** of the target group. These are explicitly marked below. Non-admin calls return `403`.

## Communities vs Groups

- A **community** is a container that groups multiple related groups under a single administration.
- When a community is created, an initial **announcements group** is created automatically.
- Additional groups are linked/unlinked using `/community/editgroups`.
- Communities use the same `@g.us` JID format as groups.

---

# Groups — CRUD

## POST /group/create

Create a new WhatsApp group with initial participants.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field        | Type     | Required | Description |
|--------------|----------|----------|-------------|
| name         | string   | yes      | Group name (1-100 chars) |
| participants | string[] | yes      | Phone numbers (digits only, 1-50 items) — creator counts separately |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/create" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Equipe de Projeto",
    "participants": [
      "5521987905995",
      "5511912345678"
    ]
  }'
```

**Success response (200)** — returns the created `Group` object (JID, Name, Participants, IsLocked, IsAnnounce, etc.).

**Errors**

| Code | Meaning |
|------|---------|
| 400  | Invalid payload (`Could not parse phone`) |
| 500  | `Failed to create group` |

**Notes**

- Numbers must be provided without formatting (digits only).
- Minimum 1 participant besides the creator; maximum 50.
- Response includes which participants were added successfully vs. failed.

---

## POST /group/info

Retrieve detailed information about a group (details, participants, settings, optional invite link).

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field                    | Type    | Required | Description |
|--------------------------|---------|----------|-------------|
| groupjid                 | string  | yes      | Group JID (`<id>@g.us`) |
| getInviteLink            | boolean | no       | Include group invite link (default `false`) |
| getRequestsParticipants  | boolean | no       | Include pending join requests (default `false`) |
| force                    | boolean | no       | Force refresh, bypassing cache (default `false`) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/info" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363153742561022@g.us",
    "getInviteLink": true,
    "getRequestsParticipants": false,
    "force": false
  }'
```

**Success response (200)**

```json
{
  "JID": "120363153742561022@g.us",
  "Name": "uazapiGO Community",
  "Participants": [
    {
      "JID": "5521987654321@s.whatsapp.net",
      "IsAdmin": true
    }
  ],
  "IsLocked": false,
  "IsAnnounce": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | Invalid payload |
| 404  | Group not found |
| 500  | `Failed to retrieve group information` |

**Notes**

- `getRequestsParticipants=true` requires admin to return meaningful data.
- Use `force=true` sparingly; hits WhatsApp directly.

---

## POST /group/inviteInfo

Retrieve group info from an invite code or full WhatsApp invite URL, without joining.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field      | Type   | Required | Description |
|------------|--------|----------|-------------|
| invitecode | string | yes      | Short invite code or full `chat.whatsapp.com/...` URL |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/inviteInfo" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "invitecode": "https://chat.whatsapp.com/IYnl5Zg9bUcJD32rJrDzO7"
  }'
```

**Success response (200)** — same `Group` schema as `/group/info`.

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `Invalid invite code` |
| 404  | `Group invite link is invalid or has expired` |
| 500  | `Failed to retrieve group information` |

**Notes**

- Useful for previewing a group before joining.
- Accepts both bare code (`IYnl5Zg9bUcJD32rJrDzO7`) and full URL.

---

## POST /group/join

Join a group using an invite code or URL.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field      | Type   | Required | Description |
|------------|--------|----------|-------------|
| invitecode | string | yes      | Invite code or full URL (10-50 chars) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/join" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "invitecode": "https://chat.whatsapp.com/IYnl5Zg9bUcJD32rJrDzO7"
  }'
```

**Success response (200)**

```json
{
  "response": "Group join successful",
  "group": { "JID": "120363153742561022@g.us", "Name": "..." },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `Invalid invite code` |
| 403  | `Unable to join group` (already in, or blocked) |
| 500  | `Error processing group invite` |

---

## POST /group/leave

Leave a group.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type   | Required | Description |
|----------|--------|----------|-------------|
| groupjid | string | yes      | Group JID (`^\d+@g\.us$`) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/leave" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363324255083289@g.us"
  }'
```

**Success response (200)**

```json
{ "response": "Group leave successful" }
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `invalid payload` |
| 500  | `error leaving group` |

**Notes**

- If the user is the **last admin**, the group is dissolved.
- Otherwise the user is removed as a regular member.

---

## GET /group/list

Return all groups for the current instance.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Query parameters**

| Name           | Type    | Default | Description |
|----------------|---------|---------|-------------|
| force          | boolean | false   | `true` fetches fresh data from WhatsApp, bypassing cache |
| noparticipants | boolean | false   | `true` omits participants from response (lighter payload) |

**curl**

```bash
curl -X GET "https://YOUR_INSTANCE.uazapi.com/group/list?force=false&noparticipants=false" \
  -H "token: YOUR_INSTANCE_TOKEN"
```

**Success response (200)**

```json
{
  "groups": [
    { "JID": "120363153742561022@g.us", "Name": "Group A", "Participants": [] }
  ]
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 500  | Internal server error |

---

## POST /group/list

Same as GET, but supports filters, search and pagination via JSON body.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field           | Type    | Required | Description |
|-----------------|---------|----------|-------------|
| limit           | integer | no       | Page size (default 50, max 1000) |
| offset          | integer | no       | Zero-based offset (default 0) |
| search          | string  | no       | Filter groups by name/JID |
| force           | boolean | no       | Force cache refresh (default `false`) |
| noParticipants  | boolean | no       | Omit participant list (default `false`) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/list" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "limit": 50,
    "offset": 0,
    "search": "suporte",
    "force": false,
    "noParticipants": false
  }'
```

**Success response (200)**

```json
{
  "groups": [
    { "JID": "120363153742561022@g.us", "Name": "Suporte" }
  ],
  "pagination": {
    "totalRecords": 125,
    "limit": 50,
    "offset": 0
  }
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 500  | Internal server error |

---

## POST /group/resetInviteCode

Generate a new invite code, invalidating the previous one. **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type   | Required | Description |
|----------|--------|----------|-------------|
| groupjid | string | yes      | Group JID |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/resetInviteCode" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363308883996631@g.us"
  }'
```

**Success response (200)**

```json
{
  "InviteLink": "https://chat.whatsapp.com/AbCdEfGhIjKlMnOpQrStUv",
  "group": { "JID": "120363308883996631@g.us", "Name": "..." },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `Could not parse Group JID` |
| 403  | `User is not an admin of this group` |
| 500  | `Failed to reset group invite link` |

---

# Groups — Settings

## POST /group/updateAnnounce

Configure whether only admins can send messages. **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type    | Required | Description |
|----------|---------|----------|-------------|
| groupjid | string  | yes      | Group JID |
| announce | boolean | yes      | `true`: only admins can post; `false`: all participants can post |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateAnnounce" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363339858396166@g.us",
    "announce": true
  }'
```

**Success response (200)**

```json
{
  "response": "Group announce enabled successfully",
  "group": { "JID": "120363339858396166@g.us", "IsAnnounce": true },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 401  | Missing/invalid token |
| 403  | User is not an admin of this group |
| 404  | Group not found |
| 500  | Internal server error |

---

## POST /group/updateDescription

Change the group description (topic). **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field       | Type   | Required | Description |
|-------------|--------|----------|-------------|
| groupjid    | string | yes      | Group JID (`^[0-9]+@g\.us$`) |
| description | string | yes      | New description (max 512 chars) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateDescription" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363339858396166@g.us",
    "description": "Grupo oficial de suporte"
  }'
```

**Success response (200)**

```json
{
  "response": "Group description updated successfully",
  "group": { "JID": "120363339858396166@g.us", "Name": "..." },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 401  | Invalid/missing token |
| 403  | User is not an admin of this group |
| 404  | Group not found |
| 413  | Description exceeds max length |

---

## POST /group/updateImage

Update group profile image. Accepts URL, base64, or `remove`/`delete` to clear. **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type   | Required | Description |
|----------|--------|----------|-------------|
| groupjid | string | yes      | Group JID |
| image    | string | yes      | Image URL, base64 string, or `"remove"`/`"delete"` |

**Image requirements:** JPEG, max 640x640 px.

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateImage" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363308883996631@g.us",
    "image": "https://example.com/image.jpg"
  }'
```

**Success response (200)**

```json
{
  "response": "Group image updated successfully",
  "group": { "JID": "120363308883996631@g.us" },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | Invalid parameters |
| 401  | Invalid/expired token |
| 403  | User is not an admin of this group |
| 413  | Image too large |
| 415  | Invalid image format |

---

## POST /group/updateLocked

Control whether only admins can edit group info (name, description, image, etc.). **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type    | Required | Description |
|----------|---------|----------|-------------|
| groupjid | string  | yes      | Group JID |
| locked   | boolean | yes      | `true`: only admins edit info; `false`: any participant |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateLocked" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363308883996631@g.us",
    "locked": true
  }'
```

**Success response (200)**

```json
{
  "response": "Group lock status changed successfully",
  "group": { "JID": "120363308883996631@g.us", "IsLocked": true },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 403  | User is not an admin of this group |
| 404  | Group not found |

**Notes**

- This setting only affects editing group info — it does **not** control who can add members.

---

## POST /group/updateName

Change the group name. **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field    | Type   | Required | Description |
|----------|--------|----------|-------------|
| groupjid | string | yes      | Group JID |
| name     | string | yes      | New name (1-25 chars) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateName" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363339858396166@g.us",
    "name": "Grupo de Suporte"
  }'
```

**Success response (200)**

```json
{
  "response": "Group name updated successfully",
  "group": { "JID": "120363339858396166@g.us", "Name": "Grupo de Suporte" },
  "needs_refresh": false
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `Invalid payload` |
| 401  | `Unauthorized` |
| 403  | `User is not an admin of this group` |
| 404  | `Group not found` |
| 500  | `Failed to update group name` |

---

# Groups — Participants

## POST /group/updateParticipants

Manage participants: add, remove, promote, demote, approve, or reject join requests. **Admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field        | Type     | Required | Description |
|--------------|----------|----------|-------------|
| groupjid     | string   | yes      | Group JID |
| action       | string   | yes      | One of: `add`, `remove`, `promote`, `demote`, `approve`, `reject` |
| participants | string[] | yes      | Phone numbers (international, digits only) or user JIDs |

**Action values**

| Action  | Effect |
|---------|--------|
| add     | Add participants to the group |
| remove  | Remove participants from the group |
| promote | Grant admin privileges |
| demote  | Revoke admin privileges |
| approve | Approve pending join requests |
| reject  | Reject pending join requests |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/group/updateParticipants" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "groupjid": "120363308883996631@g.us",
    "action": "promote",
    "participants": [
      "5521987654321",
      "5511999887766"
    ]
  }'
```

**Success response (200)**

```json
{
  "groupUpdated": [
    { "JID": "5521987654321@s.whatsapp.net", "Error": 0 },
    { "JID": "5511999887766@s.whatsapp.net", "Error": 0 }
  ],
  "group": { "JID": "120363308883996631@g.us" },
  "needs_refresh": false
}
```

`groupUpdated[].Error` is `0` on success; non-zero codes indicate per-participant failures (e.g. user not on WhatsApp, already admin, etc.).

**Errors**

| Code | Meaning |
|------|---------|
| 400  | Invalid parameters |
| 403  | User is not an admin of this group |
| 500  | Internal server error |

---

# Communities

## POST /community/create

Create a new community. The creator becomes the administrator automatically, and an announcements group is created by default.

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| name  | string | yes      | Community name |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/community/create" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Comunidade do Bairro"
  }'
```

**Success response (200)**

```json
{
  "group": {
    "JID": "120363153742561022@g.us",
    "Name": "Comunidade do Bairro"
  },
  "failed": []
}
```

`failed` lists JIDs that could not be added during creation.

**Errors**

| Code | Meaning |
|------|---------|
| 400  | `invalid payload` |
| 401  | Invalid or missing token |
| 403  | No permission to create communities |
| 429  | Community creation limit reached |
| 500  | Internal server error |

**Notes**

- The newly created community starts with only the main announcements group.
- Additional groups are linked using `/community/editgroups` (see below).

---

## POST /community/editgroups

Add or remove groups from a community. **Community admin required.**

**Headers**

| Name  | Value                 |
|-------|-----------------------|
| token | YOUR_INSTANCE_TOKEN   |

**Request body**

| Field     | Type     | Required | Description |
|-----------|----------|----------|-------------|
| community | string   | yes      | Community JID |
| action    | string   | yes      | `add` or `remove` |
| groupjids | string[] | yes      | List of group JIDs (pattern `^[0-9]+@g.us$`, min 1 item) |

**curl**

```bash
curl -X POST "https://YOUR_INSTANCE.uazapi.com/community/editgroups" \
  -H "token: YOUR_INSTANCE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "community": "120363153742561022@g.us",
    "action": "add",
    "groupjids": [
      "120363324255083289@g.us",
      "120363308883996631@g.us"
    ]
  }'
```

**Success response (200)**

```json
{
  "message": "community updated",
  "success": [
    "120363324255083289@g.us"
  ],
  "failed": [
    "120363308883996631@g.us"
  ]
}
```

**Errors**

| Code | Meaning |
|------|---------|
| 400  | Invalid request |
| 401  | Unauthorized |
| 403  | User is not an admin of the community |

**Notes / Limitations**

- Groups must already exist before being linked.
- The community must exist and the caller must be its administrator.
- Already-linked groups cannot be added again; unlinked groups cannot be removed.
- Operations are batched; check `success` and `failed` arrays for per-group results.
