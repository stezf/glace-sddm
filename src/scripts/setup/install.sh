#!/usr/bin/env bash
# Glace SDDM installer (Bash).
# Copies theme assets and writes SDDM configuration.
# User-level operations run without sudo; system operations use sudo internally.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# scripts/setup -> setup -> scripts -> src -> repo root
ROOT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SDDM_THEME_ROOT="${SDDM_THEME_ROOT:-/usr/share/sddm/themes}"

INSTALL_ROOT="$CONFIG_HOME/glace-sddm"
THEME_DIR="$SDDM_THEME_ROOT/glace-sddm"
SERVICE_DIR="$CONFIG_HOME/systemd/user"
SDDM_CONF="/etc/sddm.conf"

echo "Installing Glace SDDM theme..."

# --- User-level operations (without sudo) ---
mkdir -p "$INSTALL_ROOT"
mkdir -p "$SERVICE_DIR"

# Copy assets from src/ to ~/.config/glace-sddm/
cp -r "$ROOT_DIR/src/"* "$INSTALL_ROOT/"

# --- System-level operations (require sudo) ---
# Detect if we are already root to avoid nested sudo inside sudo.
if [ "$EUID" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
    if ! sudo -n true 2>/dev/null; then
        echo "Sudo privileges are required to install system files."
        echo "Run: sudo ./install.sh  or provide your password when prompted."
    fi
fi

$SUDO mkdir -p "$THEME_DIR/sddm"
$SUDO cp "$ROOT_DIR/src/sddm/Main.qml" "$THEME_DIR/sddm/Main.qml"
$SUDO cp "$ROOT_DIR/src/metadata.desktop" "$THEME_DIR/metadata.desktop"
$SUDO cp "$ROOT_DIR/src/theme.conf" "$THEME_DIR/theme.conf"

# Write /etc/sddm.conf
$SUDO tee "$SDDM_CONF" > /dev/null <<EOF
[Theme]
ThemeDir=$SDDM_THEME_ROOT
Current=glace-sddm
EOF

# --- Post-install ---
POST_INSTALL="$SCRIPT_DIR/post-install.sh"
if [ -f "$POST_INSTALL" ]; then
    bash "$POST_INSTALL"
fi

echo ""
echo "Installation complete."
echo "Restart SDDM or log out and back in to apply the theme."