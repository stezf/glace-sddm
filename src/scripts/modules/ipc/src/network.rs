use serde::Serialize;
use tokio::process::Command;

const NMCLI: &str = "nmcli";

#[derive(Serialize, Debug, Clone, Default)]
pub struct WifiState {
    pub available: bool,
    pub connected: bool,
    pub enabled: bool,
    pub signal: u8,
    pub device: String,
}

#[derive(Serialize, Debug, Clone, Default)]
pub struct EthernetState {
    pub available: bool,
    pub connected: bool,
    pub device: String,
}

#[derive(Serialize, Debug, Clone)]
pub struct NetworkState {
    pub wifi: WifiState,
    pub ethernet: EthernetState,
}

impl Default for NetworkState {
    fn default() -> Self {
        Self {
            wifi: WifiState {
                available: false,
                connected: false,
                enabled: false,
                signal: 0,
                device: String::new(),
            },
            ethernet: EthernetState {
                available: false,
                connected: false,
                device: String::new(),
            },
        }
    }
}

#[derive(Debug)]
struct DeviceRow {
    device: String,
    dev_type: String,
    state: String,
}

async fn run_nmcli(args: &[&str]) -> Result<String, String> {
    let output = Command::new(NMCLI)
        .args(args)
        .output()
        .await
        .map_err(|e| format!("failed to spawn nmcli: {e}"))?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!("nmcli failed: {stderr}"));
    }

    Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
}

fn parse_device_rows(output: &str) -> Vec<DeviceRow> {
    let mut rows = Vec::new();
    for line in output.lines() {
        let fields: Vec<&str> = line.splitn(3, ':').collect();
        if fields.len() < 3 {
            continue;
        }
        rows.push(DeviceRow {
            device: fields[0].to_string(),
            dev_type: fields[1].to_string(),
            state: fields[2].to_string(),
        });
    }
    rows
}

async fn get_wifi_signal(device: &str) -> u8 {
    if device.is_empty() {
        return 0;
    }
    let Ok(output) = run_nmcli(&[
        "-t",
        "-f",
        "IN-USE,SIGNAL",
        "device",
        "wifi",
        "list",
        "ifname",
        device,
    ])
    .await
    else {
        return 0;
    };

    for line in output.lines() {
        let fields: Vec<&str> = line.splitn(2, ':').collect();
        if fields.len() != 2 {
            continue;
        }
        let in_use = fields[0].trim().to_lowercase();
        if in_use == "yes" || in_use == "sí" || in_use == "si" {
            if let Ok(sig) = fields[1].trim().parse::<u8>() {
                return sig.clamp(0, 100);
            }
            return 0;
        }
    }
    0
}

pub async fn get_network_state() -> NetworkState {
    let output = match run_nmcli(&["-t", "-e", "no", "-f", "DEVICE,TYPE,STATE", "device", "status"]).await {
        Ok(o) => o,
        Err(_) => return NetworkState::default(),
    };

    let rows = parse_device_rows(&output);
    let wifi = rows.iter().find(|r| r.dev_type == "wifi");
    let ethernet = rows.iter().find(|r| r.dev_type == "ethernet");

    let mut wifi_state = WifiState {
        available: wifi.is_some(),
        ..Default::default()
    };
    if let Some(w) = wifi {
        let state = w.state.split(' ').next().unwrap_or("");
        wifi_state.connected = state == "connected";
        wifi_state.device = w.device.clone();

        match run_nmcli(&["radio", "wifi"]).await {
            Ok(radio) => {
                let enabled = matches!(
                    radio.trim().to_lowercase().as_str(),
                    "enabled" | "habilitado" | "activado"
                );
                wifi_state.enabled = enabled;
            }
            Err(_) => wifi_state.enabled = wifi_state.connected,
        }
        wifi_state.signal = get_wifi_signal(&w.device).await;
    }

    let mut eth_state = EthernetState {
        available: ethernet.is_some(),
        ..Default::default()
    };
    if let Some(e) = ethernet {
        let state = e.state.split(' ').next().unwrap_or("");
        eth_state.connected = state == "connected";
        eth_state.device = e.device.clone();
    }

    NetworkState {
        wifi: wifi_state,
        ethernet: eth_state,
    }
}

pub async fn toggle_wifi() -> Result<(), String> {
    // Reutilizamos la lógica de estado para saber si está habilitado
    let state = get_network_state().await;
    if !state.wifi.available {
        return Err("WiFi device is not available".to_string());
    }

    let action = if state.wifi.enabled { "off" } else { "on" };
    run_nmcli(&["radio", "wifi", action]).await?;
    Ok(())
}

pub async fn toggle_ethernet() -> Result<(), String> {
    let state = get_network_state().await;
    if !state.ethernet.available {
        return Err("Ethernet device is not available".to_string());
    }

    let device = &state.ethernet.device;
    if device.is_empty() {
        return Err("Ethernet device has no name".to_string());
    }

    let action = if state.ethernet.connected { "disconnect" } else { "connect" };
    run_nmcli(&["device", action, device]).await?;
    Ok(())
}
