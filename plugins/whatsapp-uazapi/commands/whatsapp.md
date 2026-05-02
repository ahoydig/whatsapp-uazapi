---
description: "Menu central do plugin whatsapp-uazapi. Mostra comandos disponíveis e exemplos de uso natural."
argument-hint: "[exemplos|setup|doctor|config]"
---

Usuário invocou `/whatsapp` com argumento: `$ARGUMENTS`

**REGRA CRÍTICA:** a saída é **só texto impresso byte-exato**. Não chame nenhuma tool (nem Bash, nem Read, nem Grep). Não invoque nenhuma sub-skill. Não pergunte nada ao usuário. Apenas imprima o conteúdo do modo escolhido e pare.

## Roteamento

- **Vazio:** Modo 1 — menu principal.
- **`exemplos`:** Modo 2 — exemplos de comandos naturais.
- **`setup`:** Modo 3 — aponta pra `/whatsapp-setup`.
- **`doctor`:** Modo 4 — aponta pra `/whatsapp-doctor`.
- **`config`:** Modo 5 — aponta pra `/whatsapp-config`.
- **Qualquer outro:** Modo 1 (fallback).

Match case-insensitive.

---

## Modo 1 — Menu principal

```
╔══════════════════════════════════════════════════════════╗
║   whatsapp-uazapi · painel pessoal de WhatsApp           ║
╚══════════════════════════════════════════════════════════╝

CONFIGURAÇÃO
  /whatsapp-setup     Setup interativo (URL, instância, token)
  /whatsapp-doctor    Diagnóstico — checa conexão e instância
  /whatsapp-config    Ver/editar instâncias salvas

USO NATURAL (depois do setup)
  Fala em linguagem natural. A skill `whatsapp` interpreta:

  • "manda pro João: caí na call, volto em 5 min"
  • "o que chegou no zap hoje?"
  • "agenda bom dia pro grupo Equipe amanhã 8h"
  • "campanha pra esses 50 contatos com a promo X"
  • "etiqueta o chat com Maria como 'lead quente'"
  • "menciona @todos no grupo Squad"

VER MAIS
  /whatsapp exemplos  Lista completa de exemplos por categoria
```

---

## Modo 2 — Exemplos por categoria

```
╔══════════════════════════════════════════════════════════╗
║   Exemplos de uso natural · whatsapp-uazapi              ║
╚══════════════════════════════════════════════════════════╝

LER E MONITORAR
  • "o que chegou?" / "msgs novas"
  • "o que rolou no grupo Squad hoje?"
  • "quem me mandou msg?"
  • "mostra o chat com Fulano"

ENVIAR
  • "manda pro João: <texto literal>"
  • "responde a Maria confirmando a reunião" (gera + humaniza)
  • "manda essa imagem pro grupo Equipe"
  • "manda minha localização pra Fulano"
  • "manda meu contato pra ela"

AGENDAR
  • "manda isso amanhã 9h"
  • "todo dia útil 8h bom dia pro grupo"
  • "lista meus agendamentos"
  • "cancela o agendamento do bom dia"

CAMPANHAS
  • "manda essa promo pra esses 50 contatos"
  • "campanha personalizada com nome de cada um"
  • "como tá a campanha?"
  • "pausa/retoma/cancela a campanha"

GERENCIAR CHATS
  • "arquiva chat com Fulano"
  • "silencia grupo X"
  • "fixa chat com Y"
  • "bloqueia esse número"

ETIQUETAS
  • "etiqueta o chat com Fulano como 'lead quente'"
  • "lista minhas etiquetas"
  • "cria etiqueta 'urgente'"
  • "quais chats tão marcados como 'cliente'?"

GRUPOS
  • "quem tá no grupo X?" / "membros do grupo"
  • "extrai os números do grupo X"
  • "menciona @todos no grupo Squad"
  • "promove Fulano a admin"
  • "muda descrição do grupo"

QUICK REPLIES
  • "cria resposta rápida 'preço' com texto X"
  • "manda a resposta rápida 'preço' pro Fulano"

PERFIL
  • "muda meu nome pra X"
  • "muda minha foto"
  • "posta no status: <texto>"
```

---

## Modo 3 — setup

```
Pra rodar o setup interativo, digita:

  /whatsapp-setup

Vai te guiar em:
  1. URL base da instância UAZAPI
  2. Nome curto pra instância (ex: pessoal, time, cliente-x)
  3. Número conectado (formato internacional sem +)
  4. Como exportar a env var do token no shell rc
  5. Validação via /whatsapp-doctor
```

---

## Modo 4 — doctor

```
Pra diagnosticar a instância, digita:

  /whatsapp-doctor

Vai checar:
  • Config existe e é válido
  • Env var do token está exportada
  • Endpoint /instance/status retorna connected: true
  • Webhook (se configurado) está respondendo
```

---

## Modo 5 — config

```
Pra ver ou editar as instâncias salvas, digita:

  /whatsapp-config              # lista tudo
  /whatsapp-config default <nome>  # muda instância default
  /whatsapp-config remove <nome>   # remove instância
```
