# egpu-installer

Installer and runtime tools for using NVIDIA eGPUs over USB4/Thunderbolt on Linux.

Built and tested with a **Razer Core X V2** (NVIDIA GeForce RTX 3090) connected
via USB4 to an **ASUS ROG Flow Z13 Strix Halo** (GZ302EA, 128 GB RAM, AMD
Ryzen 9, Barlow Ridge USB4 controller), running **Ubuntu 24.04** with kernel
**6.18.0**.

Should work with other NVIDIA GPUs in Thunderbolt/USB4 enclosures that suffer
from GSP firmware initialization failures (WPR2 stuck).

## The Problem

When an NVIDIA GPU is connected through a USB4/Thunderbolt tunnel, the
proprietary driver's GSP-RM firmware often fails to initialize. The GPU System
Processor (GSP) leaves its Write Protected Region 2 (WPR2) in a stuck state,
producing errors like:

```
NVRM: GPU0 _kgspBootGspRm: unexpected WPR2 already up, cannot proceed with booting GSP
NVRM: GPU0 _kgspBootGspRm: (the GPU is likely in a bad state and may need to be reset)
```

Additionally, udev rules bundled with the NVIDIA driver package
(`71-nvidia.rules`) auto-load the kernel module as soon as the GPU appears on
the PCI bus. Over USB4, the GPU often shows up before its PCI BARs are properly
allocated, leading to:

```
NVRM: BAR0 is 0M @ 0x0 (PCI:0000:63:00.0)
```

Once either failure occurs, the GPU is irrecoverable without a full power cycle
of the eGPU enclosure.

## The Solution

This installer applies a combination of fixes:

| Fix | Why |
|-----|-----|
| `NVreg_EnableGpuFirmware=0` | Disables GSP-RM, using legacy CPU-based RM instead. Eliminates WPR2 failures entirely. |
| `install nvidia /bin/false` | Blocks udev from auto-loading the driver before PCI resources are ready. |
| `blacklist nvidia*` | Prevents module alias-based autoloading. |
| PCI remove + rescan cycle | Forces proper BAR allocation before driver load. |
| `thunderbolt.clx=0` | Disables Thunderbolt CL power states that can drop the USB4 link. |
| `thunderbolt.host_reset=0` | Prevents Thunderbolt host reset on resume that kills the tunnel. |
| `iommu=pt` | IOMMU passthrough mode required for GPU access through USB4 tunnel. |
| `pci=realloc` | Allows kernel to reallocate PCI resources for hot-plugged TB devices. |

## Requirements

- Ubuntu 22.04+ (tested on 24.04)
- Kernel 6.x with USB4/Thunderbolt support
- NVIDIA GPU in a Thunderbolt/USB4 eGPU enclosure
- `bolt` daemon for Thunderbolt device authorization
- NVIDIA driver 590 (installed automatically)

## Installation

```bash
git clone https://github.com/hvico/Razer-Core-v2-Linux-Fix.git
cd Razer-Core-v2-Linux-Fix
sudo ./install.sh
```

The installer will:

1. Install the NVIDIA 590 proprietary driver via DKMS
2. Configure modprobe to block auto-loading and disable GSP firmware
3. Add required kernel boot parameters to GRUB
4. Install CLI tools to `/usr/local/bin/`
5. Enable a systemd service for auto-initialization at boot
6. Update initramfs

### Options

```bash
sudo ./install.sh                # Full install with auto-start at boot (default)
sudo ./install.sh --no-autostart # Install without systemd auto-start service
```

## Usage

### Automatic (default)

If the eGPU is connected at boot, the systemd service (`egpu-init.service`)
will wait for the GPU to appear on the PCI bus and initialize it automatically.

### Manual

```bash
# 1. Connect the eGPU enclosure via USB4/Thunderbolt
# 2. Verify Thunderbolt authorization
boltctl list

# 3. Initialize the GPU
sudo egpu-init

# 4. Verify
nvidia-smi
```

### Stress Test

A PyTorch-based GPU stress test is included. It allocates ~85% of VRAM and runs
sustained FP16 matrix multiplications.

#### Requirements

```bash
pip install torch --index-url https://download.pytorch.org/whl/cu121
```

