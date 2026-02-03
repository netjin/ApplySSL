#!/usr/bin/env bash
set -euo pipefail

# === Configuration ===
# Fill these before running
DOMAIN="your-domain"
EMAIL="your-email@example.com"
ALI_ACCESS_KEY="your-aliyun-access-key-id"
ALI_SECRET_KEY="your-aliyun-access-key-secret"

# Optional: override install dir for acme.sh
ACME_HOME="$HOME/.acme.sh"

# === Checks ===
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root." >&2
  exit 1
fi

if [ -z "$DOMAIN" ] || [ -z "$EMAIL" ] || [ -z "$ALI_ACCESS_KEY" ] || [ -z "$ALI_SECRET_KEY" ]; then
  echo "DOMAIN/EMAIL/ALI_ACCESS_KEY/ALI_SECRET_KEY must be set." >&2
  exit 1
fi

# === Install acme.sh (if missing) ===
if [ ! -x "$ACME_HOME/acme.sh" ]; then
  echo "Installing acme.sh..."
  curl -fsSL https://get.acme.sh | sh -s email="$EMAIL"
fi

# === Export Aliyun DNS credentials ===
export Ali_Key="$ALI_ACCESS_KEY"
export Ali_Secret="$ALI_SECRET_KEY"

# === Issue cert (DNS-01) ===
# Issues both apex and wildcard
"$ACME_HOME/acme.sh" --set-default-ca --server letsencrypt
"$ACME_HOME/acme.sh" --issue --dns dns_ali -d "$DOMAIN" -d "*.$DOMAIN"

# === Install cert to /root/ssl ===
mkdir -p /root/ssl
"$ACME_HOME/acme.sh" --install-cert -d "$DOMAIN" \
  --key-file       /root/ssl/${DOMAIN}.key \
  --fullchain-file /root/ssl/${DOMAIN}.cer \
  --reloadcmd      "systemctl reload nginx || systemctl reload apache2 || true"

# === Enable auto-renew ===
"$ACME_HOME/acme.sh" --cron

echo "Done. Certs at /root/ssl/${DOMAIN}.key and /root/ssl/${DOMAIN}.cer"
