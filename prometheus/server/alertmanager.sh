#!/bin/bash
set -e

# ─────────────────────────────────────────
# Alertmanager Installation Script
# Download + Folders + Systemd Only
# ─────────────────────────────────────────

ALERTMANAGER_VERSION="0.31.1"
ALERTMANAGER_USER="alertmanager"
ALERTMANAGER_GROUP="alertmanager"
INSTALL_DIR="/usr/local/bin"
CONFIG_DIR="/etc/alertmanager"
DATA_DIR="/var/lib/alertmanager"
ARCHIVE="alertmanager-${ALERTMANAGER_VERSION}.linux-amd64.tar.gz"
EXTRACT_DIR="alertmanager-${ALERTMANAGER_VERSION}.linux-amd64"
DOWNLOAD_URL="https://github.com/prometheus/alertmanager/releases/download/v${ALERTMANAGER_VERSION}/${ARCHIVE}"

echo "=========================================="
echo " Installing Alertmanager v${ALERTMANAGER_VERSION}"
echo "=========================================="

# ─────────────────────────────────────────
# Step 1: Download
# ─────────────────────────────────────────
echo "[1/6] Downloading Alertmanager ${ALERTMANAGER_VERSION}..."
wget -q --show-progress "${DOWNLOAD_URL}"

# ─────────────────────────────────────────
# Step 2: Extract
# ─────────────────────────────────────────
echo "[2/6] Extracting archive..."
tar -xzvf "${ARCHIVE}"
cd "${EXTRACT_DIR}"

# ─────────────────────────────────────────
# Step 3: Create User & Group
# ─────────────────────────────────────────
echo "[3/6] Creating user and group..."
if ! getent group "${ALERTMANAGER_GROUP}" > /dev/null 2>&1; then
    sudo groupadd --system "${ALERTMANAGER_GROUP}"
    echo "      Group '${ALERTMANAGER_GROUP}' created."
else
    echo "      Group '${ALERTMANAGER_GROUP}' already exists, skipping."
fi

if ! id "${ALERTMANAGER_USER}" > /dev/null 2>&1; then
    sudo useradd -r --no-create-home --shell /bin/false -g "${ALERTMANAGER_GROUP}" "${ALERTMANAGER_USER}"
    echo "      User '${ALERTMANAGER_USER}' created."
else
    echo "      User '${ALERTMANAGER_USER}' already exists, skipping."
fi

# ─────────────────────────────────────────
# Step 4: Install Binaries
# ─────────────────────────────────────────
echo "[4/6] Installing binaries..."
sudo cp alertmanager amtool "${INSTALL_DIR}/"
sudo chown "${ALERTMANAGER_USER}:${ALERTMANAGER_GROUP}" "${INSTALL_DIR}/alertmanager" "${INSTALL_DIR}/amtool"
sudo chmod 755 "${INSTALL_DIR}/alertmanager" "${INSTALL_DIR}/amtool"
alertmanager --version

# ─────────────────────────────────────────
# Step 5: Create Folders & Empty Config File
# ─────────────────────────────────────────
echo "[5/6] Creating folders and empty config file..."
sudo mkdir -p "${CONFIG_DIR}" "${DATA_DIR}"
sudo touch "${CONFIG_DIR}/alertmanager.yml"
sudo chown -R "${ALERTMANAGER_USER}:${ALERTMANAGER_GROUP}" "${CONFIG_DIR}" "${DATA_DIR}"
sudo chmod 755 "${CONFIG_DIR}" "${DATA_DIR}"
sudo chmod 640 "${CONFIG_DIR}/alertmanager.yml"

echo "      Created: ${CONFIG_DIR}/alertmanager.yml"
echo "      Created: ${DATA_DIR}"

# ─────────────────────────────────────────
# Step 6: Create Systemd Service
# ─────────────────────────────────────────
echo "[6/6] Creating systemd service..."
sudo tee /etc/systemd/system/alertmanager.service > /dev/null << 'EOF'
[Unit]
Description=Prometheus Alertmanager
Documentation=https://prometheus.io/docs/alerting/alertmanager/
Wants=network-online.target
After=network-online.target

[Service]
User=alertmanager
Group=alertmanager
Type=simple
ExecStart=/usr/local/bin/alertmanager \
  --config.file=/etc/alertmanager/alertmanager.yml \
  --storage.path=/var/lib/alertmanager \
  --web.listen-address=0.0.0.0:9093 \
  --web.external-url=http://localhost:9093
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

sudo systemctl daemon-reload
sudo systemctl enable alertmanager

echo ""
echo "=========================================="
echo " Alertmanager Setup Complete!"
echo "=========================================="
echo ""
echo "  Binary  : ${INSTALL_DIR}/alertmanager"
echo "  Config  : ${CONFIG_DIR}/alertmanager.yml  ← fill this in"
echo "  Data    : ${DATA_DIR}"
echo "  Service : /etc/systemd/system/alertmanager.service"
echo ""
echo "Next step: Add config then start the service"
echo "  sudo nano ${CONFIG_DIR}/alertmanager.yml"
echo "  sudo systemctl start alertmanager"
echo "  sudo systemctl status alertmanager"