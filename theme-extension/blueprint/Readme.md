# Pterodactyl Blueprint Framework Manager — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for the **Pterodactyl Blueprint Framework**. Fetches all live stable releases from GitHub, supports clean version switching & downgrading (with automatic `.env` backup), repairs existing installations, and restores clean stock Pterodactyl on uninstall.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Blueprint--Framework-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/blueprint/install.sh)
~~~

---

## Folder Structure

~~~text
theme-extension/blueprint/
├── install.sh    # Blueprint Framework Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Blueprint** | Fetches live stable GitHub releases, auto-installs Node.js 20, Yarn & dependencies, configures `.blueprintrc`, and installs your chosen version |
| **2** | **Downgrade / Switch Version** | Switch between any stable versions using **Clean Switch** (backs up `.env`, restores stock Pterodactyl, installs target version) or **Fast In-Place Overwrite** |
| **3** | **View All Stable Versions** | Displays all live Blueprint Framework releases with release dates, `[LATEST]` & `[INSTALLED]` tags |
| **4** | **Repair / Rerun Blueprint** | Runs `blueprint -rerun-install` inside `/var/www/pterodactyl` |
| **5** | **Uninstall Blueprint** | Backs up `.env`, removes Blueprint core files & CLI, restores clean stock Pterodactyl files, and rebuilds cache/permissions |
| **0** | **Exit Panel** | Closes the session cleanly |

---

## Key Features

- **Live Stable Release Picker:** Dynamically pulls stable releases directly from `BlueprintFramework/framework` on GitHub
- **Safe Downgrade Support:** Clean Switch mode preserves `.env`, database, servers, and users while rolling back cleanly to an older version
- **Auto Environment Setup:** Automatically installs missing dependencies (`curl`, `wget`, `unzip`, `zip`, `git`, `jq`), Node.js 20, and Yarn
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` recommended)
- Pterodactyl Panel installed at `/var/www/pterodactyl`

---

## Credits

- **Blueprint Framework Manager & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
