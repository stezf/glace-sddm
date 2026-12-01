#!/usr/bin/env bash
# Glace SDDM installer (Bash).
# Installs the SDDM theme, its assets, configuration, and optional C++ plugin.
# System-level operations use sudo internally.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# scripts/setup -> setup -> scripts -> src -> repo root
ROOT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"

SDDM_THEME_ROOT="${SDDM_THEME_ROOT:-/usr/share/sddm/themes}"

THEME_DIR="$SDDM_THEME_ROOT/glace-sddm"
SDDM_CONF="/etc/sddm.conf"

echo "Installing Glace SDDM theme in $SDDM_THEME_ROOT..."

# --- System-level operations (require sudo) ---
# Detect if we are already root to avoid nested sudo inside sudo.
if [ "$EUID" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
    if ! sudo -n true 2>/dev/null; then
        echo "> Sudo privileges are required to install system files."
        echo "> Run: sudo ./install.sh  or provide your password when prompted."
    fi
fi

# Create theme directory and copy theme files + assets
$SUDO mkdir -p "$THEME_DIR/sddm"
$SUDO cp "$ROOT_DIR/src/sddm/Main.qml" "$THEME_DIR/sddm/Main.qml"
$SUDO cp "$ROOT_DIR/src/metadata.desktop" "$THEME_DIR/metadata.desktop"
$SUDO cp "$ROOT_DIR/src/theme.conf" "$THEME_DIR/theme.conf"
$SUDO cp "$ROOT_DIR/src/kxkbrc" "$THEME_DIR/kxkbrc"

# Copy theme assets (quickshell, shaders, wallpapers, fonts)
$SUDO cp -r "$ROOT_DIR/src/quickshell" "$THEME_DIR/quickshell"
$SUDO cp -r "$ROOT_DIR/src/shaders" "$THEME_DIR/shaders"
$SUDO cp -r "$ROOT_DIR/src/Wallpapers" "$THEME_DIR/Wallpapers"
$SUDO cp -r "$ROOT_DIR/src/fonts" "$THEME_DIR/fonts"

# Write /etc/sddm.conf
$SUDO tee "$SDDM_CONF" > /dev/null <<EOF
[Theme]
ThemeDir=$SDDM_THEME_ROOT
Current=glace-sddm
EOF

# --- C++ userDelegate plugin ---
CPP_PLUGIN_SRC="$ROOT_DIR/src/quickshell/components/cpp"

# Detect Qt6 QML installation path (lib or lib64 depending on distro)
QML_QT6_DIR=""
for candidate in "/usr/lib64/qt6/qml" "/usr/lib/qt6/qml"; do
    if [ -d "$candidate" ] && ls "$candidate"/QtCore "$candidate"/QtQml >/dev/null 2>&1; then
        QML_QT6_DIR="$candidate"
        break
    fi
done

CPP_PLUGIN_DEST=""
if [ -n "$QML_QT6_DIR" ]; then
    CPP_PLUGIN_DEST="$QML_QT6_DIR/com/glace/userdelegate"
fi

if [ -f "$CPP_PLUGIN_SRC/userdelegate.pro" ] && command -v qmake6 >/dev/null 2>&1; then
    echo "Installing C++ userDelegate plugin..."
    (cd "$CPP_PLUGIN_SRC" && qmake6 userdelegate.pro && make -j"$(nproc)")
    if [ -n "$CPP_PLUGIN_DEST" ]; then
        $SUDO mkdir -p "$CPP_PLUGIN_DEST"
        $SUDO cp "$CPP_PLUGIN_SRC/libcom.glace.userdelegate.so" "$CPP_PLUGIN_DEST/"
        $SUDO cp "$CPP_PLUGIN_SRC/qmldir" "$CPP_PLUGIN_DEST/"
        echo "C++ plugin installed to $CPP_PLUGIN_DEST"
    else
        echo "! Warning: Could not detect Qt6 QML module path; skipping C++ plugin installation."
    fi
elif [ -f "$CPP_PLUGIN_SRC/userdelegate.pro" ]; then
    echo "! Warning: qmake6 not found; skipping C++ userDelegate plugin installation."
fi

echo ""
echo "Installation complete\n"
echo "Restart SDDM or log out and back in to apply the new theme!"