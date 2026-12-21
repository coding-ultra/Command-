# DPanel Manager — NOVA STUDIO | SPARK TECH | SKA

Automated CLI manager and Neon Cyber launcher for **DPanel**, created by **NOVA STUDIO**. Features Git auto-detection/setup, safe repository cloning and updating, syntax verification, live system telemetry, `Ctrl+C`-safe live log viewing, and full lifecycle management (`install`, `update`, `start`, `stop`, `restart`, `status`, `logs`, `reset-admin`, `uninstall`).

![Main Credit](https://img.shields.io/badge/Main%20Credit-NOVA%20STUDIO-F59E0B?style=flat-square)
![Installer](https://img.shields.io/badge/Installer%20By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel/Dpanel/install.sh)
~~~

---

## Folder Structure

~~~text
vpspanel/Dpanel/
├── install.sh    # DPanel Manager (Neon Cyber UI Launcher)
└── README.md     # Documentation & Credits
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install DPanel** | Runs `bash run.sh install` to set up DPanel |
| **2** | **Update DPanel** | Runs `bash run.sh update` to pull and update DPanel |
| **3** | **Start DPanel** | Runs `bash run.sh start` to start the service |
| **4** | **Stop DPanel** | Runs `bash run.sh stop` to stop the service |
| **5** | **Restart DPanel** | Runs `bash run.sh restart` to restart the service |
| **6** | **Check Status** | Runs `bash run.sh status` for service health information |
| **7** | **View Logs** | Runs `bash run.sh logs` (press `Ctrl+C` anytime to return to the menu) |
| **8** | **Reset Admin** | Runs `bash run.sh reset-admin` to reset admin credentials |
| **9** | **Uninstall DPanel** | Prompts for confirmation and runs `bash run.sh uninstall` |
| **C** | **Credits & Project Info** | Displays attribution for NOVA STUDIO and SPARK TECH \| SKA along with repository details |
| **0** | **Exit DPanel Manager** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (`git` is auto-installed if missing)

---

## Credits

- **Main Credit (DPanel Creator & Developer):** **NOVA STUDIO** (`https://github.com/nobita329/dpanel`)
- **Manager & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
