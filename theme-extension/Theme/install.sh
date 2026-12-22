#!/usr/bin/env bash
# ==============================================================================
#  PTERODACTYL THEME UI MANAGER (BLUEPRINT + ARIX + STARK) — SPARK TECH | SKA
# ==============================================================================

cleanup() {
    printf "\e[?25h\e[0m"
}
trap 'cleanup; echo -e "\n\e[91m ✕ Force exit detected.\e[0m\n"; exit 1' INT TERM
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

# Configuration
PTERO_DIR="/var/www/pterodactyl"
URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/Theme/UI"

ARIX_KVM_URL="https://arix.vizion.cyou"
ARIX_DOCKER_URL="https://arix1.skacloud.qzz.io"
STARK_URL="https://stark.vizion.cyou"

# Alphabetically Sorted Theme List (Display Name|Actual File or Custom Key)
entries=(
    "Abyss Purple|abysspurple.blueprint"
    "Amber Abyss|amberabyss.blueprint"
    "Arix|custom:Arix"
    "Better Admin|BetterAdmin.blueprint"
    "Blue Tables|bluetables.blueprint"
    "Catppuccindactyl|catppuccindactyl.blueprint"
    "Crimson Abyss|crimsonabyss.blueprint"
    "Darkenate|darkenate.blueprint"
    "Emerald Abyss|emeraldabyss.blueprint"
    "Euphoria Theme|euphoriatheme.blueprint"
    "Kaelix Prime|kaelixprime.blueprint"
    "Lemem Theme|lememtheme.blueprint"
    "M3Dactyl|m3dactyl.blueprint"
    "Nebula|nebula.blueprint"
    "Night Admin|nightadmin.blueprint"
    "Recolor|recolor.blueprint"
    "Refresh Theme|refreshtheme.blueprint"
    "Slate|slate.blueprint"
    "Slice|slice.blueprint"
    "Stark|custom:Stark"
    "Ultra Dark Admin|ultradarkadmin.blueprint"
    "XL Panel Theme|xlpaneltheme.blueprint"
)

SYS_HOST=""
SYS_IP=""
SYS_RAM=""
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
# 10-SECOND COLORFUL ROCKET FIREWORKS STARTUP ANIMATION
# ==========================================================
_draw_fw_bar() {
    local el="$1" dur="$2" cols="$3" lines="$4"
    local pct=$((el * 100 / dur))
    ((pct > 100)) && pct=100
    local bw=$((cols - 26))
    ((bw > 36)) && bw=36
    ((bw < 10)) && bw=10
    local fil=$((bw * pct / 100))
    local emp=$((bw - fil))
    local fb eb rem
    fb=$(repeat_str '█' "$fil")
    eb=$(repeat_str '░' "$emp")
    rem=$((dur - el))
    ((rem < 0)) && rem=0
    printf "\e[%d;2H\e[2K${C}[${V}%s${D}%s${C}] ${Y}%3d%% ${D}│ ${W}Loading... %2ds${N}" "$((lines - 1))" "$fb" "$eb" "$pct" "$rem"
}

