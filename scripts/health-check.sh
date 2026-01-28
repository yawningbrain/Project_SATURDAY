#!/bin/bash

# Project SATURDAY - Health Check Script
# This script checks the health of all running services
# Note: This will be functional once Docker Compose is set up in Phase 2

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if Docker Compose file exists
if [ ! -f "docker/docker-compose.yml" ]; then
    print_warning "Docker Compose configuration not found"
    print_info "This script will be functional after Phase 2 setup"
    print_info "Expected location: docker/docker-compose.yml"
    exit 0
fi

print_header "Service Health Check"

# Check if services are running
if docker compose -f docker/docker-compose.yml ps | grep -q "Up"; then
    print_success "Docker Compose services are running"
    
    # Check individual services (will be implemented in Phase 2)
    print_info "Individual service checks will be available after Phase 2"
    
    # Example structure for future implementation:
    # check_service "open-webui" "http://localhost:8080"
    # check_service "litellm" "http://localhost:4000/health"
    # check_service "n8n" "http://localhost:5678/healthz"
    # check_service "ollama" "http://localhost:11434/api/tags"
    
else
    print_warning "No Docker Compose services are currently running"
    print_info "Start services with: docker compose -f docker/docker-compose.yml up -d"
fi

echo ""
print_info "Health check complete. Full functionality available after Phase 2."
