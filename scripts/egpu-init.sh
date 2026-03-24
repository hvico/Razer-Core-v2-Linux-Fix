#!/bin/bash
# egpu-init: Initialize eGPU over USB4/Thunderbolt
# Auto-detects NVIDIA GPU PCI address and upstream bridge
#
# Usage: sudo egpu-init

set -e

# i18n
I18N="/usr/local/share/egpu-installer/i18n.sh"
[ -f "$I18N" ] && source "$I18N" || source "$(dirname "$0")/i18n.sh"

[ "$(id -u)" -ne 0 ] && { msg root_required; exit 1; }

# --- Auto-detect NVIDIA GPU on PCI bus ---
find_gpu() {
    lspci -D | grep -i "NVIDIA" | grep -iE "VGA|3D" | awk '{print $1}' | head -1
}

# Ensure nvidia modules are not loaded
modprobe -r nvidia_uvm nvidia_drm nvidia_modeset nvidia 2>/dev/null || true
# NOTE: nvidia_drm and nvidia_modeset are hard-blocked in modprobe.d
# Only nvidia + nvidia_uvm are loaded (compute-only, no display)

# Temporarily allow nvidia to load (blocked by install hook to prevent udev autoload)
PREVENT_FILE="/etc/modprobe.d/nvidia-prevent-autoload.conf"
if [ -f "$PREVENT_FILE" ]; then
    rm "$PREVENT_FILE"
    RESTORE_PREVENT=true
else
    RESTORE_PREVENT=false
fi

# Step 1: Find and remove GPU
GPU_PCI=$(find_gpu)

if [ -n "$GPU_PCI" ]; then
    msg found_gpu "$GPU_PCI"
    msg removing_gpu "$GPU_PCI"
    echo 1 > /sys/bus/pci/devices/$GPU_PCI/remove
    sleep 1
else
    msg no_gpu_scanning
fi

# Step 2: Rescan PCI bus
msg rescanning
echo 1 > /sys/bus/pci/rescan
sleep 3

# Step 3: Re-detect GPU after rescan
GPU_PCI=$(find_gpu)

if [ -z "$GPU_PCI" ]; then
    msg gpu_not_found
    echo ""
    msg gpu_not_found_check
    echo "  - boltctl list  (authorized)"
    echo "  - eGPU power LED on"
    echo "  - USB4/TB cable connected"
    [ "$RESTORE_PREVENT" = true ] && echo "install nvidia /bin/false" > "$PREVENT_FILE"
    exit 1
fi

msg gpu_detected "$GPU_PCI"
modprobe nvidia
sleep 2

if nvidia-smi &>/dev/null; then
    msg driver_ok

    # Persistence mode
    nvidia-smi -pm 1

    # PowerMizer: max performance
    if [ -n "$DISPLAY" ] || [ -n "$WAYLAND_DISPLAY" ]; then
        nvidia-settings -a "[gpu:0]/GpuPowerMizerMode=1" 2>/dev/null && \
            msg powermizer_set
    else
        MAX_PL=$(nvidia-smi -q -d POWER | grep "Max Power Limit" | awk '{print $5}')
        if [ -n "$MAX_PL" ]; then
            nvidia-smi -pl "$MAX_PL"
            msg power_limit "$MAX_PL"
        fi
    fi

    nvidia-smi
    echo ""
    msg gpu_ready
else
    msg driver_failed
    dmesg | grep -i "NVRM" | tail -5
    echo ""
    msg try_power_cycle
    [ "$RESTORE_PREVENT" = true ] && echo "install nvidia /bin/false" > "$PREVENT_FILE"
    exit 1
fi

# Restore autoload prevention so udev doesn't reload nvidia on hot events
[ "$RESTORE_PREVENT" = true ] && echo "install nvidia /bin/false" > "$PREVENT_FILE"
