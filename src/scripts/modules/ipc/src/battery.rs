use serde::Serialize;

const BATTERY_ROOT: &str = "/sys/class/power_supply";

#[derive(Serialize, Debug, Clone)]
pub struct BatteryState {
    pub available: bool,
    pub level: u8,
    pub charging: bool,
    pub power_saving: bool,
    pub status: String,
}

fn read_sysfs_value(path: &str) -> Option<String> {
    std::fs::read_to_string(path).ok().map(|s| s.trim().to_string())
}

pub fn get_battery() -> BatteryState {
    let Ok(entries) = std::fs::read_dir(BATTERY_ROOT) else {
        return BatteryState::unavailable();
    };

    let mut batteries: Vec<_> = entries
        .filter_map(|e| e.ok())
        .filter(|e| e.path().is_dir())
        .collect();
    batteries.sort_by_key(|e| e.file_name());

    for entry in batteries {
        let typ = read_sysfs_value(&format!("{}/type", entry.path().display()));
        if typ.as_deref() != Some("Battery") {
            continue;
        }

        let capacity = read_sysfs_value(&format!("{}/capacity", entry.path().display()));
        let Some(cap_str) = capacity else {
            continue;
        };
        let Ok(level) = cap_str.parse::<f64>() else {
            continue;
        };
        let level = level.clamp(0.0, 100.0) as u8;

        let status = read_sysfs_value(&format!("{}/status", entry.path().display()));
        let charging = status.as_deref() == Some("Charging");

        return BatteryState {
            available: true,
            level,
            charging,
            power_saving: false,
            status: status.unwrap_or_else(|| "Unknown".to_string()),
        };
    }

    BatteryState::unavailable()
}

impl BatteryState {
    fn unavailable() -> Self {
        Self {
            available: false,
            level: 0,
            charging: false,
            power_saving: false,
            status: "Unavailable".to_string(),
        }
    }
}
