#!/usr/bin/env bash
# ==============================================================================
#  PTERODACTYL EXTENSION MANAGER (BLUEPRINT PX) — SPARK TECH | SKA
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
URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension/Extension/PX"
selected_indices=()

# Alphabetically Sorted Extension List (Display Name|Actual Blueprint File) — 65 Extensions
entries=(
    "Activity Purges|activitypurges.blueprint"
    "Admin Audit Logs|adminauditlogs.blueprint"
    "Auto Backups|autobackups.blueprint"
    "Blue Announcements|blueannoucements.blueprint"
    "Config Editor|configeditor.blueprint"
    "Console Logs|consolelogs.blueprint"
    "Custom CSS|customcss.blueprint"
    "Custom Server Sort|customserversort.blueprint"
    "Database Import/Exp|databaseimportexport.blueprint"
    "Egg Changer|eggchanger.blueprint"
    "Hux Register|huxregister.blueprint"
    "Laravel Logs|laravellogs.blueprint"
    "Loader|loader.blueprint"
    "Lyrdy Announce|lyrdyannounce.blueprint"
    "MC Logs|mclogs.blueprint"
    "MC Player|mcplayer.blueprint"
    "MC Plugins|mcplugins.blueprint"
    "MC Tools|mctools.blueprint"
    "MCP|mcp.blueprint"
    "Minecraft Mod Mgr|minecraftmodmanager.blueprint"
    "Minecraft Player Mgr|minecraftplayermanager.blueprint"
    "Minecraft Plugin Mgr|minecraftpluginmanager.blueprint"
    "Modrinth Browser|modrinthbrowser.blueprint"
    "Monaco Editor|monacoeditor.blueprint"
    "MOTD Maker|motdmaker.blueprint"
    "MySQL Auto Backup|mysqlautobackup.blueprint"
    "No Pagination|nopagination.blueprint"
    "Node|node.blueprint"
    "Panel Addr Override|paneladdressoverride.blueprint"
    "Player Listing|playerlisting.blueprint"
    "PStatistics|pstatistics.blueprint"
    "Ptero CPU Burst|pterodactylcpuburst.blueprint"
    "Ptero Monaco|pteromonaco.blueprint"
    "Ptero Panel Ban|pterodactylpanelban.blueprint"
    "Ptero RAM Burst|pterodactylramburst.blueprint"
    "Pull Files|pullfiles.blueprint"
    "Redirect|redirect.blueprint"
    "Resource Alerts|resourcealerts.blueprint"
    "Resource Manager|resourcemanager.blueprint"
    "Saga Auto Suspension|sagaautosuspension.blueprint"
    "Saga Modpack Inst.|sagaminecraftmodpackinstaller.blueprint"
    "Server Backgrounds|serverbackgrounds.blueprint"
    "Server Icon Importer|servericonimporter.blueprint"
    "Server ID|serverid.blueprint"
    "Server Importer|serverimporter.blueprint"
    "Server Props Manager|serverpropsmanager.blueprint"
    "Server Splitter|serversplitter.blueprint"
    "Show Node IDs|shownodeids.blueprint"
    "Sidebar|sidebar.blueprint"
    "Simple Favicons|simplefavicons.blueprint"
    "Simple Footers|simplefooters.blueprint"
    "Snowflakes|snowflakes.blueprint"
    "Social Login|sociallogin.blueprint"
    "Startup Changer|startupchanger.blueprint"
    "Stats|stats.blueprint"
    "Subdomain Manager|subdomainmanager.blueprint"
    "Subdomains|subdomains.blueprint"
    "Tawk.to|tawkto.blueprint"
    "Translations|translations.blueprint"
    "Trash Bin|trashbin.blueprint"
    "URL Downloader|urldownloader.blueprint"
    "Vanilla Tweaks|vanillatweaks.blueprint"
    "Version Changer|versionchanger.blueprint"
    "VM Info|vminfo.blueprint"
    "Votifier Tester|votifiertester.blueprint"
)

