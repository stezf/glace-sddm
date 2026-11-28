#!/usr/bin/env bash
# Glace SDDM uninstaller (Bash).
# Removes theme assets and restores SDDM configuration.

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

# - User-level operations (without sudo) -
if [ -d "$INSTALL_ROOT" ]; then
    rm -rf "$INSTALL_ROOT"
    echo "Removed $INSTALL_ROOT"
fi

# Remove kxkbrc if it was installed by this theme
if [ -f "$CONFIG_HOME/.kxkbrc-installed" ]; then
    rm -f "$CONFIG_HOME/kxkbrc"
    rm -f "$CONFIG_HOME/.kxkbrc-installed"
    echo "Removed kxkbrc configuration."
fi

# - System-level operations (require sudo) -
if [ -d "$THEME_DIR" ]; then
    sudo rm -rf "$THEME_DIR"
    echo "Removed theme $THEME_DIR"
fi

# Restore /etc/sddm.conf if it points to our theme
if [ -f "$SDDM_CONF" ] && grep -q "glace-sddm" "$SDDM_CONF" 2>/dev/null; then
    sudo tee "$SDDM_CONF" > /dev/null <<EOF
[Theme]
ThemeDir=/usr/share/sddm/themes
Current=
EOF
    echo "Reset $SDDM_CONF (glace-sddm theme removed)."
fi

# - userDelegate plugin removal -
CPP_PLUGIN_DEST="/usr/lib/qt6/qml/com/glace/userdelegate"
if [ -d "$CPP_PLUGIN_DEST" ]; then
    sudo rm -f "$CPP_PLUGIN_DEST/libcom.glace.userdelegate.so"
    sudo rm -f "$CPP_PLUGIN_DEST/qmldir"
    echo "Removed C++ userDelegate plugin from $CPP_PLUGIN_DEST"
fi

echo ""
echo "Uninstalled Glace SDDM."