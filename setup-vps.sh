#!/usr/bin/env bash
set -euo pipefail

# Como app VPS setup script
# Usage: sudo ./setup-vps.sh <app-name>
#
# Sets up a fresh Ubuntu 24.04 VPS with:
# - deploy user with SSH key auth
# - nginx + fail2ban + cloudflared
# - systemd service for the app binary
# - Cloudflare real-IP extraction

if [ $# -lt 1 ]; then
    echo "Usage: sudo $0 <app-name>"
    exit 1
fi

APP_NAME="$1"
BINARY_NAME="${APP_NAME}-server"

echo "=== Setting up VPS for: ${APP_NAME} ==="

# 1. Create deploy user
if ! id deploy &>/dev/null; then
    useradd -m -s /bin/bash deploy
    mkdir -p /home/deploy/.ssh
    cp /root/.ssh/authorized_keys /home/deploy/.ssh/
    chown -R deploy:deploy /home/deploy/.ssh
    chmod 700 /home/deploy/.ssh
    chmod 600 /home/deploy/.ssh/authorized_keys
    echo "Created deploy user"
fi

# 2. Sudo permissions for deploy user (service management only)
cat > /etc/sudoers.d/deploy << 'SUDOERS'
deploy ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart *
deploy ALL=(ALL) NOPASSWD: /usr/bin/systemctl reload nginx
deploy ALL=(ALL) NOPASSWD: /usr/bin/systemctl status *
deploy ALL=(ALL) NOPASSWD: /usr/sbin/nginx -t
deploy ALL=(ALL) NOPASSWD: /usr/bin/fail2ban-client *
SUDOERS

# 3. Harden SSH
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
systemctl restart sshd

# 4. Install packages
apt-get update
apt-get install -y nginx sqlite3 fail2ban

# 5. Install cloudflared
if ! command -v cloudflared &>/dev/null; then
    curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb -o /tmp/cloudflared.deb
    dpkg -i /tmp/cloudflared.deb
    rm /tmp/cloudflared.deb
fi

# 6. Systemd service
cat > "/etc/systemd/system/${APP_NAME}.service" << EOF
[Unit]
Description=${APP_NAME} server
After=network.target

[Service]
Type=simple
User=deploy
Group=deploy
WorkingDirectory=/home/deploy
ExecStart=/home/deploy/${BINARY_NAME}
EnvironmentFile=/home/deploy/.env
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable "${APP_NAME}"

# 7. nginx: Cloudflare real-IP extraction
cat > /etc/nginx/conf.d/cloudflare-real-ip.conf << 'NGINX'
# Extract real client IP from Cloudflare headers
# Updated: see https://www.cloudflare.com/ips/
set_real_ip_from 103.21.244.0/22;
set_real_ip_from 103.22.200.0/22;
set_real_ip_from 103.31.4.0/22;
set_real_ip_from 104.16.0.0/13;
set_real_ip_from 104.24.0.0/14;
set_real_ip_from 108.162.192.0/18;
set_real_ip_from 131.0.72.0/22;
set_real_ip_from 141.101.64.0/18;
set_real_ip_from 162.158.0.0/15;
set_real_ip_from 172.64.0.0/13;
set_real_ip_from 173.245.48.0/20;
set_real_ip_from 188.114.96.0/20;
set_real_ip_from 190.93.240.0/20;
set_real_ip_from 197.234.240.0/22;
set_real_ip_from 198.41.128.0/17;
real_ip_header CF-Connecting-IP;
NGINX

# Map for real_client_ip variable (CF-Connecting-IP with remote_addr fallback)
cat > /etc/nginx/conf.d/real-client-ip.conf << 'NGINX'
map $http_cf_connecting_ip $real_client_ip {
    default $http_cf_connecting_ip;
    ""      $remote_addr;
}
NGINX

# Rate limiting zone
cat > /etc/nginx/conf.d/rate-limit.conf << 'NGINX'
limit_req_zone $real_client_ip zone=api:10m rate=10r/s;
NGINX

# Remove default site
rm -f /etc/nginx/sites-enabled/default

nginx -t && systemctl restart nginx

# 8. Config sync helper script
cat > "/home/deploy/${APP_NAME}-sync-configs" << 'SYNC'
#!/usr/bin/env bash
set -euo pipefail
DEPLOY_DIR="/home/deploy/deploy"

# Sync fail2ban configs
[ -d "${DEPLOY_DIR}/fail2ban" ] && sudo cp -r "${DEPLOY_DIR}/fail2ban/"* /etc/fail2ban/ && sudo systemctl restart fail2ban

# Sync nginx configs
[ -d "${DEPLOY_DIR}/nginx" ] && sudo cp -r "${DEPLOY_DIR}/nginx/"* /etc/nginx/ && sudo nginx -t && sudo systemctl reload nginx

echo "Configs synced"
SYNC
chmod +x "/home/deploy/${APP_NAME}-sync-configs"

echo "=== VPS setup complete for ${APP_NAME} ==="
echo "Next steps:"
echo "  1. Set up Cloudflare Tunnel: cloudflared tunnel login"
echo "  2. Create .env file at /home/deploy/.env"
echo "  3. Install como-nginx configs: como-nginx/install.sh ${APP_NAME} api.yourdomain.com"
echo "  4. Install como-fail2ban configs: como-fail2ban/install.sh ${APP_NAME}"
echo "  5. Deploy your binary to /home/deploy/${BINARY_NAME}"
