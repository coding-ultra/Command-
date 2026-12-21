# SSH Root Access Manager — SPARK TECH | SKA

Automated CLI manager for **SSH Root Access & Security Control** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live SSH telemetry, cloud-init drop-in overrides, `sshd -t` syntax validation, root password management, and automatic config backup/restore.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/SSH-Root%20Access%20v3.1-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/root/root.sh](https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/root/root.sh))
```

---

## Folder Structure

```text
tool/root/
├── root.sh       # SSH Root Access & Security Manager
└── README.md     # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Enable Root & Password Auth** | Backs up `sshd_config`, sets `PermitRootLogin yes` & `PasswordAuthentication yes`, writes cloud-init override, validates, and reloads SSH |
| **`[2]`** | **Secure Lockdown (Key-Only)** | Disables root login and password authentication (`no`) for key-only access |
| **`[3]`** | **Set Root Password** | Change root password via Quick Hidden Input (`chpasswd`) or standard `passwd root` flow |
| **`[4]`** | **Restore SSH Backup** | Reverts `/etc/ssh/sshd_config.bak`, removes custom drop-in override, and reloads SSH |
| **`[0]`** | **Exit Root Access Manager** | Closes the session cleanly |

---

## Features

- **Cloud-Init Override Support:** Automatically manages `/etc/ssh/sshd_config.d/01-root-access.conf` so settings apply cleanly on Ubuntu 22.04/24.04/26.04 and cloud VPS providers.
- **Pre-Restart Validation:** Runs `sshd -t` before restarting the daemon to prevent SSH lockouts from invalid configs.
- **Auto Service Detection:** Automatically handles both `ssh` and `sshd` systemd services.
- **Live Telemetry:** Displays real-time SSH status, hostname, IP address, port, active sessions, `PermitRootLogin`, and `PasswordAuthentication` states.

---

## Requirements

- Root (`sudo`) access on an Ubuntu or Debian VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
