#!/bin/bash
set -e

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_wings_install_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 130' INT TERM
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
THIN=$(printf '─%.0s' {1..75})

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Detect System Telemetry
SYS_HOST=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'server')")
RAW_ARCH=$(ascii_clean "$(uname -m)")
if [[ "$RAW_ARCH" == "x86_64" ]]; then
    ARCH="amd64"
else
    ARCH="arm64"
fi

# Banner (PTERO V1 WINGS — Exact 75-char inner width)
show_banner() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${M}╔${HR}╗${N}"
        " ${M}║                                                                           ║${N}"
        " ${M}║      ${C}${BOLD}█▀█╗ ▀█▀╗ █▀▀╗ █▀█╗ █▀█╗${N}  ${W}${BOLD}█ █╗ ▄█╗ ${N}  ${M}${BOLD}█   █╗ █╗ █▄ █╗ █▀▀▀╗ █▀▀╗${N}      ${M}║${N}"
        " ${M}║      ${V}${BOLD}█▀▀╝  █╔╝ █▀▀╗ █▀▄╝ █ █║${N}  ${C}${BOLD}█ █║  █║ ${N}  ${V}${BOLD}█ █ █║ █║ █ ▀█║ █ ▀█║ ▀▀█║${N}      ${M}║${N}"
        " ${M}║      ${B}${BOLD}▀╝    ▀╝  ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}  ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}  ${B}${BOLD}▀▄▀▄▀╝ ▀╝ ▀  ▀╝ ▀▀▀▀╝ ▀▀▀╝${N}      ${M}║${N}"
        " ${M}║                                                                           ║${N}"
        " ${M}╠${HR}╣${N}"
        " ${M}║    ${C}✦${W}${BOLD}  PTERO V1 WINGS  ${M}|${W}  PTERODACTYL INSTALLER  ${M}|${W}  SPARK TECH | SKA  ${C}✦${N}    ${M}║${N}"
        " ${M}╠${HR}╣${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.04
    done
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-18.18s${N}   ${D}│${N}   ${D}ARCH: ${C}%-19.19s${N}  ${M}║${N}\n" "$SYS_HOST" "$ARCH ($RAW_ARCH)"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf "\e[?25h"
}

# Section Divider Header (Exact 75-char inner width)
print_section() {
    local step_num="$1"
    local title
    title=$(ascii_clean "$2")
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${C}${BOLD}%-7.7s${N}  ${D}»${N}  ${W}${BOLD}%-56.56s${N}  ${C}║${N}\n" "STEP $step_num" "$title"
    echo -e " ${C}╚${HR}╝${N}"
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

    set +e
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
    set -e

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-36s${N}\n" "$percent" "$label"
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-36s${N}\n" "$percent" "$label (Failed)"
        printf "\e[?25h"
        echo -e "\n ${R}▸ Error Details:${N}"
        tail -n 6 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        exit "$rc"
    fi
    printf "\e[?25h"
}

# Show Banner
show_banner

# Root Permission Check (Exact 75-char inner width)
if [[ "$EUID" -ne 0 ]]; then
    echo -e " ${R}╔${HR}╗${N}"
    printf " ${R}║${N}  ${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}%-51.51s${N}  ${R}║${N}\n" "Please run this installer as root (sudo)"
    echo -e " ${R}╚${HR}╝${N}\n"
    exit 1
fi

TOTAL_STEPS=12

# ------------------------
# 1. Docker Install
# ------------------------
print_section "01" "INSTALLING DOCKER ENGINE"
if command -v docker >/dev/null 2>&1; then
    run_step 1 $TOTAL_STEPS "Docker already installed" true
else
    run_step 1 $TOTAL_STEPS "Installing Docker Engine" bash -c 'curl -sSL https://get.docker.com/ | CHANNEL=stable bash'
fi
run_step 2 $TOTAL_STEPS "Enabling Docker service" systemctl enable --now docker

# ------------------------
# 2. Update GRUB
# ------------------------
print_section "02" "UPDATING SYSTEM & GRUB"
GRUB_FILE="/etc/default/grub"
if [[ -f "$GRUB_FILE" ]]; then
    run_step 3 $TOTAL_STEPS "Configuring GRUB swapaccount" bash -c 'sed -i '\''s/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="swapaccount=1"/'\'' /etc/default/grub && (command -v update-grub >/dev/null 2>&1 && update-grub || true)'
else
    printf " ${Y}○ ${C}[${Y}██████${D}░░░░░░░░░░░░░░░░░░${C}] ${Y} 25%% ${D}│ ${D}%-36s${N}\n" "GRUB not present (Skipped)"
fi

