# 24/7 Keep-Alive Service Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for running a lightweight **24/7 Python Keep-Alive Service** in the background. Automatically installs `python3` if missing, supports both `systemd` (with auto-restart) and `nohup` (for Docker/LXC containers without systemd), streams live logs, and offers one-click uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-24%2F7--Keep--Alive-00A8E8?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Python%203-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/24-7/install.sh)
~~~

---

## Folder Structure

~~~text
24-7/
├── install.sh    # 24/7 Keep-Alive Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install & Start 24/7 Service** | Installs `python3` if needed, deploys `/opt/spark-247/keepalive.py`, and starts it in the background (`systemd` or `nohup`) |
| **2** | **Run in Foreground (Live)** | Runs the keep-alive worker directly in the active terminal (`Ctrl+C` stops cleanly and returns to menu) |
| **3** | **Stop 24/7 Service** | Stops the running background `spark-247` worker |
| **4** | **Restart 24/7 Service** | Stops and reloads the background `spark-247` worker |
| **5** | **View Live Logs** | Streams real-time logs via `journalctl` or `service.log` (`Ctrl+C` returns to menu) |
| **6** | **Uninstall 24/7 Service** | Disables and removes the service along with `/opt/spark-247` and its `24/` folder |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Key Features

- **Dual Background Mode:** Automatically uses `systemd` (`spark-247.service` with `Restart=always`) on full VPS instances and falls back to `nohup` inside Docker/container environments
- **Clean Shutdown:** Automatically removes temporary files on exit or interruption (`SIGINT`/`SIGTERM`)
- **Zero Manual Setup:** Auto-detects `apt-get`, `apk`, or `dnf` to install `python3` if missing
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` / `Alpine` / `Fedora`)
- `curl` installed
- `python3` (auto-installed by the script if missing)

---

## Credits

- **24/7 Keep-Alive Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
