#!/usr/bin/env bash
# Dynu DDNS IP updater with Smart Skip & local logging
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="${SCRIPT_DIR}/.last_ip"
LOG_FILE="${SCRIPT_DIR}/ddns.log"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "${LOG_FILE}"
}

if [[ ! -f "${SCRIPT_DIR}/.env" ]]; then
    log "ERROR: ${SCRIPT_DIR}/.env not found"
    exit 1
fi
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/.env"

# Extract current IPv4 from target interface (wait up to 30s if DHCP is still initializing at boot)
CURRENT_IP=""
for _ in {1..6}; do
    CURRENT_IP=$(ip -4 addr show "${NETWORK_INTERFACE}" 2>/dev/null \
        | grep -oP '(?<=inet\s)\d+(\.\d+){3}' \
        | head -1 || true)
    if [[ -n "${CURRENT_IP}" ]]; then
        break
    fi
    sleep 5
done

if [[ -z "${CURRENT_IP}" ]]; then
    log "WARNING: No IPv4 address found on ${NETWORK_INTERFACE} after 30s"
    exit 1
fi

# Smart Skip: only update Dynu if IP or Domain ID changed
CURRENT_STATE="${CURRENT_IP}@${DYNU_DOMAIN_ID}"
if [[ -f "${STATE_FILE}" ]]; then
    LAST_STATE=$(cat "${STATE_FILE}" 2>/dev/null || true)
    if [[ "${CURRENT_STATE}" == "${LAST_STATE}" ]]; then
        # IP and Domain ID unchanged — skip API call entirely
        exit 0
    fi
fi

# IP/Domain changed or first run -> update Dynu
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST \
    "https://api.dynu.com/v2/dns/${DYNU_DOMAIN_ID}" \
    -H "accept: application/json" \
    -H "API-Key: ${DYNU_API_KEY}" \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"${DYNU_HOSTNAME}\",\"ipv4Address\":\"${CURRENT_IP}\",\"ttl\":${DYNU_TTL:-60}}" \
    --connect-timeout 10 \
    --max-time 30)

HTTP_CODE=$(echo "${RESPONSE}" | tail -1)
BODY=$(echo "${RESPONSE}" | head -1)

if [[ "${HTTP_CODE}" == "200" ]]; then
    echo "${CURRENT_STATE}" > "${STATE_FILE}"
    log "OK: IP changed to ${CURRENT_IP} -> updated ${DYNU_HOSTNAME} (TTL=${DYNU_TTL:-60})"
else
    log "FAIL: HTTP ${HTTP_CODE} - ${BODY}"
    exit 1
fi
