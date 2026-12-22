# CasaOS Personal Cloud Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **CasaOS** (`get.casaos.io`). Automatically detects your server IP and active gateway port, provides one-click Start/Stop/Restart controls across all CasaOS systemd services, displays live service status with real-time `journalctl` logs, and includes official uninstall with deep residual cleanup.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--CasaOS-00A8E8?style=flat-square)
![OS Support](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/CASAOS/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/CASAOS/
├── install.sh    # CasaOS Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install CasaOS** | Auto-checks `curl`, runs official `get.casaos.io` installer, and displays your live Web URL & active port |
| **2** | **Start CasaOS** | Starts all CasaOS systemd services (`gateway`, `app-management`, `local-storage`, `user-service`, `message-bus`) |
| **3** | **Stop CasaOS** | Stops all CasaOS systemd services cleanly |
| **4** | **Restart CasaOS** | Reloads the entire CasaOS service stack |
| **5** | **Access Info & Live Logs** | Displays Web URL, active port, per-service `ACTIVE`/`INACTIVE` status, and streams live `journalctl` logs (`Ctrl+C` returns to menu) |
| **6** | **Uninstall CasaOS** | Runs official `casaos-uninstall`, disables all unit files, and wipes residual CasaOS directories |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Key Features

- **Auto IP & Port Detection:** Reads `/etc/casaos/gateway.ini` automatically to display the exact browser access URL
- **Full Stack Service Control:** Manages all 6 CasaOS systemd services together instead of only the main unit
- **Deep Cleanup Uninstall:** Removes leftover systemd unit files and residual binaries/directories after official uninstallation
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` recommended with `systemd`)
- `curl` installed (auto-installed if missing)
- Open firewall port for CasaOS Web UI (default `80`)

---

## Credits

- **CasaOS Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
