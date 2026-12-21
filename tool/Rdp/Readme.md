# Unified RDP Hub — SPARK TECH | SKA

All-in-one CLI launcher for **RDP + noVNC** and **Only RDP (Auto Ubuntu & Debian)** on Linux VPS environments, featuring a Neon Cyber UI, live `xrdp`/`novnc` telemetry, automatic latest-script fetching, and syntax validation before launch.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Hub-RDP%20%2B%20noVNC-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/Rdp/run.sh)
```

---

## Folder Structure

```text
tool/Rdp/
├── run.sh                 # Unified RDP Hub Launcher
├── README.md              # Hub Documentation
├── novnc/
│   ├── novnc.sh           # RDP + noVNC Control Panel (XFCE + xRDP + TigerVNC + noVNC)
│   └── README.md          # RDP + noVNC Documentation
└── only-rdp/
    ├── rdp.sh             # Auto-Detect Ubuntu & Debian Only-RDP Manager
    └── README.md          # Only-RDP Documentation
```

---

## Available Modules

| Option | Module | Details |
| :--- | :--- | :--- |
| **`[1]`** | **RDP + noVNC Control Panel** | Full XFCE4 + xRDP + TigerVNC (`:1`) + Browser noVNC (`:6080`), Browser/Discord installer, built-in RDP User Manager, and live logs |
| **`[2]`** | **Only RDP Manager (Auto OS)** | Auto-detects **Ubuntu** or **Debian (11/12/13)**, installs XFCE4 + xRDP (`:3389`) with OS-specific fixes, Web Browsers, and Tailscale VPN |
| **`[0]`** | **Exit RDP Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian** VPS
- `curl` installed on the server (auto-installed if missing)

---

## Credits

- **Hub & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
