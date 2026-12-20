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

# Detect System Telemetry
SYS_HOST=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo "server")
RAW_ARCH=$(uname -m)
if [[ "$RAW_ARCH" == "x86_64" ]]; then
    ARCH="amd64"
else
    ARCH="arm64"
fi

# Banner (SPARK TECH | SKA — Fixed Bracket Width)
show_banner() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${M}╔${HR}╗${N}"
        " ${M}║                                                                 ║${N}"
        " ${M}║${C}${BOLD}█▀▀╗ █▀█╗ ▄▀█╗ █▀█╗ █▄▀╗${N}  ${W}${BOLD}▀█▀╗ █▀▀╗ █▀▀╗ █ █╗${N}${M}${BOLD}█▀▀╗ █▄▀╗ ▄▀█╗${N}  ${M}║${N}"
        " ${M}║${V}${BOLD}▀▀█║ █▀▀╝ █▀█║ █▀▄║ █▀▄║${N}  ${C}${BOLD} █╔╝ █▀▀║ █╔═╝ █▀█║${N}${V}${BOLD}▀▀█║ █▀▄║ █▀█║${N}  ${M}║${N}"
        " ${M}║${B}${BOLD}▀▀▀╝ ▀╝   ▀ ▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${D}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀ ▀╝${N}${B}${BOLD}▀▀▀╝ ▀ ▀╝ ▀ ▀╝${N}  ${M}║${N}"
        " ${M}║                                                                 ║${N}"
        " ${M}╠${HR}╣${N}"
        " ${M}║${C}✦${W}${BOLD}  SPARK TECH | SKA  ${M}•${W}  PTERODACTYL WINGS INSTALLER  ${C}✦${N}      ${M}║${N}"
        " ${M}╠${HR}╣${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.04
    done
    printf " ${M}║${N}${G}● ONLINE${N}${D}│${N}${D}HOST: ${W}\%-14.14s${N}  ${D}│${N}  ${D}ARCH:${C}%-17.17s${N}${M}║${N}\n" "$SYS_HOST" "$ARCH ($RAW_ARCH)"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf "\e[?25h"
}

# Section Divider Header
print_section() {
    local step_num="$1"
    local title="$2"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${C}${BOLD}%-7s${N}${D}»${N}${W}${BOLD}\%-46s${N}  ${C}║${N}\n" "STEP $step_num" "$title"
    echo -e " ${C}╚${HR}╝${N}"
}

