#!/usr/bin/env bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_firewall_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"          # Neon Magenta
C="\e[96m"          # Electric Cyan
B="\e[94m"          # Neon Blue
G="\e[92m"          # Neon Green
Y="\e[93m"          # Bright Yellow
R="\e[91m"          # Bright Red
W="\e[97m"          # Pure White
D="\e[90m"          # Dim Gray
V="\e[38;5;141m"    # Neon Violet
BOLD="\e[1m"
N="\e[0m"

# Exact 75-char Inner Box Width
HR=$(printf '═%.0s' {1..75})
THIN=$(printf '─%.0s' {1..71})
LINE=$(printf '─%.0s' {1..75})

# --- CONFIG & PATHS ---
DEFAULT_PORTS="22 80 443"
WHITELIST_FILE="/etc/firewall_whitelist"
BLACKLIST_FILE="/etc/firewall_blacklist"
GEOIP_DB="/usr/share/xt_geoip"
FAIL2BAN_JAIL="/etc/fail2ban/jail.local"
SERVER_IP=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ This script must be run as root! Use 'sudo bash $0'.${N}\n"
        exit 1
    fi
}

detect_server_ip() {
    SERVER_IP=$(curl -fsS --max-time 2 https://ifconfig.me 2>/dev/null || curl -fsS --max-time 2 https://icanhazip.com 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
    [[ -z "$SERVER_IP" ]] && SERVER_IP="Offline"
}

detect_firewall() {
    if systemctl is-active --quiet ufw 2>/dev/null || ufw status 2>/dev/null | grep -qi "Status: active"; then
        SYS_FW_TXT="UFW (Active)"
        SYS_FW_COL="$G"
    elif systemctl is-active --quiet firewalld 2>/dev/null; then
        SYS_FW_TXT="Firewalld (Active)"
        SYS_FW_COL="$G"
    elif command -v iptables >/dev/null 2>&1 && iptables -L -n >/dev/null 2>&1; then
        SYS_FW_TXT="IPTables (Active)"
        SYS_FW_COL="$Y"
    else
        SYS_FW_TXT="No Firewall"
        SYS_FW_COL="$R"
    fi
}

# Live System Telemetry
get_sys_info() {
    [[ -z "$SERVER_IP" ]] && detect_server_ip
    detect_firewall
    SYS_HOST=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo "server")
    SYS_UPTIME=$(uptime -p 2>/dev/null | sed 's/^up //' || uptime | awk '{print $3,$4}' | sed 's/,//')
    SYS_LOAD=$(uptime | awk -F'load average:' '{print $2}' | xargs)
    [[ -z "$SYS_LOAD" ]] && SYS_LOAD="N/A"
}

