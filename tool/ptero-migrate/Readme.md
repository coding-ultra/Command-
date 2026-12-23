# Pterodactyl Panel & Wings — Rclone Google Drive Backup & Migration Hub — SPARK TECH | SKA

Zero-SFTP automated CLI control center for backing up and migrating **Pterodactyl Panel** (`panel.sql` + `.env`) and **Wings / Nodes** (`/var/lib/pterodactyl/volumes` + `config.yml`) between VPS servers via **Google Drive (`rclone`)** with zero data loss. Features a 2-column **Neon Cyber UI**, default **6-hour** non-interactive Cron auto-backups, **Termux / Local Token** headless VPS Rclone authorization, customizable Drive folder names, and automatic `APP_KEY` preservation & MySQL Allocation IP updates.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Tool--Ptero--Migrate-00A8E8?style=flat-square)
![Storage](https://img.shields.io/badge/Storage-Google%20Drive%20%28rclone%29-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/ptero-migrate/install.sh)
~~~

---

## Folder Structure

~~~text
tool/ptero-migrate/
├── install.sh    # Pterodactyl Backup & Migration Control Hub (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Main Menu Options

| Option | Module | Details |
| :--- | :--- | :--- |
| **1** | **Panel Only** | Backup `panel.sql` + `.env` to Drive, Restore/Migrate onto a fresh VPS (preserves old `APP_KEY`, binds to new DB & `APP_URL`), or Update Node Allocation IP in MySQL |
| **2** | **Wings / Node Only** | Archive & upload server volumes + `config.yml` to Drive, Restore/Migrate onto a new node (optional `config.yml` overwrite), or Update Node Allocation IP |
| **3** | **Both (Panel + Wings)** | One-click full-stack backup or complete VPS migration for all-in-one Panel + Wings servers |
| **4** | **Auto Backup (6h Cron)** | Enable non-interactive scheduled backups (Panel, Wings, or Both) defaulting to **Every 6 Hours**, change interval (`1h` / `3h` / `6h` / `12h` / `24h` / Custom), view logs, or remove cron |
| **5** | **Rclone & Folder Config** | Install/setup Rclone via **Termux / Local Token** or **VPS IP SSH Redirect**, switch remotes, rename Drive folders & Node tags, and test Drive connection |
| **0** | **Exit Hub** | Closes the control center cleanly |

---

## Headless VPS Rclone Authorization (`[5] → [1]`)

Choose between two built-in authorization methods when adding your first or second Google Drive remote:

1. **Termux / Local Token (`[T]` — Recommended):**
   - Run `rclone authorize "drive"` in Termux (phone) or PC terminal, log in to Google, and paste the generated JSON token directly into the VPS prompt.
2. **VPS IP / SSH Tunnel Redirect (`[I]`):**
   - Forward port `53682` (`ssh -L 53682:127.0.0.1:53682 root@<VPS_IP>`) and complete interactive `rclone config` through your browser.

---

## Key Features

- **Zero-SFTP Migration:** Transfers Panel databases and all Wings server volumes through Google Drive—no WinSCP, FileZilla, or SFTP user setup required
- **No MAC / DB Errors:** Automatically keeps the old `APP_KEY` from the backup `.env` while binding to the new VPS database credentials and `APP_URL`, then fixes permissions and clears Laravel caches
- **Disk-Safe Auto Cleanup:** Uses `rclone move` to automatically delete local `.tar.gz` archives right after uploading to Google Drive
- **Customizable Drive Paths:** Edit Main Folder, Panel Subfolder, Wings Subfolder, and Node Tag directly from the menu (saved in `/etc/spark-ptero-migrate.conf`)
- **Non-Interactive Cron Flags:** Installs to `/usr/local/bin/spark-ptero-migrate` supporting `--auto-panel`, `--auto-wings`, and `--auto-all`

---

## Requirements

- Linux VPS (`Ubuntu` / `Debian` / `RHEL` / `Fedora`) with Root (`sudo`) access
- Pterodactyl Panel (`/var/www/pterodactyl`) and/or Wings (`/var/lib/pterodactyl`)
- `rclone` (auto-installed via the menu if missing)

---

## Credits

- **Pterodactyl Backup & Migration Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
