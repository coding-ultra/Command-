# Playit.gg Control Panel — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **Playit.gg** tunneling. Includes APT repository configuration, interactive setup, service/status checks, and clean package removal.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Port--Forwarding-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Port-forwarding/Playitgg/install.sh)
~~~

---

## Folder Structure

~~~text
Port-forwarding/Playitgg/
├── install.sh    # Playit.gg Control Panel (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install & Configure Playit.gg** | Installs dependencies, adds the Playit.gg APT repo, installs `playit`, enables the service, and runs `playit setup` |
| **2** | **Run / Check Status** | Shows `systemctl` status for `playit` and launches the interactive tunnel runner (`Ctrl+C` returns to menu) |
| **3** | **Uninstall Playit.gg** | Stops `playit`, purges the package, and removes the APT repo & GPG key |
| **0** | **Exit Playit Panel** | Closes the session cleanly |

---

## Requirements

- Debian / Ubuntu Linux host with `curl` and `systemd` support
- Internet access to fetch the official Playit.gg APT repository

---

## Credits

- **Control Panel & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
