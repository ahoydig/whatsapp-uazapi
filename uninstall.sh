#!/usr/bin/env bash
# uninstall.sh — whatsapp-uazapi uninstaller v0.1.0
#
# Remove o plugin de ~/.claude/plugins/local/whatsapp-uazapi/ e desabilita
# em ~/.claude/settings.json. NÃO remove env vars do shell rc.
#
# Uso:
#   ./uninstall.sh

set -euo pipefail

PLUGIN_DIR="${HOME}/.claude/plugins/local/whatsapp-uazapi"
SETTINGS_FILE="${HOME}/.claude/settings.json"
CONFIG_PATH="${PLUGIN_DIR}/skills/whatsapp/config.yaml"
BACKUP_DIR="${HOME}/.claude/.whatsapp-uazapi-backup-$(date +%Y%m%d-%H%M%S)"

cat <<'BANNER'
╔══════════════════════════════════════════════╗
║   whatsapp-uazapi · Uninstaller v0.1.0       ║
╚══════════════════════════════════════════════╝
BANNER

if [[ ! -d "${PLUGIN_DIR}" ]]; then
  echo "  Nada pra remover — plugin não está instalado."
  exit 0
fi

# --- backup config (caso o usuário queira reusar) -------------------------

if [[ -f "${CONFIG_PATH}" ]]; then
  mkdir -p "${BACKUP_DIR}"
  cp "${CONFIG_PATH}" "${BACKUP_DIR}/config.yaml"
  echo "  config.yaml salvo em: ${BACKUP_DIR}/config.yaml"
fi

# --- remove plugin --------------------------------------------------------

rm -rf "${PLUGIN_DIR}"
echo "  Plugin removido."

# --- disable in settings.json --------------------------------------------

if [[ -f "${SETTINGS_FILE}" ]] && command -v jq >/dev/null 2>&1; then
  TMP="$(mktemp)"
  jq '.enabledPlugins = ((.enabledPlugins // []) - ["whatsapp-uazapi"])' \
    "${SETTINGS_FILE}" > "${TMP}" && mv "${TMP}" "${SETTINGS_FILE}"
  echo "  Plugin desabilitado em ${SETTINGS_FILE}."
fi

echo ""
echo "✓ Desinstalado."
echo ""
echo "Lembrete: env vars como UAZAPI_TOKEN_* ainda estão no seu ~/.zshrc."
echo "         Remova manualmente se não usa mais."
echo ""
