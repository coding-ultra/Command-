# cPanel / WHM Automatic Deployment Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **cPanel / WHM** (`securedownloads.cpanel.net/latest`). Automatically validates OS compatibility, checks RAM/Disk/FQDN hostname prerequisites before deployment, generates WHM/cPanel/Webmail access endpoints with one-time `whmlogin` support, streams real-time installation logs, and controls the `cpsrvd` daemon.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--cPanel--WHM-00A8E8?style=flat-square)
![OS Support](https://img.shields.io/badge/OS-AlmaLinux%20%7C%20Rocky%20%7C%20Ubuntu-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/Cpanel/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/Cpanel/
├── install.sh    # cPanel / WHM Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Auto-Install cPanel / WHM** | Validates OS & FQDN hostname, installs `curl`/`perl` if missing, and runs the official cPanel installer |
| **2** | **Access Endpoints & WHM Login** | Displays WHM (`2087`), cPanel (`2083`), Webmail (`2096`) URLs and optionally generates a one-time `whmlogin` link |
| **3** | **View Real-Time Install Logs** | Streams `/var/log/cpanel-install.log` live (`Ctrl+C` safely returns to menu) |
| **4** | **Pre-Flight & Hostname Check** | Audits OS compatibility, RAM, free disk space, tools, and lets you set a valid FQDN hostname |
| **5** | **Restart cPanel / WHM Service** | Reloads `cpsrvd` via `/scripts/restartsrv_cpsrvd` or `systemctl restart cpanel` |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Supported Operating Systems

| OS | Supported Versions |
| :--- | :--- |
| **AlmaLinux** | `8.x`, `9.x` |
| **Rocky Linux** | `8.x`, `9.x` |
| **CloudLinux** | `8.x`, `9.x` |
| **Ubuntu LTS** | `20.04`, `22.04`, `24.04` |

---

## Key Features

- **Pre-Flight Validation:** Checks OS version, memory (`>= 2 GB` recommended), free disk (`>= 20 GB` recommended), and valid FQDN hostname before deployment
- **One-Click FQDN Setup:** Automatically prompts and updates the server hostname (`hostnamectl`) if a valid FQDN is not configured
- **Public IP & One-Time Login:** Auto-detects public IPv4 for endpoint links and supports generating temporary root WHM sessions via `whmlogin`
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Fresh Linux VPS with Root (`sudo`) access on a supported OS
- Valid FQDN hostname (e.g., `server.yourdomain.com`)
- Open firewall ports: `2087` (WHM), `2083` (cPanel), `2096` (Webmail)

---

## Credits

- **cPanel / WHM Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
