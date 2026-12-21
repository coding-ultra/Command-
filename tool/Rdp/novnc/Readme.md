# RDP + noVNC Control Panel — SPARK TECH | SKA

Automated CLI installer and desktop manager for **XFCE4 + xRDP + TigerVNC + noVNC** on **Ubuntu** and **Debian** VPS environments, featuring a Neon Cyber UI, live service telemetry, browser/app installer, built-in RDP user manager, live logs, and a clean uninstaller.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Desktop-RDP%20%2B%20noVNC%20v2.0-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/Rdp/novnc/novnc.sh)
```

---

## Folder Structure

```text
tool/Rdp/novnc/
├── novnc.sh      # RDP + noVNC Desktop Control Panel
└── README.md     # Documentation
```

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **`[1]`** | **Install Desktop + RDP + noVNC** | Installs XFCE4, xRDP, TigerVNC (`:1`), noVNC (`websockify` systemd service), configures firewall ports (`3389`, `6080`, `5901`), and optionally installs browsers |
| **`[2]`** | **Start Services** | Starts `xrdp`, TigerVNC (`:1`), and `novnc` |
| **`[3]`** | **Stop Services** | Stops `xrdp`, `novnc`, and kills TigerVNC (`:1`) |
| **`[4]`** | **Restart Services** | Restarts all desktop services cleanly |
| **`[5]`** | **Service Status & Live Logs** | Shows active status, listening ports (`3389`/`6080`/`5901`), and live `xrdp`/`novnc` logs |
| **`[6]`** | **Change VNC Password** | Updates TigerVNC password using `vncpasswd` |
| **`[7]`** | **Install Browsers & Apps** | Installs Google Chrome, Chromium, Discord, Discord Canary, optional Brave & Snap Store with `--no-sandbox` fixes and desktop shortcuts |
| **`[8]`** | **RDP User Manager** | Create RDP users (with XFCE `.xsession`), change passwords, list users, or delete users |
| **`[9]`** | **Uninstall All RDP & VNC** | Stops services and purges XFCE4, xRDP, TigerVNC, noVNC, browsers, configs, and desktop icons |
| **`[0]`** | **Exit RDP Control Panel** | Closes the session cleanly |

---

## Connection Ports

- **RDP (xRDP):** `<SERVER_IP>:3389`
- **noVNC Browser:** `http://<SERVER_IP>:6080/vnc.html`
- **Direct VNC:** `<SERVER_IP>:5901` (Default password: `root` — change via Option `[6]`)

---

## Requirements

- Root (`sudo`) access on an Ubuntu or Debian VPS
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** [SPARK TECH | SKA (`coding-ultra/Command-`)](https://github.com/coding-ultra/Command-)
