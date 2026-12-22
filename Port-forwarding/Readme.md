# Unified Port-Forwarding Hub — SPARK TECH | SKA

All-in-one responsive Neon Cyber CLI launcher for **Localtonet**, **Playit.gg**, and **fxTunnel**. Features automatic terminal-width adjustment for mobile & PC terminals, live system telemetry, syntax-verified script fetching, and clean session management.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Port--Forwarding-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/Port-forwarding/run.sh)
~~~

---

## Folder Structure

~~~text
Port-forwarding/
├── run.sh                 # Unified Port-Forwarding Hub
├── README.md              # Hub Documentation
├── localnet/
│   ├── install.sh         # Localtonet Control Panel
│   └── README.md          # Localtonet Documentation
├── Playitgg/
│   ├── install.sh         # Playit.gg Control Panel
│   └── README.md          # Playit.gg Documentation
└── FXTUNNEL/
    ├── install.sh         # fxTunnel Control Panel
    └── README.md          # fxTunnel Documentation
~~~

---

## Available Modules

| Option | Tool | Details |
| :--- | :--- | :--- |
| **1** | **Localtonet Panel** | Launches `Port-forwarding/localnet/install.sh` (Official CLI, Auth-Token & TCP Tunnel) |
| **2** | **PlayitGG Panel** | Launches `Port-forwarding/Playitgg/install.sh` (APT Repo, Setup, Status & Uninstall) |
| **3** | **fxTunnel Panel** | Launches `Port-forwarding/FXTUNNEL/install.sh` (Core CLI, Persistent `systemd` Tunnel & Status) |
| **0** | **Exit Hub** | Closes the session cleanly |

---

## Requirements

- Linux terminal (`Ubuntu` / `Debian` / Termux or SSH) with `curl` installed (auto-installed if missing)
- Root (`sudo`) access recommended for `Playitgg` and `FXTUNNEL` `systemd` services

---

## Credits

- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
