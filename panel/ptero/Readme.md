# Unified Pterodactyl Panel Hub (V1 & V2) — SPARK TECH | SKA

All-in-one CLI launcher for **Pterodactyl Panel v1.x (Stable)** and **Pterodactyl Panel v2.0 (Next-Gen)** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live panel status telemetry, automatic latest-script fetching, and syntax validation before launch.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Panel](https://img.shields.io/badge/Pterodactyl-V1%20%26%20V2%20Hub-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/install.sh)
~~~

---

## Folder Structure

~~~text
panel/ptero/
├── run.sh                 # Unified Pterodactyl Hub (V1 & V2 Launcher)
├── README.md              # Hub Documentation
├── v1/
│   ├── install.sh         # Pterodactyl v1.x Control Center (Stable)
│   └── README.md          # V1 Documentation
└── v2/
    ├── install.sh         # Pterodactyl v2.0 Control Center (Next-Gen)
    └── README.md          # V2 Documentation
~~~

---

## Available Modules

| Option | Module | Details |
| :--- | :--- | :--- |
| **1** | **Pterodactyl v1.x Control** | Fresh v1.x install, User Manager, Safe v1.x Updater with auto-backup, Nginx/SSL/Certbot, phpMyAdmin, Service Control, and Panel-safe Uninstall |
| **2** | **Pterodactyl v2.0 Control** | Fresh v2.0 install (Laravel 13, React 19, Vite, Tailwind 4), v2-compliant User Manager (`>= 8` chars), Safe v1-to-v2 Migrator, Nginx/SSL/Certbot, phpMyAdmin, and Service Control |
| **0** | **Exit Ptero Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian** VPS
- `curl` installed on the server (auto-installed if missing)

---

## Credits

- **Hub & Scripts:** SPARK TECH | SKA (`coding-ultra/Command-`)
- **Upstream Panel:** Pterodactyl (`pterodactyl/panel`)
