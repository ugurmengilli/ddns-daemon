#!/usr/bin/env bash
# ==============================================================================
# Dynu Smart DDNS Daemon - Uninstaller
# Stops and removes the systemd units.
# Usage: sudo ./uninstall.sh
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: This uninstaller must be run with sudo or as root." >&2
    echo "Usage: sudo ./uninstall.sh" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Uninstalling Dynu Smart DDNS Service ==="

echo "[1/3] Disabling and stopping systemd units..."
systemctl disable --now ddns-update.timer 2>/dev/null || true
systemctl stop ddns-update.service 2>/dev/null || true

echo "[2/3] Removing systemd unit files..."
rm -f /etc/systemd/system/ddns-update.service
rm -f /etc/systemd/system/ddns-update.timer

echo "[3/3] Reloading systemd..."
systemctl daemon-reload

echo ""
echo "=== Uninstallation Complete ==="
echo "The systemd service and timer have been completely removed from the system."
echo "Your project directory '${SCRIPT_DIR}' remains untouched."
echo "To completely erase all credentials, cache, and logs, run:"
echo "  rm -rf ${SCRIPT_DIR}"
