# PufferPanel Auto Installer & Manager — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **PufferPanel** with automatic OS detection (`Ubuntu`, `Debian`, `Fedora`, `RHEL`, `CentOS`, `AlmaLinux`, `Rocky`), live system telemetry, progress-bar animations, admin creation, service control, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-DEB%20%7C%20RPM-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/panel/Pufferpanel/install.sh)
~~~

---

## Folder Structure

~~~text
panel/Pufferpanel/
├── install.sh    # PufferPanel Auto Installer & Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install PufferPanel** | Auto-detects DEB/RPM OS, configures the official PufferPanel repo, installs PufferPanel, enables the service, and creates an admin account |
| **2** | **Create Admin User** | Runs `pufferpanel user add` interactively |
| **3** | **Restart & Check Service** | Restarts `pufferpanel` and displays live `systemctl status` |
| **4** | **Uninstall PufferPanel** | Stops the service, removes the package, and cleans `/etc/pufferpanel` & `/var/lib/pufferpanel` |
| **0** | **Exit PufferPanel Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a supported Linux VPS (`Ubuntu`, `Debian`, `Fedora`, `RHEL`, `CentOS`, `AlmaLinux`, or `Rocky`)
- Port `8080` open for Web Panel access (`http://<VPS-IP>:8080`)

---

## Credits

- **Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
