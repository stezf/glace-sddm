#!/usr/bin/env bash
# Glace SDDM uninstaller (Bash).
# Removes theme assets and restores SDDM configuration.
# System-level operations use sudo internally.

set -euo pipefail

SDDM_THEME_ROOT="${SDDM_THEME_ROOT:-/usr/share/sddm/themes}"

THEME_DIR="$SDDM_THEME_ROOT/glace-sddm"
SDDM_CONF="/etc/sddm.conf"

echo "Uninstalling Glace SDDM theme..."

# --- System-level operations (require sudo) ---
# Detect if we are already root to avoid nested sudo inside sudo.
if [ "$EUID" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
fi

# Remove theme directory and all its assets
if [ -d "$THEME_DIR" ]; then
    $SUDO rm -rf "$THEME_DIR"
    echo "Removed theme $THEME_DIR"
fi

# Restore /etc/sddm.conf if it points to our theme
if [ -f "$SDDM_CONF" ] && grep -q "glace-sddm" "$SDDM_CONF" 2>/dev/null; then
    $SUDO tee "$SDDM_CONF" > /dev/null <<EOF
[Theme]
ThemeDir=/usr/share/sddm/themes
Current=
EOF
    echo "Reset $SDDM_CONF (glace-sddm theme removed)."
fi

# --- C++ userDelegate plugin removal ---
for qml_dir in "/usr/lib64/qt6/qml/com/glace/userdelegate" "/usr/lib/qt6/qml/com/glace/userdelegate"; do
    if [ -d "$qml_dir" ]; then
        $SUDO rm -f "$qml_dir/libcom.glace.userdelegate.so"
        $SUDO rm -f "$qml_dir/qmldir"
        echo "Removed C++ userDelegate plugin from $qml_dir"
    fi
done

echo ""
echo "Uninstalled Glace SDDM..."