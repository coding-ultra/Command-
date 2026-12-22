# ShellNGN Pro Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **ShellNGN Pro** (`shellngn/pro:latest`) via Docker. Supports default (`8080`) or custom port mapping, automatic port conflict detection, auto-Docker setup (`Ubuntu`, `Debian`, `Alpine`, `Fedora`), live container status monitoring, access details with live logs, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--ShellNGN-00A8E8?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Docker-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/ShellNGN/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/ShellNGN/
├── install.sh    # ShellNGN Pro Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install ShellNGN** | Choose default (`8080`) or custom port, check for port conflicts, auto-install Docker, and deploy `shellngn/pro:latest` |
| **2** | **Start ShellNGN** | Turns ON the `shellngn` Docker container |
| **3** | **Stop ShellNGN** | Turns OFF the `shellngn` Docker container |
| **4** | **Restart ShellNGN** | Restarts the `shellngn` container |
| **5** | **Access Info & Live Logs** | Displays Web URL, port mapping, image details, and streams live container logs (`Ctrl+C` returns to menu) |
| **6** | **Uninstall ShellNGN** | Removes the `shellngn` container and `/root/.shellngn_port` config file |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Key Features

- **Port Conflict Protection:** Checks if port `8080` or your custom port is already in use before deploying (prevents conflicts with Wings or other services)
- **Live Status Detection:** Shows real-time `RUNNING`, `STOPPED`, or `OFF` status along with Docker status and active port
- **Auto Docker Setup:** Automatically installs and starts Docker via `systemd`, `OpenRC`, or `service` across `Ubuntu`, `Debian`, `Alpine`, and `Fedora`
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` / `Alpine` / `Fedora`)
- Docker (auto-installed if missing)
- Open firewall port for your selected ShellNGN web port (default `8080`)

---

## Credits

- **ShellNGN Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
