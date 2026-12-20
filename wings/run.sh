#!/bin/bash

# Restore cursor safely on exit / Ctrl+C
trap 'printf "\e[?25h\e[0m\n"; exit 0' INT TERM

# Repository URLs (coding-ultra/Command-/wings)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/wings"
FIRST_URL="${BASE_URL}/first"
SECOND_URL="${BASE_URL}/second"
DB_URL="https://raw.githubusercontent.com/sdgamer8263-sketch/Wings-setup/main/D"

# Neon Cyber Color Palette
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

# Exact 65-char Inner Box Width
HR=$(printf '═%.0s' {1..65})
THIN=$(printf '─%.0s' {1..61})

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%65s${col}║${N}\n" ""
}

# Live System Info
get_sys_info() {
    SYS_HOST=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo "server")
    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {print $3"/"$2}')
    [[ -z "$SYS_RAM" ]] && SYS_RAM="N/A"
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

# Safe Remote Script Runner (Keeps Interactive Input + Cache Bust + CRLF Fix)
run_remote_script() {
    local label="$1"
    local url="$2"
    local tmp_script
    tmp_script=$(mktemp /tmp/spark_mod_XXXXXX.sh)

    echo -e "\n ${C}▸${N} ${D}Loading ${W}${BOLD}${label}${N}${D}...${N}"
    if curl -fsSL "${url}?_=$(date +%s)" -o "$tmp_script"; then
        sed -i 's/\r$//' "$tmp_script" 2>/dev/null || true
        chmod +x "$tmp_script"
        if [[ -t 0 ]]; then
            bash "$tmp_script"
        elif [[ -r /dev/tty ]]; then
            bash "$tmp_script" </dev/tty
        else
            bash "$tmp_script"
        fi
        local rc=$?
        rm -f "$tmp_script"
        return $rc
    else
        echo -e " ${R}✕ Failed to download ${label}!${N}"
        echo -e " ${D}  URL: ${url}${N}"
        rm -f "$tmp_script"
        return 1
    fi
}

