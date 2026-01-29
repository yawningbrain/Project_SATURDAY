#!/bin/bash

# Project SATURDAY - Health Check Script
# Run from project root. Checks Docker Compose services and optional HTTP endpoints.

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() { echo -e "${GREEN}✓${NC} $1"; }
print_error()   { echo -e "${RED}✗${NC} $1"; }
print_warning() { echo -e "${YELLOW}⚠${NC} $1"; }
print_info()    { echo -e "${BLUE}ℹ${NC} $1"; }

COMPOSE_FILE="docker-compose.yml"
if [ ! -f "$COMPOSE_FILE" ]; then
    print_warning "Docker Compose file not found at $COMPOSE_FILE"
    print_info "Run this script from the project root."
    exit 0
fi

print_header "Service Health Check"

if ! docker compose ps 2>/dev/null | grep -q "Up"; then
    print_warning "No Docker Compose services are currently running"
    print_info "Start with: docker compose up -d"
    print_info "Create .env first (see .env.example and docs/secrets-setup.md)"
    exit 0
fi

print_success "Docker Compose services are running"

# HTTP checks for published ports (Open WebUI :8080, n8n :5678)
# Ollama and LiteLLM are internal only unless you publish their ports
check_url() {
    local name="$1"
    local url="$2"
    if curl -sf --connect-timeout 3 "$url" >/dev/null 2>&1; then
        print_success "$name: reachable at $url"
    else
        print_warning "$name: not reachable at $url (service may still be starting)"
    fi
}

print_header "Endpoint checks (published ports)"

check_url "Open WebUI" "http://localhost:8080"
check_url "n8n"        "http://localhost:5678"
print_info "Ollama and LiteLLM are internal (no host ports by default)"

echo ""
print_success "Health check complete."
