#!/usr/bin/env sh
# Post-installation script for Glacé SDDM.
# Invoked by src/scripts/setup/install/install after copying files to
# system locations. Requires root privileges for some steps.

set -eu

# Reload systemd user manager to pick up the new service file.
systemctl --user daemon-reload 2>/dev/null || true

# Enable and start the IPC service for the current user.
systemctl --user enable --now glace-ipc.service 2>/dev/null || true

# Notify the user about SDDM configuration.
if command -v sddm >/dev/null 2>&1 || command -v sddm-greeter >/dev/null 2>&1; then
    echo "SDDM detected. Theme configured at /etc/sddm.conf."
    echo "Restart SDDM or log out and back in to apply the theme!\n"
fi

echo "Post-installation job complete..."
