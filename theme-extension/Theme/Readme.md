# Pterodactyl Theme UI Manager — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber manager for **Pterodactyl Panel Themes** (Blueprint + Arix + Stark). Features a 10-second colorful rocket fireworks startup animation, alphabetical (A–Z) theme listing, automatic Blueprint status detection, and adaptive 1/2-column layout for mobile and PC terminals.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Pterodactyl--Themes-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/Theme/install.sh)
~~~

---

## Folder Structure

~~~text
theme-extension/Theme/
├── UI/           # Blueprint (.blueprint) theme packages
├── install.sh    # Pterodactyl Theme UI Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Included Themes (A–Z)

### Custom Installers (`✦`)
| Theme | Options / Details |
| :--- | :--- |
| **Arix** | **1.** Installer 1 (KVM/LXC VPS) • **2.** Installer 2 (Docker VPS) |
| **Stark** | Direct Stark Theme Installer |

### Blueprint Themes (`UI/`)
| # | Theme | # | Theme |
| :--- | :--- | :--- | :--- |
| **01** | `abysspurple` | **11** | `lememtheme` |
| **02** | `amberabyss` | **12** | `m3dactyl` |
| **03** | `BetterAdmin` | **13** | `nebula` |
| **04** | `bluetables` | **14** | `nightadmin` |
| **05** | `catppuccindactyl` | **15** | `recolor` |
| **06** | `crimsonabyss` | **16** | `refreshtheme` |
| **07** | `darkenate` | **17** | `slate` |
| **08** | `emeraldabyss` | **18** | `slice` |
| **09** | `euphoriatheme` | **19** | `ultradarkadmin` |
| **10** | `kaelixprime` | **20** | `xlpaneltheme` |

---

## Key Features

- **10-Second Fireworks Intro:** Colorful multi-ring rocket fireworks animation on launch
- **Live Status Detection:** Automatically detects installed Blueprint extensions (`●` Installed / `○` Not Installed / `✦` Custom)
- **Install & Uninstall Support:** One-click download, install (`blueprint -i`), and removal (`blueprint -r`)
- **Responsive UI:** Auto-adjusts terminal box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server with Pterodactyl installed at `/var/www/pterodactyl`
- **Blueprint Framework** installed (required for `.blueprint` themes)
- `curl` or `wget`

---

## Credits

- **Theme UI Manager & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
