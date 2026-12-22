# Unified Dashboard Hub — SPARK TECH | SKA

All-in-one responsive Neon Cyber CLI launcher for **MythicalDash v3** and **Kubek Server Control Center**. Features automatic terminal-width adjustment for mobile & PC terminals, live system telemetry, syntax-verified script fetching, and clean session management.

![Hub UI](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Dashboards-00A8E8?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/dash/run.sh)
~~~

---

## Folder Structure

~~~text
dash/
├── run.sh                   # Unified Dashboard Hub
├── README.md                # Hub Documentation
├── Mythicaldash/
│   └── mythicaldashv3       # MythicalDash v3 Installer
└── kubek/
    ├── install.sh           # Kubek Server Control Center (Docker)
    └── README.md            # Kubek Documentation
~~~

---

## Available Dashboards

| Option | Dashboard | Details |
| :--- | :--- | :--- |
| **1** | **MythicalDash v3** | Launches `dash/Mythicaldash/mythicaldashv3` (Client Area Dashboard) |
| **2** | **Kubek Control Center** | Launches `dash/kubek/install.sh` (Docker Minecraft Dashboard, Console & Live Logs) |
| **0** | **Exit Dashboard Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (`Ubuntu` / `Debian` recommended)
- `curl` installed on the server (auto-installed if missing)

---

## Credits

- **Unified Hub & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
