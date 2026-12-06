#!/bin/bash
set -euo pipefail

exec > >(tee -a /var/log/ticket-bootstrap.log) 2>&1

echo "Starting server configuration"

dnf install -y docker git curl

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

echo "Server configuration completed successfully"
