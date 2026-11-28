#!/usr/bin/env bash
# Glace SDDM uninstaller (Bash).
# Elimina los assets del tema y restaura la configuración de SDDM.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# scripts/setup -> setup -> scripts -> src -> repo root
ROOT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SDDM_THEME_ROOT="${SDDM_THEME_ROOT:-/usr/share/sddm/themes}"

INSTALL_ROOT="$CONFIG_HOME/glace-sddm"
THEME_DIR="$SDDM_THEME_ROOT/glace-sddm"
SDDM_CONF="/etc/sddm.conf"

echo "Uninstalling Glace SDDM theme..."

# --- Operaciones de usuario (sin sudo) ---
if [ -d "$INSTALL_ROOT" ]; then
    rm -rf "$INSTALL_ROOT"
    echo "Removed $INSTALL_ROOT"
fi

# Remover kxkbrc si fue instalado por este tema
if [ -f "$CONFIG_HOME/.kxkbrc-installed" ]; then
    rm -f "$CONFIG_HOME/kxkbrc"
    rm -f "$CONFIG_HOME/.kxkbrc-installed"
    echo "Removed kxkbrc configuration."
fi

# --- Operaciones de sistema (requieren sudo) ---
if [ -d "$THEME_DIR" ]; then
    sudo rm -rf "$THEME_DIR"
    echo "Removed theme $THEME_DIR"
fi

# Restaurar /etc/sddm.conf si apunta a nuestro tema
if [ -f "$SDDM_CONF" ] && grep -q "glace-sddm" "$SDDM_CONF" 2>/dev/null; then
    sudo tee "$SDDM_CONF" > /dev/null <<EOF
[Theme]
ThemeDir=/usr/share/sddm/themes
Current=
EOF
    echo "Reset $SDDM_CONF (glace-sddm theme removed)."
fi

echo ""
echo "uninstalled Glace-sddm."