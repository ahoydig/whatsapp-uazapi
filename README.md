# whatsapp-uazapi

Painel pessoal de WhatsApp via [UAZAPI](https://uazapi.com) direto no Claude Code. Pilote o WhatsApp em linguagem natural — enviar, ler, agendar, gerenciar grupos, etiquetas, campanhas e quick replies, tudo via terminal.

> **Pré-requisito:** uma instância UAZAPI ativa (self-hosted, free.uazapi.com ou outro deploy) com URL base, token e número conectado via QR Code.

## O que tem dentro

- **Skill `whatsapp`** — painel de execução. Interpreta comandos como "manda msg pro João", "o que chegou no zap?", "agenda bom dia pro grupo amanhã 9h", e executa.
- **Skill `uazapi`** — referência técnica de ~134 endpoints organizados em 8 famílias (envio, mensagens, grupos, newsletters, webhooks, chatbot/sender, chats/contatos/business). Use direto quando tiver construindo bot ou debugando webhook.
- **4 slash commands** — `/whatsapp` (menu), `/whatsapp-setup` (config interativa), `/whatsapp-doctor` (diagnóstico), `/whatsapp-config` (gerenciar instâncias).

## Instalação

### Via Claude Code marketplace (recomendado)

```bash
# Adicionar este marketplace
/plugin marketplace add ahoydig/whatsapp-uazapi

# Instalar
/plugin install whatsapp-uazapi
```

### Via install.sh (manual)

```bash
git clone https://github.com/ahoydig/whatsapp-uazapi.git
cd whatsapp-uazapi
./install.sh
```

## Setup

```
/whatsapp-setup
```

O comando vai:

1. Perguntar a URL base da sua instância UAZAPI (ex: `https://meu-host.uazapi.com`)
2. Perguntar um nome curto pra instância (ex: `pessoal`, `time`, `cliente-x`)
3. Perguntar o número conectado (formato internacional sem `+`)
4. Te ensinar a exportar a env var do token no seu shell rc (ex: `UAZAPI_TOKEN_PESSOAL`)
5. Salvar tudo em `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`
6. Rodar `/whatsapp-doctor` pra validar que conecta

Multi-instância: pode rodar `/whatsapp-setup` quantas vezes quiser. A primeira vira default; depois você muda com `/whatsapp-config default <nome>`.

## Uso

Depois do setup, fala em linguagem natural:

```
"manda pro João: caí na reunião, volto em 5 min"
"o que chegou no zap hoje?"
"agenda bom dia pro grupo Equipe amanhã 8h"
"campanha pra esses 50 contatos com a promo X"
"etiqueta o chat com Maria como 'lead quente'"
"menciona @todos no grupo Squad e diz que a sprint começou"
```

Ou via slash command pro fluxo guiado:

```
/whatsapp              # menu central
/whatsapp-doctor       # checa conexão, token, status da instância
/whatsapp-config       # ver/editar instâncias salvas
```

## Tokens — onde ficam

Tokens **nunca** ficam em arquivo do projeto. O `config.yaml` armazena só o **nome da env var** (campo `token_env`), e a skill resolve via `$NOME_DA_VAR` em runtime. Você exporta no seu `~/.zshrc` / `~/.bashrc` uma vez:

```bash
export UAZAPI_TOKEN_PESSOAL="..."
```

## ⚠️ Lição permanente — agendamento

O endpoint `POST /send/text` da UAZAPI tem um campo `scheduled_for` que **a API ignora silenciosamente** — a mensagem é enviada na hora, não no horário pedido. Já causou disparo em horário inadequado pra cliente real.

**Regras invioláveis pra agendamento:**

1. ❌ Nunca usar `scheduled_for` no `/send/text`.
2. ✅ Pra agendar > 5 min no futuro: `CronCreate` (Claude Code, `durable: true`) ou `pg_cron`.
3. ✅ Pra delays curtos < 5 min: campo `delay` em ms funciona.
4. ✅ **Antes de agendar pra contato real, testar com mensagem dummy pra você mesmo.** Confirmar que chegou no horário esperado, então liberar o disparo real.
5. ✅ Sempre informar texto + horário alvo + método antes de executar.

A skill já implementa isso — mas se você for usar a UAZAPI direto (sem a skill), guarde essa regra.

## Dependências opcionais

A skill `whatsapp` invoca uma skill `humanizer` **se ela existir** no seu setup, pra suavizar textos gerados pelo Claude antes de enviar em seu nome. Se você não tem `humanizer` instalada, o texto vai como o Claude gerou. Texto que você ditou literalmente (entre aspas) **nunca** passa pelo humanizer.

## Estrutura do repo

```
whatsapp-uazapi/
├── .claude-plugin/
│   └── marketplace.json
├── plugins/
│   └── whatsapp-uazapi/
│       ├── .claude-plugin/
│       │   └── plugin.json
│       ├── commands/
│       │   ├── whatsapp.md           # menu
│       │   ├── whatsapp-setup.md     # setup interativo
│       │   ├── whatsapp-doctor.md    # diagnóstico
│       │   └── whatsapp-config.md    # ver/editar config
│       └── skills/
│           ├── whatsapp/
│           │   ├── SKILL.md
│           │   ├── config.example.yaml
│           │   └── references/
│           │       └── capabilities.md
│           └── uazapi/
│               ├── SKILL.md
│               └── references/       # 8 docs cobrindo ~134 endpoints
├── README.md
├── LICENSE
├── install.sh
└── uninstall.sh
```

## Licença

MIT — veja [LICENSE](LICENSE).

## Créditos

Feito por [Flávio Rafael Montenegro](https://github.com/ahoydig). Baseado na API [UAZAPI](https://uazapi.com).
