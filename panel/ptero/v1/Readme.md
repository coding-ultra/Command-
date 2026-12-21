# PTERO V1 Control Center — SPARK TECH | SKA

All-in-one CLI installer, safe v1.x updater, and management suite for **Pterodactyl Panel v1.x (Stable)** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live service telemetry, built-in Nginx/SSL & Certbot configurator, phpMyAdmin installer, automated safety backups, and user management.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Panel](https://img.shields.io/badge/Pterodactyl-v1.x%20Stable-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v1/install.sh)
~~~

---

## Folder Structure

~~~text
panel/ptero/v1/
├── install.sh    # PTERO V1 All-in-One Control Center
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Pterodactyl v1.x** | Installs PHP 8.3, MariaDB, Redis, Nginx, Composer, Queue Worker (`pteroq`), SSL (Certbot / Self-Signed / HTTP), and creates an Admin account |
| **2** | **User Manager** | Interactive custom user creator, auto-generated admin user, or password reset |
| **3** | **Update Panel (v1.x Stable)** | Creates a full safety backup (Database + `.env` + Panel files) and safely updates to the selected stable `v1.x` release |
| **4** | **Domain, Nginx & SSL Setup** | Configure HTTPS (Let's Encrypt or Self-Signed), HTTP-only mode, Auto Certbot SSL with redirect, or quickly update `APP_URL` |
| **5** | **Service Control & Repair** | Restart all stack services, fix `www-data` / `775` permissions, rebuild Laravel caches, stream live logs, run backups, or check diagnostics |
| **6** | **Install phpMyAdmin** | Automated phpMyAdmin setup with Nginx HTTPS config, 4096-bit SSL cert, `blowfish_secret`, and MariaDB user |
| **7** | **View Saved Credentials** | Displays saved Admin and Database credentials from `/root/pterodactyl_credentials.txt` or `.env` |
| **8** | **Uninstall Pterodactyl Panel** | Removes Panel files, auto-detected database/user, Nginx config, cronjob, and `pteroq` (keeps Wings safe) |
| **0** | **Exit PTERO V1 Control** | Closes the session cleanly |

---

## Direct CLI Flags

~~~bash
# Fresh Install
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v1/install.sh) --install

# Safe Update (v1.x Stable)
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v1/install.sh) --update

# Full Safety Backup
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v1/install.sh) --backup

# User Manager
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v1/install.sh) --user
~~~

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian** VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** SPARK TECH | SKA (`coding-ultra/Command-`)
- **Upstream Panel:** Pterodactyl (`pterodactyl/panel`)
