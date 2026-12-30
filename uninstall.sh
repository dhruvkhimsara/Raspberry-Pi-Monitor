#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/raspberry-pi-monitor"
SERVICE_NAME="raspberry-pi-monitor.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "${EUID}" -ne 0 ]; then
    SUDO="sudo"
    ${SUDO} -v
else
    SUDO=""
fi

echo "Stopping and disabling ${SERVICE_NAME}..."
if systemctl list-unit-files | grep -q "^${SERVICE_NAME}"; then
    ${SUDO} systemctl stop "${SERVICE_NAME}" || true
    ${SUDO} systemctl disable "${SERVICE_NAME}" || true
fi

if [ -f "${SERVICE_PATH}" ]; then
    echo "Removing ${SERVICE_PATH}..."
    ${SUDO} rm -f "${SERVICE_PATH}"
    ${SUDO} systemctl daemon-reload
fi

if [ -d "${APP_DIR}" ]; then
    echo "Removing ${APP_DIR}..."
    ${SUDO} rm -rf "${APP_DIR}"
fi

# Also delete the cloned git repository folder if uninstall.sh was run from it
if [ "${REPO_DIR}" != "${APP_DIR}" ] && [ -f "${REPO_DIR}/monitor.py" ] && [ -f "${REPO_DIR}/install.sh" ]; then
    echo "Removing repository folder ${REPO_DIR}..."
    cd "$(dirname "${REPO_DIR}")"
    rm -rf "${REPO_DIR}"
fi

echo "Raspberry Pi Monitor has been completely uninstalled."
