use serde::Serialize;
use std::path::Path;

/// state
#[derive(Serialize, Clone, Debug)]
pub struct UserState {
    pub username: String,
    pub avatar: Option<String>,
}

fn current_username() -> String {
    // whoami
    if let Ok(output) = std::process::Command::new("whoami").output() {
        if output.status.success() {
            let name = String::from_utf8_lossy(&output.stdout).trim().to_string();
            if !name.is_empty() {
                return name;
            }
        }
    }

    // env
    if let Ok(name) = std::env::var("USER") {
        if !name.is_empty() {
            return name;
        }
    }

    // LOGNAME
    if let Ok(name) = std::env::var("LOGNAME") {
        if !name.is_empty() {
            return name;
        }
    }

    "user".to_string()
}

/// avatar research
fn find_avatar(username: &str) -> Option<String> {
    let home = std::env::var("HOME").unwrap_or_default();

    // Rutas comunes donde se almacenan avatares en Linux
    let candidates = [
        format!("/var/lib/AccountsService/icons/{}", username),
        format!("{}/.face.icon", home),
        format!("{}/.face", home),
        format!("{}/.face.icon", "/home/".to_string() + username),
    ];

    for path in &candidates {
        if Path::new(path).exists() {
            return Some(path.clone());
        }
    }

    None
}

/// return user state
pub fn get_user_state() -> UserState {
    let username = current_username();
    let avatar = find_avatar(&username);
    UserState { username, avatar }
}
