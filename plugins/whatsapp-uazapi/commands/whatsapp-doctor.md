---
description: "Diagnóstico do whatsapp-uazapi. Checa config, env vars de token, status da instância UAZAPI."
---

Você é um diagnóstico do plugin **whatsapp-uazapi**. Rode os 5 checks abaixo e reporte resultado em formato de checklist. Não corrija nada — apenas relate. Se algo falhar, instrua o usuário sobre o próximo passo.

**Path do config:** `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`

---

## Check 1 — Config existe

```bash
test -f ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml && echo "OK" || echo "FAIL"
```

- Se FAIL: instruir `/whatsapp-setup` e parar (sem rodar os outros checks).

## Check 2 — Config tem instância default válida

Ler o config. Verificar:
- Tem campo `default_instance`?
- O slug referenciado existe em `instances:`?
- A entrada da instância tem todos os campos: `name`, `url`, `token_env`, `number`?

Reportar OK ou listar o que falta.

## Check 3 — Env var do token está exportada

Pra cada instância no config, rodar:

```bash
echo "${<token_env>:-}"
```

- Se vazio: FAIL — instruir o usuário a exportar no `~/.zshrc` (mostrar exatamente a linha `export <token_env>="..."`).
- Se tem valor: OK (mostrar 4 primeiros chars + `...`).

## Check 4 — Endpoint /instance/status retorna connected

Pra instância default:

```bash
curl -s -H "token: $<token_env>" "<url>/instance/status"
```

Parsear JSON. Reportar:
- HTTP error → mostrar status code
- `connected: true` → OK + mostrar `name`, `phone`
- `connected: false` → FAIL — instruir reconexão via `POST /instance/connect` (a skill `uazapi` tem detalhes em `references/01-instance-and-admin.md`)

## Check 5 — Webhook (opcional)

Pra instância default:

```bash
curl -s -H "token: $<token_env>" "<url>/instance/webhook"
```

Reportar URL configurada (ou "não configurado" — não é erro).

---

## Output final

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 whatsapp-uazapi · diagnóstico
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[✓] Config existe: ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml
[✓] Default: <slug> · <name>
[✓] Token env: <token_env> = <abcd...>
[✓] Status: connected · <name> · <phone>
[ ] Webhook: <url ou "não configurado">

Tudo OK. Pode usar:
  • /whatsapp                 menu
  • "manda msg pra Fulano"    uso natural
```

Se houver FAIL, mostrar 1 linha de "Próximo passo" ao final.
