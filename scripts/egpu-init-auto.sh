#!/bin/bash
# egpu-init-auto: Waits for eGPU to appear on PCI bus, then initializes it.
# Called by egpu-init.service at boot. Skips silently if no eGPU is connected.

# i18n
I18N="/usr/local/share/egpu-installer/i18n.sh"
[ -f "$I18N" ] && source "$I18N" || source "$(dirname "$0")/i18n.sh"

LOG_TAG="egpu-init-auto"
log() { echo "$1"; logger -t "$LOG_TAG" "$1"; }

TIMEOUT=90
ELAPSED=0

log "$(msg waiting_gpu "$TIMEOUT")"

while [ $ELAPSED -lt $TIMEOUT ]; do
    if lspci | grep -i "NVIDIA" | grep -qiE "VGA|3D"; then
        log "$(msg gpu_found_after "$ELAPSED")"
        break
    fi
    sleep 3
    ELAPSED=$((ELAPSED + 3))
done

if ! lspci | grep -i "NVIDIA" | grep -qiE "VGA|3D"; then
    log "$(msg no_egpu_timeout "$TIMEOUT")"
    exit 0
fi

# Run egpu-init
exec /usr/local/bin/egpu-init
