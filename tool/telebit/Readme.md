# Telebit Tunnel Manager — SPARK TECH | SKA

Automated CLI installer and tunnel manager for **Telebit** on **Ubuntu**, **Debian**, **Kali**, **Linux Mint**, **Fedora**, **CentOS**, and **RHEL**, featuring a Neon Cyber UI, automatic OS dependency setup, HTTP/TCP port forwarding controls, live logs, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%20%7C%20RHEL-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Telebit-HTTP%20%26%20TCP%20Tunnel-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/telebit/telebit.sh)
~~~

---

## Folder Structure

~~~text
tool/telebit/
├── telebit.sh    # Telebit Tunnel Installer & Manager
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **Install Telebit** | Detects OS (`apt`/`dnf`), installs `curl`, runs the official Telebit installer, and exposes your chosen local HTTP port (default `8080`) |
| **2** | **Telebit Controls & Ports** | Start, Stop, Restart, expose new HTTP/TCP ports, check active tunnels/status, and view live logs |
| **3** | **Uninstall Telebit** | Stops running services/processes and removes Telebit binaries, directories, configs, and systemd units |
| **0** | **Exit Telebit Manager** | Closes the session cleanly |

---

## Requirements

- Supported Linux VPS (Ubuntu, Debian, Kali, Mint, Fedora, CentOS, RHEL)
- `curl` (auto-installed if missing)

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
- **Upstream Tool:** [Telebit](https://get.telebit.io/)
