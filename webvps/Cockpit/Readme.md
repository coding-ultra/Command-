# Cockpit + KVM Virtualization Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **Cockpit Web Console** and the **KVM / Libvirt** virtualization stack on Ubuntu and Debian. Supports full-stack or per-component installation (`cockpit`, `qemu-kvm`, `libvirt`, `cockpit-machines`, `cockpit-files`), custom Cockpit port configuration with conflict protection and UFW automation, unified service controls, live VM status inspection via `virsh`, and selective or full-stack uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--Cockpit--KVM-00A8E8?style=flat-square)
![OS Support](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/Cockpit/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/Cockpit/
├── install.sh    # Cockpit + KVM Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Full Stack** | Updates APT and installs `cockpit`, `qemu-kvm`, `libvirt`, `virt-manager`, `cockpit-machines`, and `cockpit-files` (when available) with root login enabled |
| **2** | **Install Component** | Choose individual components (`Cockpit`, `KVM + Libvirt + Machines`, `cockpit-files`, or `All`) |
| **3** | **Change Cockpit Port** | Sets a custom port via `cockpit.socket` systemd override (`listen.conf`), checks for port conflicts, and updates UFW |
| **4** | **Service Controls** | Start, Stop, or Restart `cockpit.socket` and `libvirtd` together |
| **5** | **Full Status & VM List** | Displays HTTPS Web Console URL, service states, installed package checks, and running/stopped VM list via `virsh` |
| **6** | **Uninstall Components** | Purge individual packages or remove the full Cockpit + KVM stack with `apt autoremove` |
| **0** | **Exit Control Panel** | Closes the session cleanly |

---

## Key Features

- **Flexible Stack Management:** Install or purge Cockpit, KVM/Libvirt, and `cockpit-files` either individually or all at once
- **Safe `cockpit-files` Handling:** Automatically skips `cockpit-files` without breaking core installation if unavailable in older OS repositories
- **Port Conflict & Firewall Handling:** Checks port availability before rebinding `cockpit.socket` (default `9090`) and automatically allows the new port in UFW
- **Live KVM & VM Dashboard:** Displays `/dev/kvm` status, `cockpit.socket`/`libvirtd` health, active port, and accurate running/total VM counts
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on an `Ubuntu` or `Debian` server with `systemd`
- Hardware virtualization (`/dev/kvm`) recommended for running KVM virtual machines
- Open firewall port for Cockpit HTTPS Web Console (default `9090`)

---

## Credits

- **Cockpit + KVM Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
