# Mpanel Auto Installer — NOVA STUDIO | SPARK TECH | SKA

Automated CLI installer and Neon Cyber launcher for **Mpanel**, created by **NOVA STUDIO**. Features Git auto-detection/setup, safe repository cloning and updating, syntax verification for `menu.sh`, live system telemetry, and progress-bar animations.

![Main Credit](https://img.shields.io/badge/Main%20Credit-NOVA%20STUDIO-F59E0B?style=flat-square)
![Installer](https://img.shields.io/badge/Installer%20By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/Mpanel/install.sh)
~~~

### Direct Auto-Install Mode

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/Mpanel/install.sh) --auto
~~~

---

## Folder Structure

~~~text
vpspanel/Mpanel/
├── install.sh    # Mpanel Auto Installer (Neon Cyber UI Launcher)
└── README.md     # Documentation & Credits
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install / Launch Mpanel** | Auto-installs Git if missing, clones or updates `nobita329/Mpanel`, verifies `menu.sh`, and launches the interactive Mpanel menu |
| **2** | **Credits & Project Info** | Displays attribution for NOVA STUDIO and SPARK TECH \| SKA along with repository details |
| **0** | **Exit Mpanel Installer** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (`git` is auto-installed if missing)

---

## Credits

- **Main Credit (Mpanel Creator & Developer):** **NOVA STUDIO** (`https://github.com/nobita329/Mpanel`)
- **Auto-Installer & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
