# REVIACTYL Control Center — SPARK TECH | SKA

All-in-one CLI installer, safe updater, Pterodactyl-to-Reviactyl migrator, and management suite for **Reviactyl Panel** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live service telemetry, built-in Nginx/SSL & Certbot configurator, automated safety backups, and user management.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Panel](https://img.shields.io/badge/Reviactyl-Control%20Center-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh)
~~~

---

## Folder Structure

~~~text
panel/reviactyl/
├── install.sh    # REVIACTYL All-in-One Control Center
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Reviactyl Panel** | Installs PHP 8.3, MariaDB, Redis, Nginx, Composer, Queue Worker (`reviq.service`), SSL (Certbot / Self-Signed / HTTP), and creates an Admin account |
| **2** | **User Manager** | Interactive custom user creator, auto-generated admin user, or password reset |
| **3** | **Update Reviactyl Panel** | Creates a full safety backup (Database + `.env` + Panel files) and safely updates to the latest Reviactyl release |
| **4** | **Migrate Pterodactyl -> Reviactyl** | Safely backs up `/var/www/pterodactyl`, preserves `.env` and OAuth keys, and converts the panel to Reviactyl |
| **5** | **Reset Panel (`p:upgrade`)** | Puts panel into maintenance mode, runs `php artisan p:upgrade`, rebuilds caches, and repairs permissions |
| **6** | **Domain, Nginx & SSL Setup** | Configure HTTPS (Let's Encrypt or Self-Signed), HTTP-only mode, Auto Certbot SSL with redirect, or quickly update `APP_URL` |
| **7** | **Service Control & Backup** | Restart all stack services, fix `www-data` / `775` permissions, rebuild Laravel caches, stream live logs, or create a full safety backup |
| **8** | **View Saved Credentials** | Displays saved Admin and Database credentials from `/root/reviactyl_credentials.txt` or `.env` |
| **9** | **Uninstall Reviactyl Panel** | Removes Panel files, auto-detected database/user, Nginx config, cronjob, and queue service (keeps Wings safe) |
| **0** | **Exit Reviactyl Control** | Closes the session cleanly |

---

## Direct CLI Flags

~~~bash
# Fresh Install
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh) --install

# Safe Update (Latest Release)
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh) --update

# Migrate Pterodactyl to Reviactyl
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh) --migrate

# Full Safety Backup
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh) --backup

# User Manager
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/reviactyl/install.sh) --user
~~~

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian** VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** SPARK TECH | SKA (`coding-ultra/Command-`)
- **Upstream Panel:** Reviactyl (`reviactyl/panel`)
