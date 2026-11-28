#!/usr/bin/env bash
# Glace SDDM installer (Bash).
# Copia los assets del tema y escribe la configuración de SDDM.
# Las operaciones de usuario se hacen sin sudo; las de sistema usan sudo internamente.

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

# --- Operaciones de usuario (sin sudo) ---
mkdir -p "$INSTALL_ROOT"
mkdir -p "$SERVICE_DIR"

# Copiar assets de src/ a ~/.config/glace-sddm/
cp -r "$ROOT_DIR/src/"* "$INSTALL_ROOT/"

# --- Operaciones de sistema (requieren sudo) ---
if ! sudo -n true 2>/dev/null; then
    echo "Se requieren privilegios de sudo para instalar el tema en el sistema."
    echo "Ejecute: sudo ./install.sh  o proporcione su contraseña cuando se lo pida."
fi

sudo mkdir -p "$THEME_DIR/sddm"
sudo cp "$ROOT_DIR/src/sddm/Main.qml" "$THEME_DIR/sddm/Main.qml"
sudo cp "$ROOT_DIR/src/metadata.desktop" "$THEME_DIR/metadata.desktop"
sudo cp "$ROOT_DIR/src/theme.conf" "$THEME_DIR/theme.conf"

# Escribir /etc/sddm.conf
sudo tee "$SDDM_CONF" > /dev/null <<EOF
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
echo "Instalación completa."
echo "Reinicie SDDM o cierre sesión y vuelva a entrar para aplicar el tema."