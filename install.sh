#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/raspberry-pi-monitor"
SERVICE_NAME="raspberry-pi-monitor.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ensure root/sudo privileges upfront so installation never stalls partway
if [ "${EUID}" -ne 0 ]; then
    if ! command -v sudo >/dev/null 2>&1; then
        echo "Error: Please run this script as root or install sudo."
        exit 1
    fi
    sudo -v
    SUDO="sudo"
else
    SUDO=""
fi

echo "Installing dependencies..."
${SUDO} apt-get update
${SUDO} apt-get install -y python3 python3-flask python3-psutil wireless-tools

echo "Installing files to ${APP_DIR}..."
${SUDO} mkdir -p "${APP_DIR}"
${SUDO} cp "${SCRIPT_DIR}/monitor.py" "${APP_DIR}/monitor.py"
${SUDO} cp "${SCRIPT_DIR}/dashboard.html" "${APP_DIR}/dashboard.html"
${SUDO} cp "${SCRIPT_DIR}/uninstall.sh" "${APP_DIR}/uninstall.sh"
${SUDO} chmod 755 "${APP_DIR}"
${SUDO} chmod 644 "${APP_DIR}/monitor.py" "${APP_DIR}/dashboard.html"
${SUDO} chmod 755 "${APP_DIR}/uninstall.sh"

echo "Creating systemd service..."
${SUDO} tee "${SERVICE_PATH}" > /dev/null <<EOF
[Unit]
Description=Raspberry Pi Monitor Flask Dashboard
After=network.target
Wants=network.target

[Service]
Type=simple
User=root
WorkingDirectory=${APP_DIR}
Environment=PYTHONUNBUFFERED=1
ExecStart=/usr/bin/python3 ${APP_DIR}/monitor.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

${SUDO} chmod 644 "${SERVICE_PATH}"

echo "Enabling auto-start on boot and starting service..."
${SUDO} systemctl daemon-reload
${SUDO} systemctl enable "${SERVICE_NAME}"
${SUDO} systemctl restart "${SERVICE_NAME}"

# Verify it is active and enabled on boot
${SUDO} systemctl is-enabled --quiet "${SERVICE_NAME}"
${SUDO} systemctl is-active --quiet "${SERVICE_NAME}"

IP_ADDR="$(hostname -I | awk '{print $1}')"
echo ""
echo "Installation complete! Auto-start on boot is enabled."
echo "Dashboard available at: http://${IP_ADDR}:5000"
