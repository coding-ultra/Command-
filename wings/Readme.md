<div align="center">

# ✦ SPARK TECH | SKA — Control Panel v3.0 ✦

**All-in-One Automated Pterodactyl Wings, SSL, Database & Debug Manager**

![Platform](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00E5FF?style=for-the-badge&logo=linux&logoColor=white)
![Shell](https://img.shields.io/badge/Built%20With-Bash-9D4EDD?style=for-the-badge&logo=gnu-bash&logoColor=white)
![Architecture](https://img.shields.io/badge/Arch-amd64%20%7C%20arm64-00C853?style=for-the-badge)
![License](https://img.shields.io/badge/Brand-SPARK%20TECH%20%7C%20SKA-FF007F?style=for-the-badge)

</div>

---

## Quick Run (One-Click Copy)

Run the following command as `root` or with `sudo` on your VPS:

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/wings/run.sh](https://raw.githubusercontent.com/coding-ultra/Command-/main/wings/run.sh))
```

> **Tip:** Click the copy icon in the top-right corner of the code block above to copy the command instantly.

---

## Key Features

| Module | Description |
| :--- | :--- |
| **[1] SSL & Network Setup** | Auto-detects server Public IPv4, installs MySQL/MariaDB, and provisions free Let's Encrypt SSL certificates via Certbot + Nginx. |
| **[2] Wings Node Setup (`wings.sh`)** | Complete Pterodactyl Wings installation + interactive 4-field node configuration with review & selective error editing. |
| **[3] Database Manager (`database`)** | Automated MariaDB installation, remote user creation (`%`), `bind-address = 0.0.0.0` configuration, and UFW port `3306` setup. |
| **[4] Wings Service Control** | Live daemon status bar (`RUNNING` / `STOPPED`) with one-click **Start**, **Stop**, **Restart**, and detailed status view. |
| **[5] Wings Logs & Debug** | Built-in `wings --debug` runner (auto-handles port conflicts), filtered error scanner, live `journalctl` streaming, and system diagnostics. |
| **[6] Uninstall Wings (Panel-Safe)** | Cleanly removes Wings binaries, systemd unit, and Docker cache without touching Pterodactyl Panel files. Includes optional DB removal. |

---

## Detailed Capabilities

### Modern Neon CLI Interface
* 3D Shadow ASCII startup splash animation with smooth loading bar.
* Live system telemetry bar showing **Online Status**, **Hostname**, and **RAM Usage**.
* Real-time Braille spinners (`⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏`) and percentage progress bars for every task.
* Clean, emoji-free terminal UI optimized for both desktop SSH and mobile Termux screens.

### All-in-One Wings Installer & Configurator
* Auto-detects CPU architecture (`x86_64` → `amd64` / `aarch64` → `arm64`).
* Installs Docker Engine (skips reinstall if already present) and configures GRUB `swapaccount=1` safely (LXC/container friendly).
* Downloads the latest Pterodactyl Wings release, creates `wings.service`, generates 4096-bit self-signed SSL certificates in `/etc/certs/wing/`, and installs the `wing` helper CLI.
* **Interactive Config Builder:** Prompts for `Node UUID`, `Token ID`, `Token`, and `Panel URL`, then displays a full review screen. Press `y` to write `/etc/pterodactyl/config.yml` and start Wings, or press `n` to fix only a specific field (`1-4`).

### Advanced Wings Debug & Diagnostics
* **Conflict-Free Debug Mode:** Automatically stops background `wings.service` before running `wings --debug`, and restores it safely when you press `Ctrl+C`.
* **Smart Error Filter:** Scans recent logs specifically for `error`, `fatal`, `warn`, `tls`, `certificate`, `token`, `bind`, and `timeout` issues.
* **Quick Diagnostics:** Checks Docker status, Wings status, `/etc/pterodactyl/config.yml`, SSL certificates, and active listeners on ports `8080` & `2022`.

---

## Repository Structure

```text
wings/
├── run.sh       # Main SPARK TECH | SKA Control Panel menu
├── wings.sh     # All-in-One Pterodactyl Wings Installer & Node Configurator
└── database     # Auto MariaDB / Remote Database Setup module
```

---

## Requirements

* **OS:** Ubuntu 20.04 / 22.04 / 24.04 or Debian 11 / 12 / 13
* **Privileges:** `root` or `sudo` access
* **Packages:** `curl`, `bash` (pre-installed on most Linux VPS images)

---

## Useful Helper Command

After installing Wings, run `wing` anywhere in your terminal to view quick service commands:

```bash
wing
```

---

<div align="center">

**Powered by SPARK TECH | SKA**

</div>
