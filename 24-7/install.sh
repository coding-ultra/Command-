#!/usr/bin/env bash
# ==============================================================================
#  24/7 KEEP-ALIVE SERVICE CONTROL CENTER — SPARK TECH | SKA
# ==============================================================================

INSTALL_DIR="/opt/spark-247"
PY_SCRIPT="${INSTALL_DIR}/keepalive.py"
WORK_DIR="${INSTALL_DIR}/24"
LOG_FILE="${INSTALL_DIR}/service.log"
PID_FILE="${INSTALL_DIR}/service.pid"
SERVICE_NAME="spark-247"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
TMP_LOG="/tmp/.spark_247_$$.log"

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

SYS_OS=""
SYS_RAM=""
SYS_IP=""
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

has_systemd() {
    command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]
}

is_running() {
    if has_systemd && systemctl is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
        return 0
    fi
    if [[ -f "$PID_FILE" ]]; then
        local pid
        pid=$(cat "$PID_FILE" 2>/dev/null)
        if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
    fi
    return 1
}

is_installed() {
    [[ -f "$PY_SCRIPT" ]]
}

get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    else
        SYS_OS="Linux"
    fi
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"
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

ensure_python() {
    if command -v python3 >/dev/null 2>&1; then
        return 0
    fi
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq python3
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache python3
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q python3
    else
        echo "python3 not found and package manager is unsupported."
        return 1
    fi
}

write_python_worker() {
    mkdir -p "$INSTALL_DIR" "$WORK_DIR"
    cat << 'PYEOF' > "$PY_SCRIPT"
#!/usr/bin/env python3
import os
import random
import signal
import string
import sys
import time

M = "\033[95m"
C = "\033[96m"
G = "\033[92m"
Y = "\033[93m"
R = "\033[91m"
W = "\033[97m"
D = "\033[90m"
BOLD = "\033[1m"
N = "\033[0m"

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
FOLDER_NAME = os.path.join(BASE_DIR, "24")
CURRENT_FILE = None


def display_banner():
    print(f"""{M}{BOLD}
  ╔══════════════════════════════════════════════════╗
  ║  █▀▀ █▀█ ▄▀█ █▀█ █▄▀   ▀█▀ █▀▀ █▀▀ █ █   █▀▀ █▄▀ ║
  ║  ▀▀█ █▀▀ █▀█ █▀▄ █▀▄    █  █▀▀ █   █▀█   ▀▀█ █▀▄ ║
  ║  ▀▀▀ ▀   ▀ ▀ ▀ ▀ ▀ ▀    ▀  ▀▀▀ ▀▀▀ ▀ ▀   ▀▀▀ ▀ ▀ ║
  ╠══════════════════════════════════════════════════╣
  ║{C}       24/7 KEEP-ALIVE ENGINE  │  SPARK TECH SKA  {M}║
  ╚══════════════════════════════════════════════════╝{N}
""", flush=True)


def generate_random_string(length=100):
    return "".join(random.choices(string.ascii_letters + string.digits, k=length))


def handle_exit(signum, frame):
    if CURRENT_FILE and os.path.exists(CURRENT_FILE):
        try:
            os.remove(CURRENT_FILE)
        except OSError:
            pass
    print(f"\n{Y}[SPARK TECH | SKA] 24/7 Service stopped cleanly.{N}", flush=True)
    sys.exit(0)


def create_edit_delete_file():
    global CURRENT_FILE
    os.makedirs(FOLDER_NAME, exist_ok=True)
    while True:
        try:
            file_name = os.path.join(FOLDER_NAME, f"{generate_random_string(8)}.txt")
            CURRENT_FILE = file_name

            with open(file_name, "w", encoding="utf-8") as file:
                for _ in range(random.randint(10, 100)):
                    file.write(generate_random_string(100) + "\n")
            print(f"{G}[CREATED]{N} {W}{file_name}{N}", flush=True)
            time.sleep(2)

            with open(file_name, "w", encoding="utf-8") as file:
                for _ in range(random.randint(10, 100)):
                    file.write(generate_random_string(100) + "\n")
            print(f"{C}[EDITED ]{N} {W}{file_name}{N}", flush=True)
            time.sleep(1)

            os.remove(file_name)
            CURRENT_FILE = None
            print(f"{M}[DELETED]{N} {D}{file_name}{N}", flush=True)
            time.sleep(1)
        except Exception as e:
            print(f"{R}[ERROR  ]{N} An error occurred: {e}", flush=True)
            time.sleep(5)


if __name__ == "__main__":
    signal.signal(signal.SIGINT, handle_exit)
    signal.signal(signal.SIGTERM, handle_exit)
    display_banner()
    create_edit_delete_file()
PYEOF
    chmod +x "$PY_SCRIPT"
}

start_background_service() {
    if has_systemd; then
        cat << EOF > "$SERVICE_FILE"
[Unit]
Description=SPARK TECH | SKA 24/7 Keep-Alive Service
After=network.target

[Service]
Type=simple
WorkingDirectory=${INSTALL_DIR}
ExecStart=/usr/bin/env python3 -u ${PY_SCRIPT}
Restart=always
RestartSec=3
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload
        systemctl enable --now "$SERVICE_NAME"
    else
        stop_background_service >/dev/null 2>&1 || true
        : > "$LOG_FILE"
        nohup python3 -u "$PY_SCRIPT" >> "$LOG_FILE" 2>&1 &
        echo "$!" > "$PID_FILE"
        sleep 1
        kill -0 "$(cat "$PID_FILE")" 2>/dev/null
    fi
}

