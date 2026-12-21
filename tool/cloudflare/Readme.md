# Cloudflared Tunnel Manager — SPARK TECH | SKA

Automated CLI installer and manager for **Cloudflare Tunnel (`cloudflared`)** on **Ubuntu** and **Debian**, featuring a Neon Cyber UI, dual installation modes (**Systemd** & **Detached Screen HTTP/2**), automatic token extraction, live service controls, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Cloudflare-Tunnel%20v3.0-F38020?style=flat-square&logo=cloudflare&logoColor=white)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/cloudflare/cloudflare.sh)
```

---

## Folder Structure

```text
tool/cloudflare/
├── cloudflare.sh    # Cloudflared Tunnel Manager (Installer 1 & 2)
└── README.md        # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install Cloudflared** | Opens sub-menu: **Installer 1** (APT Repo + Systemd Service) & **Installer 2** (Latest GitHub Binary + Public v2 Repo + Detached `screen` `cf` running `--protocol http2`) |
| **`[2]`** | **Cloudflared Service Controls** | Start, Stop, Restart, Live Logs, and Detailed Status (auto-detects Systemd & Screen modes) |
| **`[3]`** | **Uninstall Cloudflared** | Stops service & screen session, removes binary/package, APT repos, keyrings, and logs |
| **`[0]`** | **Exit Cloudflare Manager** | Closes the session cleanly |

---

## Features

- **Smart Token Cleaner:** Paste either a raw tunnel token (`eyJh...`) or the full `sudo cloudflared service install <token>` command—the prefix is stripped automatically.
- **Detached Background Screen:** Installer 2 runs `cloudflared tunnel run --protocol http2 --token <token>` inside a background `screen` session (`cf`) without hijacking your terminal.
- **Live Telemetry:** Displays real-time tunnel status, architecture, PID, and active mode (`Systemd` or `Screen`).

---

## Requirements

- Root (`sudo`) access on an Ubuntu or Debian VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
- **Upstream Tool:** [cloudflare/cloudflared](https://github.com/cloudflare/cloudflared)
