#!/usr/bin/env bash
# ==============================================================================
#  cPANEL / WHM AUTOMATIC DEPLOYMENT CONTROL CENTER
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

INSTALL_LOG="/var/log/cpanel-install.log"
TMP_LOG="/tmp/.spark_cpanel_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"
C="\e[96m"
B="\e[94m"
G="\e[92m"
Y="\e[93m"
R="\e[91m"
W="\e[97m"
D="\e[90m"
V="\e[38;5;141m"
BOLD="\e[1m"
N="\e[0m"

OS_ID="unknown"
OS_VER=""
OS_PRETTY="Linux"
COMPAT_OK=0
COMPAT_TEXT=""
SYS_IP=""
SYS_RAM_STR=""
SYS_RAM_GB=0
SYS_DISK_FREE_GB=0
SYS_HOST=""
BOX_W=68
INNER_W=66
HR=""
THIN=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

repeat_str() {
    local ch="$1" n="$2" out="" i
    for ((i=0; i<n; i++)); do out+="$ch"; done
    printf '%s' "$out"
}

refresh_box_dims() {
    local cols
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    BOX_W=$((cols - 4))
    ((BOX_W > 75)) && BOX_W=75
    ((BOX_W < 34)) && BOX_W=34
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

visible_len() {
    local esc=$'\033'
    local plain len
    plain=$(printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m 2>/dev/null)
    len=${len// /}
    [[ "$len" =~ ^[0-9]+$ ]] || len=${#plain}
    printf '%s' "$len"
}

box_row() {
    local col="$1" content="$2"
    local esc=$'\033' plain len pad
    len=$(visible_len "$content")
    if ((len > INNER_W)); then
        plain=$(printf '%b' "$content" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=$(visible_len "$content")
    fi
    pad=$((INNER_W - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_center() {
    local col="$1" content="$2"
    local len lpad rpad
    len=$(visible_len "$content")
    if ((len >= INNER_W)); then
        box_row "$col" "$content"
        return
    fi
    lpad=$(( (INNER_W - len) / 2 ))
    rpad=$(( INNER_W - len - lpad ))
    printf " ${col}║${N} %*s%b%*s ${col}║${N}\n" "$lpad" "" "$content" "$rpad" ""
}

box_split() {
    local col="$1" left="$2" right="$3"
    local llen rlen gap
    llen=$(visible_len "$left")
    rlen=$(visible_len "$right")
    if ((llen + rlen + 1 <= INNER_W)); then
        gap=$((INNER_W - llen - rlen))
        printf " ${col}║${N} %b%*s%b ${col}║${N}\n" "$left" "$gap" "" "$right"
    else
        box_row "$col" "$left"
    fi
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

box_divider() {
    local col="${1:-$C}"
    printf " ${col}║${N} ${D}%s${N} ${col}║${N}\n" "$THIN"
}

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        refresh_box_dims
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_center "$R" "${R}${BOLD}✕ ROOT REQUIRED${N} ${D}│${N} ${W}Run: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

# ==========================================================
# DETECTION ENGINE
# ==========================================================
cpanel_installed() {
    [[ -d /usr/local/cpanel ]]
}

cpanel_running() {
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet cpanel 2>/dev/null; then
        return 0
    fi
    pgrep -f "cpsrvd" >/dev/null 2>&1
}

is_valid_fqdn() {
    local h="$1"
    [[ "$h" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$ ]]
}

detect_os_and_compat() {
    OS_ID="unknown"
    OS_VER=""
    OS_PRETTY="Linux"

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        OS_ID="${ID,,}"
        OS_VER=$(ascii_clean "${VERSION_ID:-}")
        local n_clean
        n_clean=$(ascii_clean "${NAME:-$OS_ID}")
        n_clean="${n_clean%% *}"
        OS_PRETTY="${n_clean}"
        [[ -n "$OS_VER" ]] && OS_PRETTY="${n_clean} ${OS_VER}"
    fi
    OS_PRETTY="${OS_PRETTY:0:16}"

    case "$OS_ID" in
        almalinux|rocky|cloudlinux)
            if [[ "$OS_VER" =~ ^(8|9)(\.|$) ]]; then
                COMPAT_OK=1
                COMPAT_TEXT="${G}● COMPATIBLE (v${OS_VER})${N}"
            else
                COMPAT_OK=0
                COMPAT_TEXT="${R}✕ UNSUPPORTED (v${OS_VER})${N}"
            fi
            ;;
        ubuntu)
            if [[ "$OS_VER" == "20.04" || "$OS_VER" == "22.04" || "$OS_VER" == "24.04" ]]; then
                COMPAT_OK=1
                COMPAT_TEXT="${G}● COMPATIBLE (v${OS_VER})${N}"
            else
                COMPAT_OK=0
                COMPAT_TEXT="${R}✕ UNSUPPORTED (v${OS_VER})${N}"
            fi
            ;;
        *)
            COMPAT_OK=0
            COMPAT_TEXT="${R}✕ INCOMPATIBLE (${OS_ID})${N}"
            ;;
    esac
}

get_sys_info() {
    detect_os_and_compat

    SYS_HOST=$(hostname -f 2>/dev/null || hostname 2>/dev/null || echo "localhost")
    SYS_HOST=$(ascii_clean "$SYS_HOST")

    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -r /proc/meminfo ]]; then
        local tot avail used_t
        tot=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$avail" ]] && avail=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        SYS_RAM_GB=$(( (tot + 524288) / 1048576 ))
        ((SYS_RAM_GB < 1)) && SYS_RAM_GB=1
        used_t=$(( (tot - avail) * 10 / 1048576 ))
        SYS_RAM_STR="$((used_t / 10)).$((used_t % 10))G/${SYS_RAM_GB}G"
    else
        SYS_RAM_GB=1
        SYS_RAM_STR="N/A"
    fi

    local free_kb
    free_kb=$(df -k / 2>/dev/null | awk 'NR==2 {print $4}')
    [[ "$free_kb" =~ ^[0-9]+$ ]] && SYS_DISK_FREE_GB=$((free_kb / 1048576)) || SYS_DISK_FREE_GB=0
}

run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    local width=16
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar ebar
    fbar=$(repeat_str '█' "$filled")
    ebar=$(repeat_str '░' "$empty")

    : > "$TMP_LOG"
    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-26.26s${N}" "$percent" "$label"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-26.26s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-26.26s${N}\n" "$percent" "${label} (Fail)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

ensure_prereqs() {
    if command -v curl >/dev/null 2>&1 && command -v perl >/dev/null 2>&1; then
        return 0
    fi
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl perl
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q curl perl
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q curl perl
    else
        echo "curl and perl are required to run the cPanel installer."
        return 1
    fi
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local cp_stat
    if cpanel_running; then
        cp_stat="${G}● RUNNING${N}"
    elif cpanel_installed; then
        cp_stat="${Y}● INSTALLED (STOPPED)${N}"
    else
        cp_stat="${R}○ NOT DETECTED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 42)); then
        box_center "$M" "${C}${BOLD}█▀▀ █▀█ ▄▀█ █▄ █ █▀▀ █     ▄▀  █   █ █ █ █▄ ▄█${N}"
        box_center "$M" "${V}${BOLD}█   █▀▀ █▀█ █ ▀█ █▀▀ █    ▄▀   █ █ █ █▀█ █ ▀ █${N}"
        box_center "$M" "${B}${BOLD}▀▀▀ ▀   ▀ ▀ ▀  ▀ ▀▀▀ ▀▀▀ ▀     ▀▄▀▄▀ ▀ ▀ ▀   ▀${N}"
    else
        box_center "$M" "${C}${BOLD}cPANEL / WHM${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_split "$M" " ${D}OS     :${N} ${W}${OS_PRETTY}${N}" "${COMPAT_TEXT}"
    box_split "$M" " ${D}cPanel :${N} ${cp_stat}" "${D}IP   :${N} ${C}${SYS_IP}${N}"
    box_split "$M" " ${D}RAM    :${N} ${C}${SYS_RAM_STR}${N}" "${D}Disk :${N} ${Y}${SYS_DISK_FREE_GB}G Free${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}cPANEL AUTOMATIC DEPLOYMENT${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Auto-Install cPanel / WHM${N}" "${D}Official securedownloads.cpanel.net${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Access Endpoints & WHM Login${N}" "${D}WHM 2087 • cPanel 2083 • Mail 2096${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}View Real-Time Install Logs${N}" "${D}/var/log/cpanel-install.log${N}"
    box_split "$C" " ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Pre-Flight & Hostname Check${N}" "${D}OS, RAM, Disk & FQDN Hostname${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Restart cPanel / WHM Service${N}" "${D}Reload cpsrvd Daemon${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# ACTIONS
# ==========================================================
set_fqdn_prompt() {
    echo -ne " ${C}▸ ${W}Enter FQDN Hostname ${D}(e.g. server.yourdomain.com)${W}: ${C}"
    read -r new_host
    printf "${N}"
    new_host=$(ascii_clean "$new_host")
    new_host="${new_host// /}"

    if ! is_valid_fqdn "$new_host"; then
        echo -e " ${R}✕ Invalid FQDN! Must look like server.yourdomain.com${N}"
        return 1
    fi

    if command -v hostnamectl >/dev/null 2>&1; then
        hostnamectl set-hostname "$new_host" 2>/dev/null || hostname "$new_host"
    else
        hostname "$new_host"
    fi
    SYS_HOST="$new_host"
    echo -e " ${G}✓ Hostname updated to:${N} ${C}${BOLD}${new_host}${N}"
    return 0
}

auto_install() {
    show_header

    if ((COMPAT_OK == 0)); then
        echo -e " ${R}╔${HR}╗${N}"
        box_center "$R" "${R}${BOLD}✕ UNSUPPORTED OPERATING SYSTEM${N}"
        echo -e " ${R}╠${HR}╣${N}"
        box_row "$R" " ${D}Detected  :${N} ${W}${OS_PRETTY}${N}"
        box_row "$R" " ${D}Supported :${N} ${G}AlmaLinux 8/9 • Rocky 8/9 • CloudLinux 8/9${N}"
        box_row "$R" " ${D}           ${N} ${G}Ubuntu 20.04 / 22.04 / 24.04 LTS${N}"
        echo -e " ${R}╚${HR}╝${N}"
        return 1
    fi

    if ((SYS_RAM_GB < 2 || SYS_DISK_FREE_GB < 20)); then
        echo -e " ${Y}╔${HR}╗${N}"
        box_center "$Y" "${Y}${BOLD}▲ LOW HARDWARE WARNING${N}"
        box_row "$Y" " ${D}Recommended: >= 2 GB RAM & >= 20 GB Free Disk${N}"
        box_row "$Y" " ${D}Detected   : ${SYS_RAM_GB} GB RAM │ ${SYS_DISK_FREE_GB} GB Free Disk${N}"
        echo -e " ${Y}╚${HR}╝${N}\n"
    fi

    if ! is_valid_fqdn "$SYS_HOST"; then
        echo -e " ${Y}▸ Current hostname '${W}${SYS_HOST}${Y}' is not a valid FQDN.${N}"
        echo -e " ${D}  cPanel requires an FQDN hostname (e.g. host.yourdomain.com) before installing.${N}"
        echo -ne " ${C}▸ Set a valid FQDN hostname now? ${D}(Y/n)${W}: ${G}"
        read -r set_h
        printf "${N}"
        if [[ ! "$set_h" =~ ^[Nn]$ ]]; then
            set_fqdn_prompt || return 1
        fi
        echo ""
    fi

    echo -e " ${Y}╔${HR}╗${N}"
    box_center "$Y" "${Y}${BOLD}▲ FINAL WARNING — FULL SERVER DEPLOYMENT${N}"
    box_row "$Y" " ${D}cPanel/WHM takes full control of a fresh server and cannot be${N}"
    box_row "$Y" " ${D}cleanly uninstalled without an OS reinstall.${N}"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -ne " ${R}▸ ${W}Type '${BOLD}INSTALL${N}${W}' to begin cPanel/WHM deployment: ${G}"
    read -r confirm
    printf "${N}"

    if [[ "$confirm" != "INSTALL" ]]; then
        echo -e "\n ${D}○ Aborted.${N}"
        return 0
    fi

    echo ""
    run_step 1 1 "Checking curl & perl prerequisites" ensure_prereqs || return 1

    echo -e "\n ${C}▸${N} ${W}Fetching and executing official ${G}${BOLD}cPanel/WHM${N}${W} installer...${N}"
    echo -e " ${D}  This typically takes 15–45 minutes depending on VPS speed.${N}\n"

    cd /home || return 1
    if curl -fsSL -o latest https://securedownloads.cpanel.net/latest; then
        sh latest
        local rc=$?
        if [[ $rc -eq 0 ]]; then
            echo ""
            show_endpoints_box
        else
            echo -e "\n ${R}✕ cPanel installer exited with status ${rc}. Check option [3] for logs.${N}"
        fi
    else
        echo -e "\n ${R}✕ Failed to download cPanel installer from securedownloads.cpanel.net.${N}"
        return 1
    fi
}

show_endpoints_box() {
    refresh_box_dims
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${W}${BOLD}cPANEL / WHM ACCESS ENDPOINTS${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Admin WHM  :${N} ${G}${BOLD}https://${SYS_IP}:2087${N}"
    box_row "$G" " ${C}▸${N} ${D}User cPanel:${N} ${G}${BOLD}https://${SYS_IP}:2083${N}"
    box_row "$G" " ${C}▸${N} ${D}Webmail    :${N} ${G}${BOLD}https://${SYS_IP}:2096${N}"
    if is_valid_fqdn "$SYS_HOST"; then
        box_divider "$G"
        box_row "$G" " ${C}▸${N} ${D}WHM FQDN   :${N} ${C}https://${SYS_HOST}:2087${N}"
    fi
    echo -e " ${G}╚${HR}╝${N}"
}

show_info() {
    show_header
    show_endpoints_box

    if cpanel_installed && command -v whmlogin >/dev/null 2>&1; then
        echo ""
        echo -ne " ${C}▸ ${W}Generate a one-time root WHM login URL? ${D}(y/N)${W}: ${G}"
        read -r gen_tok
        printf "${N}"
        if [[ "$gen_tok" =~ ^[Yy]$ ]]; then
            echo -e "\n ${G}▸ One-Time WHM Login URL:${N}"
            whmlogin 2>/dev/null | sed 's/^/   /'
        fi
    elif ! cpanel_installed; then
        echo -e "\n ${Y}▸ Note: cPanel is not installed on this server yet.${N}"
    fi
}

view_logs() {
    show_header
    if [[ ! -f "$INSTALL_LOG" ]]; then
        echo -e " ${Y}▸ No install log found at ${W}${INSTALL_LOG}${N}"
        echo -e " ${D}  Start an installation with option [1] first.${N}"
        return 0
    fi

    echo -e " ${C}▸${N} ${W}Streaming ${INSTALL_LOG} ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    tail -n 50 -f "$INSTALL_LOG" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

show_preflight() {
    show_header
    local ram_st disk_st fqdn_st dep_st

    ((SYS_RAM_GB >= 2)) && ram_st="${G}✓ ${SYS_RAM_GB} GB (OK)${N}" || ram_st="${Y}▲ ${SYS_RAM_GB} GB (< 2 GB)${N}"
    ((SYS_DISK_FREE_GB >= 20)) && disk_st="${G}✓ ${SYS_DISK_FREE_GB} GB (OK)${N}" || disk_st="${Y}▲ ${SYS_DISK_FREE_GB} GB (< 20 GB)${N}"
    is_valid_fqdn "$SYS_HOST" && fqdn_st="${G}✓ ${SYS_HOST}${N}" || fqdn_st="${R}✕ ${SYS_HOST} (Not FQDN)${N}"

    if command -v curl >/dev/null 2>&1 && command -v perl >/dev/null 2>&1; then
        dep_st="${G}✓ curl & perl ready${N}"
    else
        dep_st="${Y}▲ auto-install on deploy${N}"
    fi

    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}PRE-FLIGHT ENVIRONMENT REPORT${N}" "${D}cPanel / WHM${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_split "$V" " ${D}OS Version :${N} ${W}${OS_PRETTY}${N}" "${COMPAT_TEXT}"
    box_split "$V" " ${D}Memory     :${N}" "${ram_st}"
    box_split "$V" " ${D}Free Disk  :${N}" "${disk_st}"
    box_split "$V" " ${D}Hostname   :${N}" "${fqdn_st}"
    box_split "$V" " ${D}Tools      :${N}" "${dep_st}"
    box_divider "$V"
    box_row "$V" " ${D}Supported: AlmaLinux 8/9 • Rocky 8/9 • CloudLinux 8/9 • Ubuntu 20/22/24${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Change server FQDN hostname now? ${D}(y/N)${W}: ${G}"
    read -r ch_host
    printf "${N}"
    if [[ "$ch_host" =~ ^[Yy]$ ]]; then
        set_fqdn_prompt
    fi
}

restart_cpanel() {
    echo ""
    if ! cpanel_installed; then
        echo -e " ${R}✕ cPanel is not installed on this server!${N}"
        return 1
    fi
    run_step 1 1 "Restarting cPanel/WHM daemon" bash -c "
        if [[ -x /scripts/restartsrv_cpsrvd ]]; then
            /scripts/restartsrv_cpsrvd
        else
            systemctl restart cpanel
        fi
    "
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}cPANEL/WHM${N}${C}]═[${D}SELECT 0-5${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            auto_install
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            show_info
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            view_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            show_preflight
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            restart_cpanel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}cPANEL DEPLOYMENT PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-5.${N}"
            sleep 0.9
            ;;
    esac
done