# Live Spinner + Progress Bar Runner
run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    local width=20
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
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}\%3d\%\%${D}│ ${W}\%-31s${N}" "$percent" "$label..."
        idx=$(( (idx + 1) \%${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    set -e

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}\%3d\%\%${D}│ ${W}\%-31s${N}\n" "$percent" "$label"
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}\%3d\%\%${D}│ ${R}\%-31s${N}\n" "$percent" "$label (Failed)"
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

# Root Permission Check
if [[ "$EUID" -ne 0 ]]; then
    echo -e " ${R}╔${HR}╗${N}"
    printf " ${R}║${N}  ${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}\%-41s${N}  ${R}║${N}\n" "Please run this installer as root (sudo)"
    echo -e " ${R}╚${HR}╝${N}\n"
    exit 1
fi

TOTAL_STEPS=12

# ------------------------
# 1. Docker Install (Skips Re-install If Present)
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
    printf " ${Y}○ ${C}[${Y}█████${D}░░░░░░░░░░░░░░░${C}] ${Y} 25\%\%${D}│ ${D}\%-31s${N}\n" "GRUB not present (Skipped)"
fi

# ------------------------
# 3. Wings Install
# ------------------------
print_section "03" "INSTALLING PTERODACTYL WINGS"
run_step 4 $TOTAL_STEPS "Creating /etc/pterodactyl" bash -c 'systemctl stop wings 2>/dev/null || true; mkdir -p /etc/pterodactyl'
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
printf " ${C}║${N}  ${M}✦${N} ${W}${B}%-16s${N}${D}»${N}${C}${B}\%-31s${N}  ${C}║${N}\n" "SPARK TECH | SKA" "WINGS HELPER COMMANDS"
echo -e " ${C}╠${HR}╣${N}"
printf " ${C}║${N}${G}▸${N}${W}%-8s${D}:${N} ${C}\%-42s${N}  ${C}║${N}\n" "start"   "sudo systemctl start wings"
printf " ${C}║${N}${G}▸${N}${W}%-8s${D}:${N} ${C}\%-42s${N}  ${C}║${N}\n" "stop"    "sudo systemctl stop wings"
printf " ${C}║${N}${G}▸${N}${W}%-8s${D}:${N} ${C}\%-42s${N}  ${C}║${N}\n" "status"  "sudo systemctl status wings"
printf " ${C}║${N}${G}▸${N}${W}%-8s${D}:${N} ${C}\%-42s${N}  ${C}║${N}\n" "restart" "sudo systemctl restart wings"
printf " ${C}║${N}${G}▸${N}${W}%-8s${D}:${N} ${C}\%-42s${N}  ${C}║${N}\n" "logs"    "sudo journalctl -u wings -f"
echo -e " ${C}╚${HR}╝${N}"
echo ""
EOF'
run_step 12 $TOTAL_STEPS "Activating wing command" chmod +x /usr/local/bin/wing

# ------------------------
# 7. Built-in Wings Node Configuration (Replaces separate 'second' file)
# ------------------------
set +e
print_section "07" "WINGS NODE CONFIGURATION"

configure_wings_interactive() {
    while true; do
        echo ""
        echo -e " ${V}╔${HR}╗${N}"
        printf " ${V}║${N}${M}◈${N}${W}${BOLD}\%-36s${N}${D}\%22s${N}  ${V}║${N}\n" "CONFIGURE WINGS NODE" "[ /etc/pterodactyl ]"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        printf " ${V}║${N}${G}${BOLD}[1]${N}  ${G}▸${N} ${W}\%-30s${N}${D}\%24s${N}  ${V}║${N}\n" "Auto-Deploy Command" "Paste from Panel"
        printf " ${V}║${N}${C}${BOLD}[2]${N}  ${C}▸${N} ${W}\%-30s${N}${D}\%24s${N}  ${V}║${N}\n" "Manual Setup" "URL + Token + Node ID"
        printf " ${V}║${N}${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}\%-30s${N}${D}\%24s${N}  ${V}║${N}\n" "Paste config.yml" "Direct YAML Config"
        box_empty "$V"
        echo -e " ${V}║  ${D}${THIN}${V}  ║${N}"
        printf " ${V}║${N}${D}${BOLD}[0]${N}  ${D}▸${N} ${D}\%-30s${N}${D}\%24s${N}  ${V}║${N}\n" "Skip Configuration" "Configure Later"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${C}${BOLD}NODE CONFIG${N}${V}]═[${D}SELECT 0-3${V}]${N}"
        echo -ne " ${V}╚═${M}❯${W}"
        read -r copt
        printf "${N}"

        case $copt in
            1)
                echo -e "\n ${C}▸${N} ${W}Paste the Auto-Deploy command from Pterodactyl Panel:${N}"
                echo -e " ${D}  Example: cd /etc/pterodactyl && sudo wings configure --panel-url ... --token ... --node 1${N}"
                echo -ne " ${M}❯${C}"
                read -r DEPLOY_CMD
                printf "${N}"

                if [[ -z "$DEPLOY_CMD" ]]; then
                    echo -e " ${R}✕ Empty command. Try again.${N}"
                    continue
                fi

                echo -e "\n ${C}▸ Running node configuration...${N}"
                if bash -c "$DEPLOY_CMD"; then
                    echo -e " ${G}✓ Wings configured successfully!${N}"
                    systemctl restart wings 2>/dev/null || systemctl start wings 2>/dev/null
                    return 0
                else
                    echo -e "\n ${Y}▸ Failed? If this is an SSL certificate error, retry with --allow-insecure? (y/N): ${C}\c"
                    read -r retry_ssl
                    printf "${N}"
                    if [[ "$retry_ssl" == "y" \vert{}\vert{} "$retry_ssl" == "Y" ]]; then
                        if bash -c "$DEPLOY_CMD --allow-insecure"; then
                            echo -e " ${G}✓ Wings configured with --allow-insecure!${N}"
                            systemctl restart wings 2>/dev/null || systemctl start wings 2>/dev/null
                            return 0
                        fi
                    fi
                    echo -e " ${R}✕ Configuration failed. You can retry or choose another method.${N}"
                fi
                ;;
            2)
                echo ""
                echo -ne " ${C}▸ ${W}Panel URL${D}(e.g. https://panel.example.com)${W}:${C}"
                read -r PANEL_URL
                printf "${N}"
                echo -ne " ${C}▸ ${W}Node Token:${C}"
                read -r NODE_TOKEN
                printf "${N}"
                echo -ne " ${C}▸ ${W}Node ID${D}(e.g. 1)${W}:${C}"
                read -r NODE_ID
                printf "${N}"
                echo -ne " ${C}▸${W}Allow Insecure SSL? ${D}(y/N)${W}:${C}"
                read -r ALLOW_INS
                printf "${N}"

                if [[ -z "$PANEL_URL" || -z "$NODE_TOKEN" \vert{}\vert{} -z "$NODE_ID" ]]; then
                    echo -e " ${R}✕ Panel URL, Token, and Node ID are all required.${N}"
                    continue
                fi

                local extra_flag=""
                [[ "$ALLOW_INS" == "y" \vert{}\vert{} "$ALLOW_INS" == "Y" ]] && extra_flag="--allow-insecure"

                echo -e "\n ${C}▸ Running wings configure...${N}"
                if (cd /etc/pterodactyl && /usr/local/bin/wings configure --panel-url "$PANEL_URL" --token "$NODE_TOKEN" --node "$NODE_ID" $extra_flag); then
                    echo -e " ${G}✓ Wings configured successfully!${N}"
                    systemctl restart wings 2>/dev/null || systemctl start wings 2>/dev/null
                    return 0
                else
                    echo -e " ${R}✕ wings configure failed. Check URL, Token, Node ID, or SSL settings.${N}"
                fi
                ;;
            3)
                echo -e "\n ${C}▸${N} ${W}Paste your full${C}config.yml${W} below.${N}"
                echo -e " ${Y}▸${N} ${D}When finished, type${W}${BOLD}END${N}${D} on a new line and press Enter:${N}\n"
                : > /etc/pterodactyl/config.yml
                while IFS= read -r yaml_line; do
                    [[ "$yaml_line" == "END" ]] && break
                    printf "%s\n" "$yaml_line" >> /etc/pterodactyl/config.yml
                done

                if [[ -s /etc/pterodactyl/config.yml ]]; then
                    echo -e "\n ${G}✓ Saved /etc/pterodactyl/config.yml${N}"
                    systemctl restart wings 2>/dev/null || systemctl start wings 2>/dev/null
                    return 0
                else
                    echo -e "\n ${R}✕ config.yml was empty. Try again.${N}"
                fi
                ;;
            0)
                echo -e "\n ${D}○ Configuration skipped. You can configure /etc/pterodactyl/config.yml anytime.${N}"
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid option! Select 0-3.${N}"
                ;;
        esac
    done
}

