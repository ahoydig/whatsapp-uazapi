---
description: "Ver e editar instâncias salvas no config.yaml do whatsapp-uazapi. Sem args lista; com args edita."
argument-hint: "[default <nome>] | [remove <nome>] | [show]"
---

Usuário invocou `/whatsapp-config` com argumento: `$ARGUMENTS`

**Path do config:** `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`

## Roteamento

- **Vazio ou `show`:** Modo 1 — listar tudo.
- **`default <nome>`:** Modo 2 — trocar default.
- **`remove <nome>`:** Modo 3 — remover instância (com confirmação).
- **Qualquer outro:** Modo 1.

---

## Modo 1 — Listar

Ler config. Se não existir, instruir `/whatsapp-setup`. Se existir:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 whatsapp-uazapi · config
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Default: <slug>

Instâncias:
  <slug>     <name>
    url:        <url>
    number:     <number>
    token_env:  <token_env>  [<exportado / NÃO exportado>]

  <slug2>    <name2>
    ...

Behavior:
  confirm_destructive: <bool>
  confirm_send:        <bool>
  confirm_read:        <bool>
  humanize_generated:  <bool>
  humanize_dictated:   <bool>

Comandos úteis:
  /whatsapp-config default <slug>   muda default
  /whatsapp-config remove <slug>    remove instância
  /whatsapp-setup                   adicionar nova
```

Pra checar se a env var está exportada: `[ -n "${<token_env>:-}" ]`. Se sim, "exportado"; se não, "NÃO exportado".

---

## Modo 2 — Trocar default

Validar que `<nome>` existe em `instances:`. Se não, listar disponíveis e parar.

Atualizar campo `default_instance: <nome>`. Salvar. Reportar:

```
✓ Default agora é "<nome>"
```

---

## Modo 3 — Remover

Validar que `<nome>` existe. Se for o `default_instance`, avisar:

```
"<nome>" é a instância default. Remover deixaria o config sem default.
Antes troque o default com:
  /whatsapp-config default <outro-slug>
```

Caso contrário, perguntar:

```
Confirma remover instância "<nome>"? (s/n)
Isto NÃO apaga a env var do shell rc — só remove a entrada do config.yaml.
```

Se "s", remover a entrada e salvar. Reportar:

```
✓ Instância "<nome>" removida.
Lembrete: a env var <token_env> ainda está no seu ~/.zshrc — remova manualmente se não usa mais.
```
