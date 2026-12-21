# WHMCS Auto Installer & Manager — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **WHMCS** (`Nginx` + `PHP 8.4` + `ionCube Loader` + `MariaDB`). Includes automatic PHP 8.4 repo setup (`ondrej/php` / `sury.org`), ionCube Loader configuration, database & cronjob automation, Domain & SSL management (Let's Encrypt / Self-Signed), service checks, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Stack](https://img.shields.io/badge/Stack-Nginx%20%7C%20PHP%208.4%20%7C%20ionCube-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Bill/WHMC/install.sh)
~~~

---

## Folder Structure

~~~text
Bill/WHMC/
├── install.sh    # WHMCS Auto Installer & Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install WHMCS** | Installs Nginx, MariaDB, PHP 8.4 + extensions, ionCube Loader, sets up the `whmcs` database & 5-minute cronjob, extracts WHMCS, and configures Nginx |
| **2** | **Domain & SSL Manager** | Configures HTTPS for your domain using **Let's Encrypt (Certbot)** or a **Self-Signed SSL** certificate |
| **3** | **Restart & Check Services** | Restarts `nginx`, `php8.4-fpm`, and `mariadb`, and verifies PHP 8.4 + ionCube status |
| **4** | **Uninstall WHMCS** | Removes `/var/www/whmcs`, cronjob, Nginx config, SSL certs, and drops the `whmcs` database & user |
| **0** | **Exit WHMCS Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` supported)
- Saved database & setup details are stored at `/root/whmcs_credentials.txt` (`chmod 600`)

---

## Credits

- **Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
