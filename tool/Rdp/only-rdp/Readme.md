# Ubuntu & Debian RDP Manager — SPARK TECH | SKA

Automated CLI installer and manager for **xRDP + XFCE4** with **automatic OS detection** for **Ubuntu** and **Debian (11/12/13)**, featuring a Neon Cyber UI, OS-specific configuration fixes, browser installer, Tailscale VPN setup, service controls, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%2011%2F12%2F13-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Desktop-Only%20RDP%20(xRDP)-9B51E0?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-00D26A?style=flat-square)

---

## Command

```bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/Rdp/only-rdp/rdp.sh)
```

---

## Folder Structure

```text
tool/Rdp/only-rdp/
├── rdp.sh        # Auto-Detect Ubuntu & Debian RDP Manager
└── README.md     # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install Full RDP (xRDP + XFCE)** | Auto-detects **Ubuntu** (strict APT + `.xsessionrc` DBUS fix + UFW) or **Debian** (debconf keyboard preseed + `Xwrapper` + `polkit` colord fix) and sets up xRDP on port `3389` |
| **`[2]`** | **Web Browsers Installer** | Install Google Chrome, Firefox / Firefox ESR (OS-aware), or Brave Browser with `--no-sandbox` fixes |
| **`[3]`** | **Install Tailscale (VPN)** | Installs Tailscale with automatic userspace-networking fallback for private RDP access |
| **`[4]`** | **xRDP Service Controls** | Start, Stop, Restart, Live Logs (`journalctl`), and Port `3389` listener check |
| **`[5]`** | **System Full Update & Cleanup** | Runs `apt update`, `apt upgrade`, `autoremove`, and `clean` |
| **`[6]`** | **Uninstall RDP & XFCE** | Stops `xrdp`, purges xRDP & XFCE4 packages, and removes session/polkit configs |
| **`[0]`** | **Exit RDP Manager** | Closes the session cleanly |

---

## Connection Info

- **RDP Address:** `<SERVER_IP>:3389`
- **Default Login User:** `root` (or any regular Linux user)

---

## Requirements

- Root (`sudo`) access on an **Ubuntu** or **Debian (11/12/13)** VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
