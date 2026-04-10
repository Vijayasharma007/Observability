#!/bin/bash
set -e

# ─────────────────────────────────────────────
# Node Exporter - Download & Systemd Setup
# ─────────────────────────────────────────────

VERSION="1.10.2"
ARCH="linux-amd64"
PACKAGE="node_exporter-${VERSION}.${ARCH}"
URL="https://github.com/prometheus/node_exporter/releases/download/v${VERSION}/${PACKAGE}.tar.gz"

echo ">>> Downloading Node Exporter v${VERSION}..."
wget -q --show-progress "${URL}"

echo ">>> Extracting..."
tar -xvf "${PACKAGE}.tar.gz"
cd "${PACKAGE}"

echo ">>> Creating dedicated user and group..."
sudo groupadd --system node_exporter 2>/dev/null || echo "Group already exists, skipping."
sudo useradd -r --no-create-home --shell /bin/false -g node_exporter node_exporter 2>/dev/null || echo "User already exists, skipping."

echo ">>> Installing binary..."
sudo cp node_exporter /usr/local/bin/
sudo chown node_exporter:node_exporter /usr/local/bin/node_exporter
sudo chmod 755 /usr/local/bin/node_exporter

echo ">>> Verifying binary..."
node_exporter --version

echo ">>> Creating systemd service file..."
sudo tee /etc/systemd/system/node_exporter.service > /dev/null << 'EOF'
[Unit]
Description=Prometheus Node Exporter
Documentation=https://prometheus.io/docs/guides/node-exporter/
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter \
  --web.listen-address=0.0.0.0:9100 \
  --web.telemetry-path=/metrics
Restart=on-failure
RestartSec=10s
LimitNOFILE=1048576
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
NoNewPrivileges=yes

[Install]
WantedBy=multi-user.target
EOF

echo ">>> Reloading systemd and enabling service..."
sudo systemctl daemon-reload
sudo systemctl enable node_exporter
sudo systemctl start node_exporter

echo ">>> Checking service status..."
sudo systemctl status node_exporter --no-pager

echo ""
echo "✅ Node Exporter installed and running!"
echo "   Metrics available at: http://localhost:9100/metrics"