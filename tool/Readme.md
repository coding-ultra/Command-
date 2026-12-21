# SPARK TECH | SKA — All-in-One VPS Tool Hub

Unified CLI launcher for managing **RDP/noVNC**, **Cloudflare Tunnels**, **Firewall & Fail2ban**, **SSH Root Access**, **Tailscale**, **Telebit**, **ZeroTier**, **SSHX**, and **Live VPS Info & GeoIP** from a single command.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%20%7C%20RHEL-00A8E8?style=flat-square)
![Modules](https://img.shields.io/badge/Modules-9%20Tools-00D26A?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/run.sh)
~~~

---

## Folder Structure

~~~text
tool/
├── run.sh                # Unified Main Tool Hub (All 9 Tools)
├── README.md             # Hub Documentation
├── Rdp/                  # RDP + noVNC & Auto Ubuntu/Debian Only-RDP Hub
├── cloudflare/           # Cloudflared Tunnel Manager (Systemd & Screen HTTP2)
├── firewall/             # Ultimate Firewall Suite (UFW, IPTables, Firewalld, Fail2ban)
├── root/                 # SSH Root Access & Security Control
├── tailscale/            # Tailscale VPN Manager (Auto Userspace Fix + SSH)
├── telebit/              # Telebit HTTP & TCP Tunnel Manager
└── zerotier/             # ZeroTier VPN Control Panel
~~~

---

## Included Tools

| Option | Tool | Overview |
| :--- | :--- | :--- |
| **1** | **RDP Hub (noVNC & Only-RDP)** | Launches unified RDP Hub for XFCE + xRDP + TigerVNC + noVNC or Auto OS Only-RDP |
| **2** | **Cloudflare Tunnel Manager** | Systemd & Detached Screen (HTTP2) installers, auto token cleaner, and live logs |
| **3** | **Ultimate Firewall Suite** | UFW, IPTables Deep Security, Firewalld, HTTP Layer 7 Filter, and Fail2ban |
| **4** | **SSH Root Access Manager** | Enable root/password auth, cloud-init override, key-only lockdown, and config backup |
| **5** | **Tailscale VPN Manager** | Auto userspace-networking fallback, Tailscale SSH, and service controls |
| **6** | **Telebit Tunnel Manager** | HTTP & TCP port forwarding tunnel setup and service controls |
| **7** | **ZeroTier Control Panel** | Install, join/leave networks, view node status, and live logs |
| **8** | **SSHX Web Terminal** | Instant shareable collaborative browser terminal (`sshx.io`) |
| **9** | **VPS Information & GeoIP** | Displays Public IPv4, Public IPv6, Private IP, Country/City, ISP/ASN, CPU, RAM, Disk, and Virtualization |
| **0** | **Exit Tool Hub** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access recommended for system and service tools
- `curl` (auto-installed if missing)

---

## Credits

- **Maintainer:** SPARK TECH | SKA (`coding-ultra/Command-`)
