#!/usr/bin/env bash
# ==============================================================================
#  SHELLNGN PRO CYBER HUD CONTROL CENTER (Docker Auto-Installer & Manager)
#  UI Engine & Branding : SPARK TECH | SKA
# ==============================================================================

SHELLNGN_PORT_FILE="/root/.shellngn_port"
CONTAINER_NAME="shellngn"
IMAGE_NAME="shellngn/pro:latest"
TMP_LOG="/tmp/.spark_shellngn_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# 256-Color Neon Cyber Palette (SPARK TECH | SKA)
NC1="\e[38;5;51m"    # Electric Cyan
NC2="\e[38;5;45m"    # Neon Sky
NC3="\e[38;5;39m"    # Deep Cyber Blue
NP1="\e[38;5;201m"   # Hot Neon Magenta
NP2="\e[38;5;165m"   # Cyber Fuchsia
NV1="\e[38;5;135m"   # Neon Violet
NV2="\e[38;5;99m"    # Plasma Purple
NG1="\e[38;5;46m"    # Matrix Green
NG2="\e[38;5;48m"    # Mint Neon
NY1="\e[38;5;226m"   # Cyber Yellow
NO1="\e[38;5;208m"   # Neon Orange
NR1="\e[38;5;196m"   # Laser Red
NW="\e[38;5;255m"    # Pure White
ND="\e[38;5;242m"    # Slate Dim
ND2="\e[38;5;238m"   # Dark Rail
BOLD="\e[1m"
N="\e[0m"

# Glowing Pill Badges
PILL_ON="\e[48;5;22;38;5;46;1m ● ONLINE \e[0m"
PILL_STOP="\e[48;5;58;38;5;226;1m ◐ STOPPED \e[0m"
PILL_OFF="\e[48;5;52;38;5;196;1m ○ OFFLINE \e[0m"
PILL_DK_ON="\e[48;5;23;38;5;51;1m DOCKER ON \e[0m"
PILL_DK_OFF="\e[48;5;52;38;5;203;1m DOCKER OFF \e[0m"

SYS_OS=""
SYS_RAM=""
SYS_RAM_PCT=0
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
        content="${NW}${plain}${N}"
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
    local col="${1:-$NC1}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

box_divider() {
    local col="${1:-$NC1}"
    printf " ${col}║${N} ${ND2}%s${N} ${col}║${N}\n" "$THIN"
}

grad_bar() {
    local pct="$1" width="$2"
    local fil=$((width * pct / 100))
    ((fil > width)) && fil=$width
    ((fil < 0)) && fil=0
    local out="" i col
    local grad=(51 45 39 99 135 165 201)
    local glen=${#grad[@]}
    for ((i=0; i<width; i++)); do
        if ((i < fil)); then
            col="${grad[$((i * glen / width))]}"
            out+="\e[38;5;${col}m█"
        else
            out+="${ND2}░"
        fi
    done
    printf '%b%b' "$out" "$N"
}

ram_mini_bar() {
    local pct="$1" width=8
    local fil=$((width * pct / 100))
    ((fil > width)) && fil=$width
    ((fil < 0)) && fil=0
    local bar_col="$NG1"
    ((pct >= 65)) && bar_col="$NY1"
    ((pct >= 85)) && bar_col="$NR1"
    local fb eb
    fb=$(repeat_str '█' "$fil")
    eb=$(repeat_str '░' $((width - fil)))
    printf '%b' "${ND}[${bar_col}${fb}${ND2}${eb}${ND}]${N}"
}

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        refresh_box_dims
        echo ""
        echo -e " ${NR1}╔${HR}╗${N}"
        box_center "$NR1" "${NR1}${BOLD}✕ ROOT REQUIRED${N} ${ND}│${N} ${NW}Run: sudo bash $0${N}"
        echo -e " ${NR1}╚${HR}╝${N}\n"
        exit 1
    fi
}

