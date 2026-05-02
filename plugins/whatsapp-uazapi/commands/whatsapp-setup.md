---
description: "Setup interativo do whatsapp-uazapi. Configura URL, instância e token de uma instância UAZAPI, salva em ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml e ensina a exportar a env var no shell rc."
---

Você é um instalador interativo do plugin **whatsapp-uazapi**. Conduza o usuário em **6 passos** pra configurar uma instância UAZAPI. Não invoque a skill `whatsapp` ainda — só configure.

## Variáveis de caminho

- **Config alvo:** `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml`
- **Template:** `~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.example.yaml`

Se o diretório do config não existir, criar com `mkdir -p`.

---

## Passo 1 — Detectar config existente

Ler o config alvo. Se existir e tiver instâncias:
- Mostrar instâncias atuais (campo `name`, `url`, `number`)
- Perguntar: "Quer (a) adicionar nova instância, (b) substituir uma existente, ou (c) cancelar?"
- Se cancelar, parar.

Se não existir, ir pro passo 2.

---

## Passo 2 — URL base da instância UAZAPI

Perguntar:
> Qual a URL base da sua instância UAZAPI? (ex: `https://meu-host.uazapi.com`, `https://free.uazapi.com`, ou self-hosted)

Validar: deve começar com `https://` e terminar sem `/`. Se vier com `/` no final, remover.

---

## Passo 3 — Nome curto da instância (slug)

Perguntar:
> Dê um nome curto pra essa instância (ex: `pessoal`, `time`, `cliente-x`). Será usado como chave no config e como sufixo do nome da env var. Use letras, números, `-` e `_`.

Validar: regex `^[a-z0-9_-]+$`. Se inválido, pedir de novo. Salvar como `<slug>`.

---

## Passo 4 — Número conectado

Perguntar:
> Qual o número conectado nessa instância? Formato internacional sem `+`, sem espaços (ex: `5511999999999`).

Validar: regex `^[0-9]{10,15}$`. Se inválido, pedir de novo.

---

## Passo 5 — Configurar token (env var)

Calcular nome da env var: `UAZAPI_TOKEN_<SLUG_UPPERCASE>` (ex: slug `pessoal` → `UAZAPI_TOKEN_PESSOAL`).

Mostrar pro usuário:

```
Pro token, vamos usar uma variável de ambiente do shell — assim ele
nunca fica em arquivo do projeto.

Adicione esta linha no seu ~/.zshrc (ou ~/.bashrc):

  export UAZAPI_TOKEN_<SLUG_UPPER>="seu-token-aqui"

Depois rode:

  source ~/.zshrc

(Substitua "seu-token-aqui" pelo token real da sua instância UAZAPI.)
```

Perguntar: "Já configurou? (s/n)"

- Se "s": rodar `echo $UAZAPI_TOKEN_<SLUG_UPPER>` (via Bash). Se vazio, avisar e perguntar de novo. Se tiver valor (mascarar mostrando só 4 primeiros + `...`), seguir.
- Se "n": prosseguir mesmo assim, mas avisar que `/whatsapp-doctor` vai falhar até a env estar exportada.

---

## Passo 6 — Salvar no config.yaml

Ler config existente (se houver) ou começar do template `config.example.yaml`. Adicionar/atualizar a entrada da nova instância:

```yaml
instances:
  <slug>:
    name: "<slug capitalizado>"
    url: <url>
    token_env: UAZAPI_TOKEN_<SLUG_UPPER>
    number: "<numero>"
```

Se for a primeira instância (config novo), também setar `default_instance: <slug>` e copiar a seção `behavior:` do `config.example.yaml`.

Se já houver instâncias, perguntar: "Quer tornar essa a default? (s/n)" — se sim, atualizar `default_instance`.

Salvar o config.

---

## Passo 7 — Validar

Rodar `/whatsapp-doctor` (ou instruir o usuário a rodar). Reportar:

```
✓ Config salvo em ~/.claude/plugins/local/whatsapp-uazapi/skills/whatsapp/config.yaml
✓ Instância <slug> configurada (default: <sim/não>)

Próximos passos:
  /whatsapp-doctor   # valida que conecta
  /whatsapp          # menu central com exemplos

Pra usar, fala em linguagem natural:
  "manda <texto> pro <nome>"
  "o que chegou no zap?"
```
