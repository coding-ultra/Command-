# Tailscale VPN Manager — SPARK TECH | SKA

Automated CLI installer and manager for **Tailscale** on **Ubuntu** and **Debian** (including LXC/container VPS environments), featuring a Neon Cyber UI, automatic userspace networking fallback, Tailscale SSH setup, live service controls, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Tailscale-VPN%20%2B%20SSH-242424?style=flat-square&logo=tailscale&logoColor=white)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/tailscale/tailscale.sh)
```

---

## Folder Structure

```text
tool/tailscale/
├── tailscale.sh     # Tailscale VPN Manager (Auto Userspace Fix + SSH)
└── README.md        # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install Tailscale** | Installs Tailscale, runs `tailscale up`, auto-applies `--tun=userspace-networking` if no auth link appears, and enables `tailscale up --ssh` after login |
| **`[2]`** | **Tailscale Service Controls** | Start, Stop, Restart, Live Logs (`journalctl`), Status & IP check, and manual Userspace Fix & Re-Auth |
| **`[3]`** | **Uninstall Tailscale** | Stops & disables `tailscaled`, purges package, removes unused dependencies, and cleans all data/config directories |
| **`[0]`** | **Exit Tailscale Manager** | Closes the session cleanly |

---

## Features

- **Automatic Userspace Fallback:** Detects when standard kernel TUN is unavailable (common on LXC/NAT VPS) and automatically updates `/etc/default/tailscaled` with `FLAGS="--tun=userspace-networking"`, restarts `tailscaled`, and retries authentication without manual `nano` editing.
- **Auto Tailscale SSH:** Automatically enables `tailscale up --ssh` once browser authorization completes.
- **Live Telemetry:** Shows `tailscaled` service status, assigned Tailscale IPv4 address, and active network mode (`Standard` or `Userspace`).

---

## Requirements

- Root (`sudo`) access on an Ubuntu or Debian VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
- **Upstream Tool:** [tailscale/tailscale](https://github.com/tailscale/tailscale)
