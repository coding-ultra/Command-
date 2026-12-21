# Unified Billing Panel Hub — SPARK TECH | SKA

All-in-one Neon Cyber CLI launcher for **Paymenter** and **WHMCS** billing panels. Includes live system telemetry, automatic latest-script fetching, syntax validation before launch, and clean session management.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Bill/run.sh)
~~~

---

## Folder Structure

~~~text
Bill/
├── run.sh                 # Unified Billing Panel Hub
├── README.md              # Hub Documentation
├── Paymenter/
│   ├── install.sh         # Paymenter Control Center (Neon Cyber UI)
│   └── README.md          # Paymenter Documentation
└── WHMC/
    ├── install.sh         # WHMCS Auto Installer & Manager (PHP 8.4 + ionCube)
    └── README.md          # WHMCS Documentation
~~~

---

## Available Billing Panels

| Option | Panel | Details |
| :--- | :--- | :--- |
| **1** | **Paymenter Control Center** | Launches `Bill/Paymenter/install.sh` (Install, Users, Update, SSL & Obsidian Theme) |
| **2** | **WHMCS Installer & Manager** | Launches `Bill/WHMC/install.sh` (Nginx, PHP 8.4, ionCube, DB, SSL & Uninstall) |
| **0** | **Exit Billing Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (auto-installed if missing)

---

## Credits

- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
