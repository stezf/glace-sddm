use glace_ipc::http::router;
use std::net::SocketAddr;

#[tokio::main]
async fn main() {
    let app = router();

    let addr: SocketAddr = "127.0.0.1:18765".parse().expect("invalid socket address");

    tracing_subscriber::fmt::init();

    println!("glace-ipc listening on http://{addr}");

    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("failed to bind TCP listener");

    axum::serve(listener, app)
        .await
        .expect("server error");
}
