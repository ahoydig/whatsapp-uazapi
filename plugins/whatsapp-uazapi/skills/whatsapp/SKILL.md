---
name: whatsapp
description: Painel pessoal de WhatsApp via UAZAPI. Use quando o usuário quiser enviar mensagem, ler msgs, agendar envio, gerenciar grupos, etiquetas, campanhas, quick replies, perfil, status, ou qualquer interação com WhatsApp. Triggers em PT-BR (manda msg, envia pro, o que chegou no zap, msgs novas, quem mandou msg, agenda msg, marca como lido, etiqueta, cria label, campanha pra, manda pra essa lista, resposta rápida, quick reply, menciona todo mundo, menciona @todos, membros do grupo, extrai numeros, muda meu status, posta no status, bloqueia, arquiva, silencia grupo) e EN (send whatsapp, schedule message, group members, label chat, mention all). Suporta multi-instância com config local em ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml.
---

# whatsapp

Painel pessoal do WhatsApp do usuário via Claude Code. Tu pilota, eu executo.

**Modelo:** Assistente sob demanda. Funciona enquanto o terminal está aberto, exceto agendamentos que persistem via cron.

**Confiança total:** Executa direto sem pedir confirmação. Única exceção: ações destrutivas (ver lista abaixo).

---

## ⚠️ LIÇÃO PERMANENTE · LER ANTES DE AGENDAR

**Incidente real registrado:** disparo de mensagem pra contato real em horário inadequado por confiar no campo `scheduled_for` do endpoint `/send/text` do UAZAPI. UAZAPI **ignorou silenciosamente** o param e enviou imediatamente. Não foi possível apagar via API.

**Regras invioláveis pra agendamento de WhatsApp:**

1. ❌ **Nunca usar `scheduled_for` no `/send/text`** — UAZAPI ignora.
2. ✅ **Pra agendar > 5 min no futuro**: usar `CronCreate` (Claude Code, `durable: true`) OU `pg_cron` do Supabase.
3. ✅ **Pra delays curtos < 5 min**: `delay` em ms no `/send/text` funciona.
4. ✅ **REGRA DE OURO**: ANTES de mandar pra contato real, **testar com mensagem dummy pro próprio usuário** (o número da instância configurada). Validar que chega NO HORÁRIO ESPERADO antes de prosseguir.
5. ✅ **Sempre informar o usuário** o texto + horário alvo + método ANTES de executar.

**Padrão seguro pra horário fixo no futuro:**

```
# CronCreate com prompt que dispara curl no horário certo
# Use minuto fora de :00/:30 (ex: 06:57 ou 07:03) pra reduzir colisão
```

---

## Dependências

Esta skill orquestra duas dependências — não duplica nada:

| Dependência | Tipo | Quando usar | Obrigatória |
|---|---|---|---|
| `uazapi` | Skill (incluída neste plugin) | Consultar `references/` pra detalhes de cada endpoint da API | Sim |
| `humanizer` | Skill externa | Invocar ANTES de enviar qualquer texto gerado pela IA em nome do usuário, **se a skill existir** | Não — pula gracefully se ausente |
| `schedule` | Tool nativa do Claude Code | Usar CronCreate/CronList/CronDelete pra agendamentos | Sim (pra agendamento) |

---

## Config

**Arquivo:** `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`

Contém: instâncias configuradas (url, token_env, número), instância default, e regras de comportamento. Ler este arquivo no início de cada execução.

**Template:** ver `config.example.yaml` neste mesmo diretório. Pra inicializar, o usuário deve rodar `/whatsapp-setup`.

### Resolução de instância

1. Usuário menciona qual instância → usa essa
2. Não menciona → usa `default_instance` do config
3. Menciona por contexto ("manda do número X") → resolve pelo campo `name`

### Tokens

Nunca hardcoded. O config armazena o nome da env var (`token_env`).

**Onde está:** Os tokens são `export` no shell rc do usuário (`~/.zshrc` ou `~/.bashrc`). Exemplo: `export UAZAPI_TOKEN_PESSOAL="..."`.

**Como usar:** Ler o campo `token_env` do config (ex: `UAZAPI_TOKEN_PESSOAL`) e usar `$UAZAPI_TOKEN_PESSOAL` direto no curl. O token é uma variável de ambiente do shell, NÃO um arquivo de projeto.

**Verificação:** Se o curl retornar erro de auth, rodar `echo $NOME_DA_VAR`. Se vazio, pedir ao usuário pra configurar a env var no shell rc.

**NÃO fazer:** Nunca buscar o valor do token em arquivos (.env, configs, grep em projetos). A fonte é o shell rc.

### Gerenciamento do config

"Adiciona instância X" → editar o config.yaml diretamente (ou rodar `/whatsapp-setup` de novo). "Muda default" → alterar campo `default_instance` (ou `/whatsapp-config default <nome>`).

---

## Fluxo de Execução

Para cada comando do usuário, seguir estes 8 passos:

