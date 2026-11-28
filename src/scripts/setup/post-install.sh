#!/usr/bin/env sh
# Post-installation for Glace SDDM.

set -eu

if command -v sddm >/dev/null 2>&1 || command -v sddm-greeter >/dev/null 2>&1; then
    echo "SDDM detected. Theme configured at /etc/sddm.conf."
    echo "Restart SDDM or log out and back in to apply the theme!"
fi

echo "Post-installation complete."