#!/bin/bash
set -euo pipefail

exec > >(tee -a /var/log/ticket-bootstrap.log) 2>&1

echo "Starting server configuration"

dnf install -y docker git

systemctl enable --now docker

usermod -aG docker ec2-user

echo "Installing Docker Compose"

mkdir -p /usr/local/lib/docker/cli-plugins

curl -fSL --retry 3 \
  https://github.com/docker/compose/releases/download/v2.40.3/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose

chmod 755 /usr/local/lib/docker/cli-plugins/docker-compose

echo "Configuring swap memory"

if [ ! -f /swapfile ]; then
    dd if=/dev/zero of=/swapfile bs=1M count=1024
    chmod 600 /swapfile
    mkswap /swapfile
fi

if ! swapon --show=NAME --noheadings | grep -qx /swapfile; then
    swapon /swapfile
fi

if ! grep -q '^/swapfile ' /etc/fstab; then
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "Verifying installed software"

docker --version
docker compose version
git --version
free -h

echo "Configuring AWS Systems Manager"

if ! rpm -q amazon-ssm-agent > /dev/null 2>&1; then
    dnf install -y amazon-ssm-agent
fi

systemctl enable --now amazon-ssm-agent

echo "Preparing application directory"

APP_DIR="/opt/ticket-management-system"

if [ ! -d "$APP_DIR/.git" ]; then
    git clone https://github.com/pranav-p-97/ticket-management-system.git "$APP_DIR"
fi

cd "$APP_DIR"

if [ ! -f .env ]; then
    umask 077
    PASSWORD=$(openssl rand -hex 24)

    cat > .env <<ENV
POSTGRES_DB=ticketdb
POSTGRES_USER=ticketuser
POSTGRES_PASSWORD=$PASSWORD
POSTGRES_HOST=database
POSTGRES_PORT=5432
ENV

    unset PASSWORD
fi

chmod 600 .env

systemctl is-active amazon-ssm-agent

touch /var/lib/ticket-bootstrap-complete

echo "Server configuration completed successfully"