### 1. Interpretar intenção
Classificar: ação (enviar, agendar, gerenciar), leitura (buscar, listar, resumir), ou config (add instância, mudar default).

### 2. Resolver instância
Ler `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`. Aplicar regras de resolução (ver acima). Carregar `url` e `token_env`.

Se o config não existir, instruir o usuário a rodar `/whatsapp-setup` e parar.

### 3. Verificar status
Executar `GET /instance/status` com o token resolvido. Se a instância não estiver conectada (`connected: false` ou erro), informar o usuário e sugerir reconexão via `POST /instance/connect`.

### 4. Resolver contato
- Usuário deu número → usar direto (formato internacional sem `+`)
- Usuário deu nome → buscar via `POST /chat/find` com filtro de nome
- Não achou → perguntar o número ao usuário

### 5. Gerar texto (se necessário)
- Usuário ditou texto exato (entre aspas ou literal) → enviar como está, SEM humanizer
- IA precisa gerar texto ("responde confirmando a reunião") → invocar skill `humanizer` ANTES de enviar **se ela existir**; senão, enviar como gerado
- Agendamento com texto gerado → humanizar (se disponível) ANTES de montar o prompt do cron

### 6. Verificar permissão
Consultar lista de ações destrutivas abaixo. Se destrutiva → mostrar o que será feito e pedir confirmação. Se não → executar direto.

### 7. Executar
- Ação imediata → curl via endpoints documentados na skill `uazapi`
- Agendamento → montar prompt auto-contido e usar tool `schedule` (CronCreate)
- Campanha → usar endpoints `/sender/*` via curl
- **Grupos → SEMPRE usar `async: true`** no payload (evita timeout)
- **JID de grupo:** usar campo `wa_chatid` do `chat/find` (ex: `<id>-<timestamp>@g.us`), NÃO o campo `id`
- **Se timeout (curl exit 28) → NUNCA retentar direto.** Primeiro verificar via `/message/find` se a msg já foi entregue. Timeout do curl não significa que o servidor não processou.

### 8. Reportar
Confirmação curta e direta. Exemplos:
- "Enviado pro João"
- "Agendado: amanhã 9h pro grupo Equipe"
- "3 msgs novas: João (2), Maria (1)"

---

## Ações Destrutivas (requerem confirmação)

Estas ações — e SOMENTE estas — pedem confirmação antes de executar:

- Deletar chat (`POST /chat/delete`)
- Deletar mensagem (`POST /message/delete`)
- Bloquear contato (`POST /chat/block`)
- Sair de grupo (`POST /group/leave`)
- Remover participante de grupo (`POST /group/removeParticipants`)
- Revogar link de convite (`POST /group/getInviteLink` com revoke)
- Limpar todas as campanhas (`POST /sender/clearall`)
- Deletar campanha (`POST /sender/edit` com `action: "delete"`)

Todas as outras ações (enviar msg, ler, arquivar, silenciar, etiquetar, reagir, editar msg, etc) executam direto.

---

## Agendamento

Usa a tool nativa `schedule` do Claude Code (Remote Triggers via CronCreate).

Para agendar uma mensagem:
1. Resolver instância e `token_env` do config
2. Gerar/humanizar o texto se necessário
3. Montar prompt auto-contido pro CronCreate que inclua:
   - Ler `config.yaml` pra resolver instância
   - Executar o curl com token da env var
4. Exemplo de prompt: `"Lê ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml, resolve a instância <nome>, e executa: curl -s -X POST -H 'token: $UAZAPI_TOKEN_<NOME>' -H 'Content-Type: application/json' -d '{\"number\": \"<numero>\", \"text\": \"<texto>\"}' <url>/send/text"`

Para listar agendamentos: usar CronList.
Para cancelar: usar CronDelete.

---

## Capabilities

Consulte `references/capabilities.md` pra mapear a intenção do usuário ao endpoint correto. O reference contém 10 grupos:

1. Ler e Monitorar
2. Enviar Mensagens
3. Agendar
4. Campanhas (Sender)
5. Gerenciar Chats
6. Perfil e Status
7. Labels/Etiquetas
8. Ações em Mensagens
9. Interações de Grupo Avançadas
10. Quick Replies

Não duplicar tabelas aqui — o reference é a fonte de verdade.

---

## Quando NÃO ativar esta skill

- Trabalho técnico com a API UAZAPI (setup de servidor, debug, webhook config, construir chatbot autônomo) → usar skill `uazapi` direto
- Criar chatbot autônomo (agents, triggers, knowledge base) → usar skill `uazapi`
- Qualquer coisa que não envolva o WhatsApp pessoal do usuário no terminal

### Regra de precedência com skill `uazapi`

- Contexto de **desenvolvimento** (construindo chatbot, configurando webhook, debugando API) → skill `uazapi`
- Contexto **pessoal** (uso interativo via terminal, pedido de comunicação via WhatsApp) → skill `whatsapp`
