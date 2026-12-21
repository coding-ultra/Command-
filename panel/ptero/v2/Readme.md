# PTERO V2 Control Center — SPARK TECH | SKA

All-in-one CLI installer, safe v2 migrator, and management suite for **Pterodactyl Panel v2.0** (Laravel 13, React 19, Vite, Tailwind 4) on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live service telemetry, built-in SSL/Nginx & Certbot setup, phpMyAdmin installer, automated backups, and v2-compliant user management.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Panel](https://img.shields.io/badge/Pterodactyl-v2.0%20Next--Gen-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v2/install.sh)
~~~

---

## Folder Structure

~~~text
panel/ptero/v2/
├── install.sh    # PTERO V2 All-in-One Control Center
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Pterodactyl v2.0** | Installs PHP 8.3 (with `intl`), MariaDB, Redis, Nginx, Composer, Queue Worker (`pteroq`), SSL (Certbot / Self-Signed / HTTP), and creates an Admin account |
| **2** | **User Manager (v2 Compliant)** | Quick Admin, Custom Admin/User, Random Admin, or Password Reset enforcing the 8+ character v2 rule |
| **3** | **Update / Migrate to v2.0** | Creates a full safety backup (Database + `.env` + Panel files), removes obsolete v1 artifacts, and migrates cleanly to Pterodactyl v2 |
| **4** | **Domain, Nginx & SSL Setup** | Configure HTTPS (Let's Encrypt or Self-Signed), HTTP-only mode, Auto Certbot SSL with redirect, or quickly update `APP_URL` |
| **5** | **Service Control & Repair** | Restart all stack services, fix `www-data` / `775` permissions, rebuild Laravel v2 caches, stream live logs, run backups, or check diagnostics |
| **6** | **Install phpMyAdmin** | Automated phpMyAdmin setup with Nginx HTTPS config, 4096-bit SSL cert, `blowfish_secret`, and MariaDB user |
| **7** | **View Saved Credentials** | Displays saved Admin and Database credentials from `/root/pterodactyl_credentials.txt` or `.env` |
| **8** | **Uninstall Pterodactyl Panel** | Removes Panel files, auto-detected database/user, Nginx config, cronjob, and `pteroq` (keeps Wings safe) |
| **0** | **Exit PTERO V2 Control** | Closes the session cleanly |

---

## Direct CLI Flags

~~~bash
# Fresh Install
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v2/install.sh) --install

# Safe Upgrade / Migration to v2
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v2/install.sh) --upgrade

# Full Safety Backup
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v2/install.sh) --backup

# User Manager
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/ptero/v2/install.sh) --user
~~~

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian** VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** SPARK TECH | SKA (`coding-ultra/Command-`)
- **Upstream Panel:** Pterodactyl (`pterodactyl/panel`)
