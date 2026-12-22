# Kubek Server Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control center for **Kubek Minecraft Dashboard** via Docker. Includes automatic Docker installation, port-conflict checks, live container status, interactive shell access, `Ctrl+C`-safe live logs, and clean uninstallation with optional volume preservation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Docker-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/dash/kubek/install.sh)
~~~

---

## Folder Structure

~~~text
dash/kubek/
├── install.sh    # Kubek Server Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install / Reinstall** | Auto-installs Docker if missing, verifies port availability, creates the `kubek-data` volume, and deploys `seeroy/kubek-minecraft-dashboard:latest` on your chosen port (default `8000`) |
| **2** | **Start Kubek** | Starts the `kubek` Docker container |
| **3** | **Stop Kubek** | Stops the running `kubek` Docker container |
| **4** | **Restart Kubek** | Restarts the `kubek` Docker container |
| **5** | **Terminal (Console)** | Opens an interactive shell inside the container (`/bin/bash` with `/bin/sh` fallback) |
| **6** | **Live Logs** | Streams container logs (`docker logs --tail 100 -f kubek`) with `Ctrl+C`-safe return to menu |
| **7** | **Uninstall Kubek** | Removes the `kubek` container, port config (`~/.kubek_port`), and optionally deletes the `kubek-data` volume |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- Docker (auto-installed if not already present)
- Selected port (default `8000`) open in your firewall

---

## Credits

- **Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
