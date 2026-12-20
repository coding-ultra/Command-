# Pterodactyl V2 Wings Manager — SPARK TECH | SKA

Automated CLI installer and daemon manager for **Pterodactyl V2 Wings** on **Ubuntu** and **Debian** (`amd64`, `arm64`, `arm32`), featuring a Neon Cyber UI, live progress tracking, service controls, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Component](https://img.shields.io/badge/Pterodactyl-Wings%20V2-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/wings/V2/wings.sh)
```

---

## Folder Structure

```text
wings/V2/
├── wings.sh      # Pterodactyl V2 Wings Installer & Manager
└── README.md     # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install Pterodactyl V2 Wings** | Installs Docker, configures GRUB (`swapaccount=1`), downloads Wings binary, sets up `wings.service`, generates 4096-bit SSL certs, and adds the `wing` helper command |
| **`[2]`** | **Wings Service Controls** | Start, Stop, Restart, Live Logs (`journalctl`), and Detailed Status |
| **`[3]`** | **Uninstall Wings Daemon** | Stops & disables `wings.service`, removes binary, helper, unit file, SSL certs, and optionally deletes `/etc/pterodactyl` |
| **`[0]`** | **Exit Wings Manager** | Closes the session cleanly |

---

## Paths & Configuration

- **Wings Binary:** `/usr/local/bin/wings`
- **Config Directory:** `/etc/pterodactyl/`
- **Systemd Service:** `/etc/systemd/system/wings.service`
- **SSL Certificates:** `/etc/certs/wing/` (`fullchain.pem` & `privkey.pem`)
- **Helper Command:** `/usr/local/bin/wing`

---

## Requirements

- Root (`sudo`) access on a supported Linux VPS (Ubuntu / Debian)
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
- **Upstream Daemon:** [pterodactyl/wings](https://github.com/pterodactyl/wings)
