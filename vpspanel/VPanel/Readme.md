# vPanel Pro Auto Installer — NOVA STUDIO | SPARK TECH | SKA

Automated CLI installer and Neon Cyber launcher for **vPanel Pro**, created by **NOVA STUDIO**. Features Git auto-detection/setup, safe repository cloning and updating, syntax verification for `install.sh`, live system telemetry, and progress-bar animations.

![Main Credit](https://img.shields.io/badge/Main%20Credit-NOVA%20STUDIO-F59E0B?style=flat-square)
![Installer](https://img.shields.io/badge/Installer%20By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/VPanel/install.sh)
~~~

### Direct Auto-Install Mode

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/VPanel/install.sh) --auto
~~~

---

## Folder Structure

~~~text
vpspanel/VPanel/
├── install.sh    # vPanel Pro Auto Installer (Neon Cyber UI Launcher)
└── README.md     # Documentation & Credits
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install / Update vPanel Pro** | Auto-installs Git if missing, clones or updates `nobita329/vpanel-pro`, verifies `install.sh`, and runs the interactive vPanel Pro installer |
| **2** | **Credits & Project Info** | Displays attribution for NOVA STUDIO and SPARK TECH \| SKA along with repository details |
| **0** | **Exit vPanel Pro Installer** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (`git` is auto-installed if missing)

---

## Credits

- **Main Credit (vPanel Pro Creator & Developer):** **NOVA STUDIO** (`https://github.com/nobita329/vpanel-pro`)
- **Auto-Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
