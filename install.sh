#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/raspberry-pi-monitor"
SERVICE_NAME="raspberry-pi-monitor.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Installing dependencies..."
sudo apt-get update
sudo apt-get install -y python3 python3-flask python3-psutil wireless-tools

echo "Installing files to ${APP_DIR}..."
sudo mkdir -p "${APP_DIR}"
sudo cp "${SCRIPT_DIR}/monitor.py" "${APP_DIR}/monitor.py"
sudo cp "${SCRIPT_DIR}/dashboard.html" "${APP_DIR}/dashboard.html"
sudo cp "${SCRIPT_DIR}/uninstall.sh" "${APP_DIR}/uninstall.sh"
sudo chmod +x "${APP_DIR}/uninstall.sh"

echo "Creating systemd service..."
sudo tee "${SERVICE_PATH}" > /dev/null <<EOF
[Unit]
Description=Raspberry Pi Monitor Flask Dashboard
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
ExecStart=/usr/bin/python3 ${APP_DIR}/monitor.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now "${SERVICE_NAME}"

IP_ADDR="$(hostname -I | awk '{print $1}')"
echo ""
echo "Installation complete!"
echo "Dashboard available at: http://${IP_ADDR}:5000"
