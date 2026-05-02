#!/usr/bin/env bash
# install.sh — whatsapp-uazapi installer v0.1.0
#
# Instala o plugin em ~/.claude/plugins/local/whatsapp-uazapi/ e habilita
# em ~/.claude/settings.json. Preserva config.yaml existente em upgrades.
#
# Uso:
#   ./install.sh
#
# Compat: bash 3.2+ (macOS default) · Darwin + Linux.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Layout: código vive em plugins/whatsapp-uazapi/. Fallback pro layout
# antigo (plugin na raiz) pra compat.
if [[ -d "${SCRIPT_DIR}/plugins/whatsapp-uazapi" ]]; then
  SOURCE_DIR="${SCRIPT_DIR}/plugins/whatsapp-uazapi"
else
  SOURCE_DIR="${SCRIPT_DIR}"
fi

PLUGIN_DIR="${HOME}/.claude/plugins/local/whatsapp-uazapi"
SETTINGS_FILE="${HOME}/.claude/settings.json"
CONFIG_PATH="${PLUGIN_DIR}/skills/whatsapp/config.yaml"
BACKUP_DIR="${HOME}/.claude/.whatsapp-uazapi-backup-$(date +%Y%m%d-%H%M%S)"

# --- banner ---------------------------------------------------------------

cat <<'BANNER'
╔══════════════════════════════════════════════╗
║   whatsapp-uazapi · Installer v0.1.0         ║
║   Painel pessoal de WhatsApp via UAZAPI      ║
╚══════════════════════════════════════════════╝
BANNER

echo ""
echo "→ Source:  ${SOURCE_DIR}"
echo "→ Target:  ${PLUGIN_DIR}"
echo ""

# --- preserve user config -------------------------------------------------

PRESERVED_CONFIG=""
if [[ -f "${CONFIG_PATH}" ]]; then
  echo "  Encontrado config.yaml existente — vou preservar."
  PRESERVED_CONFIG="$(mktemp)"
  cp "${CONFIG_PATH}" "${PRESERVED_CONFIG}"
fi

# --- backup previous install ----------------------------------------------

if [[ -d "${PLUGIN_DIR}" ]]; then
  echo "  Backup da instalação anterior em: ${BACKUP_DIR}"
  mkdir -p "${BACKUP_DIR}"
  mv "${PLUGIN_DIR}" "${BACKUP_DIR}/"
fi

# --- copy plugin ----------------------------------------------------------

mkdir -p "$(dirname "${PLUGIN_DIR}")"
cp -R "${SOURCE_DIR}" "${PLUGIN_DIR}"
echo "  Plugin copiado."

# --- restore preserved config --------------------------------------------

if [[ -n "${PRESERVED_CONFIG}" ]]; then
  cp "${PRESERVED_CONFIG}" "${CONFIG_PATH}"
  rm -f "${PRESERVED_CONFIG}"
  echo "  config.yaml restaurado."
fi

# --- enable in settings.json ---------------------------------------------

if [[ ! -f "${SETTINGS_FILE}" ]]; then
  echo '{}' > "${SETTINGS_FILE}"
fi

# Ativação simples: adiciona "whatsapp-uazapi" em enabledPlugins via jq.
if command -v jq >/dev/null 2>&1; then
  TMP="$(mktemp)"
  jq '.enabledPlugins = ((.enabledPlugins // []) + ["whatsapp-uazapi"] | unique)' \
    "${SETTINGS_FILE}" > "${TMP}" && mv "${TMP}" "${SETTINGS_FILE}"
  echo "  Plugin habilitado em ${SETTINGS_FILE}."
else
  echo ""
  echo "  Atenção: jq não encontrado. Habilite manualmente em ${SETTINGS_FILE}:"
  echo '    { "enabledPlugins": ["whatsapp-uazapi"] }'
fi

# --- next steps -----------------------------------------------------------

echo ""
echo "✓ Instalado."
echo ""
echo "Próximos passos:"
echo "  1. Abra o Claude Code."
echo "  2. Rode:  /whatsapp-setup"
echo "  3. Valide: /whatsapp-doctor"
echo "  4. Use:   /whatsapp  (menu) ou fala em linguagem natural."
echo ""