# ------------------------
# 3. Wings Install
# ------------------------
print_section "03" "INSTALLING PTERODACTYL WINGS"
run_step 4 $TOTAL_STEPS "Creating /etc/pterodactyl" bash -c 'systemctl stop wings 2>/dev/null || true; mkdir -p /etc/pterodactyl /var/lib/pterodactyl/volumes'
run_step 5 $TOTAL_STEPS "Downloading Wings ($ARCH)" curl -fsSL -o /usr/local/bin/wings "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_${ARCH}"
run_step 6 $TOTAL_STEPS "Setting binary permissions" chmod u+x /usr/local/bin/wings

# ------------------------
# 4. Wings Service
# ------------------------
print_section "04" "CONFIGURING SYSTEMD SERVICE"
WINGS_SERVICE_FILE="/etc/systemd/system/wings.service"
run_step 7 $TOTAL_STEPS "Writing wings.service unit" bash -c "cat <<'EOF' > $WINGS_SERVICE_FILE
[Unit]
Description=Pterodactyl Wings Daemon
After=docker.service
Requires=docker.service
PartOf=docker.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
PIDFile=/var/run/wings/daemon.pid
ExecStart=/usr/local/bin/wings
Restart=on-failure
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF"
run_step 8 $TOTAL_STEPS "Reloading systemd daemon" systemctl daemon-reload
run_step 9 $TOTAL_STEPS "Enabling wings on boot" systemctl enable wings

# ------------------------
# 5. SSL Certificate
# ------------------------
print_section "05" "GENERATING SELF-SIGNED SSL"
run_step 10 $TOTAL_STEPS "Generating 4096-bit SSL cert" bash -c 'mkdir -p /etc/certs/wing && openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 -subj "/C=NA/ST=NA/L=NA/O=NA/CN=Generic SSL Certificate" -keyout /etc/certs/wing/privkey.pem -out /etc/certs/wing/fullchain.pem'

# ------------------------
# 6. Helper Command
# ------------------------
print_section "06" "CREATING HELPER CLI (wing)"
run_step 11 $TOTAL_STEPS "Installing wing helper tool" bash -c 'cat <<'\''EOF'\'' > /usr/local/bin/wing
#!/bin/bash
M="\e[95m"; C="\e[96m"; G="\e[92m"; W="\e[97m"; D="\e[90m"; B="\e[1m"; N="\e[0m"
HR=$(printf "═%.0s" {1..58})
echo ""
echo -e " ${C}╔${HR}╗${N}"
printf " ${C}║${N}  ${M}✦${N} ${W}${B}%-16.16s${N}  ${D}»${N}  ${C}${B}%-31.31s${N}  ${C}║${N}\n" "PTERO V1 WINGS" "WINGS HELPER COMMANDS"
echo -e " ${C}╠${HR}╣${N}"
printf " ${C}║${N}  ${G}▸${N} ${W}%-8.8s${D}:${N} ${C}%-42.42s${N}  ${C}║${N}\n" "start"   "sudo systemctl start wings"
printf " ${C}║${N}  ${G}▸${N} ${W}%-8.8s${D}:${N} ${C}%-42.42s${N}  ${C}║${N}\n" "stop"    "sudo systemctl stop wings"
printf " ${C}║${N}  ${G}▸${N} ${W}%-8.8s${D}:${N} ${C}%-42.42s${N}  ${C}║${N}\n" "status"  "sudo systemctl status wings"
printf " ${C}║${N}  ${G}▸${N} ${W}%-8.8s${D}:${N} ${C}%-42.42s${N}  ${C}║${N}\n" "restart" "sudo systemctl restart wings"
printf " ${C}║${N}  ${G}▸${N} ${W}%-8.8s${D}:${N} ${C}%-42.42s${N}  ${C}║${N}\n" "logs"    "sudo journalctl -u wings -f"
echo -e " ${C}╚${HR}╝${N}"
echo ""
EOF'
run_step 12 $TOTAL_STEPS "Activating wing command" chmod +x /usr/local/bin/wing

# ------------------------
# 7. Direct Node Configuration (4 Inputs + Confirm & Edit Loop)
# ------------------------
set +e
print_section "07" "WINGS NODE CONFIGURATION"

echo ""
echo -ne " ${C}▸ ${W}[1] Enter Node UUID  : ${C}"
read -r NODE_UUID
printf "${N}"

echo -ne " ${C}▸ ${W}[2] Enter Token ID   : ${C}"
read -r TOKEN_ID
printf "${N}"

echo -ne " ${C}▸ ${W}[3] Enter Token      : ${C}"
read -r NODE_TOKEN
printf "${N}"

echo -ne " ${C}▸ ${W}[4] Enter Panel URL  : ${C}"
read -r PANEL_URL
printf "${N}"

