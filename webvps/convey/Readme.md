# Convoy Panel Auto Installer & Manager — SPARK TECH | SKA

Automated Docker-based CLI installer and Neon Cyber manager for **Convoy Panel** (Proxmox VPS Panel). Includes automatic Docker & Compose v2 setup, `.env` and database configuration, safe updates with config backup, admin creation, live logs, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Stack](https://img.shields.io/badge/Stack-Docker%20%7C%20Compose-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/convey/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/convey/
├── install.sh    # Convoy Panel Auto Installer & Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Convoy Panel** | Installs Docker & Compose if missing, downloads the latest release, configures `.env`, runs migrations, and launches admin user setup |
| **2** | **Update Convoy Panel** | Backs up `.env` & `docker-compose.yml`, pulls the latest release, restarts containers, and runs migrations |
| **3** | **Create Admin User** | Auto-detects the Convoy PHP container and runs the artisan user creation command interactively |
| **4** | **Restart & Check Status** | Restarts the stack (`docker compose up -d`) and displays `docker compose ps` |
| **5** | **View Live Logs** | Streams container logs (`Ctrl+C` returns safely to the menu) |
| **6** | **Uninstall Convoy Panel** | Stops and removes containers, volumes, `/var/www/convoy`, and saved credentials |
| **0** | **Exit Convoy Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` / `RPM` supported)
- Saved credentials are stored at `/root/convoy_credentials.txt` (`chmod 600`)

---

## Credits

- **Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
