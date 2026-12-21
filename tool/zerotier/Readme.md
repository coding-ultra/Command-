# ZeroTier Control Panel — SPARK TECH | SKA

Automated CLI installer and manager for **ZeroTier (`zerotier-one`)** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live node/network telemetry, service controls, network join/leave management, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/ZeroTier-VPN%20Manager-FFB441?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/zerotier/zerotier.sh)
```

---

## Folder Structure

```text
tool/zerotier/
├── zerotier.sh   # ZeroTier VPN Installer & Control Panel
└── README.md     # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install & Join Network** | Downloads & installs ZeroTier, starts `zerotier-one`, and joins your 16-character ZeroTier Network ID |
| **`[2]`** | **ZeroTier Service & Networks** | Start, Stop, Restart, Live Logs (`journalctl`), Status & Joined Network List, and Leave a Network |
| **`[3]`** | **Remove ZeroTier** | Stops & disables `zerotier-one`, purges the package, deletes `/var/lib/zerotier-one`, and cleans unused dependencies |
| **`[0]`** | **Exit ZeroTier Panel** | Closes the session cleanly |

---

## Features

- **Live Telemetry:** Displays real-time `zerotier-one` service status, assigned Node ID, and joined network count directly in the header.
- **Built-in Network Controls:** View node details, list connected networks, inspect live logs, or leave any network without memorizing CLI flags.
- **Clean Removal:** Completely purges ZeroTier packages along with `/var/lib/zerotier-one` identity and configuration data.

---

## Requirements

- Root (`sudo`) access on an Ubuntu or Debian VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
- **Upstream Tool:** [zerotier/ZeroTierOne](https://github.com/zerotier/ZeroTierOne)