# Animated Module Transition
transition_anim() {
    local label="$1"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    printf "\e[?25l"
    echo ""
    for ((k=0; k<12; k++)); do
        local idx=$((k % ${#frames[@]}))
        printf "\r ${M}${frames[$idx]} ${C}%-45s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-45s${N}\n" "$label — Ready"
    sleep 0.2
    printf "\e[?25h"
}

# Startup Splash Animation (SPARK TECH | SKA)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                 ║${N}"
        " ${C}║  ${M}${BOLD}█▀▀╗ █▀█╗ ▄▀█╗ █▀█╗ █▄▀╗${N}  ${W}${BOLD}▀█▀╗ █▀▀╗ █▀▀╗ █ █╗${N}  ${C}${BOLD}█▀▀╗ █▄▀╗ ▄▀█╗${N}  ${C}║${N}"
        " ${C}║  ${V}${BOLD}▀▀█║ █▀▀╝ █▀█║ █▀▄║ █▀▄║${N}  ${C}${BOLD} █╔╝ █▀▀║ █╔═╝ █▀█║${N}  ${M}${BOLD}▀▀█║ █▀▄║ █▀█║${N}  ${C}║${N}"
        " ${C}║  ${B}${BOLD}▀▀▀╝ ▀╝   ▀ ▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${D}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀ ▀╝${N}  ${V}${BOLD}▀▀▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${C}║${N}"
        " ${C}║                                                                 ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║          ${M}✦${W}${BOLD}  SPARK TECH | SKA  ${C}•${W}  CONTROL PANEL v3.0  ${M}✦${N}          ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.055
    done

    echo ""
    local width=36
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar=""
        local ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Panel...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!${N}\n" "$(printf '█%.0s' {1..36})"
    sleep 0.4
    printf "\e[?25h"
}

# Main Header Banner + Live Status Bar
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║  ${C}${BOLD}█▀▀╗ █▀█╗ ▄▀█╗ █▀█╗ █▄▀╗${N}  ${W}${BOLD}▀█▀╗ █▀▀╗ █▀▀╗ █ █╗${N}  ${M}${BOLD}█▀▀╗ █▄▀╗ ▄▀█╗${N}  ${M}║${N}"
    echo -e " ${M}║  ${V}${BOLD}▀▀█║ █▀▀╝ █▀█║ █▀▄║ █▀▄║${N}  ${C}${BOLD} █╔╝ █▀▀║ █╔═╝ █▀█║${N}  ${V}${BOLD}▀▀█║ █▀▄║ █▀█║${N}  ${M}║${N}"
    echo -e " ${M}║  ${B}${BOLD}▀▀▀╝ ▀╝   ▀ ▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${D}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀ ▀╝${N}  ${B}${BOLD}▀▀▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-14.14s${N}   ${D}│${N}   ${D}RAM: ${C}%-14.14s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-36s${N}${D}%22s${N}  ${C}║${N}\n" "MAIN MENU" "[ SERVER MANAGER ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "SSL & Network Setup" "Certbot / Nginx"
    printf " ${C}║${N}  ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "Wings Node Setup" "Install + Config"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "Database Manager" "MySQL / MariaDB"
    printf " ${C}║${N}  ${V}${BOLD}[4]${N}  ${V}▸${N} ${W}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "Wings Service Control" "Start / Stop / Restart"
    printf " ${C}║${N}  ${R}${BOLD}[5]${N}  ${R}▸${N} ${W}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "Uninstall Wings" "Panel-Safe Clean"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${M}${BOLD}[0]${N}  ${M}▸${N} ${D}%-30s${N}${D}%24s${N}  ${C}║${N}\n" "Exit Control Panel" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}SPARK TECH | SKA${N}  ${D}»${N}  ${W}${BOLD}%-38s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# Live Spinner + Progress Bar Runner
run_step() {
    local current=$1
    local total=$2
    local message=$3
    shift 3

    local width=24
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar=""
    local ebar=""
    for ((i=0; i<filled; i++)); do fbar+="█"; done
    for ((i=0; i<empty; i++)); do ebar+="░"; done

    "$@" > /dev/null 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$i]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${W}%-28s${N}" "$percent" "$message"
        i=$(( (i + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local status=$?

    if [[ $status -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${W}%-28s${N}\n" "$percent" "$message"
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${R}%-28s${N}\n" "$percent" "$message"
    fi
    printf "\e[?25h"
}

# Quick Action Spinner (For Wings Start / Stop / Restart)
run_action() {
    local label="$1"
    shift
    "$@" > /dev/null 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0

    printf "\e[?25l"
    echo ""
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$i]} ${C}%-45s${N}" "$label..."
        i=$(( (i + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${W}${BOLD}%-45s${N}\n" "$label — Done"
    else
        printf "\r ${R}✕ ${R}${BOLD}%-45s${N}\n" "$label — Failed (Is Wings installed?)"
    fi
    sleep 0.9
}

# Option 1: SSL & Public IP Setup
public_ip_setup() {
    show_sub_header "SSL & NETWORK SETUP" "$G"

    printf "\e[?25l"
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local tmp_ip="/tmp/.spark_ip_$$"
    (curl -s --max-time 5 https://ipinfo.io/ip || echo "Unable to detect") > "$tmp_ip" 2>/dev/null &
    local ip_pid=$!
    local s=0
    while kill -0 "$ip_pid" 2>/dev/null; do
        printf "\r ${C}${spin[$s]} ${D}Detecting Public IP...${N}"
        s=$(( (s + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$ip_pid"
    PUBLIC_IP=$(cat "$tmp_ip" 2>/dev/null)
    rm -f "$tmp_ip"
    [[ -z "$PUBLIC_IP" ]] && PUBLIC_IP="Unable to detect"
    printf "\e[?25h"
    printf "\r ${G}● ${D}PUBLIC IP ${C}▸ ${W}${BOLD}%-30s${N}\n" "$PUBLIC_IP"

    echo -e "\n ${M}${BOLD}◈ DOMAIN CONFIGURATION${N}"
    echo -e " ${D}${HR}${N}"
    echo -ne " ${C}▸ ${W}Enter Domain for SSL ${D}(e.g., panel.example.com)${W}: ${C}"
    read -r DOMAIN
    printf "${N}"

    if [[ -z "$DOMAIN" ]]; then
        echo -e "\n ${R}✕ No domain entered. Setup aborted.${N}"
        echo -e " ${D}${HR}${N}\n"
        read -rp " Press Enter to continue..."
        return
    fi

    echo -e " ${G}✓ ${D}Target Domain ${C}▸ ${W}${BOLD}$DOMAIN${N}"

    echo -e "\n ${M}${BOLD}◈ STEP 01 ${D}─ ${W}SYSTEM UPDATES & DATABASE${N}"
    echo -e " ${D}${HR}${N}"

    run_step 1 5 "Updating package list" apt update -y
    run_step 2 5 "Installing MySQL & MariaDB" apt install -y mysql-server mariadb-server
    run_step 3 5 "Starting database services" bash -c "systemctl enable mysql; systemctl enable mariadb; systemctl start mysql; systemctl start mariadb"

    echo -e "\n ${M}${BOLD}◈ STEP 02 ${D}─ ${W}SSL CERTIFICATE PROVISIONING${N}"
    echo -e " ${D}${HR}${N}"

    run_step 4 5 "Installing Certbot + Nginx" apt install -y certbot python3-certbot-nginx
    run_step 5 5 "Requesting SSL certificate" certbot certonly --nginx -d "$DOMAIN" --non-interactive --agree-tos --email "admin@$DOMAIN"

    echo -e "\n ${D}${HR}${N}"
    echo -e " ${G}${BOLD}✓ COMPLETE${N} ${D}│${N} ${W}SSL setup finished for ${C}${DOMAIN}${N}\n"
    read -rp " Press Enter to return to menu..."
}

# Option 4: Wings Service Control
wings_control() {
    while true; do
        show_sub_header "WINGS SERVICE CONTROL" "$V"

        local st_col="$Y"
        local st_txt="○ NOT INSTALLED"
        if [[ -f /etc/systemd/system/wings.service ]]; then
            local state
            state=$(systemctl is-active wings 2>/dev/null || true)
            if [[ "$state" == "active" ]]; then
                st_col="$G"
                st_txt="● RUNNING"
            else
                st_col="$R"
                st_txt="● STOPPED ($state)"
            fi
        fi

        echo -e " ${V}╔${HR}╗${N}"
        printf " ${V}║${N}  ${D}WINGS DAEMON${N}   ${D}│${N}   ${D}STATUS:${N} ${st_col}${BOLD}%-34s${N}  ${V}║${N}\n" "$st_txt"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        printf " ${V}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Start Wings" "systemctl start wings"
        printf " ${V}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Stop Wings" "systemctl stop wings"
        printf " ${V}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Restart Wings" "systemctl restart wings"
        printf " ${V}║${N}  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Check Wings Status" "Detailed Service Info"
        printf " ${V}║${N}  ${M}${BOLD}[5]${N}  ${M}▸${N} ${W}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Live Wings Logs" "Press Ctrl+C to Exit"
        box_empty "$V"
        echo -e " ${V}║  ${D}${THIN}${V}  ║${N}"
        printf " ${V}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-30s${N}${D}%24s${N}  ${V}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${C}${BOLD}WINGS CONTROL${N}${V}]═[${D}SELECT 0-5${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r wopt
        printf "${N}"

        case $wopt in
            1)
                run_action "Starting Wings daemon" sudo systemctl start wings
                ;;
            2)
                run_action "Stopping Wings daemon" sudo systemctl stop wings
                ;;
            3)
                run_action "Restarting Wings daemon" sudo systemctl restart wings
                ;;
            4)
                echo ""
                sudo systemctl status wings --no-pager || true
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            5)
                echo -e "\n ${C}▸ Streaming live logs (Press Ctrl+C to return)...${N}\n"
                trap ':' INT
                sudo journalctl -u wings -f -n 50 || true
                trap 'printf "\e[?25h\e[0m\n"; exit 0' INT
                ;;
            0|b|B)
                return
                ;;
            *)
                echo -e "\n ${R}✕ Invalid option! Please select 0-5${N}"
                sleep 0.8
                ;;
        esac
    done
}

# Option 5: Uninstall Wings (Panel Safe)
uninstall_wings() {
    show_sub_header "UNINSTALL WINGS (PANEL SAFE)" "$R"

    echo -e " ${Y}${BOLD}◈ NOTICE${N}"
    echo -e " ${D}${HR}${N}"
    echo -e " ${W}▸ Removes Pterodactyl Wings service & binaries${N}"
    echo -e " ${W}▸ Cleans Docker containers & cached images${N}"
    echo -e " ${G}▸ Panel installation remains completely intact${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall Wings? ${D}(y/N)${W}: ${R}"
    read -r U
    printf "${N}"

    if [[ "$U" != "y" && "$U" != "Y" ]]; then
        echo -e "\n ${D}○ Uninstallation cancelled.${N}\n"
        read -rp " Press Enter to continue..."
        return
    fi

    echo ""
    run_step 1 2 "Removing Wings daemon" bash -c "systemctl disable --now wings; rm -f /etc/systemd/system/wings.service; rm -rf /etc/pterodactyl /var/lib/pterodactyl; rm -f /usr/local/bin/wings"
    run_step 2 2 "Cleaning Docker system" docker system prune -a -f

    echo -e "\n ${M}${BOLD}◈ OPTIONAL ${D}─ ${W}DATABASE REMOVAL${N}"
    echo -e " ${D}${HR}${N}"
    echo -ne " ${C}▸ ${W}Delete MariaDB database & user? ${D}(y/N)${W}: ${C}"
    read -r DBDEL
    printf "${N}"

    if [[ "$DBDEL" == "y" || "$DBDEL" == "Y" ]]; then
        echo -ne " ${D}  Database name: ${W}"
        read -r DROPDB
        echo -ne " ${D}  Database user: ${W}"
        read -r DROPUSER
        printf "${N}"

        if [[ -n "$DROPDB" ]]; then
            mysql -e "DROP DATABASE IF EXISTS \`$DROPDB\`;" 2>/dev/null
            echo -e " ${G}✓ Database '${W}$DROPDB${G}' deleted${N}"
        fi

        if [[ -n "$DROPUSER" ]]; then
            mysql -e "DROP USER IF EXISTS '$DROPUSER'@'127.0.0.1';" 2>/dev/null
            echo -e " ${G}✓ User '${W}$DROPUSER${G}' deleted${N}"
        fi

        mysql -e "FLUSH PRIVILEGES;" 2>/dev/null
    else
        echo -e " ${D}○ Database kept intact.${N}"
    fi

    echo -e "\n ${D}${HR}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALLATION COMPLETE${N} ${D}│${N} ${W}Panel files preserved.${N}\n"
    read -rp " Press Enter to continue..."
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                          ${W}${BOLD}✦  GOODBYE  ✦${N}                          ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║       ${C}Thank you for using ${W}${BOLD}SPARK TECH | SKA${N}${C} Control Panel        ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down control panel safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Launch Startup Intro
startup_animation

# Main Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}SPARK TECH | SKA${N}${C}]═[${D}SELECT 0-5${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case $opt in
        1)
            transition_anim "Opening SSL & Network Setup"
            public_ip_setup
            ;;
        2)
            transition_anim "Launching Wings Node Setup"
            show_sub_header "WINGS NODE SETUP" "$C"
            run_remote_script "Wings Installer (first)" "$FIRST_URL"
            run_remote_script "Wings Setup (second)" "$SECOND_URL"
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Launching Database Manager"
            show_sub_header "DATABASE MANAGER" "$Y"
            run_remote_script "Database Manager" "$DB_URL"
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening Wings Service Control"
            wings_control
            ;;
        5)
            transition_anim "Opening Wings Uninstaller"
            uninstall_wings
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Please select 0-5${N}"
            sleep 0.9
            ;;
    esac
done
