# Umbrel (umbrelOS) Docker Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **Umbrel (`umbrelOS`)** via Docker (`docker.io/dockurr/umbrel`). Supports default (`80`) or custom Web port with port conflict protection, customizable `/data` storage directory, auto-Docker setup (`Ubuntu`, `Debian`, `Alpine`, `Fedora`), live status monitoring, container logs, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--Umbrel-00A8E8?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Docker-2ECC71?style=flat-square)

---

## Command

### Ubuntu / Debian / Fedora
~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/UMBREL/install.sh)
~~~

### Alpine Linux
~~~bash
apk add --no-cache bash curl && bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/UMBREL/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/UMBREL/
├── install.sh    # Umbrel Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Umbrel** | Choose default (`80`) or custom port, set data directory, check port conflicts, auto-install Docker, and deploy `dockurr/umbrel` |
| **2** | **Start Umbrel** | Turns ON the `umbrel` Docker container |
| **3** | **Stop Umbrel** | Safely shuts down the `umbrel` container (`60s` graceful timeout) |
| **4** | **Restart Umbrel** | Gracefully restarts the `umbrel` container |
| **5** | **Access Info & Live Logs** | Displays Web URL, port mapping, data path, and streams live logs (`Ctrl+C` returns to menu) |
| **6** | **Uninstall Umbrel** | Removes the `umbrel` container, saved configs, and optionally wipes the Umbrel data folder |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Key Features

- **Port Conflict Protection:** Checks if port `80` (or your custom port) is already in use by Nginx/Pterodactyl before deploying
- **Auto Docker Setup:** Automatically installs and starts Docker via `systemd`, `OpenRC`, or `service` across `Ubuntu`, `Debian`, `Alpine`, and `Fedora`
- **Live Status Monitoring:** Shows real-time `RUNNING`, `STOPPED`, or `OFF` status along with Docker status, active port, and host RAM
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` / `Alpine` / `Fedora`)
- Docker (auto-installed if missing)
- Open firewall port for your selected Umbrel web port (default `80`)

---

## Credits

- **Umbrel Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
