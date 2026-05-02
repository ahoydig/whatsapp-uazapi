# Capabilities — whatsapp

Mapa de comandos naturais do usuário para endpoints UAZAPI. Consulte a skill `uazapi` (references/) para detalhes completos de cada endpoint.

---

## 1. Ler e Monitorar

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "o que chegou?" / "msgs novas" | Busca msgs recentes, agrupa por contato, resume | `POST /message/find` |
| "o que rolou no grupo X?" | Msgs do grupo filtradas | `POST /message/find` + filtro grupo |
| "quem me mandou msg?" | Lista contatos com msgs não lidas | `POST /message/find` + `POST /chat/find` |
| "mostra o chat com Fulano" | Histórico de conversa | `POST /message/find` |

---

## 2. Enviar Mensagens

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "manda X pra Y" | Texto direto (literal, sem humanizar) | `POST /send/text` |
| "responde Fulano dizendo que..." | Gera texto → humanizer (se disponível) → envia | `POST /send/text` + `replyid` |
| "manda essa imagem pro grupo" | Mídia (imagem, vídeo, doc, áudio) | `POST /send/media` |
| "manda localização da reunião" | Pin de localização | `POST /send/location` |
| "manda meu contato pra ela" | Cartão vCard | `POST /send/contact` |

> **Nota mídia:** Aceita path local absoluto ou URL pública. Preferir URL pra arquivos grandes (evita erro 413 em base64).

---

## 3. Agendar

| Comando natural | O que faz | Mecanismo |
|---|---|---|
| "manda isso amanhã 9h" | Cron one-shot | tool `schedule` (CronCreate) |
| "todo dia útil 8h bom dia pro grupo" | Cron recorrente | tool `schedule` (CronCreate) |
| "lista meus agendamentos" | Mostra crons ativos | tool `schedule` (CronList) |
| "cancela o agendamento do bom dia" | Remove cron | tool `schedule` (CronDelete) |

> **Nota agendamento:** Montar prompt auto-contido pro Remote Trigger. O prompt deve: (1) ler `config.yaml` pra resolver instância e `token_env`, (2) montar e executar o curl. **Nunca usar `scheduled_for` no `/send/text` — UAZAPI ignora.**

---

## 4. Campanhas (Sender)

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "manda essa promo pra esses 50 contatos" | Sender simples com delay | `POST /sender/simple` |
| "campanha personalizada com nome" | Sender avançado, variáveis por contato | `POST /sender/advanced` |
| "como tá a campanha?" | Status da campanha | `GET /sender/listfolders` + `GET /sender/listmessages` |
| "pausa a campanha" | Pausa envio | `POST /sender/edit` com `action: "stop"` |
| "retoma a campanha" | Continua envio | `POST /sender/edit` com `action: "continue"` |
| "cancela a campanha" | Deleta campanha (com confirmação) | `POST /sender/edit` com `action: "delete"` |

---

## 5. Gerenciar Chats

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "arquiva chat com fulano" | Arquiva | `POST /chat/archive` |
| "silencia grupo X" | Muta | `POST /chat/mute` |
| "fixa chat com Y" | Pin | `POST /chat/pin` |
| "bloqueia esse número" | Bloqueia (com confirmação) | `POST /chat/block` |
| "deleta chat com Z" | Deleta (com confirmação) | `POST /chat/delete` |

---

## 6. Perfil e Status

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "muda meu nome pra X" | Atualiza nome (max 25 chars) | `POST /profile/name` |
| "muda minha foto" | Atualiza foto (URL ou base64) | `POST /profile/image` |
| "posta no status" | Envia pro stories | `POST /send/status` |
| "fica offline" | Muda presença | `POST /instance/presence` |

---

## 7. Labels/Etiquetas

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "etiqueta o chat com Fulano como 'lead quente'" | Aplica label ao chat | `POST /chat/labels` |
| "lista minhas etiquetas" | Mostra labels disponíveis | `GET /labels` |
| "cria etiqueta 'urgente'" | Nova label | `POST /label/edit` |
| "remove etiqueta do chat com Maria" | Remove label | `POST /chat/labels` |
| "quais chats tão marcados como 'cliente'?" | Filtra chats por label | `POST /chat/find` + label |

> **Nota criar label:** Enviar `labelid: "new"` e `delete: false`. Depois chamar `GET /labels` pra descobrir o ID gerado.

---

## 8. Ações em Mensagens

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "marca como lido" / "lê tudo" | Marca chat/msgs como lido | `POST /message/markread` / `POST /chat/read` |
| "marca como não lido" | Marca chat como não lido | `POST /chat/read` com `read: false` |
| "edita a última msg pra X" | Edita msg enviada | `POST /message/edit` |
| "apaga a última msg" | Deleta msg (com confirmação) | `POST /message/delete` |
| "reage com emoji na msg do Fulano" | Reação emoji | `POST /message/react` |

> **Nota:** Pin de mensagem NÃO é suportado pela UAZAPI.

---

## 9. Interações de Grupo Avançadas

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "quem tá no grupo X?" / "membros do grupo" | Lista participantes com nome e número | `POST /group/info` (campo `participants`) |
| "extrai os números do grupo X" | Lista limpa de números (formato internacional) | `POST /group/info` → extrair `id` de cada participante |
| "menciona todo mundo no grupo X" | Msg com @all | `POST /send/text` + `mentions` (todos) |
| "menciona Fulano e Maria" | Msg com menções específicas | `POST /send/text` + `mentions` |
| "promove Fulano a admin" | Promove participante | `POST /group/promoteParticipants` |
| "remove admin do Fulano" | Rebaixa participante | `POST /group/demoteParticipants` |
| "remove fulano do grupo" | Kick (com confirmação) | `POST /group/removeParticipants` |
| "muda descrição do grupo pra X" | Atualiza descrição | `POST /group/updateDescription` |
| "muda foto do grupo" | Atualiza imagem | `POST /group/updateImage` |
| "pega link de convite do grupo" | Gera invite link | `POST /group/getInviteLink` |
| "cria grupo com A, B e C" | Novo grupo | `POST /group/create` |
| "adiciona fulano no grupo X" | Add participante | `POST /group/addParticipants` |

> **Nota @todos:** Primeiro `POST /group/info` pra listar todos os participantes, depois `POST /send/text` com campo `mentions` contendo todos os números separados por vírgula.

---

## 10. Quick Replies

| Comando natural | O que faz | Endpoint UAZAPI |
|---|---|---|
| "cria resposta rápida 'preço' com texto X" | Cadastra quick reply | `POST /quickreply/edit` |
| "lista minhas respostas rápidas" | Mostra todas | `GET /quickreply/showall` |
| "manda a resposta rápida 'preço' pro Fulano" | Busca template + envia | `GET /quickreply/showall` → `POST /send/text` |