# Confirmation & Selective Fix Loop
while true; do
    # Strip accidental surrounding quotes from Panel URL
    PANEL_URL="${PANEL_URL%\'}"
    PANEL_URL="${PANEL_URL#\'}"
    PANEL_URL="${PANEL_URL%\"}"
    PANEL_URL="${PANEL_URL#\"}"

    echo ""
    echo -e " ${V}${BOLD}◈ REVIEW YOUR CONFIGURATION${N}"
    echo -e " ${D}${THIN}${N}"
    echo -e "  ${C}[1]${N} ${D}Node UUID :${N} ${W}${BOLD}${NODE_UUID:-<empty>}${N}"
    echo -e "  ${C}[2]${N} ${D}Token ID  :${N} ${W}${BOLD}${TOKEN_ID:-<empty>}${N}"
    echo -e "  ${C}[3]${N} ${D}Token     :${N} ${W}${BOLD}${NODE_TOKEN:-<empty>}${N}"
    echo -e "  ${C}[4]${N} ${D}Panel URL :${N} ${W}${BOLD}${PANEL_URL:-<empty>}${N}"
    echo -e " ${D}${THIN}${N}"
    echo -ne " ${Y}▸ ${W}Is everything correct? ${D}(y/n)${W}: ${G}"
    read -r CONFIRM
    printf "${N}"

    if [[ "$CONFIRM" == "y" || "$CONFIRM" == "Y" ]]; then
        if [[ -z "$NODE_UUID" || -z "$TOKEN_ID" || -z "$NODE_TOKEN" || -z "$PANEL_URL" ]]; then
            echo -e " ${R}✕ One or more fields are empty! Please fix them first.${N}"
            continue
        fi
        break
    elif [[ "$CONFIRM" == "n" || "$CONFIRM" == "N" ]]; then
        echo -ne " ${M}▸ ${W}Which number is wrong? ${D}(1-4)${W}: ${C}"
        read -r FIX_NUM
        printf "${N}"

        case "$FIX_NUM" in
            1)
                echo -ne " ${C}▸ ${W}Enter correct Node UUID  : ${C}"
                read -r NODE_UUID
                printf "${N}"
                ;;
            2)
                echo -ne " ${C}▸ ${W}Enter correct Token ID   : ${C}"
                read -r TOKEN_ID
                printf "${N}"
                ;;
            3)
                echo -ne " ${C}▸ ${W}Enter correct Token      : ${C}"
                read -r NODE_TOKEN
                printf "${N}"
                ;;
            4)
                echo -ne " ${C}▸ ${W}Enter correct Panel URL  : ${C}"
                read -r PANEL_URL
                printf "${N}"
                ;;
            *)
                echo -e " ${R}✕ Invalid number! Enter 1, 2, 3, or 4.${N}"
                ;;
        esac
    else
        echo -e " ${R}✕ Please enter 'y' for Yes or 'n' for No.${N}"
    fi
done

# Write /etc/pterodactyl/config.yml
echo ""
cat <<EOF > /etc/pterodactyl/config.yml
debug: false
uuid: ${NODE_UUID}
token_id: ${TOKEN_ID}
token: ${NODE_TOKEN}
api:
  host: 0.0.0.0
  port: 8080
  ssl:
    enabled: true
    cert: /etc/certs/wing/fullchain.pem
    key: /etc/certs/wing/privkey.pem
  upload_limit: 100
system:
  data: /var/lib/pterodactyl/volumes
  sftp:
    bind_port: 2022
allowed_mounts: []
remote: '${PANEL_URL}'
EOF

echo -e " ${G}✓ ${W}Saved ${C}/etc/pterodactyl/config.yml${N}"

# Start / Restart Wings Service
systemctl restart wings > /dev/null 2>&1 || systemctl start wings > /dev/null 2>&1 || true
sleep 1
FINAL_STATE=$(ascii_clean "$(systemctl is-active wings 2>/dev/null || echo 'inactive')")

# ------------------------
# Complete Summary Card (Exact 75-char inner width)
# ------------------------
echo ""
echo -e " ${G}╔${HR}╗${N}"
printf " ${G}║${N}  ${G}${BOLD}✓  %-45.45s${N}${M}${BOLD}%23.23s${N}  ${G}║${N}\n" "PTERO V1 WINGS SETUP COMPLETE" "SPARK TECH | SKA"
echo -e " ${G}╠${HR}╣${N}"
box_empty "$G"
printf " ${G}║${N}  ${C}▸${N} ${D}Wings Status :${N} ${W}${BOLD}%-54.54s${N}  ${G}║${N}\n" "$FINAL_STATE"
printf " ${G}║${N}  ${C}▸${N} ${D}Config File  :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "/etc/pterodactyl/config.yml"
printf " ${G}║${N}  ${C}▸${N} ${D}SSL Certs    :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "/etc/certs/wing/"
printf " ${G}║${N}  ${C}▸${N} ${D}Helper Menu  :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "wing"
box_empty "$G"
echo -e " ${G}╚${HR}╝${N}\n"
