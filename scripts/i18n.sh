#!/bin/bash
# i18n helper — detects system language and provides msg() function
# Source this file from other scripts: source "$(dirname "$0")/i18n.sh"
# Or if installed: source /usr/local/share/egpu-installer/i18n.sh

# Detect language: es (Spanish) or en (English, default)
_detect_lang() {
    local l="${LANGUAGE:-${LC_MESSAGES:-${LANG:-en}}}"
    case "$l" in
        es*) echo "es" ;;
        *)   echo "en" ;;
    esac
}

EGPU_LANG=$(_detect_lang)

# msg KEY — prints the localized message for KEY
msg() {
    local key="$1"
    shift
    local var="MSG_${EGPU_LANG}_${key}"
    local text="${!var}"
    [ -z "$text" ] && text="${!var//$EGPU_LANG/en}"  # fallback to en
    # Replace %s placeholders with positional args
    if [ $# -gt 0 ]; then
        printf "$text" "$@"
    else
        echo "$text"
    fi
}

# === egpu-init messages ===
MSG_en_root_required="ERROR: must run as root"
MSG_es_root_required="ERROR: ejecutar como root"

MSG_en_found_gpu="Found GPU at %s"
MSG_es_found_gpu="GPU encontrada en %s"

MSG_en_removing_gpu="Removing GPU %s..."
MSG_es_removing_gpu="Removiendo GPU %s..."

MSG_en_no_gpu_scanning="No NVIDIA GPU found, scanning PCI bus..."
MSG_es_no_gpu_scanning="No se encontro GPU NVIDIA, escaneando bus PCI..."

MSG_en_rescanning="Rescanning PCI bus..."
MSG_es_rescanning="Re-escaneando bus PCI..."

MSG_en_gpu_not_found="ERROR: GPU not found after rescan."
MSG_es_gpu_not_found="ERROR: GPU no encontrada despues del rescan."

MSG_en_gpu_not_found_check="Check:"
MSG_es_gpu_not_found_check="Verificar:"

MSG_en_gpu_detected="GPU detected at %s, loading nvidia driver..."
MSG_es_gpu_detected="GPU detectada en %s, cargando driver nvidia..."

MSG_en_driver_ok="Driver loaded OK."
MSG_es_driver_ok="Driver cargado OK."

MSG_en_powermizer_set="PowerMizer set to Prefer Maximum Performance."
MSG_es_powermizer_set="PowerMizer configurado en Maxima Performance."

MSG_en_power_limit="Power limit set to max: %sW"
MSG_es_power_limit="Limite de potencia al maximo: %sW"

MSG_en_gpu_ready="GPU ready."
MSG_es_gpu_ready="GPU lista."

MSG_en_driver_failed="ERROR: nvidia driver loaded but nvidia-smi failed."
MSG_es_driver_failed="ERROR: driver nvidia cargado pero nvidia-smi fallo."

MSG_en_try_power_cycle="Try: power cycle the eGPU enclosure and run egpu-init again."
MSG_es_try_power_cycle="Intentar: apagar/prender el eGPU y ejecutar egpu-init de nuevo."

# === egpu-init-auto messages ===
MSG_en_waiting_gpu="Waiting for NVIDIA GPU on PCI bus (up to %ss)..."
MSG_es_waiting_gpu="Esperando GPU NVIDIA en bus PCI (hasta %ss)..."

MSG_en_gpu_found_after="GPU found after %ss"
MSG_es_gpu_found_after="GPU encontrada despues de %ss"

MSG_en_no_egpu_timeout="No eGPU detected after %ss — skipping (not connected?)"
MSG_es_no_egpu_timeout="No se detecto eGPU despues de %ss — omitiendo (no conectada?)"

# === nvidia-mode messages ===
MSG_en_mode_header="=== NVIDIA Mode ==="
MSG_es_mode_header="=== Modo NVIDIA ==="

MSG_en_mode_egpu="Mode:       eGPU (manual load via egpu-init)"
MSG_es_mode_egpu="Modo:       eGPU (carga manual via egpu-init)"

MSG_en_mode_standard="Mode:       standard (auto-load)"
MSG_es_mode_standard="Modo:       estandar (carga automatica)"

MSG_en_prevent_autoload="Prevent autoload"
MSG_es_prevent_autoload="Prevenir autocarga"

MSG_en_gsp_firmware="GSP firmware"
MSG_es_gsp_firmware="Firmware GSP"

MSG_en_autostart_svc="Autostart service"
MSG_es_autostart_svc="Servicio autostart"

MSG_en_driver_loaded="Driver:     loaded"
MSG_es_driver_loaded="Driver:     cargado"

MSG_en_driver_not_loaded="Driver:     not loaded"
MSG_es_driver_not_loaded="Driver:     no cargado"

MSG_en_switching_standard="Switching to STANDARD nvidia mode..."
MSG_es_switching_standard="Cambiando a modo ESTANDAR nvidia..."

MSG_en_switching_egpu="Switching to eGPU mode (Razer Core V2)..."
MSG_es_switching_egpu="Cambiando a modo eGPU (Razer Core V2)..."

MSG_en_updating_initramfs="Updating initramfs..."
MSG_es_updating_initramfs="Actualizando initramfs..."

MSG_en_done_standard="Done. Standard NVIDIA mode active."
MSG_es_done_standard="Listo. Modo NVIDIA estandar activo."

MSG_en_standard_autoload="The driver will auto-load on next boot."
MSG_es_standard_autoload="El driver se cargara automaticamente en el proximo boot."

MSG_en_reboot_required="Reboot required for changes to take effect."
MSG_es_reboot_required="Se requiere reboot para que los cambios tomen efecto."

MSG_en_done_egpu="Done. eGPU mode active."
MSG_es_done_egpu="Listo. Modo eGPU activo."

MSG_en_egpu_usage="Use 'sudo egpu-init' to load the driver, or reboot for auto-init."
MSG_es_egpu_usage="Usar 'sudo egpu-init' para cargar el driver, o reboot para auto-init."

MSG_en_mode_usage_header="Usage: nvidia-mode {standard|egpu|status}"
MSG_es_mode_usage_header="Uso: nvidia-mode {standard|egpu|status}"

MSG_en_mode_usage_standard="  standard  -- auto-load driver, GSP enabled (normal eGPUs/dGPUs)"
MSG_es_mode_usage_standard="  standard  -- carga automatica, GSP habilitado (eGPUs/dGPUs normales)"

MSG_en_mode_usage_egpu="  egpu      -- manual load via egpu-init, GSP disabled (Razer Core V2)"
MSG_es_mode_usage_egpu="  egpu      -- carga manual via egpu-init, GSP deshabilitado (Razer Core V2)"

MSG_en_mode_usage_status="  status    -- show current mode"
MSG_es_mode_usage_status="  status    -- mostrar modo actual"

# === install.sh messages ===
MSG_en_install_header="eGPU Installer"
MSG_es_install_header="Instalador eGPU"

MSG_en_kernel_warn="This installer was tested with kernel %s"
MSG_es_kernel_warn="Este instalador fue probado con kernel %s"

MSG_en_kernel_current="Current kernel: %s"
MSG_es_kernel_current="Kernel actual: %s"

MSG_en_continue_prompt="Continue anyway? [y/N] "
MSG_es_continue_prompt="Continuar de todas formas? [s/N] "

MSG_en_installing_deps="Installing dependencies and NVIDIA 590 driver..."
MSG_es_installing_deps="Instalando dependencias y driver NVIDIA 590..."

MSG_en_dkms_warn="DKMS reported error (may be from additional kernels, verifying...)"
MSG_es_dkms_warn="DKMS reporto error (puede ser por kernels adicionales, verificando...)"

MSG_en_module_fail="NVIDIA module was NOT compiled for %s. Check DKMS."
MSG_es_module_fail="El modulo nvidia NO se compilo para %s. Revisar DKMS."

MSG_en_module_ok="NVIDIA module compiled OK for %s"
MSG_es_module_ok="Modulo nvidia compilado OK para %s"

MSG_en_installing_modprobe="Installing modprobe configuration..."
MSG_es_installing_modprobe="Instalando configuracion modprobe..."

MSG_en_blacklist_installed="nvidia-blacklist.conf installed"
MSG_es_blacklist_installed="nvidia-blacklist.conf instalado"

MSG_en_egpu_conf_installed="nvidia-egpu.conf installed (GSP firmware DISABLED)"
MSG_es_egpu_conf_installed="nvidia-egpu.conf instalado (GSP firmware DESHABILITADO)"

MSG_en_prevent_installed="nvidia-prevent-autoload.conf installed (blocks udev autoload)"
MSG_es_prevent_installed="nvidia-prevent-autoload.conf instalado (bloquea carga automatica por udev)"

MSG_en_nouveau_disabled="nouveau disabled"
MSG_es_nouveau_disabled="nouveau deshabilitado"

MSG_en_configuring_kernel="Configuring kernel parameters..."
MSG_es_configuring_kernel="Configurando parametros de kernel..."

MSG_en_kernel_params_added="Kernel parameters added: %s"
MSG_es_kernel_params_added="Parametros de kernel agregados: %s"

MSG_en_kernel_params_present="Kernel parameters already present"
MSG_es_kernel_params_present="Parametros de kernel ya presentes"

MSG_en_grub_not_found="/etc/default/grub not found — add manually:"
MSG_es_grub_not_found="/etc/default/grub no encontrado — agregar manualmente:"

MSG_en_service_conflict="egpu-fix.service disabled (conflicts with egpu-init)"
MSG_es_service_conflict="egpu-fix.service deshabilitado (conflicta con egpu-init)"

MSG_en_installing_scripts="Installing scripts..."
MSG_es_installing_scripts="Instalando scripts..."

MSG_en_installed_at="%s installed at %s"
MSG_es_installed_at="%s instalado en %s"

MSG_en_systemd_installing="Installing systemd service..."
MSG_es_systemd_installing="Instalando servicio systemd..."

MSG_en_systemd_enabled="egpu-init.service enabled (auto-init on boot if eGPU connected)"
MSG_es_systemd_enabled="egpu-init.service habilitado (auto-init al boot si eGPU conectada)"

MSG_en_systemd_skipped="Autostart service NOT installed (remove --no-autostart to enable)"
MSG_es_systemd_skipped="Servicio autostart NO instalado (quitar --no-autostart para habilitarlo)"

MSG_en_install_complete="Installation completed."
MSG_es_install_complete="Instalacion completada."

MSG_en_usage_header="Usage:"
MSG_es_usage_header="Uso:"

MSG_en_usage_connect="1. Connect the eGPU enclosure via USB4"
MSG_es_usage_connect="1. Conectar el eGPU por USB4"

MSG_en_usage_wait="2. Wait for boltctl to authorize (~3s)"
MSG_es_usage_wait="2. Esperar a que boltctl autorice (~3s)"

MSG_en_usage_run="3. Run:"
MSG_es_usage_run="3. Ejecutar:"

MSG_en_usage_stress="4. (Optional) Stress test:"
MSG_es_usage_stress="4. (Opcional) Test de estres:"

MSG_en_important="IMPORTANT:"
MSG_es_important="IMPORTANTE:"

MSG_en_never_modprobe="NEVER run 'modprobe nvidia' directly"
MSG_es_never_modprobe="NUNCA ejecutar 'modprobe nvidia' directamente"

MSG_en_if_fail="If GPU fails, power cycle the eGPU and re-run egpu-init"
MSG_es_if_fail="Si la GPU falla, apagar/prender el eGPU y re-ejecutar egpu-init"

MSG_en_legacy_mode="Driver uses legacy mode (no GSP firmware) to avoid WPR2 stuck"
MSG_es_legacy_mode="El driver usa modo legacy (sin GSP firmware) para evitar WPR2 stuck"
