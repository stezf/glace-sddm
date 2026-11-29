<h1 align="center">Glace SDDM</h1>
<div align="center">

<div align="center">
  <img src="../overview/screen.png" width="23%" alt="Lock Screen" />
  <img src="../overview/Screen2.png" width="23%" alt="Login Screen" />
  <img src="../overview/Screen3.png" width="23%" />
  <img src="../overview/Screen4.png" width="23%" />
</div>

<div align="center">
  <img src="../overview/login3.png" width="23%" />
  <img src="../overview/login4.png" width="23%" />
  <img src="../overview/login.png" width="23%" />
  <img src="../overview/login2.png" width="23%" />
</div>

</div>

<h3 align="center">A modern Light-Neumorphism SDDM theme for Glacé Shell</h3>

<div align="center">

[![License: GPL-3.0](https://img.shields.io/badge/License-GPLv3-red.svg)](LICENSE)
[![Portability](https://github.com/stezf/glace-sddm/actions/workflows/portability.yml/badge.svg)](https://github.com/stezf/glace-sddm/actions/workflows/portability.yml)
![SDDM Theme](https://img.shields.io/badge/theme-SDDM-2ea3f5.svg)
![Qt Quick](https://img.shields.io/badge/Qt-Quick%20%2F%20QML-41cd52.svg)
![Status](https://img.shields.io/badge/status-active-green.svg)

</div>

# Runtime dependencies

The theme is a Qt 6 / QML declarative greeter. Make sure you have installed:

<img src="../src/quickshell/assets/icons/extra/arch.svg" width="4%"/>

```bash 
sudo pacman -S sddm qt6-declarative 
```
<br>
<img src="../src/quickshell/assets/icons/extra/red-hat-1.svg" width="4%"/>

```bash 
sudo dnf install sddm qt6-qtdeclarative 
```
<br>
<img src="../src/quickshell/assets/icons/extra/nix.png" width="4%"/>


```bash 
environment.systemPackages = [ pkgs.qt6.qtdeclarative ];
sudo nixos-rebuild switch
```
<br>
<img src="../src/quickshell/assets/icons/extra/debian.png" width="4%"/>

```bash 
sudo apt install sddm qtdeclarative6-qtquick2-plugin 
```

`qt6-declarative` pulls in `qt6-base` and the QML engine required by the theme, which includes `qmake6` for building the optional C++ `userDelegate` plugin.

## C++ plugin dependencies

To build and install the C++ `userDelegate` plugin, you need `qmake6` and the Qt Quick module:

<img src="../src/quickshell/assets/icons/extra/arch.svg" width="4%"/>

```bash
sudo pacman -S qt6-declarative
```
<br>
<img src="../src/quickshell/assets/icons/extra/red-hat-1.svg" width="4%"/>

```bash
sudo dnf install qt6-qtbase-devel qt6-qtdeclarative-devel
```
<br>
<img src="../src/quickshell/assets/icons/extra/nix.png" width="4%"/>

```bash
environment.systemPackages = [ pkgs.qt6.qtbase pkgs.qt6.qtdeclarative ];
sudo nixos-rebuild switch
```
<br>
<img src="../src/quickshell/assets/icons/extra/debian.png" width="4%"/>

```bash
sudo apt install qt6-base-dev qt6-declarative-dev
```

If these are missing, the installer will skip the C++ plugin installation with a warning and continue normally, but with a potential risk that the sddm fails in runtime


# Install

## From the AUR

Install from the Arch User Repository (AUR):

```bash
yay -S glace-sddm
```

> **Temporarily inactive** — Publication and installation of `glace-sddm` from the AUR are currently suspended due to an active AUR block on multi-account generation. 🤦🏻 The `yay -S glace-sddm` command will not work until the block is lifted.

## Manual installation

Run the Bash installer located in `src/scripts/setup/`:

```bash
git clone https://github.com/stezf/glace-sddm.git || git clone git@github:stezf/glace-sddm.git

cd glace-sddm/src/scripts/setup
sudo ./install.sh
```

uninstall:

```bash
cd glace-sddm/src/scripts/setup
sudo ./uninstall.sh
```

The installer copies the SDDM theme and all its assets (quickshell, shaders, wallpapers, fonts) to `/usr/share/sddm/themes/glace-sddm/`, and writes `/etc/sddm.conf`.

Requires: `sudo`.

If you want the optional C++ `userDelegate` plugin built and installed, make sure `qmake6` is available (provided by `qt6-base` / `qt6-base-dev` / `qt6-qtbase-devel` depending on your distro).

> After installation, restart SDDM or log out and back in to apply the theme.

---

## Features

Defined from the theme's actual appearance and behavior:

| Feature | Description |
|---------|-------------|
| Glassmorphic / Neumorphic look | Blurred dark backdrop (Gaussian blur) over soft, semi-transparent surfaces. |
| Real-time wallpaper shader | Shader-driven wallpaper running behind the greeter. |
| Clock and unlock hint | Centered animated date/clock widget with a "Press Space to Unlock" hint that slides away on login. |
| Login prompt | Centered user avatar, password field, Caps Lock indicator, and automatic return to the main view after inactivity. |
| QuickDock | Bottom-right dock with Suspend / Restart / Power actions; collapses on click. |
| System indicators | Battery pill (sysfs) top-right; keyboard/layout toggle bottom-left (`Meta+Space`). |
| Authentication | Native SDDM login (power actions via `sddm` API); optional Rust local HTTP bridge fallback (`127.0.0.1:18765`) for development/testing. |
| Backend | Rust IPC daemon (`glace-ipc`) managed by a systemd user service; optional, used for development and `--test-mode` only. |
| Greeter stack | Qt 6 / QML declarative greeter; activated through `/etc/sddm.conf` (`Current=glace-sddm`). |

---

## GNU License

Distributed under the **GNU General Public License v3.0 (GPL-3.0-or-later)**.