stop_background_service() {
    if has_systemd && [[ -f "$SERVICE_FILE" ]]; then
        systemctl stop "$SERVICE_NAME" 2>/dev/null || true
    fi
    if [[ -f "$PID_FILE" ]]; then
        local pid
        pid=$(cat "$PID_FILE" 2>/dev/null)
        if [[ "$pid" =~ ^[0-9]+$ ]]; then
            kill "$pid" 2>/dev/null || true
            sleep 0.5
            kill -9 "$pid" 2>/dev/null || true
        fi
        rm -f "$PID_FILE"
    fi
    pkill -f "$PY_SCRIPT" 2>/dev/null || true
    return 0
}

show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local svc_stat mode_tag
    if is_running; then
        svc_stat="${G}● 24/7 RUNNING${N}"
    elif is_installed; then
        svc_stat="${Y}● STOPPED${N}"
    else
        svc_stat="${R}○ NOT INSTALLED${N}"
    fi
    has_systemd && mode_tag="systemd" || mode_tag="nohup"

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 44)); then
        box_center "$M" "${C}${BOLD}▀█ █ █  ▄▀ ▀▀█   █▀▀ █▀▀ █▀█ █ █ ▀█▀ █▀▀ █▀▀${N}"
        box_center "$M" "${V}${BOLD}█▄ ▀▀█ ▄▀    █   ▀▀█ █▀▀ █▀▄ ▀▄▀  █  █   █▀▀${N}"
        box_center "$M" "${B}${BOLD}▀▀   ▀ ▀     ▀   ▀▀▀ ▀▀▀ ▀ ▀  ▀  ▀▀▀ ▀▀▀ ▀▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}24/7 SERVICE${N} ${D}│${N} ${Y}${BOLD}SPARK TECH SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${svc_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}Mode:${N} ${Y}${mode_tag}${N}"
    else
        box_split "$M" "${svc_stat}" "${D}Mode:${N} ${Y}${mode_tag}${N}"
        box_split "$M" "${D}OS:${N} ${W}${SYS_OS}${N}" "${D}RAM:${N} ${C}${SYS_RAM}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}24/7 SERVICE MANAGER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install & Start 24/7 Service${N}" "${D}Auto-Restart Background${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Run in Foreground (Live)${N}" "${D}Direct Terminal Output${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop 24/7 Service${N}" "${D}Pause Background Worker${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Restart 24/7 Service${N}" "${D}Reload Background Worker${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}View Live Logs${N}" "${D}Ctrl+C Returns to Menu${N}"
    box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Uninstall 24/7 Service${N}" "${D}Remove Script & Folder${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

action_install_start() {
    echo ""
    run_step 1 3 "Checking Python3 runtime" ensure_python || return 1
    run_step 2 3 "Writing SPARK TECH 24/7 worker" write_python_worker || return 1
    run_step 3 3 "Starting 24/7 background service" start_background_service || return 1

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ 24/7 SERVICE IS NOW ACTIVE${N}"
    box_center "$G" "${D}Script: ${C}${PY_SCRIPT}${D}  │  ${M}SPARK TECH | SKA${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

action_run_foreground() {
    echo ""
    run_step 1 2 "Checking Python3 runtime" ensure_python || return 1
    run_step 2 2 "Preparing SPARK TECH 24/7 script" write_python_worker || return 1

    echo -e "\n ${C}▸${N} ${W}Running in foreground ${D}(Press Ctrl+C to stop & return to menu)...${N}\n"
    trap 'echo ""' INT
    python3 -u "$PY_SCRIPT" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

action_stop() {
    echo ""
    run_step 1 1 "Stopping 24/7 service" stop_background_service
}

action_restart() {
    echo ""
    if ! is_installed; then
        echo -e " ${R}✕ Service is not installed yet! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 2 "Stopping 24/7 service" stop_background_service
    run_step 2 2 "Starting 24/7 service" start_background_service
}

action_logs() {
    echo ""
    if ! is_installed; then
        echo -e " ${R}✕ 24/7 Service is not installed yet!${N}"
        return 1
    fi
    echo -e " ${C}▸${N} ${W}Streaming 24/7 live logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    if has_systemd && [[ -f "$SERVICE_FILE" ]]; then
        journalctl -u "$SERVICE_NAME" -n 30 -f --no-pager || true
    elif [[ -f "$LOG_FILE" ]]; then
        tail -n 30 -f "$LOG_FILE" || true
    else
        echo -e " ${Y}▸ No logs found yet. Start the service with [1] first.${N}"
    fi
    trap 'cleanup; echo ""; exit 0' INT TERM
}

action_uninstall() {
    echo ""
    echo -ne " ${R}▸ ${W}Remove 24/7 Service and delete ${INSTALL_DIR}? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}\n"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    run_step 1 2 "Stopping & disabling service" bash -c "
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl disable --now '${SERVICE_NAME}' >/dev/null 2>&1 || true
            rm -f '${SERVICE_FILE}'
            systemctl daemon-reload >/dev/null 2>&1 || true
        fi
        pkill -f '${PY_SCRIPT}' >/dev/null 2>&1 || true
    "
    run_step 2 2 "Cleaning up files & 24/ folder" rm -rf "$INSTALL_DIR"
    echo -e "\n ${G}✓ 24/7 Service uninstalled cleanly.${N}"
}

check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}24/7 HUB${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            action_install_start
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            action_run_foreground
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            action_stop
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            action_restart
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            action_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            action_uninstall
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}24/7 SERVICE PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
