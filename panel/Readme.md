# Unified Game Panel Hub — SPARK TECH | SKA

All-in-one Neon Cyber CLI launcher for **Pterodactyl**, **Reviactyl**, **Jexactyl**, and **PufferPanel**. Features live system telemetry, automatic latest-script fetching, syntax validation before launch, and clean session management.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%20%7C%20RPM-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/run.sh)
~~~

---

## Folder Structure

~~~text
panel/
├── run.sh                 # Unified Game Panel Hub (All 4 Panels)
├── README.md              # Hub Documentation
├── ptero/
│   └── install.sh         # Pterodactyl Panel Installer
├── reviactyl/
│   └── install.sh         # Reviactyl Panel Installer
├── Jexactyl/
│   ├── install.sh         # Jexactyl Auto-Deploy v11.0
│   └── README.md          # Jexactyl Documentation
└── Pufferpanel/
    ├── install.sh         # PufferPanel Auto Installer & Manager
    └── Readme.md          # PufferPanel Documentation
~~~

---

## Available Panels

| Option | Panel | Details |
| :--- | :--- | :--- |
| **1** | **Pterodactyl Panel** | Launches `panel/ptero/install.sh` |
| **2** | **Reviactyl Panel** | Launches `panel/reviactyl/install.sh` |
| **3** | **Jexactyl Panel** | Launches `panel/Jexactyl/install.sh` (Auto-Deploy v11.0) |
| **4** | **PufferPanel** | Launches `panel/Pufferpanel/install.sh` (DEB / RPM Auto-Detect) |
| **0** | **Exit Panel Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` / `RPM` depending on the chosen panel)
- `curl` installed on the server (auto-installed if missing)

---

## Credits

- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
