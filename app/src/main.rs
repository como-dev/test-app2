#[tokio::main]
async fn main() {
    como_core::server::run(|router, _state| {
        // Add app-specific routes here:
        // router.nest("/api/myapp", my_routes())
        router
    })
    .await;
}
