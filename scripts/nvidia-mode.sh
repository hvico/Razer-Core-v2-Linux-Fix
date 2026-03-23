#!/bin/bash
# nvidia-mode: Switch between eGPU mode and standard NVIDIA mode
#
# Usage:
#   sudo nvidia-mode standard   -- auto-load driver, GSP enabled (for normal eGPUs/dGPUs)
#   sudo nvidia-mode egpu       -- manual load via egpu-init, GSP disabled (Razer Core V2)
#   nvidia-mode status          -- show current mode

set -e

# i18n
I18N="/usr/local/share/egpu-installer/i18n.sh"
[ -f "$I18N" ] && source "$I18N" || source "$(dirname "$0")/i18n.sh"

PREVENT_FILE="/etc/modprobe.d/nvidia-prevent-autoload.conf"
BLACKLIST_FILE="/etc/modprobe.d/nvidia-blacklist.conf"
EGPU_CONF="/etc/modprobe.d/nvidia-egpu.conf"
SERVICE="egpu-init.service"

show_status() {
    msg mode_header
    if [ -f "$PREVENT_FILE" ]; then
        msg mode_egpu
    else
        msg mode_standard
    fi
    echo ""
    printf "%-20s %s\n" "$(msg prevent_autoload):" "$([ -f "$PREVENT_FILE" ] && echo "YES" || echo "no")"
    printf "%-20s %s\n" "Blacklist:" "$([ -f "$BLACKLIST_FILE" ] && echo "YES" || echo "no")"
    printf "%-20s %s\n" "$(msg gsp_firmware):" "$(grep -q 'NVreg_EnableGpuFirmware=0' "$EGPU_CONF" 2>/dev/null && echo "DISABLED" || echo "enabled")"
    printf "%-20s %s\n" "$(msg autostart_svc):" "$(systemctl is-enabled "$SERVICE" 2>/dev/null || echo "N/A")"
    echo ""
    if lsmod | grep -q "^nvidia "; then
        msg driver_loaded
        nvidia-smi --query-gpu=name,pstate,power.draw --format=csv,noheader 2>/dev/null || true
    else
        msg driver_not_loaded
    fi
}

to_standard() {
    [ "$(id -u)" -ne 0 ] && { msg root_required; exit 1; }

    msg switching_standard

    # Remove autoload prevention
    rm -f "$PREVENT_FILE"

    # Remove blacklist
    rm -f "$BLACKLIST_FILE"

    # Enable GSP firmware
    if [ -f "$EGPU_CONF" ]; then
        sed -i 's/ NVreg_EnableGpuFirmware=0//' "$EGPU_CONF"
    fi

    # Disable egpu-init service
    systemctl disable "$SERVICE" 2>/dev/null || true

    # Update initramfs
    msg updating_initramfs
    update-initramfs -u -k "$(uname -r)" 2>&1 | tail -1

    echo ""
    msg done_standard
    msg standard_autoload
    msg reboot_required
}

to_egpu() {
    [ "$(id -u)" -ne 0 ] && { msg root_required; exit 1; }

    msg switching_egpu

    # Prevent autoload
    echo "install nvidia /bin/false" > "$PREVENT_FILE"

    # Restore blacklist
    cat > "$BLACKLIST_FILE" << 'EOF'
blacklist nvidia
blacklist nvidia_drm
blacklist nvidia_modeset
blacklist nvidia_uvm
EOF

    # Disable GSP firmware
    if [ -f "$EGPU_CONF" ]; then
        if ! grep -q 'NVreg_EnableGpuFirmware=0' "$EGPU_CONF"; then
            sed -i 's/NVreg_EnableResizableBar=0/NVreg_EnableResizableBar=0 NVreg_EnableGpuFirmware=0/' "$EGPU_CONF"
        fi
    fi

    # Enable egpu-init service
    systemctl enable "$SERVICE" 2>/dev/null || true

    # Update initramfs
    msg updating_initramfs
    update-initramfs -u -k "$(uname -r)" 2>&1 | tail -1

    echo ""
    msg done_egpu
    msg egpu_usage
    msg reboot_required
}

case "${1:-}" in
    standard) to_standard ;;
    egpu)     to_egpu ;;
    status)   show_status ;;
    *)
        msg mode_usage_header
        echo ""
        msg mode_usage_standard
        msg mode_usage_egpu
        msg mode_usage_status
        exit 1
        ;;
esac