fireworks_intro() {
    local duration=10
    local cols lines sky_top sky_bot
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    lines=$(tput lines 2>/dev/null || echo "${LINES:-24}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    [[ "$lines" =~ ^[0-9]+$ ]] || lines=24
    ((cols < 36)) && cols=36
    ((lines < 14)) && lines=14

    sky_top=3
    sky_bot=$((lines - 3))

    local palette=("\e[91m" "\e[92m" "\e[93m" "\e[94m" "\e[95m" "\e[96m" "\e[38;5;208m" "\e[38;5;201m" "\e[38;5;51m" "\e[38;5;141m")
    local sparks=('✦' '✧' '★' '*' '✺' '•' '·' '+')

    local dx1=(-2 -1  0  1  2 -2  2 -2  2 -1  0  1)
    local dy1=(-1 -1 -1 -1 -1  0  0  1  1  1  1  1)

    local dx2=(-4 -2  0  2  4 -5  5 -5  5 -4 -2  0  2  4)
    local dy2=(-2 -2 -2 -2 -2 -1 -1  1  1  2  2  2  2  2)

    local dx3=(-6 -3  0  3  6 -7  7 -7  7 -6 -3  0  3  6)
    local dy3=(-3 -3 -3 -3 -3 -1 -1  1  1  3  3  3  3  3)

    local dx4=(-7 -4  0  4  7 -8  8 -6 -2  2  6)
    local dy4=(-2 -3 -3 -3 -2  0  0  3  4  4  3)

    printf "\e[?25l"
    clear

    local title="✦ SPARK TECH | SKA — THEME UI HUB ✦"
    local tlen tcol
    tlen=$(visible_len "$title")
    tcol=$(( (cols - tlen) / 2 + 1 ))
    ((tcol < 1)) && tcol=1
    printf "\e[1;%dH${M}${BOLD}%s${N}" "$tcol" "$title"

    local start_ts now elapsed
    start_ts=$(date +%s)

    while true; do
        now=$(date +%s)
        elapsed=$((now - start_ts))
        ((elapsed >= duration)) && break

        local usable_w=$((cols - 18))
        ((usable_w < 6)) && usable_w=6
        local usable_h=$((sky_bot - sky_top - 4))
        ((usable_h < 4)) && usable_h=4

        local rx1=$(( 9 + RANDOM % usable_w ))
        local ry1=$(( sky_top + 2 + RANDOM % usable_h ))
        local col1="${palette[$((RANDOM % ${#palette[@]}))]}"
        local col1b="${palette[$((RANDOM % ${#palette[@]}))]}"

        local rx2=$(( 9 + RANDOM % usable_w ))
        local ry2=$(( sky_top + 2 + RANDOM % usable_h ))
        local col2="${palette[$((RANDOM % ${#palette[@]}))]}"
        local col2b="${palette[$((RANDOM % ${#palette[@]}))]}"

        local y prev_y y2 py2 buf
        for ((y=sky_bot; y>=ry1; y-=2)); do
            now=$(date +%s); elapsed=$((now - start_ts))
            ((elapsed >= duration)) && break 2
            buf=""
            prev_y=$((y + 2))
            ((prev_y <= sky_bot)) && buf+="\e[${prev_y};${rx1}H "
            buf+="\e[${y};${rx1}H${Y}${BOLD}▲${N}"
            ((y + 1 <= sky_bot)) && buf+="\e[$((y + 1));${rx1}H${col1}│${N}"

            y2=$((y + 2))
            if ((y2 >= ry2 && y2 <= sky_bot)); then
                py2=$((y2 + 2))
                ((py2 <= sky_bot)) && buf+="\e[${py2};${rx2}H "
                buf+="\e[${y2};${rx2}H${W}${BOLD}▲${N}"
                ((y2 + 1 <= sky_bot)) && buf+="\e[$((y2 + 1));${rx2}H${col2}│${N}"
            fi

            printf '%b' "$buf"
            _draw_fw_bar "$elapsed" "$duration" "$cols" "$lines"
            sleep 0.055
        done

        buf=""
        for ((y=sky_top; y<=sky_bot; y++)); do
            buf+="\e[${y};${rx1}H \e[${y};${rx2}H "
        done
        printf '%b' "$buf"

        local step i px py sp
        for step in 1 2 3 4 5; do
            now=$(date +%s); elapsed=$((now - start_ts))
            ((elapsed >= duration)) && break 2
            buf=""

            if [[ $step -eq 1 ]]; then
                buf+="\e[${ry1};${rx1}H${W}${BOLD}✹${N}"
                buf+="\e[${ry2};${rx2}H${Y}${BOLD}✹${N}"
            elif [[ $step -eq 2 ]]; then
                buf+="\e[${ry1};${rx1}H${col1}${BOLD}✦${N}"
                buf+="\e[${ry2};${rx2}H${col2}${BOLD}✦${N}"
                for ((i=0; i<${#dx1[@]}; i++)); do
                    px=$((rx1 + dx1[i])); py=$((ry1 + dy1[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col1}${BOLD}${sp}${N}"
                    fi
                    px=$((rx2 + dx1[i])); py=$((ry2 + dy1[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col2}${BOLD}${sp}${N}"
                    fi
                done
            elif [[ $step -eq 3 ]]; then
                buf+="\e[${ry1};${rx1}H \e[${ry2};${rx2}H "
                for ((i=0; i<${#dx2[@]}; i++)); do
                    px=$((rx1 + dx2[i])); py=$((ry1 + dy2[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col1b}${BOLD}${sp}${N}"
                    fi
                    px=$((rx2 + dx2[i])); py=$((ry2 + dy2[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col2b}${BOLD}${sp}${N}"
                    fi
                done
            elif [[ $step -eq 4 ]]; then
                for ((i=0; i<${#dx1[@]}; i++)); do
                    px=$((rx1 + dx1[i])); py=$((ry1 + dy1[i]))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
                    px=$((rx2 + dx1[i])); py=$((ry2 + dy1[i]))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
                done
                for ((i=0; i<${#dx3[@]}; i++)); do
                    px=$((rx1 + dx3[i])); py=$((ry1 + dy3[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col1}${sp}${N}"
                    fi
                    px=$((rx2 + dx3[i])); py=$((ry2 + dy3[i]))
                    if ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)); then
                        sp="${sparks[$((RANDOM % ${#sparks[@]}))]}"
                        buf+="\e[${py};${px}H${col2}${sp}${N}"
                    fi
                done
            elif [[ $step -eq 5 ]]; then
                for ((i=0; i<${#dx2[@]}; i++)); do
                    px=$((rx1 + dx2[i])); py=$((ry1 + dy2[i]))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
                    px=$((rx2 + dx2[i])); py=$((ry2 + dy2[i]))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
                done
                for ((i=0; i<${#dx4[@]}; i++)); do
                    px=$((rx1 + dx4[i])); py=$((ry1 + dy4[i] + 1))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H${col1b}·${N}"
                    px=$((rx2 + dx4[i])); py=$((ry2 + dy4[i] + 1))
                    ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H${col2b}·${N}"
                done
            fi

            printf '%b' "$buf"
            _draw_fw_bar "$elapsed" "$duration" "$cols" "$lines"
            sleep 0.13
        done

        buf=""
        for ((i=0; i<${#dx3[@]}; i++)); do
            px=$((rx1 + dx3[i])); py=$((ry1 + dy3[i]))
            ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
            px=$((rx2 + dx3[i])); py=$((ry2 + dy3[i]))
            ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
        done
        for ((i=0; i<${#dx4[@]}; i++)); do
            px=$((rx1 + dx4[i])); py=$((ry1 + dy4[i] + 1))
            ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
            px=$((rx2 + dx4[i])); py=$((ry2 + dy4[i] + 1))
            ((py >= sky_top && py <= sky_bot && px >= 2 && px <= cols - 1)) && buf+="\e[${py};${px}H "
        done
        printf '%b' "$buf"
    done

    _draw_fw_bar "$duration" "$duration" "$cols" "$lines"
    sleep 0.2
    printf "\e[?25h"
}

get_sys_info() {
    SYS_HOST=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'server')")
    SYS_HOST="${SYS_HOST:0:14}"

    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"
}

get_display_name() {
    printf '%s' "${1%%|*}"
}

get_target() {
    printf '%s' "${1#*|}"
}

is_installed() {
    local target="$1"
    [[ "$target" == custom:* ]] && return 2
    local slug="${target%.blueprint}"
    local lower="${slug,,}"
    if [[ -d "${PTERO_DIR}/storage/extensions/${slug}" || -d "${PTERO_DIR}/storage/extensions/${lower}" ]]; then
        return 0
    fi
    return 1
}

count_installed() {
    local cnt=0 entry target
    for entry in "${entries[@]}"; do
        target=$(get_target "$entry")
        is_installed "$target" && ((cnt++))
    done
    printf '%s' "$cnt"
}

show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local bp_stat
    if command -v blueprint >/dev/null 2>&1; then
        bp_stat="${G}● BLUEPRINT READY${N}"
    else
        bp_stat="${R}○ NO BLUEPRINT${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 32)); then
        box_center "$M" "${C}${BOLD}▀█▀ █ █ █▀▀ █▄ ▄█ █▀▀   █ █ ▀█▀${N}"
        box_center "$M" "${V}${BOLD} █  █▀█ █▀▀ █ ▀ █ █▀▀   █ █  █ ${N}"
        box_center "$M" "${B}${BOLD} ▀  ▀ ▀ ▀▀▀ ▀   ▀ ▀▀▀   ▀▀▀ ▀▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}THEME UI HUB${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${bp_stat} ${D}│${N} ${D}Host:${N} ${W}${SYS_HOST}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${bp_stat}" "${W}${SYS_HOST}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    show_header
    local total=${#entries[@]}
    local inst_cnt
    inst_cnt=$(count_installed)

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}THEME UI SELECTOR (A-Z)${N} ${D}(${G}${inst_cnt}${D}/${W}${total}${D})${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"

    local i num1 num2 name1 name2 tgt1 tgt2 st1 st2
    if ((INNER_W >= 54)); then
        for ((i=0; i<total; i+=2)); do
            num1=$(printf '%02d' $((i + 1)))
            name1=$(get_display_name "${entries[$i]}")
            tgt1=$(get_target "${entries[$i]}")
            if [[ "$tgt1" == custom:* ]]; then
                st1="${Y}✦${N}"
            elif is_installed "$tgt1"; then
                st1="${G}●${N}"
            else
                st1="${R}○${N}"
            fi
            local left_col="${G}${BOLD}[${num1}]${N} ${W}$(printf '%-17.17s' "$name1")${N} ${st1}"

            if ((i + 1 < total)); then
                num2=$(printf '%02d' $((i + 2)))
                name2=$(get_display_name "${entries[$((i + 1))]}")
                tgt2=$(get_target "${entries[$((i + 1))]}")
                if [[ "$tgt2" == custom:* ]]; then
                    st2="${Y}✦${N}"
                elif is_installed "$tgt2"; then
                    st2="${G}●${N}"
                else
                    st2="${R}○${N}"
                fi
                local right_col="${C}${BOLD}[${num2}]${N} ${W}$(printf '%-17.17s' "$name2")${N} ${st2}"
                box_center "$C" "${left_col} ${D}│${N} ${right_col}"
            else
                box_row "$C" "  ${left_col}"
            fi
        done
    else
        for ((i=0; i<total; i++)); do
            num1=$(printf '%02d' $((i + 1)))
            name1=$(get_display_name "${entries[$i]}")
            tgt1=$(get_target "${entries[$i]}")
            if [[ "$tgt1" == custom:* ]]; then
                st1="${Y}✦ PRO${N}"
            elif is_installed "$tgt1"; then
                st1="${G}● ON${N}"
            else
                st1="${D}○ OFF${N}"
            fi
            box_split "$C" " ${G}${BOLD}[${num1}]${N} ${W}${name1}${N}" "${st1}"
        done
    fi

    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Exit Theme Manager${N}" "${G}●${D}=On ${R}○${D}=Off ${Y}✦${D}=Custom${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

ensure_curl() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e " ${Y}▸ Installing curl...${N}"
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl
    fi
}

# ==========================================================
# CUSTOM MENU: ARIX (2 INSTALLER OPTIONS)
# ==========================================================
show_arix_menu() {
    while true; do
        show_header
        echo -e " ${M}╔${HR}╗${N}"
        box_split "$M" "${Y}✦${N} ${W}${BOLD}ARIX THEME INSTALLER${N}" "${D}[ SPARK TECH | SKA ]${N}"
        echo -e " ${M}╠${HR}╣${N}"
        box_empty "$M"
        box_split "$M" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}INSTALLER 1 (FOR KVM/LXC VPS)${N}" "${D}arix.vizion.cyou${N}"
        box_split "$M" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}INSTALLER 2 (FOR DOCKER VPS)${N}" "${D}arix1.skacloud.qzz.io${N}"
        box_empty "$M"
        box_divider "$M"
        box_split "$M" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Theme List${N}" "${D}Return${N}"
        echo -e " ${M}╚${HR}╝${N}\n"

        echo -e " ${M}╔═[${Y}${BOLD}ARIX${N}${M}]═[${D}SELECT 0-2${M}]${N}"
        echo -ne " ${M}╚═${C}❯ ${W}"
        read -r a_opt
        printf "${N}"

        case "$a_opt" in
            1)
                ensure_curl
                echo -e "\n ${G}▸${N} ${W}Launching ${BOLD}Arix Installer 1 (KVM/LXC VPS)${N}${W}...${N}\n"
                bash <(curl -sL "$ARIX_KVM_URL")
                echo ""
                read -rp " Press Enter to return to Arix Menu..."
                ;;
            2)
                ensure_curl
                echo -e "\n ${C}▸${N} ${W}Launching ${BOLD}Arix Installer 2 (Docker VPS)${N}${W}...${N}\n"
                bash <(curl -sL "$ARIX_DOCKER_URL")
                echo ""
                read -rp " Press Enter to return to Arix Menu..."
                ;;
            0|b|B)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid choice! Select 0-2.${N}"
                sleep 0.9
                ;;
        esac
    done
}

# ==========================================================
# CUSTOM MENU: STARK THEME
# ==========================================================
show_stark_menu() {
    while true; do
        show_header
        echo -e " ${V}╔${HR}╗${N}"
        box_split "$V" "${Y}✦${N} ${W}${BOLD}STARK THEME INSTALLER${N}" "${D}[ SPARK TECH | SKA ]${N}"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        box_split "$V" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Stark Theme${N}" "${D}stark.vizion.cyou${N}"
        box_empty "$V"
        box_divider "$V"
        box_split "$V" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Theme List${N}" "${D}Return${N}"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${Y}${BOLD}STARK${N}${V}]═[${D}SELECT 0-1${V}]${N}"
        echo -ne " ${V}╚═${C}❯ ${W}"
        read -r s_opt
        printf "${N}"

        case "$s_opt" in
            1)
                ensure_curl
                echo -e "\n ${G}▸${N} ${W}Launching ${BOLD}Stark Theme Installer${N}${W}...${N}\n"
                bash <(curl -sL "$STARK_URL")
                echo ""
                read -rp " Press Enter to return to Stark Menu..."
                ;;
            0|b|B)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid choice! Select 0-1.${N}"
                sleep 0.9
                ;;
        esac
    done
}

run_blueprint() {
    local file_name="$1"
    local action="$2"
    local display_name="$3"
    local slug="${file_name%.blueprint}"

    if [[ ! -d "$PTERO_DIR" ]]; then
        echo -e "\n ${R}✕ Pterodactyl directory not found (${PTERO_DIR})!${N}"
        return 1
    fi

    if ! command -v blueprint >/dev/null 2>&1; then
        echo -e "\n ${R}✕ Blueprint Framework is not installed on this server!${N}"
        echo -e " ${D}  Install Blueprint first before adding themes.${N}"
        return 1
    fi

    cd "$PTERO_DIR" || return 1

    if [[ "$action" == "install" ]]; then
        echo -e "\n ${C}▸${N} ${W}Downloading ${C}${BOLD}${display_name}${N} ${D}(${file_name})${W}...${N}"
        rm -f "$file_name"

        if command -v curl >/dev/null 2>&1; then
            curl -fsSL "${URL}/${file_name}" -o "$file_name"
        elif command -v wget >/dev/null 2>&1; then
            wget -q "${URL}/${file_name}" -O "$file_name"
        else
            echo -e " ${R}✕ Neither curl nor wget is installed!${N}"
            return 1
        fi

        if [[ ! -s "$file_name" ]]; then
            rm -f "$file_name"
            echo -e " ${R}✕ Download failed! Check internet or repo file: ${file_name}${N}"
            return 1
        fi

        echo -e " ${G}✓${N} ${W}Downloaded. Installing ${G}${BOLD}${display_name}${N}${W} via Blueprint...${N}\n"
        yes | blueprint -i "$file_name"
        local rc=${PIPESTATUS[1]}
        rm -f "$file_name"

        if [[ $rc -eq 0 ]]; then
            echo -e "\n ${G}${BOLD}✓ ${display_name} INSTALLED SUCCESSFULLY${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
        else
            echo -e "\n ${R}✕ Blueprint installation exited with code ${rc}.${N}"
        fi
    else
        echo -e "\n ${R}▸${N} ${W}Removing ${R}${BOLD}${display_name}${N}${W} via Blueprint...${N}\n"
        yes | blueprint -r "$slug"
        local rc=${PIPESTATUS[1]}

        if [[ $rc -eq 0 ]]; then
            echo -e "\n ${G}${BOLD}✓ ${display_name} REMOVED SUCCESSFULLY${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
        else
            echo -e "\n ${R}✕ Blueprint removal exited with code ${rc}.${N}"
        fi
    fi
}

show_theme_action_menu() {
    local display_name="$1"
    local file_name="$2"
    local cur_status

    while true; do
        show_header
        if is_installed "$file_name"; then
            cur_status="${G}${BOLD}● ALREADY INSTALLED${N}"
        else
            cur_status="${R}${BOLD}○ NOT INSTALLED${N}"
        fi

        echo -e " ${V}╔${HR}╗${N}"
        box_split "$V" "${M}◈${N} ${W}${BOLD}THEME: ${C}${display_name}${N}" "${cur_status}"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        box_split "$V" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Theme${N}" "${D}Download & Apply Blueprint${N}"
        box_split "$V" " ${R}${BOLD}[2]${N} ${R}▸${N} ${W}Uninstall Theme${N}" "${D}Remove via Blueprint${N}"
        box_empty "$V"
        box_divider "$V"
        box_split "$V" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Theme List${N}" "${D}Return${N}"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${M}${BOLD}${display_name}${N}${V}]═[${D}ACTION 0-2${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r action
        printf "${N}"

        case "$action" in
            1)
                run_blueprint "$file_name" "install" "$display_name"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            2)
                run_blueprint "$file_name" "remove" "$display_name"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|b|B)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid choice! Select 0-2.${N}"
                sleep 0.9
                ;;
        esac
    done
}

# ==========================================================
# INITIALIZE, 10s FIREWORKS INTRO & MAIN LOOP
# ==========================================================
check_root
fireworks_intro

while true; do
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}THEME UI${N}${C}]═[${D}SELECT 0-${#entries[@]}${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    if [[ "$opt" == "0" || "${opt,,}" == "q" || "${opt,,}" == "exit" ]]; then
        echo -e "\n ${C}Thank you for using ${W}${BOLD}THEME UI MANAGER ${M}|${Y} SPARK TECH | SKA${N}\n"
        exit 0
    fi

    if [[ ! "$opt" =~ ^[0-9]+$ ]] || ((10#$opt < 1 || 10#$opt > ${#entries[@]})); then
        echo -e "\n ${R}✕ Invalid option! Choose between 0 and ${#entries[@]}.${N}"
        sleep 0.9
        continue
    fi

    index=$((10#$opt - 1))
    sel_name=$(get_display_name "${entries[$index]}")
    sel_target=$(get_target "${entries[$index]}")

    case "$sel_target" in
        "custom:Arix")
            show_arix_menu
            ;;
        "custom:Stark")
            show_stark_menu
            ;;
        *)
            show_theme_action_menu "$sel_name" "$sel_target"
            ;;
    esac
done