# Typing Effect
type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# Animated Module Transition
transition_anim() {
    local label="$1"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    printf "\e[?25l"
    echo ""
    for ((k=0; k<10; k++)); do
        local idx=$((k % ${#frames[@]}))
        printf "\r ${M}${frames[$idx]} ${C}%-50s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "$label — Ready"
    sleep 0.18
    printf "\e[?25h"
}

# Live Spinner + Progress Bar Runner
run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    local width=24
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar=""
    local ebar=""
    for ((i=0; i<filled; i++)); do fbar+="█"; done
    for ((i=0; i<empty; i++)); do ebar+="░"; done

    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-36s${N}" "$percent" "$label..."
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-36s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-36s${N}\n" "$percent" "$label (Failed)"
        echo -e "\n ${R}▸ Error Details:${N}"
        tail -n 8 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        return "$rc"
    fi
}

# Startup Splash Animation (FIREWALL)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                  ${M}${BOLD}█▀▀╗ █╗ █▀█╗ █▀▀╗ █   █╗ ▄▀█╗ █╗   █╗  ${N}                  ${C}║${N}"
        " ${C}║                  ${V}${BOLD}█▀▀╗ █║ █▀▄╝ █▀▀╗ █ █ █║ █▀█║ █║   █║  ${N}                  ${C}║${N}"
        " ${C}║                  ${B}${BOLD}▀╝   ▀╝ ▀ ▀╝ ▀▀▀╝ ▀▄▀▄▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                  ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║        ${M}✦${W}${BOLD}  ULTIMATE FIREWALL SUITE  ${C}|${W}  v8.0  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}        ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.05
    done

    echo ""
    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar=""
        local ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Firewall Suite...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!     ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live System Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                  ${C}${BOLD}█▀▀╗ █╗ █▀█╗ █▀▀╗ █   █╗ ▄▀█╗ █╗   █╗  ${N}                  ${M}║${N}"
    echo -e " ${M}║                  ${V}${BOLD}█▀▀╗ █║ █▀▄╝ █▀▀╗ █ █ █║ █▀█║ █║   █║  ${N}                  ${M}║${N}"
    echo -e " ${M}║                  ${B}${BOLD}▀╝   ▀╝ ▀ ▀╝ ▀▀▀╝ ▀▄▀▄▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                  ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_FW_COL}● %-18.18s${N} ${D}│${N} ${D}IP: ${C}%-15.15s${N} ${D}│${N} ${D}HOST: ${W}%-20.20s${N}  ${M}║${N}\n" "$SYS_FW_TXT" "$SERVER_IP" "$SYS_HOST"
    printf " ${M}║${N}  ${D}UPTIME: ${W}%-28.28s${N} ${D}│${N} ${D}LOAD: ${Y}%-26.26s${N}  ${M}║${N}\n" "$SYS_UPTIME" "$SYS_LOAD"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "ULTIMATE FIREWALL SUITE v8.0" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "UFW Management" "Simple & Fast Shield"
    printf " ${C}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "IPTables Deep Security" "Pro / DDoS / GeoIP / Lists"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Firewalld Manager" "CentOS / RHEL Zone Style"
    printf " ${C}║${N}  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "HTTP Web Filter" "Layer 7 & Rate Limiting"
    printf " ${C}║${N}  ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Fail2ban Integration" "Brute-Force Auto-Ban Shield"
    printf " ${C}║${N}  ${B}${BOLD}[6]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "View Firewall Status" "Active IPTables Rules"
    printf " ${C}║${N}  ${C}${BOLD}[7]${N}  ${C}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Network Statistics" "Interface & Active Sockets"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Firewall Suite" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}FIREWALL${N}  ${D}»${N}  ${W}${BOLD}%-56.56s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# SHARED HELPERS
# ==========================================================
save_rules_persistent() {
    if [[ -f /etc/debian_version ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq iptables-persistent netfilter-persistent || return 1
        netfilter-persistent save
    elif [[ -f /etc/redhat-release ]]; then
        service iptables save 2>/dev/null || iptables-save > /etc/sysconfig/iptables
    else
        iptables-save > /etc/iptables.rules
    fi
}

install_geoip_pkg() {
    if [[ -f /etc/debian_version ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xtables-addons-common libtext-csv-perl unzip || return 1
    elif [[ -f /etc/redhat-release ]]; then
        dnf install -y -q xtables-addons perl-Text-CSV_XS unzip 2>/dev/null || yum install -y -q xtables-addons perl-Text-CSV_XS unzip || return 1
    fi
    mkdir -p "$GEOIP_DB"
    local tmp_dir="/tmp/.geoip_build_$$"
    mkdir -p "$tmp_dir"
    (
        cd "$tmp_dir" || exit 1
        if [[ -x /usr/lib/xtables-addons/xt_geoip_dl ]]; then
            /usr/lib/xtables-addons/xt_geoip_dl && /usr/lib/xtables-addons/xt_geoip_build -D "$GEOIP_DB" ./*.csv
        elif [[ -x /usr/libexec/xtables-addons/xt_geoip_dl ]]; then
            /usr/libexec/xtables-addons/xt_geoip_dl && /usr/libexec/xtables-addons/xt_geoip_build -D "$GEOIP_DB" ./*.csv
        else
            exit 1
        fi
    )
    local rc=$?
    rm -rf "$tmp_dir"
    return "$rc"
}

# ==========================================================
# OPTION [1]: UFW SHIELD INTERFACE
# ==========================================================
ufw_menu() {
    while true; do
        show_sub_header "UFW SHIELD INTERFACE" "$G"

        echo -e " ${C}▸ Current UFW Status:${N}"
        if command -v ufw >/dev/null 2>&1; then
            ufw status numbered 2>/dev/null | head -n 10 | sed 's/^/   /'
        else
            echo -e "   ${D}UFW is not installed yet (Select [1] to install & enable)${N}"
        fi
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Enable (22, 80, 443)${N}        ${C}${BOLD}[5]${N} ${C}▸${N} ${W}Enable Logging${N}"
        echo -e "  ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Disable Firewall${N}            ${Y}${BOLD}[6]${N} ${Y}▸${N} ${W}Disable Logging${N}"
        echo -e "  ${G}${BOLD}[3]${N} ${G}▸${N} ${W}Open Custom Port${N}            ${B}${BOLD}[7]${N} ${B}▸${N} ${W}Status Verbose${N}"
        echo -e "  ${R}${BOLD}[4]${N} ${R}▸${N} ${W}Close Port${N}                  ${R}${BOLD}[8]${N} ${R}▸${N} ${W}Reset to Defaults${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}UFW Command ${D}[0-8]${W}: ${C}"
        read -r opt
        printf "${N}"

        case "$opt" in
            1)
                echo ""
                run_step 1 2 "Installing UFW package" bash -c 'command -v ufw >/dev/null 2>&1 || (DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ufw)' || { sleep 1.5; continue; }
                run_step 2 2 "Opening 22/80/443 & enabling UFW" bash -c "ufw --force disable >/dev/null 2>&1 || true; ufw allow OpenSSH >/dev/null 2>&1 || true; for p in ${DEFAULT_PORTS}; do ufw allow \${p}/tcp >/dev/null 2>&1; done; ufw --force enable"
                sleep 1.2
                ;;
            2)
                ufw --force disable >/dev/null 2>&1 && echo -e "\n ${Y}✓ UFW disabled.${N}" || echo -e "\n ${R}✕ UFW not installed.${N}"
                sleep 1.2
                ;;
            3)
                echo ""
                echo -ne " ${C}▸ ${W}Enter port number: ${G}"
                read -r p
                printf "${N}"
                [[ -z "$p" ]] && { echo -e "\n ${R}✕ Port cannot be empty.${N}"; sleep 1; continue; }
                echo -ne " ${C}▸ ${W}Protocol ${D}(tcp/udp/both) [tcp]${W}: ${G}"
                read -r proto
                printf "${N}"
                proto=${proto:-tcp}
                case "${proto,,}" in
                    tcp)  ufw allow "${p}/tcp" ;;
                    udp)  ufw allow "${p}/udp" ;;
                    both) ufw allow "${p}" ;;
                    *)    echo -e "\n ${R}✕ Invalid protocol.${N}"; sleep 1; continue ;;
                esac
                echo -e "\n ${G}✓ Port ${p} (${proto}) opened.${N}"
                sleep 1.2
                ;;
            4)
                echo ""
                echo -ne " ${R}▸ ${W}Enter port to close: ${R}"
                read -r p
                printf "${N}"
                [[ -z "$p" ]] && { echo -e "\n ${R}✕ Port cannot be empty.${N}"; sleep 1; continue; }
                ufw delete allow "${p}" >/dev/null 2>&1 || true
                ufw delete allow "${p}/tcp" >/dev/null 2>&1 || true
                ufw delete allow "${p}/udp" >/dev/null 2>&1 || true
                echo -e "\n ${G}✓ Rules for port ${p} removed.${N}"
                sleep 1.2
                ;;
            5) ufw logging on >/dev/null 2>&1 && echo -e "\n ${G}✓ UFW logging enabled.${N}" || echo -e "\n ${R}✕ Failed.${N}"; sleep 1 ;;
            6) ufw logging off >/dev/null 2>&1 && echo -e "\n ${Y}✓ UFW logging disabled.${N}" || echo -e "\n ${R}✕ Failed.${N}"; sleep 1 ;;
            7)
                echo ""
                ufw status verbose 2>/dev/null || echo -e " ${R}✕ UFW not installed.${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            8)
                echo -ne "\n ${R}▸ ${W}Reset all UFW rules to defaults? ${D}(y/N)${W}: ${R}"
                read -r r_ok
                printf "${N}"
                if [[ "$r_ok" =~ ^[Yy]$ ]]; then
                    ufw --force reset >/dev/null 2>&1 && echo -e "\n ${G}✓ UFW reset complete.${N}"
                fi
                sleep 1.2
                ;;
            0|q|Q) return 0 ;;
            *) echo -e "\n ${R}✕ Invalid choice.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [2]: IPTABLES DEEP SECURITY
# ==========================================================
iptables_menu() {
    while true; do
        show_sub_header "IPTABLES DEEP SECURITY" "$R"

        local in_pol total_rules
        in_pol=$(iptables -L INPUT -n 2>/dev/null | head -n 1 | awk '{print $4}' | tr -d ')')
        [[ -z "$in_pol" ]] && in_pol="N/A"
        total_rules=$(iptables -L INPUT -n 2>/dev/null | grep -cE "ACCEPT|DROP|REJECT" || true)

        echo -e " ${C}▸${N} ${D}INPUT Policy :${N} ${Y}${BOLD}${in_pol}${N}   ${D}│   Active Rules:${N} ${W}${total_rules}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}Recommended Secure Setup${N}    ${Y}${BOLD}[8]${N}  ${Y}▸${N} ${W}Auto-Ban Suspicious IPs${N}"
        echo -e "  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}Flush / Disable All Rules${N}   ${R}${BOLD}[9]${N}  ${R}▸${N} ${W}GeoIP Country Block${N}"
        echo -e "  ${C}${BOLD}[3]${N}  ${C}▸${N} ${W}Port Scan Detection${N}         ${G}${BOLD}[10]${N} ${G}▸${N} ${W}Whitelist IP System${N}"
        echo -e "  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}SSH Brute-Force Shield${N}      ${R}${BOLD}[11]${N} ${R}▸${N} ${W}Blacklist IP System${N}"
        echo -e "  ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}SYN Flood Shield${N}            ${B}${BOLD}[12]${N} ${B}▸${N} ${W}Show Current Rules${N}"
        echo -e "  ${V}${BOLD}[6]${N}  ${V}▸${N} ${W}Rate Limit HTTP/HTTPS${N}       ${G}${BOLD}[13]${N} ${G}▸${N} ${W}Save Rules Persistent${N}"
        echo -e "  ${Y}${BOLD}[7]${N}  ${Y}▸${N} ${W}ICMP / Ping Protection${N}      ${M}${BOLD}[14]${N} ${M}▸${N} ${W}Install GeoIP Database${N}"
        echo -e "  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}IPT-Command ${D}[0-14]${W}: ${C}"
        read -r opt
        printf "${N}"

        case "$opt" in
            1)
                # Allow loopback, active connections & core ports BEFORE setting DROP policy (prevents SSH lockout)
                iptables -A INPUT -i lo -j ACCEPT
                iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
                for p in $DEFAULT_PORTS; do
                    iptables -A INPUT -p tcp --dport "$p" -j ACCEPT
                done
                iptables -P INPUT DROP
                iptables -P FORWARD DROP
                iptables -P OUTPUT ACCEPT
                echo -e "\n ${G}✓ Basic secure IPTables setup applied (Ports 22, 80, 443 open).${N}"
                sleep 1.5
                ;;
            2)
                iptables -P INPUT ACCEPT
                iptables -P FORWARD ACCEPT
                iptables -P OUTPUT ACCEPT
                iptables -F
                iptables -X
                echo -e "\n ${Y}✓ All IPTables rules flushed & reset to ACCEPT.${N}"
                sleep 1.5
                ;;
            3)
                iptables -N PORTSCAN 2>/dev/null || true
                iptables -A PORTSCAN -p tcp --tcp-flags ALL NONE -j DROP
                iptables -A PORTSCAN -p tcp --tcp-flags ALL ALL -j DROP
                iptables -A INPUT -j PORTSCAN
                echo -e "\n ${G}✓ Port scan detection enabled.${N}"
                sleep 1.5
                ;;
            4)
                iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --set
                iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 5 -j DROP
                echo -e "\n ${G}✓ SSH brute-force protection enabled (max 5/min).${N}"
                sleep 1.5
                ;;
            5)
                iptables -A INPUT -p tcp --syn -m limit --limit 2/s --limit-burst 5 -j ACCEPT
                iptables -A INPUT -p tcp --syn -j DROP
                echo -e "\n ${G}✓ SYN flood shield enabled.${N}"
                sleep 1.5
                ;;
            6)
                iptables -A INPUT -p tcp --dport 80 -m limit --limit 30/minute --limit-burst 50 -j ACCEPT
                iptables -A INPUT -p tcp --dport 443 -m limit --limit 30/minute --limit-burst 50 -j ACCEPT
                echo -e "\n ${G}✓ HTTP/HTTPS rate limiting enabled.${N}"
                sleep 1.5
                ;;
            7)
                iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/second -j ACCEPT
                echo -e "\n ${G}✓ ICMP/Ping rate limiting enabled.${N}"
                sleep 1.5
                ;;
            8)
                echo -e "\n ${Y}▸ Scanning /var/log/auth.log for brute-force IPs (>5 failed attempts)...${N}"
                local count=0
                if [[ -f /var/log/auth.log ]]; then
                    while read -r ip; do
                        [[ -z "$ip" ]] && continue
                        iptables -C INPUT -s "$ip" -j DROP 2>/dev/null || iptables -A INPUT -s "$ip" -j DROP
                        grep -qxF "$ip" "$BLACKLIST_FILE" 2>/dev/null || echo "$ip" >> "$BLACKLIST_FILE"
                        echo -e "   ${R}✕ Blocked:${N} ${W}${ip}${N}"
                        count=$((count + 1))
                    done < <(grep "Failed password" /var/log/auth.log 2>/dev/null | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort | uniq -c | awk '$1 > 5 {print $2}')
                else
                    echo -e "   ${D}/var/log/auth.log not found on this system.${N}"
                fi
                echo -e "\n ${G}✓ Scan complete (${count} suspicious IPs blocked).${N}"
                read -rp " Press Enter to continue..."
                ;;
            9)
                echo ""
                echo -ne " ${R}▸ ${W}Enter 2-letter country code to block ${D}(e.g. CN, RU)${W}: ${R}"
                read -r cc
                printf "${N}"
                cc=$(printf '%s' "$cc" | tr '[:lower:]' '[:upper:]' | tr -d '[:space:]')
                if [[ -n "$cc" ]]; then
                    if iptables -A INPUT -m geoip --src-cc "$cc" -j DROP 2>/dev/null; then
                        echo -e "\n ${R}✓ Traffic from ${cc} blocked.${N}"
                    else
                        echo -e "\n ${R}✕ GeoIP module unavailable. Run Option [14] first.${N}"
                    fi
                fi
                sleep 1.8
                ;;
            10)
                echo ""
                echo -ne " ${G}▸ ${W}Enter IP to whitelist: ${G}"
                read -r ip
                printf "${N}"
                ip=$(printf '%s' "$ip" | tr -d '[:space:]')
                if [[ -n "$ip" ]]; then
                    echo "$ip" >> "$WHITELIST_FILE"
                    iptables -I INPUT -s "$ip" -j ACCEPT && echo -e "\n ${G}✓ ${ip} whitelisted.${N}"
                fi
                sleep 1.2
                ;;
            11)
                echo ""
                echo -ne " ${R}▸ ${W}Enter IP to blacklist: ${R}"
                read -r ip
                printf "${N}"
                ip=$(printf '%s' "$ip" | tr -d '[:space:]')
                if [[ -n "$ip" ]]; then
                    echo "$ip" >> "$BLACKLIST_FILE"
                    iptables -A INPUT -s "$ip" -j DROP && echo -e "\n ${R}✓ ${ip} blacklisted.${N}"
                fi
                sleep 1.2
                ;;
            12)
                echo ""
                iptables -L -n -v --line-numbers | less
                ;;
            13)
                echo ""
                run_step 1 1 "Saving IPTables rules persistently" save_rules_persistent
                sleep 1.2
                ;;
            14)
                echo ""
                run_step 1 1 "Installing GeoIP database & modules" install_geoip_pkg
                sleep 1.5
                ;;
            0|q|Q) return 0 ;;
            *) echo -e "\n ${R}✕ Invalid choice.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [3]: FIREWALLD MANAGER
# ==========================================================
firewalld_menu() {
    while true; do
        show_sub_header "FIREWALLD MANAGER" "$Y"

        echo -e " ${C}▸ Active Zone Summary:${N}"
        if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld 2>/dev/null; then
            firewall-cmd --list-all 2>/dev/null | head -n 10 | sed 's/^/   /'
        else
            echo -e "   ${D}Firewalld is inactive or not installed.${N}"
        fi
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start / Enable Firewalld${N}     ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Remove Port${N}"
        echo -e "  ${R}${BOLD}[2]${N} ${R}▸${N} ${W}Stop / Disable Firewalld${N}     ${G}${BOLD}[6]${N} ${G}▸${N} ${W}Make Rules Persistent${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Add Service (http, ssh...)${N}   ${Y}${BOLD}[7]${N} ${Y}▸${N} ${W}Switch to IPTables Mode${N}"
        echo -e "  ${C}${BOLD}[4]${N} ${C}▸${N} ${W}Add Custom Port${N}              ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Firewalld Command ${D}[0-7]${W}: ${C}"
        read -r opt
        printf "${N}"

        case "$opt" in
            1) systemctl enable --now firewalld && echo -e "\n ${G}✓ Firewalld started.${N}" || echo -e "\n ${R}✕ Firewalld not installed.${N}"; sleep 1.2 ;;
            2) systemctl disable --now firewalld 2>/dev/null && echo -e "\n ${Y}✓ Firewalld stopped.${N}" || echo -e "\n ${R}✕ Failed.${N}"; sleep 1.2 ;;
            3)
                echo ""
                echo -ne " ${C}▸ ${W}Service name ${D}(ssh, http, https)${W}: ${G}"
                read -r svc
                printf "${N}"
                if [[ -n "$svc" ]]; then
                    firewall-cmd --add-service="$svc" --permanent && firewall-cmd --reload && echo -e "\n ${G}✓ Service ${svc} added.${N}"
                fi
                sleep 1.2
                ;;
            4)
                echo ""
                echo -ne " ${C}▸ ${W}Port number: ${G}"
                read -r p
                printf "${N}"
                echo -ne " ${C}▸ ${W}Protocol ${D}(tcp/udp) [tcp]${W}: ${G}"
                read -r proto
                printf "${N}"
                proto=${proto:-tcp}
                if [[ -n "$p" ]]; then
                    firewall-cmd --add-port="${p}/${proto}" --permanent && firewall-cmd --reload && echo -e "\n ${G}✓ Port ${p}/${proto} opened.${N}"
                fi
                sleep 1.2
                ;;
            5)
                echo ""
                echo -ne " ${R}▸ ${W}Port number to remove: ${R}"
                read -r p
                printf "${N}"
                if [[ -n "$p" ]]; then
                    firewall-cmd --remove-port="${p}/tcp" --permanent 2>/dev/null || true
                    firewall-cmd --remove-port="${p}/udp" --permanent 2>/dev/null || true
                    firewall-cmd --reload && echo -e "\n ${G}✓ Port ${p} closed.${N}"
                fi
                sleep 1.2
                ;;
            6) firewall-cmd --runtime-to-permanent && echo -e "\n ${G}✓ Rules made persistent.${N}"; sleep 1.2 ;;
            7)
                systemctl stop firewalld 2>/dev/null || true
                systemctl disable firewalld 2>/dev/null || true
                echo -e "\n ${G}✓ Switched to IPTables mode.${N}"
                sleep 1.2
                ;;
            0|q|Q) return 0 ;;
            *) echo -e "\n ${R}✕ Invalid choice.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [4]: HTTP WEB FILTER & RATE LIMITS
# ==========================================================
http_menu() {
    while true; do
        show_sub_header "HTTP WEB FILTER & RATE LIMITS" "$C"

        echo -e " ${C}▸ Active HTTP/HTTPS Rules (Top 5):${N}"
        local http_rules
        http_rules=$(iptables -L INPUT -n -v 2>/dev/null | grep -E "dpt:80|dpt:443|:80|:443" | head -n 5 || true)
        if [[ -n "$http_rules" ]]; then
            echo "$http_rules" | sed 's/^/   /'
        else
            echo -e "   ${D}No HTTP/HTTPS filter rules configured yet.${N}"
        fi
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Rate Limit HTTP (80)${N}         ${C}${BOLD}[5]${N} ${C}▸${N} ${W}Connection Limiting (>20)${N}"
        echo -e "  ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Rate Limit HTTPS (443)${N}       ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Block SQL Injection (L7)${N}"
        echo -e "  ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Block Bad Bots (curl/wget)${N}   ${R}${BOLD}[7]${N} ${R}▸${N} ${W}Block XSS Attempts (L7)${N}"
        echo -e "  ${Y}${BOLD}[4]${N} ${Y}▸${N} ${W}Block Scanners (nikto/nmap)${N}  ${B}${BOLD}[8]${N} ${B}▸${N} ${W}Show HTTP Traffic Stats${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Filter Choice ${D}[0-8]${W}: ${C}"
        read -r opt
        printf "${N}"

        case "$opt" in
            1)
                iptables -A INPUT -p tcp --dport 80 -m limit --limit 30/minute --limit-burst 50 -j ACCEPT
                echo -e "\n ${G}✓ HTTP (80) rate limiting enabled.${N}"; sleep 1.2 ;;
            2)
                iptables -A INPUT -p tcp --dport 443 -m limit --limit 30/minute --limit-burst 50 -j ACCEPT
                echo -e "\n ${G}✓ HTTPS (443) rate limiting enabled.${N}"; sleep 1.2 ;;
            3)
                iptables -A INPUT -p tcp --dport 80 -m string --string "curl" --algo bm -j DROP
                iptables -A INPUT -p tcp --dport 80 -m string --string "Wget" --algo bm -j DROP
                echo -e "\n ${G}✓ Bad bots (curl/Wget) blocked on port 80.${N}"; sleep 1.2 ;;
            4)
                iptables -A INPUT -p tcp --dport 80 -m string --string "nikto" --algo bm -j DROP
                iptables -A INPUT -p tcp --dport 80 -m string --string "nmap" --algo bm -j DROP
                echo -e "\n ${G}✓ Common attack scanners blocked.${N}"; sleep 1.2 ;;
            5)
                iptables -A INPUT -p tcp --syn --dport 80 -m connlimit --connlimit-above 20 -j DROP
                echo -e "\n ${G}✓ Connection limiting (>20 concurrent) enabled.${N}"; sleep 1.2 ;;
            6)
                iptables -A INPUT -p tcp --dport 80 -m string --string "union" --algo bm -j DROP
                iptables -A INPUT -p tcp --dport 80 -m string --string "select" --algo bm -j DROP
                echo -e "\n ${G}✓ Basic SQL injection L7 filter enabled.${N}"; sleep 1.2 ;;
            7)
                iptables -A INPUT -p tcp --dport 80 -m string --string "<script" --algo bm -j DROP
                echo -e "\n ${G}✓ Basic XSS L7 filter enabled.${N}"; sleep 1.2 ;;
            8)
                echo -e "\n ${C}▸ HTTP/HTTPS Traffic Statistics:${N}"
                iptables -L INPUT -n -v | grep -E "dpt:80|dpt:443|:80|:443" | sed 's/^/   /' || echo -e "   ${D}No rules found.${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|q|Q) return 0 ;;
            *) echo -e "\n ${R}✕ Invalid choice.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [5]: FAIL2BAN INTEGRATION
# ==========================================================
install_configure_fail2ban() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq fail2ban || return 1
    cat << 'EOF' > "$FAIL2BAN_JAIL"
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3

[apache-auth]
enabled = false
logpath = /var/log/apache2/error.log

[nginx-http-auth]
enabled = false
logpath = /var/log/nginx/error.log
EOF
    systemctl enable --now fail2ban
}

fail2ban_menu() {
    while true; do
        show_sub_header "FAIL2BAN BRUTE-FORCE SHIELD" "$V"

        if systemctl is-active --quiet fail2ban 2>/dev/null; then
            local banned_cnt
            banned_cnt=$(fail2ban-client status sshd 2>/dev/null | awk -F: '/Currently banned/ {print $2}' | xargs)
            [[ -z "$banned_cnt" ]] && banned_cnt="0"
            echo -e " ${C}▸${N} ${D}Fail2ban Status :${N} ${G}● ACTIVE${N}   ${D}│   SSH Banned IPs:${N} ${R}${banned_cnt}${N}"
        else
            echo -e " ${C}▸${N} ${D}Fail2ban Status :${N} ${R}● INACTIVE / NOT INSTALLED${N}"
        fi
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install & Configure Fail2ban${N}  ${C}${BOLD}[5]${N} ${C}▸${N} ${W}Unban IP Address${N}"
        echo -e "  ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start / Enable Fail2ban${N}       ${Y}${BOLD}[6]${N} ${Y}▸${N} ${W}Configure SSH Protection${N}"
        echo -e "  ${R}${BOLD}[3]${N} ${R}▸${N} ${W}Stop / Disable Fail2ban${N}       ${Y}${BOLD}[7]${N} ${Y}▸${N} ${W}Configure Web Protection${N}"
        echo -e "  ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Show Status & Banned IPs${N}      ${V}${BOLD}[8]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Fail2ban Choice ${D}[0-8]${W}: ${C}"
        read -r opt
        printf "${N}"

        case "$opt" in
            1)
                echo ""
                run_step 1 1 "Installing & configuring Fail2ban" install_configure_fail2ban
                sleep 1.2
                ;;
            2) systemctl enable --now fail2ban && echo -e "\n ${G}✓ Fail2ban started.${N}" || echo -e "\n ${R}✕ Failed.${N}"; sleep 1.2 ;;
            3) systemctl disable --now fail2ban && echo -e "\n ${Y}✓ Fail2ban stopped.${N}" || echo -e "\n ${R}✕ Failed.${N}"; sleep 1.2 ;;
            4)
                echo ""
                fail2ban-client status 2>/dev/null || echo -e " ${R}✕ Fail2ban is not running.${N}"
                echo ""
                fail2ban-client status sshd 2>/dev/null || true
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            5)
                echo ""
                echo -ne " ${C}▸ ${W}Enter IP to unban: ${G}"
                read -r ip
                printf "${N}"
                if [[ -n "$ip" ]]; then
                    fail2ban-client unban "$ip" 2>/dev/null || fail2ban-client set sshd unbanip "$ip" 2>/dev/null
                    echo -e "\n ${G}✓ Unban executed for ${ip}.${N}"
                fi
                sleep 1.2
                ;;
            6)
                fail2ban-client set sshd maxretry 3 2>/dev/null && echo -e "\n ${G}✓ SSH protection active (maxretry=3).${N}" || echo -e "\n ${R}✕ Fail2ban sshd jail not active.${N}"
                sleep 1.2
                ;;
            7)
                sed -i '/^\[apache-auth\]/,/^\[/ s/enabled = false/enabled = true/' "$FAIL2BAN_JAIL" 2>/dev/null || true
                sed -i '/^\[nginx-http-auth\]/,/^\[/ s/enabled = false/enabled = true/' "$FAIL2BAN_JAIL" 2>/dev/null || true
                systemctl restart fail2ban 2>/dev/null && echo -e "\n ${G}✓ Web auth jails enabled & reloaded.${N}" || echo -e "\n ${Y}⚠ Check /var/log/nginx or apache2 logs exist before enabling web jails.${N}"
                sleep 1.5
                ;;
            8)
                echo -e "\n ${D}Showing live Fail2ban logs — press Ctrl+C to return...${N}\n"
                if [[ -f /var/log/fail2ban.log ]]; then
                    ( trap 'exit 0' INT; tail -n 50 -f /var/log/fail2ban.log )
                else
                    ( trap 'exit 0' INT; journalctl -u fail2ban -n 50 -f )
                fi
                ;;
            0|q|Q) return 0 ;;
            *) echo -e "\n ${R}✕ Invalid choice.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [6]: VIEW FIREWALL STATUS
# ==========================================================
view_firewall_status() {
    show_sub_header "CURRENT FIREWALL STATUS" "$B"
    echo -e " ${C}▸ Active IPTables Rules (Top 35):${N}\n"
    iptables -L -n -v --line-numbers 2>/dev/null | head -n 35 | sed 's/^/   /'
    echo ""
    read -rp " Press Enter to continue..."
}

# ==========================================================
# OPTION [7]: NETWORK STATISTICS
# ==========================================================
view_network_stats() {
    show_sub_header "NETWORK STATISTICS & CONNECTIONS" "$C"
    echo -e " ${C}▸ Network Interfaces:${N}"
    if command -v netstat >/dev/null 2>&1; then
        netstat -i | sed 's/^/   /'
    else
        ip -brief -s link | sed 's/^/   /'
    fi
    echo -e "\n ${C}▸ Active Connections & Listening Sockets (Top 20):${N}"
    ss -tunap 2>/dev/null | head -n 20 | sed 's/^/   /'
    echo ""
    read -rp " Press Enter to continue..."
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}FIREWALL ${M}|${W} SPARK TECH | SKA${N}              ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Ultimate Firewall Suite safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Initialize
check_root
detect_server_ip
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}FIREWALL SUITE${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r main
    printf "${N}"

    case "$main" in
        1)
            transition_anim "Opening UFW Shield Interface"
            ufw_menu
            ;;
        2)
            transition_anim "Opening IPTables Deep Security"
            iptables_menu
            ;;
        3)
            transition_anim "Opening Firewalld Manager"
            firewalld_menu
            ;;
        4)
            transition_anim "Opening HTTP Web Filter"
            http_menu
            ;;
        5)
            transition_anim "Opening Fail2ban Integration"
            fail2ban_menu
            ;;
        6)
            transition_anim "Loading Firewall Rules Status"
            view_firewall_status
            ;;
        7)
            transition_anim "Loading Network Statistics"
            view_network_stats
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-7.${N}"
            sleep 0.9
            ;;
    esac
done
