# SPARK TECH | SKA — Server & Panel Command Hub

Automated Bash installers and CLI managers for **MythicalDash (V3 & V4)** and **Pterodactyl Wings (V1 & V2)** on **Ubuntu** and **Debian** VPS environments.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Shell](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnu-bash&logoColor=white)
![PHP](https://img.shields.io/badge/PHP-8.3-777BB4?style=flat-square&logo=php&logoColor=white)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Quick Launch Commands


```bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/wings/run.sh)
```

---

## Repository Layout

```text
Command-/
├── README.md
├── dash/
│   └── Mythicaldash/
│       ├── run.sh            # Unified MythicalDash Hub (V3 & V4)
│       ├── mythicaldashv3    # MythicalDash v3.2.3 Manager (PHP 8.3)
│       ├── mythicaldashv4    # MythicalDash v4 Remastered Manager (PHP 8.3)
│       └── README.md         # MythicalDash documentation
└── wings/
    ├── V1/
    │   └── run.sh            # Pterodactyl Wings V1 Manager
    └── V2/
        ├── wings.sh          # Pterodactyl Wings V2 Installer & Manager
        └── README.md         # Wings V2 documentation
```

---

## Modules

| Module | Path | Overview |
| :--- | :--- | :--- |
| **MythicalDash Hub** | `dash/Mythicaldash/run.sh` | Fetches latest V3/V4 scripts, cleans copy-paste artifacts, runs syntax checks, and launches the selected manager |
| **MythicalDash V3** | `dash/Mythicaldash/mythicaldashv3` | Auto-detects Ubuntu/Debian, configures PHP 8.3, Nginx, MariaDB, Redis, and verified DB removal |
| **MythicalDash V4** | `dash/Mythicaldash/mythicaldashv4` | Installs remastered V4 stack, Nginx reverse proxy, cron runners, and verified DB removal |
| **Wings V1** | `wings/V1/run.sh` | Pterodactyl Wings V1 setup and management |
| **Wings V2** | `wings/V2/wings.sh` | Installs Docker Engine, GRUB `swapaccount=1`, Wings binary, systemd unit, SSL certs, service controls, and uninstaller |

---

## Requirements & Notes

- **OS:** Ubuntu or Debian (including Debian 13 Trixie) with root (`sudo`) access and `curl` installed.
- **Database Password:** Enter **`1234`** when prompted during MythicalDash setup (change it afterward for production use).
- **Cloudflare SSL:** Self-signed 4096-bit certificates are generated locally; set Cloudflare **SSL/TLS mode to `Full`** (not `Flexible`).

---

## Credits

- **Maintainer:** [SPARK TECH | SKA (`coding-ultra`)](https://github.com/coding-ultra/Command-)
- **Upstream Projects:** [MythicalLTD/MythicalDash](https://github.com/MythicalLTD/MythicalDash) • [pterodactyl/wings](https://github.com/pterodactyl/wings)
````