configure_wings_interactive

# ------------------------
# Complete Summary Card
# ------------------------
FINAL_STATE=$(systemctl is-active wings 2>/dev/null || echo "inactive")
echo ""
echo -e " ${G}╔${HR}╗${N}"
printf " ${G}║${N}  ${G}${BOLD}✓  %-38s${N}${M}${BOLD}%20s${N}  ${G}║${N}\n" "WINGS SETUP COMPLETE" "SPARK TECH | SKA"
echo -e " ${G}╠${HR}╣${N}"
box_empty "$G"
printf " ${G}║${N}  ${C}▸${N} ${D}Wings Status :${N} ${W}${BOLD}%-44s${N}  ${G}║${N}\n" "$FINAL_STATE"
printf " ${G}║${N}  ${C}▸${N} ${D}Start Wings  :${N} ${W}%-44s${N}  ${G}║${N}\n" "sudo systemctl start wings"
printf " ${G}║${N}  ${C}▸${N} ${D}Helper Menu  :${N} ${W}%-44s${N}  ${G}║${N}\n" "wing"
printf " ${G}║${N}  ${C}▸${N} ${D}SSL Certs    :${N} ${C}%-44s${N}  ${G}║${N}\n" "/etc/certs/wing/"
box_empty "$G"
echo -e " ${G}╚${HR}╝${N}\n"
