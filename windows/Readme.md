# Windows RDP Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber manager for **Windows RDP** via Docker (`dockurr/windows`), supporting **Ubuntu**, **Debian**, and **Alpine Linux**. Includes an automatic OS/KVM/RAM/Disk compatibility scanner, 11 selectable Windows Desktop & Server editions (Windows 7 through 11 & Server 2012–2025), Web VNC & RDP access details, live logs, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS Support](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%20%7C%20Alpine-00A8E8?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Docker-2ECC71?style=flat-square)

---

## Command

### Ubuntu / Debian
~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/windows/install.sh)
~~~

### Alpine Linux
~~~bash
apk add --no-cache bash curl && bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/windows/install.sh)
~~~

---

## Folder Structure

~~~text
windows/
├── install.sh    # Windows RDP Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Windows RDP** | Choose Windows edition, configure RAM, CPU, Disk, RDP credentials & ports (`3389` / `8006`), auto-install Docker, and deploy |
| **2** | **Check Available Versions** | Scans host OS (`Ubuntu`/`Debian`/`Alpine`), `/dev/kvm`, CPU, RAM & free disk space to show compatible Windows versions |
| **3** | **Start Windows RDP** | Starts the `win-rdp` container |
| **4** | **Stop Windows RDP** | Gracefully stops the `win-rdp` container |
| **5** | **Restart Windows RDP** | Gracefully restarts the `win-rdp` container |
| **6** | **Connection Info & Logs** | Displays Web VNC URL, RDP host/port, login credentials, and streams live logs (`Ctrl+C` returns to menu) |
| **7** | **Uninstall Windows RDP** | Removes the `win-rdp` container, saved config, and optionally wipes the `win-rdp-data` virtual disk volume |
| **0** | **Exit Panel** | Closes the session cleanly |

---

## Available Windows Versions

| # | Edition | Tag | Min RAM | Min Disk | Category |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **01** | **Windows 7 Ultimate** | `7u` | 2 GB | 20 GB | Desktop |
| **02** | **Windows 8.1 Enterprise** | `8e` | 2 GB | 24 GB | Desktop |
| **03** | **Windows 10 LTSC** | `10l` | 2 GB | 28 GB | Desktop |
| **04** | **Windows 10 Pro** | `10` | 4 GB | 32 GB | Desktop |
| **05** | **Windows 11 LTSC** | `11l` | 4 GB | 36 GB | Desktop |
| **06** | **Windows 11 Pro** | `11` | 4 GB | 40 GB | Desktop |
| **07** | **Windows Server 2012 R2** | `2012` | 2 GB | 24 GB | Server |
| **08** | **Windows Server 2016** | `2016` | 3 GB | 30 GB | Server |
| **09** | **Windows Server 2019** | `2019` | 4 GB | 32 GB | Server |
| **10** | **Windows Server 2022** | `2022` | 4 GB | 36 GB | Server |
| **11** | **Windows Server 2025** | `2025` | 4 GB | 40 GB | Server |

### Compatibility Badges
- `● OK` — Meets minimum RAM & Disk specs with `/dev/kvm` hardware acceleration enabled
- `▲ NO-KVM` — Runnable via software emulation (slower without `/dev/kvm`)
- `✕ LOW` — Host RAM or free disk space is below the recommended minimum

---

## Requirements

- Root (`sudo`) access on **Ubuntu**, **Debian**, or **Alpine Linux**
- Docker (auto-installed and started via `systemd` or `OpenRC` if missing)
- `/dev/kvm` recommended for fast performance (automatically falls back to `KVM=N` if unavailable)
- Open firewall ports for **Web VNC** (default `8006`) and **RDP** (default `3389` TCP/UDP)

---

## Credits

- **Windows RDP Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
