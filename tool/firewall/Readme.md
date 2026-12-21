# Ultimate Firewall Suite — SPARK TECH | SKA

Automated CLI firewall and security manager for **Ubuntu**, **Debian**, and **RHEL/CentOS** VPS environments, featuring a Neon Cyber UI, live system telemetry, **UFW**, **IPTables Deep Security**, **Firewalld**, **HTTP Layer 7 Web Filtering**, **Fail2ban**, and real-time network traffic monitoring.

![OS](https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian%20%7C%20RHEL-00A8E8?style=flat-square)
![Tool](https://img.shields.io/badge/Firewall-Suite%20v8.0-FF3B30?style=flat-square)
![Brand](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/firewall/firewall.sh)
~~~

---

## Folder Structure

~~~text
tool/firewall/
├── firewall.sh   # Ultimate Firewall Suite v8.0
└── README.md     # Documentation
~~~

---

## Menu Options

| Option | Action | Details |
| :--- | :--- | :--- |
| **1** | **UFW Management** | Install/enable UFW (`22`, `80`, `443`), open/close custom ports, toggle logging, verbose status, and reset defaults |
| **2** | **IPTables Deep Security** | Safe SSH-first secure baseline, SYN flood shield, port scan detection, SSH brute-force limiting, GeoIP country blocking, IP whitelist/blacklist, and persistent rule saving |
| **3** | **Firewalld Manager** | Start/stop `firewalld`, add/remove services and ports, make runtime rules permanent, or switch back to IPTables |
| **4** | **HTTP Web Filter** | Rate limiting on ports `80`/`443`, connection limits, and Layer 7 filtering for bad bots, scanners, SQLi, and XSS patterns |
| **5** | **Fail2ban Integration** | Install and configure Fail2ban jails (`sshd`, Apache, Nginx), view banned IPs, unban IPs, and watch live logs |
| **6** | **View Firewall Status** | Displays active numbered IPTables rules and packet counters |
| **7** | **Network Statistics** | Displays network interface counters and active listening/established sockets (`ss -tunap`) |
| **0** | **Exit Firewall Suite** | Closes the session cleanly |

---

## Requirements

- Root (`sudo`) access on a Linux VPS (Ubuntu, Debian, CentOS, RHEL)
- `curl` installed on the server

---

## Credits

- **Manager & Scripts:** SPARK TECH | SKA (`coding-ultra/Command-`)