> See [PyTorch Get Started](https://pytorch.org/get-started/locally/) to pick
> the right CUDA version for your setup.

#### Running

```bash
gpu-stress-test        # 30 seconds (default)
gpu-stress-test 60     # 60 seconds
```

Expected output on an RTX 3090:

```
GPU: NVIDIA GeForce RTX 3090
VRAM total: 25.6 GB

--- Allocating ~21GB VRAM ---
VRAM allocated: 21.5 GB

--- Running compute stress (16384x16384 matmuls, 30s) ---
Done: 257 matmuls in 30.1s (8.5 iter/s)
Peak VRAM used: 23.6 GB
```

### Switching Modes

Use `nvidia-mode` to switch between eGPU mode (manual driver loading, GSP
disabled) and standard mode (auto-load, GSP enabled) for use with other
GPUs or dGPUs that don't need these workarounds:

```bash
nvidia-mode status          # Show current mode

sudo nvidia-mode standard   # Standard NVIDIA: auto-load, GSP enabled
sudo nvidia-mode egpu       # eGPU mode: manual load, GSP disabled
```

A reboot is required after switching modes.

## Troubleshooting

### GPU not found after `egpu-init`

- Check `boltctl list` shows the enclosure as **authorized**
- Verify the enclosure power LED is on
- Try a different USB4/Thunderbolt cable or port
- Power cycle the eGPU enclosure and retry

### `nvidia-smi` fails after driver load

- Check `dmesg | grep NVRM` for error details
- If you see `WPR2 already up`: power cycle the enclosure and run `egpu-init`
  again
- If you see `BAR0 is 0M`: the PCI resources were not allocated; power cycle
  and retry

### GPU falls off the bus

**Never run `modprobe nvidia` directly.** Always use `egpu-init`, which
performs the PCI remove/rescan cycle needed for proper initialization.

### Thunderbolt link not establishing

- Ensure kernel parameters include `thunderbolt.clx=0` and `pci=realloc`
- Try connecting the eGPU **after** the system has fully booted (hot-plug is
  faster than cold-boot enumeration)
- Test with a different USB4-certified cable

## How It Works

```
Boot
 |
 +-- nvidia-prevent-autoload.conf blocks udev from loading nvidia
 +-- bolt authorizes Thunderbolt device
 +-- GPU appears on PCI bus (BARs allocated by kernel)
 |
 +-- egpu-init.service (or manual `sudo egpu-init`)
      |
      +-- Unload any nvidia modules
      +-- Remove nvidia-prevent-autoload.conf (temporarily)
      +-- PCI remove GPU device
      +-- PCI rescan (forces clean BAR allocation)
      +-- modprobe nvidia (with NVreg_EnableGpuFirmware=0)
      +-- Set persistence mode + PowerMizer max performance
      +-- Restore nvidia-prevent-autoload.conf
```

## Installed Files

| Path | Description |
|------|-------------|
| `/usr/local/bin/egpu-init` | Main initialization script |
| `/usr/local/bin/egpu-init-auto` | Boot wrapper (waits for GPU, then calls `egpu-init`) |
| `/usr/local/bin/nvidia-mode` | Switch between eGPU and standard NVIDIA modes |
| `/usr/local/bin/gpu-stress-test` | PyTorch GPU stress test |
| `/usr/local/share/egpu-installer/i18n.sh` | Shared i18n strings (English + Spanish) |
| `/etc/modprobe.d/nvidia-blacklist.conf` | Blacklists nvidia modules from auto-loading |
| `/etc/modprobe.d/nvidia-egpu.conf` | NVIDIA module options (GSP disabled) |
| `/etc/modprobe.d/nvidia-prevent-autoload.conf` | Blocks `modprobe nvidia` via install hook |
| `/etc/systemd/system/egpu-init.service` | Systemd service for auto-init at boot |

## Package Contents

```
egpu-installer/
├── install.sh
├── LICENSE
├── README.md
├── conf/
│   ├── egpu-init.service
│   ├── nvidia-blacklist.conf
│   ├── nvidia-egpu.conf
│   ├── nvidia-installer-disable-nouveau.conf
│   └── nvidia-prevent-autoload.conf
└── scripts/
    ├── egpu-init.sh
    ├── egpu-init-auto.sh
    ├── gpu-stress-test.py
    ├── i18n.sh
    └── nvidia-mode.sh
```

## Internationalization

All user-facing messages support English and Spanish. The language is
auto-detected from the system locale (`$LANG` / `$LC_MESSAGES`). Spanish is
used when the locale starts with `es`, English otherwise.

## Tested Hardware

| Component | Model |
|-----------|-------|
| Tablet/Laptop | ASUS ROG Flow Z13 Strix Halo (GZ302EA), 128 GB RAM |
| CPU | AMD Ryzen 9 HX 395 (Strix Halo) |
| USB4 Controller | Intel Barlow Ridge Hub 80G |
| eGPU Enclosure | Razer Core X V2 |
| GPU | NVIDIA GeForce RTX 3090 (GA102) |
| OS | Ubuntu 24.04 LTS |
| Kernel | 6.18.0-061800-generic |
| NVIDIA Driver | 590.48.01 (proprietary, DKMS) |

## Contributing

Contributions are welcome. If you test this with different hardware (other
enclosures, GPUs, or USB4 controllers), please open an issue or PR with your
results.

## License

Licensed under the [Apache License 2.0](LICENSE).
