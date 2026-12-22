# Pterodactyl Theme, Extension & Blueprint Hub — SPARK TECH | SKA

All-in-one responsive Neon Cyber CLI launcher for managing **Blueprint Framework**, **22 Pterodactyl Themes** (Blueprint + Arix + Stark), and **65 Blueprint Extensions** with batch multi-select support.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Pterodactyl--Addons-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/run.sh)
~~~

---

## Folder Structure

~~~text
theme-extension/
├── run.sh               # Unified Addons Hub (Neon Cyber UI)
├── README.md            # Hub Documentation
├── blueprint/
│   ├── install.sh       # Blueprint Framework Manager (Install • Downgrade • Uninstall)
│   └── README.md
├── Theme/
│   ├── UI/              # Blueprint (.blueprint) theme packages
│   ├── install.sh       # Theme UI Manager (22 Themes + 10s Fireworks Intro)
│   └── README.md
└── Extension/
    ├── PX/              # Blueprint (.blueprint) extension packages
    ├── install.sh       # Extension PX Manager (65 Extensions + 10s Train Intro)
    └── README.md
~~~

---

## Available Modules

| Option | Module | Path | Highlights |
| :--- | :--- | :--- | :--- |
| **1** | **Blueprint Framework** | `blueprint/install.sh` | Live stable release picker, safe downgrade/switch (`.env` backup), repair & clean stock restore |
| **2** | **Theme UI Manager** | `Theme/install.sh` | 22 A–Z themes (20 Blueprint + **Arix** KVM/Docker + **Stark**) with 10s rocket fireworks intro |
| **3** | **Extension PX Manager** | `Extension/install.sh` | 65 A–Z Blueprint extensions with batch multi-select/range support & 10s Cyber Express Train intro |
| **0** | **Exit Addons Hub** | — | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` recommended)
- Pterodactyl Panel installed at `/var/www/pterodactyl`
- `curl` installed (auto-installed if missing)

---

## Credits

- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
