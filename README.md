# SPARK TECH | SKA — Master Command Control Hub

All-in-one responsive **Neon Cyber CLI Control Hub** for deploying and managing Game Server Panels, Billing Systems, Client Dashboards, VPS Panels, Pterodactyl Wings, Themes/Extensions, WebVPS & Cloud OS platforms, QEMU/KVM Virtual Machines, Windows RDP, Port Forwarding, 24/7 Keep-Alive scripts, and Server Utilities.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Modules](https://img.shields.io/badge/Modules-12%20Categories-00A8E8?style=flat-square)
![UI](https://img.shields.io/badge/UI-Neon%20Cyber%20CLI-2ECC71?style=flat-square)

---

## Quick Run Command

### Ubuntu / Debian / Fedora
```bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/start.sh)
```

### Alpine Linux
```bash
apk add --no-cache bash curl && bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/start.sh)
```

---

## Main Menu Structure

| Option | Category | Folder | Description |
| :--- | :--- | :--- | :--- |
| **1** | **Panel Hub ▸** | *Sub-Menu* | Opens unified **Panel**, **Billing**, **Dash**, and **VPS Panel** launcher |
| **2** | **Wings** | `wings/` | Pterodactyl Wings daemon installer & management |
| **3** | **Theme & Extensions** | `theme-extension/` | Blueprint framework, themes & panel extensions |
| **4** | **WebVPS Control Hub** | `webvps/` | Proxmox VE, Convoy, Cockpit + KVM, cPanel/WHM, ShellNGN, macOS, CasaOS, Umbrel |
| **5** | **VM & IDX Launcher** | `Vm/` | Self-contained RDX Tool (`.idx/dev.nix`), KVM, No-KVM TCG & ALL SETUP + noVNC |
| **6** | **Windows** | `windows/` | Windows KVM / RDP deployment |
| **7** | **Port Forwarding** | `Port-forwarding/` | Tunnels, reverse proxies & port forwarding tools |
| **8** | **24/7 Keep-Alive** | `24-7/` | Automated 24/7 uptime & keep-alive scripts |
| **9** | **Server Tools** | `tool/` | VPS utilities, optimizers & system tools |
| **0** | **Exit Master Hub** | — | Closes the control center cleanly |

---

## Panel Hub Sub-Menu (`[1]`)

| Option | Module | Folder | Description |
| :--- | :--- | :--- | :--- |
| **1** | **Panel** | `panel/` | Game & server hosting control panels |
| **2** | **Billing** | `Bill/` | Billing & storefront platforms |
| **3** | **Dash** | `dash/` | Unified client dashboard hub |
| **4** | **VPS Panel** | `vpspanel/` | LXC / Incus / KVM VPS control panels |
| **0** | **Back to Main Menu** | — | Returns to the Master Hub |

---

## Repository Tree

```text
Command-/
├── run.sh               # Master Command Control Hub (Neon Cyber UI)
├── README.md            # Root Documentation
├── panel/               # Game / Server Control Panels
├── Bill/                # Billing Systems
├── dash/                # Client Dashboards
├── vpspanel/            # VPS Control Panels
├── wings/               # Pterodactyl Wings
├── theme-extension/     # Themes & Extensions
├── webvps/              # WebVPS Control Hub (Panels + OS Sub-Menu)
├── Vm/                  # Self-Contained IDX & QEMU Multi-VM Launcher
├── windows/             # Windows KVM / RDP Installer
├── Port-forwarding/     # Port Forwarding & Tunnels
├── 24-7/                # 24/7 Keep-Alive Tools
└── tool/                # Server Utilities
```

---

## Key Features

- **Smart Entry Detection:** Automatically resolves `run.sh` or `install.sh` inside each module (and supports local cloned execution)
- **Syntax Validation:** Verifies every fetched script with `bash -n` before launching
- **Responsive Neon Cyber UI:** Auto-detects terminal width (`tput` / `stty`) and UTF-8 locale so borders stay perfectly aligned on Termux, SSH, Google IDX, and desktop terminals

---

## Credits

- **Master Command Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
