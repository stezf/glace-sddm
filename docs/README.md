<h1 align="center">Glace SDDM</h1>
<div align="center">

<table>
  <tr>
    <td align="center"><img src="../overview/screen.png" alt="Glace SDDM main view" width="200"/></td>
    <td align="center"><img src="../overview/Screen2.png" alt="Glace SDDM login view" width="200"/></td>
    <td align="center"><img src="../overview/Screen3.png" alt="Glace SDDM wallpaper shader" width="200"/></td>
    <td align="center"><img src="../overview/Screen4.png" alt="Glace SDDM QuickDock" width="200"/></td>
  </tr>
  <tr>
    <td align="center"><img src="../overview/login.png" alt="Glace SDDM login prompt" width="200"/></td>
    <td align="center"><img src="../overview/login2.png" alt="Glace SDDM unlock flow" width="200"/></td>
    <td align="center"><img src="../overview/login3.png" alt="Glace" width="200"/></td>
    <td align="center"><img src="../overview/login4.png" alt="Glace SDDM key language" width="200"/></td>
  </tr>
</table>

</div>

---

## Install

### From the AUR

Install from the Arch User Repository (AUR):

```bash
yay -S glace-sddm
```

> **Temporarily inactive** — Publication and installation of `glace-sddm` from the AUR are currently suspended due to an active AUR block on multi-account generation. The `yay -S glace-sddm` command will not work until the block is lifted.

### Manual installation (Go installer)

Build and run the Go installer located in `src/scripts/setup/install/`:

```bash
git clone https://github.com/stezf/glace-sddm.git
cd glace-sddm

cd src/scripts/setup/install
go build -o Install .

cd ../../scripts/modules/ipc
cargo build --release
cd ../setup/install

sudo ./Install
```

The installer copies theme assets to `~/.config/glace-sddm/`, installs the SDDM theme to `/usr/share/sddm/themes/glace-sddm/`, writes `/etc/sddm.conf`, installs the `glace-ipc` backend binary and systemd user service, and enables the service.

Requires: `go`, `rust`/`cargo`, `sudo`, and `systemd` user services.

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
| Authentication | Native SDDM login with a local HTTP bridge fallback (`127.0.0.1:18765`) for power actions. |
| Backend | Rust IPC daemon (`glace-ipc`) managed by a systemd user service. |
| Greeter stack | Qt 6 / QML declarative greeter; activated through `/etc/sddm.conf` (`Current=glace-sddm`). |

---

## License

Distributed under the **GNU General Public License v3.0 (GPL-3.0-or-later)**.
