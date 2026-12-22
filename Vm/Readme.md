# IDX & QEMU Multi-VM Control Center — SPARK TECH | SKA

All-in-one responsive Neon Cyber CLI manager for creating and running QEMU/KVM and pure software (No-KVM TCG) virtual machines across **14 Linux & Proxmox VE editions**. Combines Google IDX workspace setup (`.idx/dev.nix`), interactive KVM/No-KVM consoles, background daemon mode, password-protected **noVNC** web access, shared ISO caching, CPU model spoofing, SMBIOS branding, disk resizing, cloning, and systemd autostart in a single self-contained script.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-QEMU%20%7C%20KVM%20%7C%20IDX-00A8E8?style=flat-square)
![Modes](https://img.shields.io/badge/Modes-KVM%20%7C%20TCG%20%7C%20noVNC-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Vm/install.sh)
~~~

---

## Folder Structure

~~~text
Vm/
├── install.sh    # Unified IDX & QEMU Multi-VM Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Create New VM** | Deploy from 14 cloud images or Proxmox VE 8 ISO with shared ISO cache, CPU model selection, SMBIOS branding, SSH/extra port forwards, and optional noVNC auth |
| **2** | **Start VM (KVM / No-KVM / Daemon)** | Launch in Background Daemon + noVNC (`VM3`), Interactive KVM Console (`VM1`), Interactive No-KVM TCG (`VM2`), or Background TCG mode |
| **3** | **Stop VM** | Cleanly terminates the VM QEMU process and linked noVNC proxy/service |
| **4** | **VM Info, Console & Performance** | Displays SSH/noVNC URLs, live CPU/RAM/RSS usage, direct SSH connect, live serial logs, and QEMU monitor access |
| **5** | **Edit, Resize & Clone VM** | Modify RAM, CPU cores/model, ports, credentials (rebuilds cloud-init), VNC auth, resize `.img`/`.qcow2` disks, or clone VMs |
| **6** | **Fix VM Issues & Detach ISO** | Clear stale locks/PIDs, rebuild cloud-init seed ISO, force-kill stuck QEMU processes, or toggle ISO boot/detach for Proxmox VMs |
| **7** | **Autostart, noVNC & ISO Cache** | Toggle systemd boot services (`vm-<name>.service`), install/verify `noVNC` + `websockify`, and view or clear cached OS images |
| **8** | **IDX Tool Setup (`.idx/dev.nix`)** | Generates a ready-to-use Google IDX Nix environment with `qemu_kvm`, `qemu`, `cloud-utils`, `cdrkit`, `openssh`, `openssl`, and `lsof` |
| **9** | **Delete VM** | Permanently removes VM disks, seed ISO, logs, web portal files, and systemd services |
| **0** | **Exit Control Center** | Exits cleanly while background VMs and noVNC sessions keep running |

---

## Supported Operating Systems

| Family | Editions Included |
| :--- | :--- |
| **Ubuntu LTS** | `24.04`, `22.04`, `20.04`, `18.04` |
| **Debian** | `13 (Trixie)`, `12 (Bookworm)`, `11 (Bullseye)`, `10 (Buster)` |
| **RHEL / Fedora** | `Fedora 40`, `Fedora 39`, `CentOS Stream 9`, `AlmaLinux 9`, `Rocky Linux 9` |
| **Hypervisor ISO** | `Proxmox VE 8` (CD-ROM Installer + Detachable ISO Boot) |

---

## Key Features

- **3 Launch Engines in One Script:** Auto-detects `/dev/kvm` and lets you run VMs with hardware KVM acceleration, pure QEMU software emulation (No-KVM TCG), or background daemon + noVNC
- **Shared ISO & Cloud Image Cache:** Stores downloaded images in `~/vms/.iso_cache` so repeat VM deployments finish in seconds
- **Password-Protected noVNC Web Portal:** Built-in dark-mode login gate with `websockify` and session authentication
- **CPU Spoofing & SMBIOS Branding:** Choose from AMD Ryzen, Threadripper, EPYC, Intel Core, Xeon, Host Passthrough, or custom QEMU `-cpu` strings
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, Google IDX, and PC terminals

---

## Requirements

- Linux VPS or Google IDX workspace (`Ubuntu` / `Debian` / `Fedora` / `Arch` / `Nix`)
- `qemu-system-x86_64`, `qemu-img`, `cloud-localds`, `wget`, `openssl` (auto-installable via APT/DNF/Pacman or Option **8** on IDX)
- Optional: `/dev/kvm` for hardware acceleration; `python3`/`pip3` or `websockify` for noVNC web console

---

## Credits

- **IDX & QEMU Multi-VM Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
