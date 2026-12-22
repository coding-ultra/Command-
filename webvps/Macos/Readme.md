# macOS Docker Control Center — SPARK TECH | SKA

Automated CLI installer and responsive Neon Cyber control panel for **macOS** (`docker.io/dockurr/macos`) via Docker. Supports selectable macOS editions (**11 Big Sur** through **15 Sequoia**), default (`8006`) or custom Web Viewer port with port conflict checking, customizable RAM/CPU/Disk and storage path, KVM detection, auto-Docker setup (`Ubuntu`, `Debian`, `Alpine`, `Fedora`), live logs, and clean uninstallation.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-WebVPS--macOS-00A8E8?style=flat-square)
![Runtime](https://img.shields.io/badge/Runtime-Docker-2ECC71?style=flat-square)

---

## Command

### Ubuntu / Debian / Fedora
~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/Macos/install.sh)
~~~

### Alpine Linux
~~~bash
apk add --no-cache bash curl && bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps/Macos/install.sh)
~~~

---

## Folder Structure

~~~text
webvps/Macos/
├── install.sh    # macOS Control Center (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install macOS** | Choose macOS 11–15, configure port (`8006` or custom), RAM, CPU, Disk & storage directory, auto-install Docker, and deploy |
| **2** | **Start macOS** | Turns ON the `macos` Docker container |
| **3** | **Stop macOS** | Safely shuts down the `macos` container (`120s` graceful timeout) |
| **4** | **Restart macOS** | Gracefully restarts the `macos` container |
| **5** | **Access Info & Live Logs** | Displays Web Viewer URL, version, resources, storage path, and streams live container logs (`Ctrl+C` returns to menu) |
| **6** | **Uninstall macOS** | Removes the `macos` container, saved configs, and optionally wipes the macOS storage directory |
| **0** | **Exit Control Center** | Closes the session cleanly |

---

## Supported macOS Versions

| # | Edition | `VERSION` Tag |
| :--- | :--- | :--- |
| **1** | **macOS 15 Sequoia** | `15` |
| **2** | **macOS 14 Sonoma** *(Default)* | `14` |
| **3** | **macOS 13 Ventura** | `13` |
| **4** | **macOS 12 Monterey** | `12` |
| **5** | **macOS 11 Big Sur** | `11` |

---

## Key Features

- **KVM & Port Safety Checks:** Detects `/dev/kvm` and `/dev/net/tun` automatically (falls back to `KVM=N` if unavailable) and blocks port collisions before deployment
- **Auto Docker Setup:** Installs and starts Docker via `systemd`, `OpenRC`, or `service` if not already present
- **Live Status Monitoring:** Displays real-time `RUNNING`, `STOPPED`, or `OFF` container status alongside Docker, KVM, active port, and host RAM
- **Responsive UI:** Auto-adjusts box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server (`Ubuntu` / `Debian` / `Alpine` / `Fedora`)
- Docker (auto-installed if missing)
- `/dev/kvm` strongly recommended for smooth macOS performance
- Open firewall port for your selected Web Viewer port (default `8006`)

---

## Credits

- **macOS Control Center & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
