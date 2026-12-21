# fxTunnel Control Panel — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **fxTunnel** TCP tunneling. Includes official CLI installation, PATH setup, persistent `systemd` tunnel service management, live status checks, and clean removal.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Port--Forwarding-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Port-forwarding/FXTUNNEL/install.sh)
~~~

---

## Folder Structure

~~~text
Port-forwarding/FXTUNNEL/
├── install.sh    # fxTunnel Control Panel (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install fxTunnel Core** | Installs `curl` if missing, downloads the official fxTunnel installer, and configures `/root/.local/bin` in `PATH` |
| **2** | **Setup & Start Tunnel** | Creates and starts `skahost-fxtunnel.service` with your chosen port and token |
| **3** | **Stop & Delete Tunnel** | Stops and removes the `systemd` service and terminates running `fxtunnel` processes |
| **4** | **Check Service Status** | Displays live `systemctl` status for `skahost-fxtunnel.service` |
| **0** | **Exit fxTunnel Panel** | Closes the session cleanly |

---

## Requirements

- Linux host with `curl` and `systemd` support
- Valid fxTunnel Auth-Token and target local port

---

## Credits

- **Control Panel & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
