use zbus::Connection;
use zbus::proxy;

/// Proxy para org.freedesktop.login1.Manager en el bus del sistema.
#[proxy(
    interface = "org.freedesktop.login1.Manager",
    default_service = "org.freedesktop.login1",
    default_path = "/org/freedesktop/login1"
)]
trait Login1Manager {
    async fn PowerOff(&self, interactive: bool) -> zbus::Result<()>;
    async fn Reboot(&self, interactive: bool) -> zbus::Result<()>;
    async fn Suspend(&self, interactive: bool) -> zbus::Result<()>;
    async fn PowerOffOrSuspend(&self, interactive: bool) -> zbus::Result<()>;
}

#[derive(Debug, Clone, Copy)]
pub enum PowerAction {
    Poweroff,
    Reboot,
    Suspend,
}

/// Ejecuta una acción de energía a través de D-Bus /org/freedesktop/login1.
/// Requiere privilegios adecuados (polkit/systemd) para tener efecto.
pub async fn execute_power_action(action: PowerAction) -> Result<(), String> {
    let connection = Connection::system()
        .await
        .map_err(|e| format!("failed to connect to system bus: {e}"))?;

    let proxy = Login1ManagerProxy::builder(&connection)
        .build()
        .await
        .map_err(|e| format!("failed to build login1 proxy: {e}"))?;

    match action {
        PowerAction::Poweroff => proxy
            .PowerOff(false)
            .await
            .map_err(|e| format!("poweroff failed: {e}"))?,
        PowerAction::Reboot => proxy
            .Reboot(false)
            .await
            .map_err(|e| format!("reboot failed: {e}"))?,
        PowerAction::Suspend => proxy
            .Suspend(false)
            .await
            .map_err(|e| format!("suspend failed: {e}"))?,
    }

    Ok(())
}
