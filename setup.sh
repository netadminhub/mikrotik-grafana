#!/bin/bash

###############################################################################
#
#   Grafana Mikrotik VPN Monitor - Quick Setup Script
#
#   One-command installation for Mikrotik VPN monitoring dashboard
#
#   Usage:
#       curl -fsSL https://raw.githubusercontent.com/netadminhub/mikrotik-grafana/main/setup.sh | bash
#
#   Interactive setup:
#       curl -fsSL https://raw.githubusercontent.com/netadminhub/mikrotik-grafana/main/setup.sh | bash -s -- --config
#
###############################################################################

set -e

REPO_NAME="mikrotik-grafana"
REPO_URL="https://github.com/netadminhub/mikrotik-grafana.git"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
RESET='\033[0m'

# Flags
CONFIG_MODE=false
STOP_MODE=false
UNINSTALL_MODE=false

print_banner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════╗"
    echo "║   Grafana Mikrotik VPN Monitor                ║"
    echo "║   Professional VPN Server Monitoring          ║"
    echo "╚═══════════════════════════════════════════════╝"
    echo -e "${RESET}"
    echo ""
}

log_info() { echo -e "${BLUE}ℹ${RESET}  $*"; }
log_success() { echo -e "${GREEN}✓${RESET}  $*"; }
log_warning() { echo -e "${YELLOW}⚠${RESET}  $*"; }
log_error() { echo -e "${RED}✗${RESET}  ${BOLD}$*${RESET}" >&2; }

ask_confirm() {
    local prompt="$1"
    local default="${2:-Y}"
    local response

    if [[ "$default" = "Y" ]]; then
        prompt="$prompt [Y/n]"
    else
        prompt="$prompt [y/N]"
    fi

    echo -ne "${BLUE}${BOLD}?${RESET} $prompt "
    read -r response

    if [[ -z "$response" ]]; then
        response="$default"
    fi

    case "$response" in
        [Yy]*) return 0 ;;
        *) return 1 ;;
    esac
}

command_exists() { command -v "$1" >/dev/null 2>&1; }

check_prerequisites() {
    log_info "Checking prerequisites..."

    if ! command_exists git; then
        log_error "Git is not installed. Please install Git first."
        exit 1
    fi

    if ! command_exists docker; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi

    if ! docker compose version >/dev/null 2>&1; then
        log_error "Docker Compose is not installed."
        exit 1
    fi

    log_success "All prerequisites met"
}

clone_repository() {
    if [[ -d "./${REPO_NAME}" ]]; then
        log_warning "Repository already exists"
        if ask_confirm "Continue with existing installation?" "N"; then
            cd "${REPO_NAME}"
            return
        else
            exit 0
        fi
    fi

    log_info "Cloning repository..."
    if git clone --depth=1 "${REPO_URL}" "${REPO_NAME}"; then
        log_success "Repository cloned"
        cd "${REPO_NAME}"
    else
        log_error "Failed to clone repository"
        exit 1
    fi
}

configure_mikrotik_ip() {
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo -e "${BOLD}📡 Mikrotik Configuration${RESET}"
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo ""

    local current_ip="192.168.88.1"
    if [[ -f ".prometheus" ]]; then
        current_ip=$(grep -oP 'MIKROTIK_IP=\K.*' ".prometheus" 2>/dev/null || echo "$current_ip")
    fi

    log_info "Current Mikrotik IP: ${YELLOW}${current_ip}${RESET}"
    echo ""

    local new_ip
    echo -ne "Enter Mikrotik IP address [${current_ip}]: "
    read -r new_ip

    if [[ -z "$new_ip" ]]; then
        new_ip="$current_ip"
    fi

    if [[ -n "$new_ip" ]]; then
        sed -i.bak "s/^MIKROTIK_IP=.*/MIKROTIK_IP=${new_ip}/" ".prometheus" 2>/dev/null || true
        sed -i.bak "s/- [0-9.]* # mikrotik_ip/- ${new_ip} # mikrotik_ip/" "prometheus/prometheus.yml" 2>/dev/null || true
        rm -f .prometheus.bak prometheus/prometheus.yml.bak 2>/dev/null || true
        log_success "Mikrotik IP set to: ${GREEN}${new_ip}${RESET}"
    fi
}

