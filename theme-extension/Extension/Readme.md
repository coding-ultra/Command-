# Pterodactyl Extension Manager (PX) — SPARK TECH | SKA

Automated CLI batch installer and responsive Neon Cyber manager for **65 Pterodactyl Blueprint Extensions**. Features a 10-second Gaming Cyber Express Train startup animation, alphabetically sorted (A–Z) catalog, multi-select & range selection (`1 5 12` or `1-10`), live Blueprint status detection, and adaptive 1/2-column layout for mobile and PC terminals.

![Installer](https://img.shields.io/badge/By-SPARK%20TECH%20%7C%20SKA-9B51E0?style=flat-square)
![Category](https://img.shields.io/badge/Category-Pterodactyl--Extensions-00A8E8?style=flat-square)
![Total](https://img.shields.io/badge/Extensions-65%20Blueprints-2ECC71?style=flat-square)

---

## Command

~~~bash
bash <(curl -sSL https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/Extension/install.sh)
~~~

---

## Folder Structure

~~~text
theme-extension/Extension/
├── PX/           # Blueprint (.blueprint) extension packages
├── install.sh    # Pterodactyl Extension Manager (Neon Cyber UI)
└── README.md     # Documentation
~~~

---

## Controls & Multi-Select

| Input | Action |
| :--- | :--- |
| **`1 5 12`** or **`1,5,12`** | Toggle multiple extension IDs |
| **`1-10`** | Toggle a range of extension IDs |
| **`i`** | Batch install all selected extensions |
| **`r`** | Batch remove all selected extensions |
| **`a`** | Select all 65 extensions |
| **`c`** | Clear current selection |
| **`0`** | Exit Extension Manager |

---

## Included Extensions (A–Z)

| # | Extension Name | # | Extension Name |
| :--- | :--- | :--- | :--- |
| **01** | **Activity Purges** | **34** | **Ptero Panel Ban** |
| **02** | **Admin Audit Logs** | **35** | **Ptero RAM Burst** |
| **03** | **Auto Backups** | **36** | **Pull Files** |
| **04** | **Blue Announcements** | **37** | **Redirect** |
| **05** | **Config Editor** | **38** | **Resource Alerts** |
| **06** | **Console Logs** | **39** | **Resource Manager** |
| **07** | **Custom CSS** | **40** | **Saga Auto Suspension** |
| **08** | **Custom Server Sort** | **41** | **Saga Modpack Inst.** |
| **09** | **Database Import/Exp** | **42** | **Server Backgrounds** |
| **10** | **Egg Changer** | **43** | **Server Icon Importer** |
| **11** | **Hux Register** | **44** | **Server ID** |
| **12** | **Laravel Logs** | **45** | **Server Importer** |
| **13** | **Loader** | **46** | **Server Props Manager** |
| **14** | **Lyrdy Announce** | **47** | **Server Splitter** |
| **15** | **MC Logs** | **48** | **Show Node IDs** |
| **16** | **MC Player** | **49** | **Sidebar** |
| **17** | **MC Plugins** | **50** | **Simple Favicons** |
| **18** | **MC Tools** | **51** | **Simple Footers** |
| **19** | **MCP** | **52** | **Snowflakes** |
| **20** | **Minecraft Mod Mgr** | **53** | **Social Login** |
| **21** | **Minecraft Player Mgr** | **54** | **Startup Changer** |
| **22** | **Minecraft Plugin Mgr** | **55** | **Stats** |
| **23** | **Modrinth Browser** | **56** | **Subdomain Manager** |
| **24** | **Monaco Editor** | **57** | **Subdomains** |
| **25** | **MOTD Maker** | **58** | **Tawk.to** |
| **26** | **MySQL Auto Backup** | **59** | **Translations** |
| **27** | **No Pagination** | **60** | **Trash Bin** |
| **28** | **Node** | **61** | **URL Downloader** |
| **29** | **Panel Addr Override** | **62** | **Vanilla Tweaks** |
| **30** | **Player Listing** | **63** | **Version Changer** |
| **31** | **PStatistics** | **64** | **VM Info** |
| **32** | **Ptero CPU Burst** | **65** | **Votifier Tester** |
| **33** | **Ptero Monaco** | | |

---

## Key Features

- **10-Second Cyber Express Train Intro:** Gaming HUD animation with parallax stars, animated smoke, headlight beam, and dynamic speedometer on launch
- **A–Z Title Case Catalog:** All 65 Blueprint extensions sorted alphabetically
- **Batch Install & Remove:** Select multiple IDs or ranges and apply/remove them in one go with a final success/fail summary
- **Live Status Detection:** Automatically detects installed extensions (`●` On / `○` Off)
- **Responsive UI:** Auto-adjusts terminal box width (`tput cols`) for Termux, SSH, and PC terminals

---

## Requirements

- Root (`sudo`) access on a Linux server with Pterodactyl installed at `/var/www/pterodactyl`
- **Blueprint Framework** installed
- `curl` or `wget`

---

## Credits

- **Extension Manager & Neon Cyber UI:** **SPARK TECH | SKA** (`coding-ultra/Command-`)
