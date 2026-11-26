use axum::{
    extract::Json,
    http::StatusCode,
    routing::{get, post},
    Router,
};
use serde::{Deserialize, Serialize};
use tower_http::cors::{Any, CorsLayer};

use crate::battery::get_battery;
use crate::network::{get_network_state, toggle_ethernet, toggle_wifi};
use crate::power::{execute_power_action, PowerAction};

#[derive(Serialize)]
struct BatteryResponse {
    available: bool,
    level: u8,
    charging: bool,
    power_saving: bool,
    status: String,
}

#[derive(Serialize)]
struct NetworkResponse {
    wifi: crate::network::WifiState,
    ethernet: crate::network::EthernetState,
}

#[derive(Deserialize)]
struct PowerRequest {
    action: String,
}

#[derive(Deserialize)]
struct NetworkActionRequest {
    action: String,
}

#[derive(Serialize)]
struct PowerResponse {
    ok: bool,
    action: String,
}

#[derive(Serialize)]
struct ErrorResponse {
    error: String,
}

async fn handle_battery() -> Json<BatteryResponse> {
    let b = get_battery();
    Json(BatteryResponse {
        available: b.available,
        level: b.level,
        charging: b.charging,
        power_saving: b.power_saving,
        status: b.status,
    })
}

async fn handle_network() -> Json<NetworkResponse> {
    let n = get_network_state().await;
    Json(NetworkResponse {
        wifi: n.wifi,
        ethernet: n.ethernet,
    })
}

async fn handle_network_post(
    Json(payload): Json<NetworkActionRequest>,
) -> Result<Json<NetworkResponse>, (StatusCode, Json<ErrorResponse>)> {
    match payload.action.as_str() {
        "toggleWifi" => {
            if let Err(e) = toggle_wifi().await {
                return Err((
                    StatusCode::BAD_REQUEST,
                    Json(ErrorResponse { error: e }),
                ));
            }
        }
        "toggleEthernet" => {
            if let Err(e) = toggle_ethernet().await {
                return Err((
                    StatusCode::BAD_REQUEST,
                    Json(ErrorResponse { error: e }),
                ));
            }
        }
        other => {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(ErrorResponse {
                    error: format!("unsupported network action: {other}"),
                }),
            ));
        }
    }

    let n = get_network_state().await;
    Ok(Json(NetworkResponse {
        wifi: n.wifi,
        ethernet: n.ethernet,
    }))
}

async fn handle_power(Json(payload): Json<PowerRequest>) -> Result<Json<PowerResponse>, (StatusCode, Json<ErrorResponse>)> {
    let action = match payload.action.as_str() {
        "poweroff" | "power" => PowerAction::Poweroff,
        "reboot" | "restart" => PowerAction::Reboot,
        "suspend" => PowerAction::Suspend,
        other => {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(ErrorResponse {
                    error: format!("unsupported power action: {other}"),
                }),
            ));
        }
    };

    if let Err(e) = execute_power_action(action).await {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(ErrorResponse { error: e }),
        ));
    }

    Ok(Json(PowerResponse {
        ok: true,
        action: payload.action,
    }))
}

pub fn router() -> Router {
    Router::new()
        .route("/battery", get(handle_battery))
        .route("/network", get(handle_network).post(handle_network_post))
        .route("/power", post(handle_power))
        .layer(
            CorsLayer::new()
                .allow_origin(Any)
                .allow_methods(Any)
                .allow_headers(Any),
        )
}
