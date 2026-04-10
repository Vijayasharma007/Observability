#!/bin/bash
set -e

# ─────────────────────────────────────────
# Prometheus 3.10.0 Installation Script
# ─────────────────────────────────────────

PROMETHEUS_VERSION="3.10.0"
PROMETHEUS_USER="prometheus"
PROMETHEUS_GROUP="prometheus"
INSTALL_DIR="/usr/local/bin"
CONFIG_DIR="/etc/prometheus"
DATA_DIR="/var/lib/prometheus"
ARCHIVE="prometheus-${PROMETHEUS_VERSION}.linux-amd64.tar.gz"
EXTRACT_DIR="prometheus-${PROMETHEUS_VERSION}.linux-amd64"
DOWNLOAD_URL="https://github.com/prometheus/prometheus/releases/download/v${PROMETHEUS_VERSION}/${ARCHIVE}"

echo "=========================================="
echo " Installing Prometheus v${PROMETHEUS_VERSION}"
echo "=========================================="

# ─────────────────────────────────────────
# Step 1: Download Prometheus
# ─────────────────────────────────────────
echo "[1/7] Downloading Prometheus ${PROMETHEUS_VERSION}..."
wget -q --show-progress "${DOWNLOAD_URL}"

# ─────────────────────────────────────────
# Step 2: Extract the Archive
# ─────────────────────────────────────────
echo "[2/7] Extracting archive..."
tar -xzvf "${ARCHIVE}"
cd "${EXTRACT_DIR}"

# ─────────────────────────────────────────
# Step 3: Create Dedicated User & Group
# ─────────────────────────────────────────
echo "[3/7] Creating prometheus user and group..."
if ! getent group "${PROMETHEUS_GROUP}" > /dev/null 2>&1; then
    sudo groupadd --system "${PROMETHEUS_GROUP}"
fi

if ! id "${PROMETHEUS_USER}" > /dev/null 2>&1; then
    sudo useradd -r --no-create-home --shell /bin/false -g "${PROMETHEUS_GROUP}" "${PROMETHEUS_USER}"
fi

# ─────────────────────────────────────────
# Step 4: Set Up Standard Directories
# ─────────────────────────────────────────
echo "[4/7] Setting up directories..."
sudo mkdir -p "${CONFIG_DIR}" "${DATA_DIR}"
sudo chown -R "${PROMETHEUS_USER}:${PROMETHEUS_GROUP}" "${CONFIG_DIR}" "${DATA_DIR}"
sudo chmod 755 "${CONFIG_DIR}" "${DATA_DIR}"

# ─────────────────────────────────────────
# Step 5: Copy Binaries to System Path
# ─────────────────────────────────────────
echo "[5/7] Installing binaries..."
sudo cp prometheus promtool "${INSTALL_DIR}/"
sudo chown "${PROMETHEUS_USER}:${PROMETHEUS_GROUP}" "${INSTALL_DIR}/prometheus" "${INSTALL_DIR}/promtool"
sudo chmod 755 "${INSTALL_DIR}/prometheus" "${INSTALL_DIR}/promtool"
prometheus --version

# ─────────────────────────────────────────
# Step 6: Copy Default Configuration
# ─────────────────────────────────────────
echo "[6/7] Copying configuration files..."
sudo cp prometheus.yml "${CONFIG_DIR}/"
sudo chown "${PROMETHEUS_USER}:${PROMETHEUS_GROUP}" "${CONFIG_DIR}/prometheus.yml"
sudo chmod 644 "${CONFIG_DIR}/prometheus.yml"

# ─────────────────────────────────────────
# Step 7: Create web.yml for Basic Auth
# ─────────────────────────────────────────
echo "       Creating web.yml (basic auth placeholder)..."
sudo tee "${CONFIG_DIR}/web.yml" > /dev/null <<'EOF'
# Basic auth users - add bcrypt hashed passwords here
# Generate hash: python3 -c "import bcrypt; print(bcrypt.hashpw(b'yourpassword', bcrypt.gensalt(rounds=12)).decode())"
basic_auth_users:
  # admin: $2y$12$your_bcrypt_hash_here
EOF
sudo chown "${PROMETHEUS_USER}:${PROMETHEUS_GROUP}" "${CONFIG_DIR}/web.yml"
sudo chmod 640 "${CONFIG_DIR}/web.yml"

# ─────────────────────────────────────────
# Step 8: Create Systemd Service File
# ─────────────────────────────────────────
echo "[7/7] Creating systemd service..."
sudo tee /etc/systemd/system/prometheus.service > /dev/null <<'EOF'
[Unit]
Description=Prometheus Monitoring System
Documentation=https://prometheus.io/docs/introduction/overview/
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus/ \
  --web.listen-address=0.0.0.0:9090 \
  --log.level=info \
  --web.enable-lifecycle \
  --web.enable-remote-write-receiver \
  --web.config.file=/etc/prometheus/web.yml \
  --storage.tsdb.retention.time=15d
Restart=on-failure
RestartSec=10
LimitNOFILE=1048576
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
NoNewPrivileges=yes
ReadWritePaths=/var/lib/prometheus

[Install]
WantedBy=multi-user.target
EOF

# ─────────────────────────────────────────
# Step 9: Enable & Start Prometheus
# ─────────────────────────────────────────
sudo systemctl daemon-reload
sudo systemctl enable prometheus
sudo systemctl start prometheus

# ─────────────────────────────────────────
# Final: Status Check
# ─────────────────────────────────────────
echo ""
echo "=========================================="
echo " Prometheus Installation Complete!"
echo "=========================================="
sudo systemctl status prometheus --no-pager

echo ""
echo "Next steps:"
echo "  1. Add bcrypt password to ${CONFIG_DIR}/web.yml"
echo "  2. Edit scrape configs in ${CONFIG_DIR}/prometheus.yml"
echo "  3. Access Prometheus at http://<your-ip>:9090"




# generation password
# htpasswd -nBC 12 admin
