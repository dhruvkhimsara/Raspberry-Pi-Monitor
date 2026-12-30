#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/raspberry-pi-monitor"
SERVICE_NAME="raspberry-pi-monitor.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Stopping and disabling ${SERVICE_NAME}..."
if systemctl list-unit-files | grep -q "^${SERVICE_NAME}"; then
    sudo systemctl stop "${SERVICE_NAME}" || true
    sudo systemctl disable "${SERVICE_NAME}" || true
fi

if [ -f "${SERVICE_PATH}" ]; then
    echo "Removing ${SERVICE_PATH}..."
    sudo rm -f "${SERVICE_PATH}"
    sudo systemctl daemon-reload
fi

if [ -d "${APP_DIR}" ]; then
    echo "Removing ${APP_DIR}..."
    sudo rm -rf "${APP_DIR}"
fi

# Also delete the cloned git repository folder if uninstall.sh was run from it
if [ "${REPO_DIR}" != "${APP_DIR}" ] && [ -f "${REPO_DIR}/monitor.py" ] && [ -f "${REPO_DIR}/install.sh" ]; then
    echo "Removing repository folder ${REPO_DIR}..."
    cd "$(dirname "${REPO_DIR}")"
    rm -rf "${REPO_DIR}"
fi

echo "Raspberry Pi Monitor has been completely uninstalled."