# ==========================================================
# CYBERPUNK GLITCH & LASER BOOT INTRO (~3.5 SECONDS)
# ==========================================================
cyber_boot_intro() {
    local cols lines
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    lines=$(tput lines 2>/dev/null || echo "${LINES:-24}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    [[ "$lines" =~ ^[0-9]+$ ]] || lines=24

    local bw=$((cols - 8))
    ((bw > 56)) && bw=56
    ((bw < 30)) && bw=30
    local start_col=$(( (cols - bw) / 2 + 1 ))
    ((start_col < 1)) && start_col=1
    local mid_row=$((lines / 2 - 4))
    ((mid_row < 2)) && mid_row=2

    local border_top
    border_top=$(repeat_str '━' $((bw - 2)))
    local target_title="S H E L L N G N   P R O"
    local tlen=${#target_title}
    local glyphs="01X#%&@*+=/<>[]{}~"
    local glen=${#glyphs}
    local stages=(
        "INITIALIZING CYBER KERNEL..."
        "SCANNING DOCKER ENGINE..."
        "CALIBRATING SSH GATEWAY..."
        "LOADING NEON HUD INTERFACE..."
        "SPARK TECH | SKA READY!"
    )

    printf "\e[?25l"
    clear

    local frame total_frames=36
    local p_w=$((bw - 12))
    ((p_w < 14)) && p_w=14

    for ((frame=0; frame<=total_frames; frame++)); do
        local pct=$((frame * 100 / total_frames))
        local reveal=$((frame * tlen / (total_frames - 6)))
        ((reveal > tlen)) && reveal=$tlen

        # Glitch decrypt title
        local disp="" idx ch g_idx
        for ((idx=0; idx<tlen; idx++)); do
            ch="${target_title:$idx:1}"
            if [[ "$ch" == " " ]]; then
                disp+=" "
            elif ((idx < reveal)); then
                disp+="${ch}"
            else
                g_idx=$(( (frame * 7 + idx * 13) % glen ))
                disp+="${glyphs:$g_idx:1}"
            fi
        done

        # Moving laser pulse across top & bottom rails
        local rail_len=$((bw - 2))
        local laser_pos=$(( (frame * 2) % rail_len ))
        local left_seg right_seg laser_seg="━━━"
        local r_after=$((rail_len - laser_pos - 3))
        ((r_after < 0)) && r_after=0
        left_seg=$(repeat_str '━' "$laser_pos")
        right_seg=$(repeat_str '━' "$r_after")

        local stage_idx=$((frame * ${#stages[@]} / (total_frames + 1)))
        local stage_txt="${stages[$stage_idx]}"

        local tpad=$(( (bw - 2 - tlen) / 2 ))
        ((tpad < 0)) && tpad=0
        local sp_sub="SPARK TECH | SKA  //  WEBVPS"
        local spad=$(( (bw - 2 - ${#sp_sub}) / 2 ))
        ((spad < 0)) && spad=0

        local gbar
        gbar=$(grad_bar "$pct" "$p_w")

        # Draw cyber frame
        printf "\e[%d;%dH${NV2}┏%s${NC1}${BOLD}%s${NV2}%s┓${N}" "$mid_row" "$start_col" "$left_seg" "${laser_seg:0:$((rail_len - laser_pos > 3 ? 3 : rail_len - laser_pos))}" "$right_seg"
        printf "\e[%d;%dH${NV2}┃%*s┃${N}" $((mid_row + 1)) "$start_col" $((bw - 2)) ""
        printf "\e[%d;%dH${NV2}┃%*s${NC1}${BOLD}%s${N}%*s${NV2}┃${N}" $((mid_row + 2)) "$start_col" "$tpad" "" "$disp" $((bw - 2 - tpad - tlen)) ""
        printf "\e[%d;%dH${NV2}┃%*s${NP1}%s${N}%*s${NV2}┃${N}" $((mid_row + 3)) "$start_col" "$spad" "" "$sp_sub" $((bw - 2 - spad - ${#sp_sub})) ""
        printf "\e[%d;%dH${NV2}┃%*s┃${N}" $((mid_row + 4)) "$start_col" $((bw - 2)) ""
        printf "\e[%d;%dH${NV2}┣${ND2}%s${NV2}┫${N}" $((mid_row + 5)) "$start_col" "$border_top"

        local bar_pad=$(( (bw - 2 - p_w - 7) / 2 ))
        ((bar_pad < 0)) && bar_pad=0
        printf "\e[%d;%dH${NV2}┃%*s${ND}[${gbar}${ND}] ${NY1}${BOLD}%3d%%${N}%*s${NV2}┃${N}" \
            $((mid_row + 6)) "$start_col" "$bar_pad" "" "$pct" $((bw - 2 - bar_pad - p_w - 7)) ""

        local st_pad=$(( (bw - 2 - ${#stage_txt}) / 2 ))
        ((st_pad < 0)) && st_pad=0
        local st_col="$NC2"
        ((frame == total_frames)) && st_col="$NG1"
        printf "\e[%d;%dH${NV2}┃%*s${st_col}%s${N}%*s${NV2}┃${N}" \
            $((mid_row + 7)) "$start_col" "$st_pad" "" "$stage_txt" $((bw - 2 - st_pad - ${#stage_txt})) ""

        printf "\e[%d;%dH${NV2}┗${NP2}%s${NV2}┛${N}" $((mid_row + 8)) "$start_col" "$border_top"

        sleep 0.06
    done

    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# NEXT-GEN KINETIC CYBER LOADER (REPLACES BASIC SPINNER)
# ==========================================================
run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    : > "$TMP_LOG"
    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!

    # Kinetic scanner wave frames (bouncing neon pulse)
    local rail=(
        "▓█▓░░░░░░░░░"
        "░▓█▓░░░░░░░░"
        "░░▓█▓░░░░░░░"
        "░░░▓█▓░░░░░░"
        "░░░░▓█▓░░░░░"
        "░░░░░▓█▓░░░░"
        "░░░░░░▓█▓░░░"
        "░░░░░░░▓█▓░░"
        "░░░░░░░░▓█▓░"
        "░░░░░░░░░▓█▓"
        "░░░░░░░░▓█▓░"
        "░░░░░░░▓█▓░░"
        "░░░░░░▓█▓░░░"
        "░░░░░▓█▓░░░░"
        "░░░░▓█▓░░░░░"
        "░░░▓█▓░░░░░░"
        "░░▓█▓░░░░░░░"
        "░▓█▓░░░░░░░░"
    )
    local colors=("$NC1" "$NC2" "$NV1" "$NP1" "$NP2" "$NV1")
    local idx=0 cidx=0
    local start_ms
    start_ms=$(date +%s%3N 2>/dev/null || echo "$(( $(date +%s) * 1000 ))")

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        local now_ms elapsed_ds sec tenth
        now_ms=$(date +%s%3N 2>/dev/null || echo "$(( $(date +%s) * 1000 ))")
        elapsed_ds=$(( (now_ms - start_ms) / 100 ))
        ((elapsed_ds < 0)) && elapsed_ds=0
        sec=$((elapsed_ds / 10))
        tenth=$((elapsed_ds % 10))

        local rcol="${colors[$cidx]}"
        printf "\r\e[2K ${NV1}[${NY1}%d/%d${NV1}] ${ND}⟦${rcol}${BOLD}%s${ND}⟧ ${NW}%-26.26s ${ND}│ ${NC2}%02d.%ds${N}" \
            "$current" "$total" "${rail[$idx]}" "$label" "$sec" "$tenth"

        idx=$(( (idx + 1) % ${#rail[@]} ))
        ((idx % 3 == 0)) && cidx=$(( (cidx + 1) % ${#colors[@]} ))
        sleep 0.055
    done

    wait "$pid"
    local rc=$?
    local end_ms elapsed_ds sec tenth
    end_ms=$(date +%s%3N 2>/dev/null || echo "$(( $(date +%s) * 1000 ))")
    elapsed_ds=$(( (end_ms - start_ms) / 100 ))
    ((elapsed_ds < 0)) && elapsed_ds=0
    sec=$((elapsed_ds / 10))
    tenth=$((elapsed_ds % 10))
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r\e[2K ${NG1}[${BOLD} ✓ ${N}${NG1}] ${ND}⟦${NG1}████████████${ND}⟧ ${NW}%-26.26s ${ND}│ ${NG2}DONE ${ND}(%d.%ds)${N}\n" \
            "$label" "$sec" "$tenth"
        return 0
    else
        printf "\r\e[2K ${NR1}[${BOLD} ✕ ${N}${NR1}] ${ND}⟦${NR1}▓▓▓▓▓▓▓▓▓▓▓▓${ND}⟧ ${NR1}%-26.26s ${ND}│ ${NR1}FAIL ${ND}(%d.%ds)${N}\n" \
            "$label" "$sec" "$tenth"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${NR1}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

# ==========================================================
# SYSTEM & DOCKER HELPERS
# ==========================================================
get_port() {
    if [[ -f "$SHELLNGN_PORT_FILE" ]]; then
        local p
        p=$(ascii_clean "$(cat "$SHELLNGN_PORT_FILE" 2>/dev/null)")
        [[ "$p" =~ ^[0-9]+$ ]] && { printf '%s' "$p"; return; }
    fi
    printf '8080'
}

shellngn_exists() {
    command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

shellngn_running() {
    command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

port_in_use() {
    local port="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)"
    elif command -v netstat >/dev/null 2>&1; then
        netstat -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)"
    else
        return 1
    fi
}

get_sys_info() {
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

    if [[ -r /proc/meminfo ]]; then
        local tot avail used
        tot=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$avail" ]] && avail=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        used=$((tot - avail))
        ((tot > 0)) && SYS_RAM_PCT=$((used * 100 / tot)) || SYS_RAM_PCT=0
    fi

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"
}

install_docker() {
    if ! command -v docker >/dev/null 2>&1; then
        if command -v apk >/dev/null 2>&1; then
            apk update && apk add --no-cache docker curl || return 1
        elif command -v apt-get >/dev/null 2>&1; then
            export DEBIAN_FRONTEND=noninteractive
            apt-get update -qq && apt-get install -y -qq curl ca-certificates || return 1
            curl -fsSL https://get.docker.com | sh || return 1
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl && curl -fsSL https://get.docker.com | sh || return 1
        else
            echo "Unsupported package manager. Install Docker manually."
            return 1
        fi
    fi

    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        systemctl enable --now docker >/dev/null 2>&1 || true
    elif command -v rc-service >/dev/null 2>&1; then
        rc-update add docker default >/dev/null 2>&1 || true
        rc-service docker start >/dev/null 2>&1 || true
    elif command -v service >/dev/null 2>&1; then
        service docker start >/dev/null 2>&1 || true
    fi

    local tries=0
    while ! docker info >/dev/null 2>&1 && ((tries < 10)); do
        sleep 1
        ((tries++))
    done
    docker info >/dev/null 2>&1
}

# ==========================================================
# CYBER HUD HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local doc_pill sng_pill sng_port ram_bar
    sng_port=$(get_port)
    ram_bar=$(ram_mini_bar "$SYS_RAM_PCT")

    if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        doc_pill="$PILL_DK_ON"
    else
        doc_pill="$PILL_DK_OFF"
    fi

    if shellngn_running; then
        sng_pill="$PILL_ON"
    elif shellngn_exists; then
        sng_pill="$PILL_STOP"
    else
        sng_pill="$PILL_OFF"
    fi

    echo ""
    echo -e " ${NP1}╔${HR}╗${N}"
    box_split "$NP1" "${NC1}${BOLD}◈ WEBVPS ENGINE${N}" "${NV1}SPARK TECH ${NP1}│ ${NY1}${BOLD}SKA${N}"
    echo -e " ${NP1}╠${HR}╣${N}"
    box_empty "$NP1"
    if ((INNER_W >= 46)); then
        box_center "$NP1" "${NC1}${BOLD}█▀▀ █ █ █▀▀ █   █   █▄ █ █▀▀ █▄ █  ${NP1}█▀█ █▀█ █▀█${N}"
        box_center "$NP1" "${NC2}${BOLD}▀▀█ █▀█ █▀▀ █   █   █ ▀█ █ █ █ ▀█  ${NV1}█▀▀ █▀▄ █ █${N}"
        box_center "$NP1" "${NV2}${BOLD}▀▀▀ ▀ ▀ ▀▀▀ ▀▀▀ ▀▀▀ ▀  ▀ ▀▀▀ ▀  ▀  ${NC3}▀   ▀ ▀ ▀▀▀${N}"
    else
        box_center "$NP1" "${NC1}${BOLD}SHELLNGN PRO${N} ${NP1}│${N} ${NY1}${BOLD}SPARK TECH${N}"
    fi
    box_empty "$NP1"
    echo -e " ${NP1}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$NP1" "${sng_pill}  ${doc_pill}  ${ND}PORT:${NY1}${BOLD}${sng_port}${N}  ${ND}IP:${NC1}${SYS_IP}${N}"
        box_center "$NP1" "${ND}OS:${NW}${SYS_OS}${N}  ${ND}│  RAM:${NC2}${SYS_RAM}${N} ${ram_bar} ${NY1}${SYS_RAM_PCT}%${N}"
    else
        box_split "$NP1" "${sng_pill}" "${doc_pill}"
        box_split "$NP1" "${ND}PORT:${NY1}${BOLD}${sng_port}${N}" "${ND}IP:${NC1}${SYS_IP}${N}"
        box_split "$NP1" "${ND}RAM:${NC2}${SYS_RAM}${N}" "${ram_bar} ${NY1}${SYS_RAM_PCT}%${N}"
    fi
    echo -e " ${NP1}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${NC1}╔${HR}╗${N}"
    box_split "$NC1" "${NP1}◆${N} ${NW}${BOLD}CONTROL MATRIX${N}" "${ND}Container: ${NC2}${CONTAINER_NAME}${N}"
    echo -e " ${NC1}╠${HR}╣${N}"
    box_empty "$NC1"
    box_split "$NC1" " \e[48;5;22;38;5;46;1m 01 \e[0m ${NG1}»${N} ${NW}${BOLD}Install / Redeploy${N}" "${ND}Default (8080) or Custom Port${N}"
    box_split "$NC1" " \e[48;5;23;38;5;51;1m 02 \e[0m ${NC1}»${N} ${NW}${BOLD}Start ShellNGN${N}" "${ND}Power ON Container${N}"
    box_split "$NC1" " \e[48;5;58;38;5;226;1m 03 \e[0m ${NY1}»${N} ${NW}${BOLD}Stop ShellNGN${N}" "${ND}Power OFF Container${N}"
    box_split "$NC1" " \e[48;5;17;38;5;39;1m 04 \e[0m ${NC3}»${N} ${NW}${BOLD}Restart ShellNGN${N}" "${ND}Hot Reload Service${N}"
    box_split "$NC1" " \e[48;5;53;38;5;201;1m 05 \e[0m ${NP1}»${N} ${NW}${BOLD}Access URL & Live Logs${N}" "${ND}Web Link + Stream Logs${N}"
    box_split "$NC1" " \e[48;5;52;38;5;196;1m 06 \e[0m ${NR1}»${N} ${NW}${BOLD}Uninstall ShellNGN${N}" "${ND}Purge Container & Config${N}"
    box_empty "$NC1"
    box_divider "$NC1"
    box_split "$NC1" " \e[48;5;236;38;5;248;1m 00 \e[0m ${ND}»${N} ${ND}Exit Control Matrix${N}" "${ND}Close Session${N}"
    echo -e " ${NC1}╚${HR}╝${N}\n"
}

# ==========================================================
# SHELLNGN OPERATIONS
# ==========================================================
install_shellngn() {
    show_header

    echo -e " ${NV1}╔${HR}╗${N}"
    box_split "$NV1" "${NP1}◆${N} ${NW}${BOLD}DEPLOY SHELLNGN PRO${N}" "${NC1}Port Configuration${N}"
    echo -e " ${NV1}╠${HR}╣${N}"
    box_empty "$NV1"
    box_split "$NV1" " \e[48;5;22;38;5;46;1m 01 \e[0m ${NG1}»${N} ${NW}${BOLD}Default Port${N}" "${NC1}${BOLD}8080${N}"
    box_split "$NV1" " \e[48;5;58;38;5;226;1m 02 \e[0m ${NY1}»${N} ${NW}${BOLD}Custom Port${N}" "${ND}e.g. 8085, 8090, 9000${N}"
    box_empty "$NV1"
    box_divider "$NV1"
    box_split "$NV1" " \e[48;5;236;38;5;248;1m 00 \e[0m ${ND}»${N} ${ND}Cancel & Go Back${N}" "${ND}Main Menu${N}"
    echo -e " ${NV1}╚${HR}╝${N}\n"

    echo -e " ${NV1}╭─[${NP1}${BOLD}PORT MODE${N}${NV1}]─[${ND}0-2${NV1}]${N}"
    echo -ne " ${NV1}╰─${NC1}❯ ${NW}"
    read -r port_choice
    printf "${N}"

    local port="8080"
    case "$port_choice" in
        1|01)
            port="8080"
            ;;
        2|02)
            echo -ne "\n ${NC1}▸ ${NW}Enter Custom Port ${ND}(1-65535)${NW}: ${NC1}"
            read -r port
            printf "${N}"
            port=$(ascii_clean "$port")
            if [[ ! "$port" =~ ^[0-9]+$ ]] || ((port < 1 || port > 65535)); then
                echo -e "\n ${NR1}✕ Invalid port number!${N}"
                return 1
            fi
            ;;
        0|00|"")
            echo -e "\n ${ND}○ Cancelled.${N}"
            return 0
            ;;
        *)
            echo -e "\n ${NR1}✕ Invalid option!${N}"
            return 1
            ;;
    esac

    if shellngn_exists; then
        echo -ne "\n ${NY1}▸ ${NW}Existing '${CONTAINER_NAME}' container found. Replace it? ${ND}(y/N)${NW}: ${NG1}"
        read -r reconf
        printf "${N}"
        [[ ! "$reconf" =~ ^[Yy]$ ]] && { echo -e "\n ${ND}○ Cancelled.${N}"; return 0; }
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    fi

    if port_in_use "$port"; then
        echo -e "\n ${NR1}✕ Port ${port} is already in use on this server!${N}"
        echo -e " ${ND}  Tip: Pick option [02] and use a free port (e.g. 8085 or 9000).${N}"
        return 1
    fi

    echo ""
    run_step 1 3 "Checking & starting Docker" install_docker || return 1
    run_step 2 3 "Pulling ShellNGN Pro image" docker pull "$IMAGE_NAME" || return 1
    run_step 3 3 "Deploying on port ${port}" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        docker run -d --name '${CONTAINER_NAME}' -p '${port}:8080' --restart=always '${IMAGE_NAME}'
    " || return 1

    echo "$port" > "$SHELLNGN_PORT_FILE"

    refresh_box_dims
    echo ""
    echo -e " ${NG1}╔${HR}╗${N}"
    box_center "$NG1" "\e[48;5;22;38;5;46;1m ✓ SHELLNGN PRO DEPLOYED SUCCESSFULLY \e[0m"
    echo -e " ${NG1}╠${HR}╣${N}"
    box_row "$NG1" " ${NC1}▸${N} ${ND}Web URL   :${N} ${NC1}${BOLD}http://${SYS_IP}:${port}${N}"
    box_row "$NG1" " ${NC1}▸${N} ${ND}Port Map  :${N} ${NY1}${port}${N} ${ND}→ 8080 (Container)${N}"
    box_row "$NG1" " ${NC1}▸${N} ${ND}Container :${N} ${NW}${CONTAINER_NAME}${N} ${ND}(${IMAGE_NAME})${N}"
    echo -e " ${NG1}╚${HR}╝${N}"
}

start_shellngn() {
    echo ""
    if ! shellngn_exists; then
        echo -e " ${NR1}✕ ShellNGN is not installed! Choose [01] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting ShellNGN Pro" docker start "$CONTAINER_NAME"
}

stop_shellngn() {
    echo ""
    if ! shellngn_exists; then
        echo -e " ${NR1}✕ ShellNGN is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping ShellNGN Pro" docker stop "$CONTAINER_NAME"
}

restart_shellngn() {
    echo ""
    if ! shellngn_exists; then
        echo -e " ${NR1}✕ ShellNGN is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting ShellNGN Pro" docker restart "$CONTAINER_NAME"
}

show_info_and_logs() {
    show_header
    local port
    port=$(get_port)

    echo -e " ${NV1}╔${HR}╗${N}"
    box_center "$NV1" "${NW}${BOLD}SHELLNGN PRO ACCESS TELEMETRY${N}"
    echo -e " ${NV1}╠${HR}╣${N}"
    box_row "$NV1" " ${NC1}▸${N} ${ND}Web URL   :${N} ${NC1}${BOLD}http://${SYS_IP}:${port}${N}"
    box_row "$NV1" " ${NC1}▸${N} ${ND}Port Map  :${N} ${NY1}${port}${N} ${ND}→ 8080 (Container)${N}"
    box_row "$NV1" " ${NC1}▸${N} ${ND}Image     :${N} ${NW}${IMAGE_NAME}${N}"
    echo -e " ${NV1}╚${HR}╝${N}\n"

    if ! shellngn_exists; then
        echo -e " ${NR1}✕ Container '${CONTAINER_NAME}' not found.${N}"
        return 1
    fi

    echo -e " ${NC1}▸${N} ${NW}Streaming live container logs ${ND}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    docker logs --tail 50 -f "$CONTAINER_NAME" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_shellngn() {
    echo ""
    if ! shellngn_exists && [[ ! -f "$SHELLNGN_PORT_FILE" ]]; then
        echo -e " ${NY1}▸ ShellNGN does not appear to be installed.${N}"
        return 0
    fi

    echo -ne " ${NR1}▸ ${NW}Remove ShellNGN container and port config? ${ND}(y/N)${NW}: ${NR1}"
    read -r confirm
    printf "${N}\n"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e " ${ND}○ Cancelled.${N}"; return 0; }

    run_step 1 1 "Purging ShellNGN Pro" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        rm -f '${SHELLNGN_PORT_FILE}'
    " || return 1

    echo -e "\n ${NG1}✓ ShellNGN Pro uninstalled cleanly.${N}"
}

# ==========================================================
# INITIALIZE, BOOT INTRO & MAIN LOOP
# ==========================================================
check_root
cyber_boot_intro

while true; do
    show_header
    show_menu

    echo -e " ${NC1}╭─[${NP1}${BOLD}SHELLNGN PRO${N}${NC1}]─[${ND}SELECT 0-6${NC1}]${N}"
    echo -ne " ${NC1}╰─${NP1}❯ ${NW}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1|01)
            install_shellngn
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        2|02)
            start_shellngn
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        3|03)
            stop_shellngn
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        4|04)
            restart_shellngn
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        5|05)
            show_info_and_logs
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        6|06)
            uninstall_shellngn
            echo ""
            read -rp " Press Enter to return to Control Matrix..."
            ;;
        0|00|q|Q|exit)
            echo -e "\n ${NC1}Thank you for using ${NW}${BOLD}SHELLNGN PRO HUD ${NP1}│ ${NY1}SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${NR1}✕ Invalid option! Choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
