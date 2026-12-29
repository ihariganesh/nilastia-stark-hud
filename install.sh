#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="hari.starkhud"
TARGET_DIR="${HOME}/.local/share/nilastia/plugins/${PLUGIN_ID}"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${1:-}" == "--uninstall" || "${1:-}" == "uninstall" ]]; then
    echo "Removing ${TARGET_DIR} ..."
    rm -rf "${TARGET_DIR}"
    echo "Uninstalled. Disable 'hari/starkhud' in Nilastia Settings -> Plugins."
    exit 0
fi

echo "Installing Stark HUD plugin to ${TARGET_DIR} ..."
mkdir -p "${HOME}/.local/share/nilastia/plugins"
rm -rf "${TARGET_DIR}"
cp -a "${SRC_DIR}" "${TARGET_DIR}"
# Strip repo metadata & installer noise from installed plugin dir
rm -rf "${TARGET_DIR}/.git" "${TARGET_DIR}/.gitignore"

echo "Done! Enable 'starkhud' inside Nilastia Settings -> Plugins (or add 'hari/starkhud' to ~/.config/nilastia/plugins.json)."
echo "Manual toggle IPC: quickshell -c niri-nilastia-shell ipc call starkhud toggle"
