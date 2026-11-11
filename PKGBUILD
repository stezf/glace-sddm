# Maintainer: Esteban David <esteban@example.com>
pkgname=glace-sddm
pkgver=0.1.0
pkgrel=1
pkgdesc="Glacé SDDM - Modern Neumorphism SDDM theme with Rust IPC backend and Go setup"
arch=('x86_64')
url="https://github.com/stezf/glace-sddm"
license=('GPL-3.0-or-later')
depends=('sddm' 'systemd' 'qt6-declarative')
makedepends=('rust' 'go' 'cargo' 'git')
source=("git+https://github.com/stezf/glace-sddm.git#tag=v${pkgver}"
        "glace-sddm.install")
sha256sums=('SKIP'
            'SKIP')

install=glace-sddm.install

prepare() {
    cd "glace-sddm"
}

build() {
    cd "glace-sddm"

    # ── Build Rust backend IPC ──
    cd src/scripts/modules/ipc
    cargo build --release --offline 2>/dev/null || cargo build --release
    cd ../../../..

    # ── Build Go setup tools ──
    # install
    cd src/scripts/setup/install
    go build -o Install .
    cd ../../../..

    # uninstall
    cd src/scripts/setup/uninstall
    go build -o Uninstall .
    cd ../../../..

    # portability-check
    cd src/scripts/maintenance/portability-check
    go build -o portability .
    cd ../../../..
}

package() {
    cd "glace-sddm"

    # ── Install Rust backend IPC binary ──
    install -Dm 0755 src/scripts/modules/ipc/target/release/glace-ipc \
        "${pkgdir}/usr/bin/glace-ipc"

    # ── Install Go setup binaries ──
    install -Dm 0755 src/scripts/setup/install/Install \
        "${pkgdir}/usr/bin/glace-install"
    install -Dm 0755 src/scripts/setup/uninstall/Uninstall \
        "${pkgdir}/usr/bin/glace-uninstall"
    install -Dm 0755 src/scripts/maintenance/portability-check/portability \
        "${pkgdir}/usr/bin/glace-portability-check"

    # ── Install SDDM theme files ──
    # Theme root
    install -Dm 0644 src/metadata.desktop \
        "${pkgdir}/usr/share/sddm/themes/glace-sddm/metadata.desktop"
    install -Dm 0644 src/theme.conf \
        "${pkgdir}/usr/share/sddm/themes/glace-sddm/theme.conf"

    # Main QML entry
    install -Dm 0644 src/sddm/Main.qml \
        "${pkgdir}/usr/share/sddm/themes/glace-sddm/sddm/Main.qml"

    # ── Install systemd user service ──
    install -Dm 0644 src/systemd/glace-ipc.service \
        "${pkgdir}/usr/lib/systemd/user/glace-ipc.service"

    # ── Install SDDM configuration ──
    install -Dm 0644 /dev/null "${pkgdir}/etc/sddm.conf"
    cat > "${pkgdir}/etc/sddm.conf" <<'EOF'
[Theme]
ThemeDir=/usr/share/sddm/themes
Current=glace-sddm
EOF

    # ── Install additional assets ──
    # Quickshell components
    cp -r src/quickshell "${pkgdir}/usr/share/glace-sddm/quickshell"
    # Shaders
    cp -r src/shaders "${pkgdir}/usr/share/glace-sddm/shaders"
    # Wallpapers
    cp -r src/Wallpapers "${pkgdir}/usr/share/glace-sddm/Wallpapers"
    # Fonts
    cp -r src/fonts "${pkgdir}/usr/share/glace-sddm/fonts"
    # Config
    cp -r src/config "${pkgdir}/usr/share/glace-sddm/config" 2>/dev/null || true
    # Scripts (maintenance modules)
    cp -r src/scripts "${pkgdir}/usr/share/glace-sddm/scripts"
    # XKB layout config
    install -Dm 0644 src/kxkbrc \
        "${pkgdir}/usr/share/glace-sddm/kxkbrc"

    # ── Set permissions on directories ──
    find "${pkgdir}/usr/share/glace-sddm" -type d -exec chmod 0755 {} +
    find "${pkgdir}/usr/share/glace-sddm" -type f -exec chmod 0644 {} +

    # ── Post-install notes ──
    install -Dm 0644 /dev/null "${pkgdir}/usr/share/doc/glace-sddm/NOTES"
    cat > "${pkgdir}/usr/share/doc/glace-sddm/NOTES" <<'EOF'
Glacé Shell SDDM Theme - Installation Notes
===========================================

1. The SDDM theme has been installed to /usr/share/sddm/themes/glace-sddm/
   and /etc/sddm.conf has been configured to use it.

2. The IPC backend binary is at /usr/bin/glace-ipc and the systemd user
   service is installed at /usr/lib/systemd/user/glace-ipc.service.

3. To enable the IPC service for your user:
   systemctl --user daemon-reload
   systemctl --user enable --now glace-ipc.service

4. Setup tools available:
   glace-install   - Install dotfiles and theme
   glace-uninstall - Remove dotfiles and theme
   glace-portability-check - Verify no hardcoded user paths

5. And finally, restart SDDM or log out and back in to apply the SDDM theme!
EOF

    # ── Install documentation ──
    install -Dm 0644 /dev/null "${pkgdir}/usr/share/doc/glace-sddm/README"
    cat > "${pkgdir}/usr/share/doc/glace-sddm/README" <<'EOF'
Glacé Shell SDDM Theme
=====================

A modern, Neumorphism SDDM theme with UI shaders.

Theme location: /usr/share/sddm/themes/glace-sddm/
Service:        /usr/lib/systemd/user/glace-ipc.service
Config:         /etc/sddm.conf

License: GPL-3.0-or-later
EOF
}
