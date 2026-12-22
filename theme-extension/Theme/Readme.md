# Pterodactyl Theme UI Manager — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber manager for **Pterodactyl Panel Themes** (Blueprint + **Arix** + **Stark**). Features a 10-second colorful rocket fireworks startup animation, alphabetically sorted (A–Z) theme list, automatic Blueprint status detection, and adaptive 1/2-column layout for mobile and PC terminals.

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

| # | Theme Name | Type | # | Theme Name | Type |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **01** | **Abyss Purple** | Blueprint | **12** | **Lemem Theme** | Blueprint |
| **02** | **Amber Abyss** | Blueprint | **13** | **M3Dactyl** | Blueprint |
| **03** | **Arix** | Custom (`KVM/LXC` & `Docker`) | **14** | **Nebula** | Blueprint |
| **04** | **Better Admin** | Blueprint | **15** | **Night Admin** | Blueprint |
| **05** | **Blue Tables** | Blueprint | **16** | **Recolor** | Blueprint |
| **06** | **Catppuccindactyl** | Blueprint | **17** | **Refresh Theme** | Blueprint |
| **07** | **Crimson Abyss** | Blueprint | **18** | **Slate** | Blueprint |
| **08** | **Darkenate** | Blueprint | **19** | **Slice** | Blueprint |
| **09** | **Emerald Abyss** | Blueprint | **20** | **Stark** | Custom Installer |
| **10** | **Euphoria Theme** | Blueprint | **21** | **Ultra Dark Admin** | Blueprint |
| **11** | **Kaelix Prime** | Blueprint | **22** | **XL Panel Theme** | Blueprint |

### Custom Installer Details
- **Arix (`[03]`):**
  1. **Installer 1 (For KVM/LXC VPS)** — `https://arix.vizion.cyou`
  2. **Installer 2 (For Docker VPS)** — `https://arix1.skacloud.qzz.io`
- **Stark (`[20]`):**
  - Direct Stark Theme Installer — `https://stark.vizion.cyou`

---

## Key Features

- **10-Second Fireworks Intro:** Colorful multi-ring rocket fireworks animation on launch
- **A–Z Title Case Catalog:** All 22 themes cleanly formatted in alphabetical order
- **Live Status Detection:** Automatically detects installed Blueprint extensions (`●` On / `○` Off / `✦` Custom)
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