SYS_HOST=""
SYS_IP=""
SYS_RAM=""
BOX_W=72
INNER_W=70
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
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-76}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=76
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
# 10-SECOND GAMING CYBER EXPRESS TRAIN INTRO ANIMATION
# ==========================================================
_blit_seg() {
    local row="$1" x="$2" max_w="$3" col="$4" txt="$5"
    local tlen=${#txt}
    local vis_start=0 draw_x="$x" draw_len="$tlen"

    if ((x < 1)); then
        vis_start=$((1 - x))
        draw_x=1
        draw_len=$((tlen - vis_start))
    fi
    ((draw_len <= 0 || draw_x > max_w)) && return 0
    if ((draw_x + draw_len - 1 > max_w)); then
        draw_len=$((max_w - draw_x + 1))
    fi
    ((draw_len <= 0)) && return 0
    printf "\e[%d;%dH%b%s${N}" "$row" "$draw_x" "$col" "${txt:$vis_start:$draw_len}"
}

_draw_train_bar() {
    local el="$1" dur="$2" cols="$3" lines="$4" spd="$5"
    local pct=$((el * 100 / dur))
    ((pct > 100)) && pct=100
    local bw=$((cols - 28))
    ((bw > 34)) && bw=34
    ((bw < 10)) && bw=10
    local fil=$((bw * pct / 100))
    local emp=$((bw - fil))
    local fb eb rem
    fb=$(repeat_str '█' "$fil")
    eb=$(repeat_str '░' "$emp")
    rem=$((dur - el))
    ((rem < 0)) && rem=0
    printf "\e[%d;2H\e[2K${C}[${G}%s${D}%s${C}] ${Y}%3d%% ${D}│ ${W}%d KM/H ${D}│ ${M}%2ds${N}" \
        "$((lines - 1))" "$fb" "$eb" "$pct" "$spd" "$rem"
}

train_intro() {
    local duration=10
    local cols lines
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    lines=$(tput lines 2>/dev/null || echo "${LINES:-24}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    [[ "$lines" =~ ^[0-9]+$ ]] || lines=24
    ((cols < 36)) && cols=36
    ((lines < 15)) && lines=15

    local base_row=$((lines / 2 + 2))
    ((base_row < 9)) && base_row=9
    ((base_row > lines - 4)) && base_row=$((lines - 4))

    local r_sky1=$((base_row - 6))
    local r_sky2=$((base_row - 5))
    local r_smoke=$((base_row - 4))
    local r_roof=$((base_row - 3))
    local r_body1=$((base_row - 2))
    local r_body2=$((base_row - 1))
    local r_wheel=$((base_row))
    local r_rail=$((base_row + 1))
    local r_tie=$((base_row + 2))

    local rail_line
    rail_line=$(repeat_str '═' "$cols")

    # Star & sleeper patterns for scrolling parallax
    local star_pat1="   *        .      +          *      .        +        *       .    "
    local star_pat2="        .       *        +        .      *         +       .      * "
    local tie_pat="╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══╧══"
    star_pat1="${star_pat1}${star_pat1}${star_pat1}"
    star_pat2="${star_pat2}${star_pat2}${star_pat2}"
    tie_pat="${tie_pat}${tie_pat}${tie_pat}"

    printf "\e[?25l"
    clear

    # Top Gaming HUD
    local title="✦ SPARK TECH | SKA — CYBER EXPRESS [PX] ✦"
    local tlen tcol
    tlen=$(visible_len "$title")
    tcol=$(( (cols - tlen) / 2 + 1 ))
    ((tcol < 1)) && tcol=1
    printf "\e[1;%dH${M}${BOLD}%s${N}" "$tcol" "$title"

    if ((cols >= 52)); then
        local hud="[ TURBO MODE ]  │  CARGO: 65 BLUEPRINTS  │  TRACK: PX"
        local hlen hcol
        hlen=${#hud}
        hcol=$(( (cols - hlen) / 2 + 1 ))
        ((hcol < 1)) && hcol=1
        printf "\e[2;%dH${C}%s${N}" "$hcol" "$hud"
    fi

    # Fixed glowing neon rail
    printf "\e[%d;1H${C}%s${N}" "$r_rail" "$rail_line"

    local train_len=48
    local x=$((-train_len + 6))
    local tick=0
    local start_ts now elapsed spd
    start_ts=$(date +%s)

    while true; do
        now=$(date +%s)
        elapsed=$((now - start_ts))
        ((elapsed >= duration)) && break

        # Parallax Stars
        if ((r_sky1 >= 4)); then
            local so1=$(( (tick / 2) % 68 ))
            printf "\e[%d;1H${D}%s${N}" "$r_sky1" "${star_pat1:$so1:$cols}"
        fi
        if ((r_sky2 >= 4)); then
            local so2=$(( tick % 68 ))
            printf "\e[%d;1H${B}%s${N}" "$r_sky2" "${star_pat2:$so2:$cols}"
        fi

        # Clear train band rows before blitting new frame
        printf "\e[%d;1H\e[2K\e[%d;1H\e[2K\e[%d;1H\e[2K\e[%d;1H\e[2K\e[%d;1H\e[2K" \
            "$r_smoke" "$r_roof" "$r_body1" "$r_body2" "$r_wheel"

        # Animated Smoke Puffs rising from chimney
        case $((tick % 4)) in
            0) _blit_seg "$r_smoke" $((x + 28)) "$cols" "${W}" "   o  O  ( )" ;;
            1) _blit_seg "$r_smoke" $((x + 27)) "$cols" "${C}" "  o  O  ( ) " ;;
            2) _blit_seg "$r_smoke" $((x + 26)) "$cols" "${M}" " o  O  ( ) ." ;;
            3) _blit_seg "$r_smoke" $((x + 25)) "$cols" "${V}" ".  o  O  o  " ;;
        esac

        # Train Roof (3 cars: Rear Coach + Mid Coach + Cyber Engine)
        _blit_seg "$r_roof" "$x" "$cols" "${M}${BOLD}" "  __________  "
        _blit_seg "$r_roof" $((x + 14)) "$cols" "${V}${BOLD}" "  __________  "
        _blit_seg "$r_roof" $((x + 28)) "$cols" "${C}${BOLD}" "  ______ _||_  "

        # Train Upper Body
        _blit_seg "$r_body1" "$x" "$cols" "${M}${BOLD}" " |[ SKA-PX ]|-"
        _blit_seg "$r_body1" $((x + 14)) "$cols" "${V}${BOLD}" " |[ 65 EXT ]|-"
        _blit_seg "$r_body1" $((x + 28)) "$cols" "${C}${BOLD}" " |[CYBER]|__\\ "

        # Train Lower Body + Pulsing Headlight Beam
        _blit_seg "$r_body2" "$x" "$cols" "${M}" " |__________|="
        _blit_seg "$r_body2" $((x + 14)) "$cols" "${V}" " |__________|="
        _blit_seg "$r_body2" $((x + 28)) "$cols" "${C}${BOLD}" " |__________|>"
        if ((tick % 2 == 0)); then
            _blit_seg "$r_body2" $((x + 42)) "$cols" "${Y}${BOLD}" "====>>"
        else
            _blit_seg "$r_body2" $((x + 42)) "$cols" "${W}${BOLD}" "--->>>"
        fi

        # Spinning Wheels
        if ((tick % 2 == 0)); then
            _blit_seg "$r_wheel" "$x" "$cols" "${G}${BOLD}" "  (o)    (o)  "
            _blit_seg "$r_wheel" $((x + 14)) "$cols" "${G}${BOLD}" "  (o)    (o)  "
            _blit_seg "$r_wheel" $((x + 28)) "$cols" "${Y}${BOLD}" "  (o)(o)  (o) "
        else
            _blit_seg "$r_wheel" "$x" "$cols" "${Y}${BOLD}" "  (O)    (O)  "
            _blit_seg "$r_wheel" $((x + 14)) "$cols" "${Y}${BOLD}" "  (O)    (O)  "
            _blit_seg "$r_wheel" $((x + 28)) "$cols" "${G}${BOLD}" "  (O)(O)  (O) "
        fi

        # Scrolling Railway Sleepers (high-speed effect)
        local toff=$(( (tick * 2) % 3 ))
        printf "\e[%d;1H${D}%s${N}" "$r_tie" "${tie_pat:$toff:$cols}"

        # Dynamic Gaming Speedometer (280 -> 360 KM/H)
        spd=$(( 285 + (elapsed * 8) + (tick % 7) ))
        _draw_train_bar "$elapsed" "$duration" "$cols" "$lines" "$spd"

        # Move train forward & wrap smoothly
        x=$((x + 2))
        if ((x > cols + 2)); then
            x=$((-train_len))
        fi
        ((tick++))
        sleep 0.065
    done

    _draw_train_bar "$duration" "$duration" "$cols" "$lines" 365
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
    local slug="${1%.blueprint}"
    local lower="${slug,,}"
    if [[ -d "${PTERO_DIR}/storage/extensions/${slug}" || -d "${PTERO_DIR}/storage/extensions/${lower}" ]]; then
        return 0
    fi
    return 1
}