configure_grafana() {
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo -e "${BOLD}📊 Grafana Configuration${RESET}"
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo ""

    if ask_confirm "Use default Grafana credentials (admin/mikrotik)?" "Y"; then
        log_info "Using default credentials"
        echo ""
        echo -e "${YELLOW}Grafana Login:${RESET}"
        echo -e "   URL:      ${BLUE}http://localhost:3000${RESET}"
        echo -e "   Username: ${BOLD}admin${RESET}"
        echo -e "   Password: ${BOLD}mikrotik${RESET}"
    else
        echo ""
        echo -ne "Enter username [admin]: "
        read -r new_user
        echo -ne "Enter password [mikrotik]: "
        read -rs new_pass
        echo ""

        if [[ -n "$new_user" ]]; then
            sed -i.bak "s/^GF_SECURITY_ADMIN_USER=.*/GF_SECURITY_ADMIN_USER=${new_user}/" ".grafana" 2>/dev/null || true
        fi
        if [[ -n "$new_pass" ]]; then
            sed -i.bak "s/^GF_SECURITY_ADMIN_PASSWORD=.*/GF_SECURITY_ADMIN_PASSWORD=${new_pass}/" ".grafana" 2>/dev/null || true
        fi
        rm -f .grafana.bak 2>/dev/null || true

        echo ""
        echo -e "${YELLOW}Grafana Login:${RESET}"
        echo -e "   URL:      ${BLUE}http://localhost:3000${RESET}"
        echo -e "   Username: ${BOLD}${new_user:-admin}${RESET}"
        echo -e "   Password: ${BOLD}${new_pass:-mikrotik}${RESET}"
    fi
    echo ""
}

setup_environment() {
    log_info "Setting up environment..."
    local uid=$(id -u)
    local gid=$(id -g)
    sed -i.bak "s/^CURRENT_USER=.*/CURRENT_USER=${uid}:${gid}/" ".env" 2>/dev/null || true
    rm -f .env.bak 2>/dev/null || true
    log_success "Environment configured"
}

start_services() {
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo -e "${BOLD}🚀 Starting Services${RESET}"
    echo -e "${BLUE}═══════════════════════════════════════════${RESET}"
    echo ""

    log_info "Starting Docker containers..."
    if docker compose up -d; then
        log_success "Services started successfully"
    else
        log_error "Failed to start services"
        exit 1
    fi
}

print_summary() {
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════${RESET}"
    echo -e "${BOLD}✅ Installation Complete!${RESET}"
    echo -e "${GREEN}═══════════════════════════════════════════${RESET}"
    echo ""
    echo -e "${BOLD}Access URLs:${RESET}"
    echo ""
    echo -e "  ${BLUE}📊 Grafana${RESET}"
    echo -e "     http://localhost:3000"
    echo ""
    echo -e "  ${BLUE}📈 Prometheus${RESET}"
    echo -e "     http://localhost:9090/targets"
    echo ""
    echo -e "${BOLD}Next Steps:${RESET}"
    echo ""
    echo "  1. Open Grafana in your browser"
    echo "  2. Login with credentials shown above"
    echo "  3. Import dashboard:"
    echo "     - Dashboards → Import"
    echo "     - Upload: Mikrotik-VPN-Bandwidth-Monitor.json"
    echo "     - Select Prometheus datasource"
    echo ""
    echo -e "${DIM}  Docs: https://github.com/netadminhub/mikrotik-grafana${RESET}"
    echo ""
}

stop_services() {
    log_info "Stopping services..."
    if [[ -d "./${REPO_NAME}" ]]; then cd "${REPO_NAME}"; fi
    docker compose down && log_success "Services stopped"
}

uninstall() {
    echo ""
    echo -e "${RED}═══════════════════════════════════════════${RESET}"
    echo -e "${BOLD}⚠️  Uninstall${RESET}"
    echo -e "${RED}═══════════════════════════════════════════${RESET}"
    echo ""

    if ! ask_confirm "This will remove all containers and data. Continue?" "N"; then
        exit 0
    fi

    if [[ -d "./${REPO_NAME}" ]]; then cd "${REPO_NAME}"; fi
    docker compose down -v 2>/dev/null || true
    cd .. && rm -rf "${REPO_NAME}"
    log_success "Uninstall complete"
}

show_help() {
    cat << 'EOF'

Grafana Mikrotik VPN Monitor - Setup Script

USAGE:
    curl -fsSL https://raw.githubusercontent.com/netadminhub/mikrotik-grafana/main/setup.sh | bash

OPTIONS:
    --config      Interactive configuration (recommended)
    --stop        Stop all running containers
    --uninstall   Remove everything
    --help        Show this help

QUICK START:
    # Automatic (uses defaults)
    curl -fsSL https://raw.githubusercontent.com/netadminhub/mikrotik-grafana/main/setup.sh | bash

    # Interactive (recommended)
    curl -fsSL https://raw.githubusercontent.com/netadminhub/mikrotik-grafana/main/setup.sh | bash -s -- --config

AFTER INSTALLATION:
    1. Open http://localhost:3000
    2. Login: admin / mikrotik
    3. Import: Mikrotik-VPN-Bandwidth-Monitor.json

MORE INFO:
    https://github.com/netadminhub/mikrotik-grafana

EOF
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG_MODE=true; shift ;;
        --stop) STOP_MODE=true; shift ;;
        --uninstall) UNINSTALL_MODE=true; shift ;;
        --help|-h) show_help; exit 0 ;;
        *) shift ;;
    esac
done

print_banner

if $UNINSTALL_MODE; then uninstall; exit 0; fi
if $STOP_MODE; then stop_services; exit 0; fi

check_prerequisites
clone_repository

if $CONFIG_MODE; then
    configure_mikrotik_ip
    configure_grafana
fi

setup_environment
start_services
print_summary
