# Proxmox VE & Convoy Node Manager — SPARK TECH | SKA

Automated CLI installer and Neon Cyber manager for **Proxmox VE** nodes connected to **Convoy Panel**. Includes Debian 12/13 Proxmox VE installation, post-install no-subscription & nag fixes, one-click Convoy API token generation, Cloud-Init OS template building, node diagnostics, and a 3-mode uninstaller.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Debian%2012%20%7C%2013%20(amd64)-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/proxmox/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/proxmox/
├── install.sh    # Proxmox VE & Convoy Node Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Proxmox VE** | Configures `/etc/hosts`, adds the official `pve-no-subscription` repo, installs Proxmox VE & kernel non-interactively on Debian 12/13 (`amd64`) |
| **2** | **Post-Install Fix** | Disables enterprise repos, enables `pve-no-subscription`, and removes the Web UI subscription nag popup |
| **3** | **Create Convoy API Token** | Auto-creates `root@pam!convoy` (`privsep=0`), displays node/storage/bridge details, and saves them to `/root/proxmox_convoy_token.txt` |
| **4** | **Build Cloud-Init OS Templates** | Builds Convoy-ready templates: Ubuntu 22.04 (`9000`), Ubuntu 24.04 (`9001`), Debian 12 (`9002`), Debian 13 (`9003`), or all 4 at once |
| **5** | **Node, Storage & VM Info** | Shows PVE version, network bridges, `pvesm status`, and `qm list` |
| **6** | **Uninstall Menu** | **3 Sub-Options:** `[1]` Only Proxmox VE (keeps disks & installs standard Debian kernel), `[2]` Only OS Template(s) (interactive single/multi/all selector), `[3]` Uninstall ALL (templates, VMs/LXC, tokens & Proxmox VE) |
| **0** | **Exit Proxmox Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a 64-bit (`amd64`) Debian 12 (`bookworm`) or Debian 13 (`trixie`) server for fresh installation
- Existing Proxmox VE host for Post-Install Fix, API Token generation, OS Template management, and uninstallation
- Port `8006` open for Proxmox Web UI (`https://<VPS-IP>:8006`)

---

## Credits

- **Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