is_selected() {
    local idx="$1" item
    for item in "${selected_indices[@]}"; do
        [[ "$item" == "$idx" ]] && return 0
    done
    return 1
}

toggle_index() {
    local idx="$1" i
    if is_selected "$idx"; then
        local next=()
        for i in "${selected_indices[@]}"; do
            [[ "$i" != "$idx" ]] && next+=("$i")
        done
        selected_indices=("${next[@]}")
    else
        selected_indices+=("$idx")
    fi
}

count_installed() {
    local cnt=0 entry tgt
    for entry in "${entries[@]}"; do
        tgt=$(get_target "$entry")
        is_installed "$tgt" && ((cnt++))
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
    if ((INNER_W >= 37)); then
        box_center "$M" "${C}${BOLD}█▀▀ █ █ ▀█▀ █▀▀ █▄ █ █▀▀ ▀█▀ █▀█ █▄ █${N}"
        box_center "$M" "${V}${BOLD}█▀▀ ▄▀▄  █  █▀▀ █ ▀█ ▀▀█  █  █ █ █ ▀█${N}"
        box_center "$M" "${B}${BOLD}▀▀▀ ▀ ▀  ▀  ▀▀▀ ▀  ▀ ▀▀▀ ▀▀▀ ▀▀▀ ▀  ▀${N}"
    else
        box_center "$M" "${C}${BOLD}EXTENSION PX${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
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
    box_split "$C" "${M}◈${N} ${W}${BOLD}EXTENSION PX (A-Z)${N} ${D}(${G}${inst_cnt}${D}/${W}${total}${D})${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"

    local i num1 num2 name1 name2 tgt1 tgt2 st1 st2 mk1 mk2
    if ((INNER_W >= 59)); then
        local nw=20
        ((INNER_W < 69)) && nw=16
        for ((i=0; i<total; i+=2)); do
            num1=$(printf '%02d' $((i + 1)))
            name1=$(get_display_name "${entries[$i]}")
            tgt1=$(get_target "${entries[$i]}")
            is_installed "$tgt1" && st1="${G}●${N}" || st1="${R}○${N}"
            is_selected "$i" && mk1="${Y}${BOLD}[+]${N}" || mk1="${D}[ ]${N}"
            local left_col="${mk1} ${G}${BOLD}${num1}${N} ${W}$(printf "%-${nw}.${nw}s" "$name1")${N} ${st1}"

            if ((i + 1 < total)); then
                num2=$(printf '%02d' $((i + 2)))
                name2=$(get_display_name "${entries[$((i + 1))]}")
                tgt2=$(get_target "${entries[$((i + 1))]}")
                is_installed "$tgt2" && st2="${G}●${N}" || st2="${R}○${N}"
                is_selected "$((i + 1))" && mk2="${Y}${BOLD}[+]${N}" || mk2="${D}[ ]${N}"
                local right_col="${mk2} ${C}${BOLD}${num2}${N} ${W}$(printf "%-${nw}.${nw}s" "$name2")${N} ${st2}"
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
            is_installed "$tgt1" && st1="${G}●${N}" || st1="${R}○${N}"
            is_selected "$i" && mk1="${Y}${BOLD}[+]${N}" || mk1="${D}[ ]${N}"
            box_split "$C" "${mk1} ${G}${BOLD}${num1}${N} ${W}${name1}${N}" "${st1}"
        done
    fi

    box_empty "$C"
    box_divider "$C"
    box_split "$C" "${W}${BOLD}SELECTED:${N} ${Y}${BOLD}${#selected_indices[@]}${N} ${D}items  (e.g. 1 5 12 or 1-5)${N}" "${G}●${D}=On  ${R}○${D}=Off${N}"
    box_divider "$C"
    box_center "$C" "${G}${BOLD}[i]${N}${W} Install  ${R}${BOLD}[r]${N}${W} Remove  ${M}${BOLD}[a]${N}${W} All  ${C}${BOLD}[c]${N}${W} Clear  ${D}${BOLD}[0]${N}${D} Exit${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

run_blueprint() {
    local file_name="$1"
    local action="$2"
    local display_name="$3"
    local slug="${file_name%.blueprint}"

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
            echo -e " ${R}✕ Download failed: ${file_name}${N}"
            return 1
        fi

        echo -e " ${G}✓${N} ${W}Installing ${G}${BOLD}${display_name}${N}${W} via Blueprint...${N}\n"
        yes | blueprint -i "$file_name"
        local rc=${PIPESTATUS[1]}
        rm -f "$file_name"

        if [[ $rc -eq 0 ]]; then
            echo -e " ${G}✓ ${display_name} installed!${N}"
            return 0
        else
            echo -e " ${R}✕ ${display_name} failed (exit code ${rc}).${N}"
            return 1
        fi
    else
        echo -e "\n ${R}▸${N} ${W}Removing ${R}${BOLD}${display_name}${N}${W} via Blueprint...${N}\n"
        yes | blueprint -r "$slug"
        local rc=${PIPESTATUS[1]}

        if [[ $rc -eq 0 ]]; then
            echo -e " ${G}✓ ${display_name} removed!${N}"
            return 0
        else
            echo -e " ${R}✕ Failed to remove ${display_name} (exit code ${rc}).${N}"
            return 1
        fi
    fi
}

run_batch_action() {
    local action_type="$1"

    if [[ ${#selected_indices[@]} -eq 0 ]]; then
        echo -e "\n ${R}✕ Nothing selected! Enter ID(s) first (e.g. 1 4 12).${N}"
        sleep 1.1
        return 1
    fi

    if [[ ! -d "$PTERO_DIR" ]]; then
        echo -e "\n ${R}✕ Pterodactyl directory not found (${PTERO_DIR})!${N}"
        echo ""
        read -rp " Press Enter to return..."
        return 1
    fi

    if ! command -v blueprint >/dev/null 2>&1; then
        echo -e "\n ${R}✕ Blueprint Framework is not installed on this server!${N}"
        echo -e " ${D}  Install Blueprint first before managing extensions.${N}"
        echo ""
        read -rp " Press Enter to return..."
        return 1
    fi

    local ok_cnt=0 fail_cnt=0 total_sel=${#selected_indices[@]} step=0 idx dname fname
    for idx in "${selected_indices[@]}"; do
        ((step++))
        dname=$(get_display_name "${entries[$idx]}")
        fname=$(get_target "${entries[$idx]}")
        echo -e "\n ${M}━━━ [${step}/${total_sel}] ${W}${BOLD}${dname}${N} ${M}━━━${N}"
        if run_blueprint "$fname" "$action_type" "$dname"; then
            ((ok_cnt++))
        else
            ((fail_cnt++))
        fi
    done

    selected_indices=()
    refresh_box_dims
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_center "$C" "${W}${BOLD}BATCH COMPLETE${N} ${D}│${N} ${G}✓ Success: ${ok_cnt}${N} ${D}│${N} ${R}✕ Failed: ${fail_cnt}${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
    read -rp " Press Enter to return to Extension Manager..."
}

# ==========================================================
# INITIALIZE, 10s GAMING TRAIN INTRO & MAIN LOOP
# ==========================================================
check_root
train_intro

while true; do
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}EXTENSION PX${N}${C}]═[${D}IDs (1-${#entries[@]}) or i/r/a/c/0${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}EXTENSION PX MANAGER ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        c|C)
            selected_indices=()
            ;;
        a|A)
            selected_indices=()
            for ((i=0; i<${#entries[@]}; i++)); do
                selected_indices+=("$i")
            done
            ;;
        i|I)
            run_batch_action "install"
            ;;
        r|R)
            run_batch_action "remove"
            ;;
        "")
            continue
            ;;
        *)
            # Supports space/comma separated IDs & ranges (e.g. "1 4 12", "1,5,9", "1-5")
            cleaned="${choice//,/ }"
            for token in $cleaned; do
                if [[ "$token" =~ ^([0-9]+)-([0-9]+)$ ]]; then
                    local_s=$((10#${BASH_REMATCH[1]}))
                    local_e=$((10#${BASH_REMATCH[2]}))
                    if ((local_s >= 1 && local_e >= local_s && local_e <= ${#entries[@]})); then
                        for ((n=local_s; n<=local_e; n++)); do
                            toggle_index $((n - 1))
                        done
                    else
                        echo -e " ${R}✕ Invalid range: ${token}${N}"
                        sleep 0.6
                    fi
                elif [[ "$token" =~ ^[0-9]+$ ]] && ((10#$token >= 1 && 10#$token <= ${#entries[@]})); then
                    toggle_index $((10#$token - 1))
                else
                    echo -e " ${R}✕ Invalid option: ${token}${N}"
                    sleep 0.6
                fi
            done
            ;;
    esac
done
