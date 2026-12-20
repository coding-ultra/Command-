# MythicalDash Hub (V3 & V4) — SPARK TECH | SKA

Unified, automated CLI installer and manager for **MythicalDash v3** and **MythicalDash v4 (Remastered)** on **Ubuntu** and **Debian** (including Debian 13 Trixie), using **PHP 8.3**, **Nginx**, **MariaDB**, **Redis**, and **Composer**.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![PHP](https://img.shields.io/badge/PHP-8.3-777BB4?style=flat-square&logo=php&logoColor=white)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/dash/Mythicaldash/run.sh](https://raw.githubusercontent.com/coding-ultra/Command-/main/dash/Mythicaldash/run.sh))
```

> Opens an interactive menu to launch **MythicalDash v3** or **MythicalDash v4**, automatically fetches the latest script, cleans CRLF/copy-paste issues, validates syntax before starting, and returns to the Hub menu on exit.

---

## Folder Structure

```text
dash/Mythicaldash/
├── run.sh            # Unified Hub launcher (V3 & V4)
├── mythicaldashv3    # MythicalDash v3.2.3 manager (PHP 8.3)
├── mythicaldashv4    # MythicalDash v4 Remastered manager (PHP 8.3)
└── README.md         # Documentation
```

---

## V3 vs V4 Overview

| Item | MythicalDash v3 (`mythicaldashv3`) | MythicalDash v4 (`mythicaldashv4`) |
| :--- | :--- | :--- |
| **Menu Options** | `[1]` Install, `[2]` Update, `[3]` Uninstall, `[0]` Exit | `[1]` Install, `[2]` Uninstall, `[0]` Exit |
| **Release Source** | `MythicalLTD/MythicalDash` **v3.2.3** | `MythicalLTD/MythicalDash` **latest** |
| **Install Path** | `/var/www/mythicaldash` | `/var/www/mythicaldash-v3` |
| **Nginx Config** | `/etc/nginx/sites-available/MythicalDash.conf` | `/etc/nginx/sites-available/MythicalDashRemastered.conf` |
| **SSL Cert Dir** | `/etc/certs/MythicalDash/` | `/etc/certs/MythicalDash-4/` |
| **Default Database** | `mythicaldash` | `mythicaldash_remastered` |
| **Default DB User** | `mythicaldash` | `mythicaldash_remastered` |
| **Default DB Pass** | `1234` | `1234` |
| **Backend Routing** | PHP-FPM (`php8.3-fpm.sock`) | Frontend `dist` + API proxy (`127.0.0.1:6000`) |
| **Cron Jobs** | `crons/server.php` (via `/usr/bin/php8.3`) | `backend/storage/cron/runner.bash` & `runner.php` |

---

## Features

- **Ubuntu & Debian Auto-Detection:** Reads `/etc/os-release` automatically. Uses `ppa:ondrej/php` on Ubuntu (with `software-properties-common`) and `packages.sury.org/php` on Debian (skipping `software-properties-common`, which is absent on Debian 13 Trixie).
- **Sury Keyring Conflict Cleanup:** Detects duplicate `packages.sury.org/php` entries (including `.sources` / DEB822 files) on Debian and removes conflicting `Signed-By` definitions before updating APT.
- **PHP 8.3 Stack:** Installs PHP 8.3 (`common`, `cli`, `gd`, `mysql`, `mbstring`, `bcmath`, `xml`, `fpm`, `curl`, `zip`, plus `redis` on V4), MariaDB, Nginx, Redis, and Composer.
- **Nginx HTTP/2 Compatibility:** Automatically selects `http2 on;` (Nginx 1.25+) or `listen 443 ssl http2;` (older Nginx).
- **Dual-Host DB Grants:** Creates the panel database user for both `127.0.0.1` and `localhost`, and stops early if setup or migrations fail so broken `.env` states do not cascade.
- **Verified Interactive DB Removal:** Uninstall prompts for your MariaDB/MySQL root password (hidden input; press `Enter` for no password/socket auth or type `skip`), checks `information_schema.SCHEMATA` before dropping, cleans matching `user@host` entries (including leftover users), lists existing VPS databases if the default name is absent, and re-checks MariaDB before printing deletion confirmation.

---

## Requirements & Setup Notes

- **Privileges:** Root access on a clean Ubuntu or Debian VPS.
- **Prerequisite:** `curl` must be available on the server.
- **Interactive DB Password Prompt:** When MythicalDash setup asks for the database password during installation, enter **`1234`** (matching the user created by the installer). Consider changing it after setup for production deployments.
- **SSL & Cloudflare:** The scripts generate a 4096-bit self-signed certificate. If your domain is proxied through Cloudflare, set **SSL/TLS mode to `Full`** (not `Flexible`) to avoid blank screens or redirect loops.
- **Compatibility Notes:**
  - MythicalDash **v3.2.3** was originally targeted at PHP 8.2, so running it under PHP 8.3 may trigger deprecation warnings or package constraints depending on your environment.
  - Option **`[2] Update MythicalDash v3`** points to the fixed `3.2.3` archive (acting as a repair/re-apply rather than pulling newer major releases) and overwrites core files. Back up custom edits first.
  - MythicalDash **v4** executes `make set-prod` to prepare `frontend/dist`; depending on what the upstream archive ships, Node.js/npm may be needed if frontend assets require compilation.

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)]
- **Upstream Panel:** [MythicalLTD/MythicalDash](https://github.com/MythicalLTD/MythicalDash) ([Releases](https://github.com/MythicalLTD/MythicalDash/releases))
