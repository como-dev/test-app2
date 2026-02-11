# app-template

Scaffolded application repository for the como platform. Clone this and customize for your app.

## Structure

```
app/                    — Rust backend (binary crate)
  src/main.rs           — Server startup using como-core
  src/config.rs         — App config implementing AdminConfig
  src/state.rs          — App state implementing AdminState
admin-ui/               — Vue admin panel
  src/config.ts         — Admin panel customization
como-core/              — (git submodule) Server bootstrap library
como-admin/             — (git submodule) Admin panel backend + frontend
como-fail2ban/          — (git submodule) fail2ban configs
como-nginx/             — (git submodule) nginx configs
infra/overrides/        — App-specific nginx/fail2ban overrides
migrations/             — App-specific SQL migrations
setup-vps.sh            — VPS provisioning script
```

## Getting Started

1. Clone with submodules:
   ```bash
   git clone --recurse-submodules <your-app-repo>
   ```

2. Create `.env` (see `.env.example`):
   ```
   JWT_SECRET=your-32-char-minimum-secret
   FROM_EMAIL=noreply@yourapp.com
   APP_URL=https://admin.yourapp.com
   ```

3. Run locally:
   ```bash
   cd app && cargo run
   ```

4. Deploy to VPS:
   ```bash
   sudo ./setup-vps.sh myapp
   ```

## Adding App Features

1. Add domain models to `app/src/models.rs`
2. Add routes to `app/src/routes/`
3. Add SQL migrations to `migrations/`
4. Customize admin panel in `admin-ui/src/config.ts`

## Updating como

```bash
git submodule update --remote
cargo check  # Verify compatibility
```
New como migrations run automatically on next app restart.
