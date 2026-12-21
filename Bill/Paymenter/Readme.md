# Paymenter Control Center — SPARK TECH | SKA

Automated CLI installer and Neon Cyber control center for **Paymenter** billing panel. Includes fresh installation, custom & auto admin user creation, safe updates, built-in Domain & SSL management (Let's Encrypt / Self-Signed), Obsidian/Thame theme installer & uninstaller, and clean panel removal.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Bill/Paymenter/install.sh)
~~~

---

## Folder Structure

~~~text
Bill/Paymenter/
├── install.sh    # Paymenter Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Paymenter** | Runs a fresh Paymenter installation cleanly |
| **2** | **User Management** | Create a custom user (`php artisan app:user:create`) or auto-generate an admin account (saved to `/root/paymenter_admin.txt`) |
| **3** | **Update Paymenter** | Enables maintenance mode, pulls the latest release, updates Composer dependencies, runs migrations, clears caches, and restarts queue workers |
| **4** | **Domain & SSL Manager** | Updates `.env` (`APP_URL`) & Nginx config with either **Let's Encrypt (Certbot)** or **Self-Signed SSL** |
| **5** | **Theme Manager (Obsidian)** | Sub-menu to install or uninstall the **Obsidian / Thame** theme and rebuild UI assets via `npm` |
| **6** | **Uninstall Paymenter** | Stops `paymenter.service`, removes cronjob, deletes `/var/www/paymenter`, drops the `paymenter` database, and cleans Nginx configs (Wings untouched) |
| **0** | **Exit Paymenter Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- Auto-generated admin credentials are saved at `/root/paymenter_admin.txt` (`chmod 600`)

---

## Credits

- **Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
