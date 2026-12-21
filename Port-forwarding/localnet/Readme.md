# Localtonet Control Panel — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **Localtonet** TCP tunneling. Includes official binary installation, saved Auth-Token support, custom port selection, `Ctrl+C`-safe tunnel execution, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Port--Forwarding-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Port-forwarding/localnet/install.sh)
~~~

---

## Folder Structure

~~~text
Port-forwarding/localnet/
├── install.sh    # Localtonet Control Panel (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Localtonet** | Installs `curl` if missing and runs the official Localtonet installer script |
| **2** | **Uninstall Localtonet** | Removes Localtonet files from `~/.localtonet`, `/root/.localtonet`, and `/usr/local/bin/localtonet` |
| **3** | **Run Localtonet Tunnel** | Sets your Auth-Token (with optional reuse from `/root/localtonet_token.txt`) and starts a TCP tunnel (default port `8080`) |
| **0** | **Exit Control Panel** | Closes the session cleanly |

---

## Requirements

- Linux terminal (`Ubuntu` / `Debian` / Termux or SSH session) with `curl` access
- Saved Auth-Token is stored at `/root/localtonet_token.txt` (`chmod 600`)

---

## Credits

- **Control Panel & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
