#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# i18n
source "$SCRIPT_DIR/scripts/i18n.sh"

info()  { echo -e "${GREEN}[+]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[x]${NC} $1"; exit 1; }

# --- Parse args ---
AUTOSTART=true
for arg in "$@"; do
    case "$arg" in
        --no-autostart) AUTOSTART=false ;;
    esac
done

[ "$(id -u)" -ne 0 ] && error "$(msg root_required): sudo ./install.sh"

echo ""
echo "============================================"
echo "  $(msg install_header)"
echo "  RTX 3090 + USB4/Thunderbolt + Ubuntu"
echo "============================================"
echo ""

KERNEL=$(uname -r)
info "Kernel: $KERNEL"

TESTED_KERNEL="6.18.0-061800-generic"
if ! echo "$KERNEL" | grep -q "$TESTED_KERNEL"; then
    warn "$(msg kernel_warn "$TESTED_KERNEL")"
    warn "$(msg kernel_current "$KERNEL")"
    read -p "$(msg continue_prompt)" -n 1 -r
    echo
    [[ ! $REPLY =~ ^[SsYy]$ ]] && exit 1
fi

# --- Step 1: Install nvidia proprietary driver ---
info "$(msg installing_deps)"
apt install -y pciutils bolt nvidia-dkms-590 nvidia-settings 2>&1 | tail -5 || {
    warn "$(msg dkms_warn)"
}

# Verify module built for current kernel
if [ ! -f "/lib/modules/$KERNEL/updates/dkms/nvidia.ko.zst" ]; then
    error "$(msg module_fail "$KERNEL")"
fi
info "$(msg module_ok "$KERNEL")"

# --- Step 2: Modprobe configs ---
info "$(msg installing_modprobe)"

cp "$SCRIPT_DIR/conf/nvidia-blacklist.conf" /etc/modprobe.d/nvidia-blacklist.conf
info "  $(msg blacklist_installed)"

cp "$SCRIPT_DIR/conf/nvidia-egpu.conf" /etc/modprobe.d/nvidia-egpu.conf
info "  $(msg egpu_conf_installed)"

cp "$SCRIPT_DIR/conf/nvidia-prevent-autoload.conf" /etc/modprobe.d/nvidia-prevent-autoload.conf
info "  $(msg prevent_installed)"

if [ ! -f /etc/modprobe.d/nvidia-installer-disable-nouveau.conf ]; then
    cp "$SCRIPT_DIR/conf/nvidia-installer-disable-nouveau.conf" /etc/modprobe.d/
    info "  $(msg nouveau_disabled)"
fi

# --- Step 3: Kernel boot parameters ---
info "$(msg configuring_kernel)"

EGPU_PARAMS="thunderbolt.clx=0 thunderbolt.host_reset=0 iommu=pt pci=realloc"
GRUB_FILE="/etc/default/grub"

if [ -f "$GRUB_FILE" ]; then
    CURRENT=$(grep "^GRUB_CMDLINE_LINUX_DEFAULT=" "$GRUB_FILE" | sed 's/.*="\(.*\)"/\1/')
    CHANGED=false
    for param in $EGPU_PARAMS; do
        if ! echo "$CURRENT" | grep -q "$param"; then
            CURRENT="$CURRENT $param"
            CHANGED=true
        fi
    done
    if [ "$CHANGED" = true ]; then
        sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT\"|" "$GRUB_FILE"
        update-grub 2>&1 | tail -2
        info "  $(msg kernel_params_added "$EGPU_PARAMS")"
        warn "  $(msg reboot_required)"
    else
        info "  $(msg kernel_params_present)"
    fi
else
    warn "  $(msg grub_not_found)"
    warn "  $EGPU_PARAMS"
fi

# --- Step 4: Disable conflicting services ---
if systemctl is-enabled egpu-fix.service &>/dev/null; then
    systemctl disable egpu-fix.service
    info "  $(msg service_conflict)"
fi

# --- Step 5: Install scripts ---
info "$(msg installing_scripts)"

# Install i18n shared file
mkdir -p /usr/local/share/egpu-installer
install -m 644 "$SCRIPT_DIR/scripts/i18n.sh" /usr/local/share/egpu-installer/i18n.sh
info "  $(msg installed_at "i18n.sh" "/usr/local/share/egpu-installer/")"

install -m 755 "$SCRIPT_DIR/scripts/egpu-init.sh" /usr/local/bin/egpu-init
info "  $(msg installed_at "egpu-init" "/usr/local/bin/")"

install -m 755 "$SCRIPT_DIR/scripts/egpu-init-auto.sh" /usr/local/bin/egpu-init-auto
info "  $(msg installed_at "egpu-init-auto" "/usr/local/bin/")"

install -m 755 "$SCRIPT_DIR/scripts/nvidia-mode.sh" /usr/local/bin/nvidia-mode
info "  $(msg installed_at "nvidia-mode" "/usr/local/bin/")"

install -m 755 "$SCRIPT_DIR/scripts/gpu-stress-test.py" /usr/local/bin/gpu-stress-test
info "  $(msg installed_at "gpu-stress-test" "/usr/local/bin/")"

# --- Step 6: Systemd service ---
if [ "$AUTOSTART" = true ]; then
    info "$(msg systemd_installing)"
    cp "$SCRIPT_DIR/conf/egpu-init.service" /etc/systemd/system/egpu-init.service
    systemctl daemon-reload
    systemctl enable egpu-init.service
    info "  $(msg systemd_enabled)"
else
    info "$(msg systemd_skipped)"
fi

# --- Step 7: Update initramfs ---
info "$(msg updating_initramfs)"
update-initramfs -u -k "$KERNEL" 2>&1 | tail -2

# --- Done ---
echo ""
echo "============================================"
info "$(msg install_complete)"
echo "============================================"
echo ""
msg usage_header
echo ""
echo "  $(msg usage_connect)"
echo "  $(msg usage_wait)"
echo "  $(msg usage_run)"
echo ""
echo "     sudo egpu-init"
echo ""
echo "  $(msg usage_stress)"
echo ""
echo "     gpu-stress-test"
echo ""
msg important
echo "  - $(msg never_modprobe)"
echo "  - $(msg if_fail)"
echo "  - $(msg legacy_mode)"
echo ""
