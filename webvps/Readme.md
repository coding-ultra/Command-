# WebVPS Control Hub — SPARK TECH | SKA

All-in-one responsive Neon Cyber CLI launcher for managing server panels, virtualization stacks, and Cloud OS environments, organized into a clean **Main Menu** and dedicated **OS & Cloud OS Sub-Menu** with real-time status indicators.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--Hub-00A8E8?style=flat-square)
![Modules](https://img.shields.io/badge/Modules-8%20Tools-2ECC71?style=flat-square)

---

## Command

### Ubuntu / Debian / Fedora
~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/run.sh)
~~~

### Alpine Linux
~~~bash
apk add --no-cache bash curl && bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/run.sh)
~~~

---

## Folder Structure

~~~text
webvps/
├── run.sh               # Unified WebVPS Hub (Main Menu + OS Sub-Menu)
├── README.md            # Hub Documentation
├── proxmox/             # Proxmox VE Installer
├── convey/              # Convoy KVM Panel Installer
├── Cockpit/             # Cockpit + KVM Control Center
├── Cpanel/              # cPanel / WHM Deployment Panel
├── ShellNGN/            # ShellNGN Pro Control Center
├── Macos/               # macOS 11–15 Docker Control Center
├── CASAOS/              # CasaOS Personal Cloud Control Center
└── UMBREL/              # Umbrel (umbrelOS) Control Center
~~~

---

## Main Menu Modules

| Option | Module | Path | Description |
| :--- | :--- | :--- | :--- |
| **1** | **Proxmox VE** | `proxmox/install.sh` | KVM & LXC enterprise virtualization hypervisor |
| **2** | **Convoy Panel** | `convey/install.sh` | Modern KVM VPS hosting & management panel |
| **3** | **Cockpit + KVM** | `Cockpit/install.sh` | Web admin console, Libvirt VMs, `cockpit-files` & domain setup (`9090`) |
| **4** | **cPanel / WHM** | `Cpanel/install.sh` | Automated cPanel/WHM deployment with pre-flight checks (`2087`) |
| **5** | **ShellNGN Pro** | `ShellNGN/install.sh` | Browser-based SSH, SFTP, VNC & RDP client (`8080`) |
| **6** | **OS & Cloud OS Menu ▸** | *Sub-Menu* | Opens the dedicated OS & Cloud OS launcher |
| **0** | **Exit WebVPS Hub** | — | Closes the session cleanly |

---

## OS & Cloud OS Sub-Menu (`[6]`)

| Option | OS / Platform | Path | Default Port | Description |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **macOS (Docker)** | `Macos/install.sh` | `8006` | macOS 11 Big Sur to 15 Sequoia in Docker (`dockurr/macos`) |
| **2** | **CasaOS** | `CASAOS/install.sh` | `80` | Personal Cloud OS dashboard with systemd stack control |
| **3** | **Umbrel (umbrelOS)** | `UMBREL/install.sh` | `80` | Self-hosted Personal Cloud OS & 1-click App Store |
| **0** | **Back to Main Menu** | — | — | Returns to the main WebVPS Hub |

---

## Credits

- **WebVPS Control Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
