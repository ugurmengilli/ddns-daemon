#!/usr/bin/env bash
# ==============================================================================
# Dynu Smart DDNS Daemon - Installer
# Sets up a lightweight systemd service and timer for automated DDNS updates.
# Usage: sudo ./install.sh
# ==============================================================================
set -euo pipefail

# Require root
if [[ $EUID -ne 0 ]]; then
    echo "ERROR: This installer must be run with sudo or as root." >&2
    echo "Usage: sudo ./install.sh" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_GROUP="$(id -gn "${TARGET_USER}")"

echo "=== Installing Dynu Smart DDNS Service ==="
echo "Install directory: ${SCRIPT_DIR}"
echo "Service user:      ${TARGET_USER}:${TARGET_GROUP}"

# Check for .env file
if [[ ! -f "${SCRIPT_DIR}/.env" ]]; then
    echo ""
    echo "ERROR: Configuration file '${SCRIPT_DIR}/.env' not found!" >&2
    echo "Please copy the template and configure your credentials first:" >&2
    echo "  cp ${SCRIPT_DIR}/.env.example ${SCRIPT_DIR}/.env" >&2
    echo "  nano ${SCRIPT_DIR}/.env" >&2
    exit 1
fi

# 1. Enforce strict permissions on credentials and executable
echo "[1/4] Securing permissions on local files..."
chmod 600 "${SCRIPT_DIR}/.env"
chmod 700 "${SCRIPT_DIR}/update.sh"
chown "${TARGET_USER}:${TARGET_GROUP}" "${SCRIPT_DIR}/.env" "${SCRIPT_DIR}/update.sh"

# 2. Dynamically generate and install systemd service unit
echo "[2/4] Generating systemd service and timer units..."
cat <<EOF > /etc/systemd/system/ddns-update.service
[Unit]
Description=Dynu Smart DDNS Updater
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=120
StartLimitBurst=4

[Service]
Type=oneshot
User=${TARGET_USER}
Group=${TARGET_GROUP}
WorkingDirectory=${SCRIPT_DIR}
ExecStart=${SCRIPT_DIR}/update.sh
Restart=on-failure
RestartSec=15s

[Install]
WantedBy=multi-user.target
EOF

# Dynamically generate and install systemd timer unit
cat <<EOF > /etc/systemd/system/ddns-update.timer
[Unit]
Description=Run Dynu DDNS update at boot and every 1 hour

[Timer]
OnBootSec=30s
OnUnitActiveSec=1h
AccuracySec=5min

[Install]
WantedBy=timers.target
EOF

# 3. Reload systemd daemon and activate timer
echo "[3/4] Enabling systemd timer..."
systemctl daemon-reload
systemctl enable --now ddns-update.timer

# 4. Trigger one test execution
echo "[4/4] Triggering initial test run..."
systemctl start ddns-update.service

echo ""
echo "=== Installation Successful ==="
systemctl status ddns-update.timer --no-pager
echo ""
echo "Timer is active (runs 30s after boot, and every 1 hour thereafter)."
echo "Log file:    ${SCRIPT_DIR}/ddns.log"
echo "Uninstall:   sudo ${SCRIPT_DIR}/uninstall.sh"
