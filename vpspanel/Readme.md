# Unified VPS Panel Hub — NOVA STUDIO | SPARK TECH | SKA

All-in-one Neon Cyber CLI launcher for **APanel**, **DPanel**, **Mpanel**, and **vPanel Pro** — all created by **NOVA STUDIO**. Features live system telemetry, automatic latest-script fetching, syntax validation before launch, and clean attribution.

![Main Credit](https://img.shields.io/badge/Main%20Credit-NOVA%20STUDIO-F59E0B?style=flat-square)
![Hub UI](https://img.shields.io/badge/Hub%20By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/run.sh)
~~~

---

## Folder Structure

~~~text
vpspanel/
├── run.sh                 # Unified VPS Panel Hub (All 4 Panels)
├── README.md              # Hub Documentation & Credits
├── Apanel                 # APanel Auto Installer
├── Dpanel/
│   ├── install.sh         # DPanel Manager
│   └── README.md          # DPanel Documentation
├── Mpanel/
│   ├── install.sh         # Mpanel Auto Installer
│   └── README.md          # Mpanel Documentation
└── VPanel/
    ├── install.sh         # vPanel Pro Auto Installer
    └── README.md          # vPanel Pro Documentation
~~~

---

## Available Panels

| Option | Panel | Details |
| :--- | :--- | :--- |
| **1** | **APanel Auto Installer** | Auto-installs Git if missing, clones/updates `nobita329/apanel`, verifies `install.sh`, and runs the interactive installer |
| **2** | **DPanel Manager** | Full lifecycle manager (`install`, `update`, `start`, `stop`, `restart`, `status`, `logs`, `reset-admin`, `uninstall`) |
| **3** | **Mpanel Auto Installer** | Auto-installs Git if missing, clones/updates `nobita329/Mpanel`, verifies `menu.sh`, and launches the Mpanel menu |
| **4** | **vPanel Pro Auto Installer** | Auto-installs Git if missing, clones/updates `nobita329/vpanel-pro`, verifies `install.sh`, and runs the installer |
| **C** | **Credits & Project Info** | Displays attribution for NOVA STUDIO and SPARK TECH \| SKA |
| **0** | **Exit VPS Panel Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (auto-installed if missing on Debian/Ubuntu)

---

## Credits

- **Main Credit (All Panels Creator & Developer):** **NOVA STUDIO** (`nobita329`)
- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
