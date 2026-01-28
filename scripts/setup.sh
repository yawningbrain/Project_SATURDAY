#!/bin/bash

# Project SATURDAY - Environment Setup Verification Script
# This script verifies that the local environment is ready for deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters
PASSED=0
FAILED=0
WARNINGS=0

# Print functions
print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
    ((PASSED++))
}

print_error() {
    echo -e "${RED}✗${NC} $1"
    ((FAILED++))
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
    ((WARNINGS++))
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check Docker
check_docker() {
    print_header "Checking Docker Installation"
    
    if command_exists docker; then
        DOCKER_VERSION=$(docker --version | awk '{print $3}' | sed 's/,//')
        print_success "Docker is installed (version: $DOCKER_VERSION)"
        
        # Check if Docker daemon is running
        if docker info >/dev/null 2>&1; then
            print_success "Docker daemon is running"
        else
            print_error "Docker daemon is not running"
            print_info "Start Docker with: sudo systemctl start docker"
            return 1
        fi
        
        # Check Docker permissions
        if docker ps >/dev/null 2>&1; then
            print_success "Docker permissions are correct"
        else
            print_warning "Docker permission issues detected"
            print_info "Add user to docker group: sudo usermod -aG docker $USER"
            print_info "Then log out and log back in"
        fi
    else
        print_error "Docker is not installed"
        print_info "Install Docker: curl -fsSL https://get.docker.com | sh"
        return 1
    fi
}

# Check Docker Compose
check_docker_compose() {
    print_header "Checking Docker Compose"
    
    if docker compose version >/dev/null 2>&1; then
        COMPOSE_VERSION=$(docker compose version --short 2>/dev/null || docker compose version | head -n1)
        print_success "Docker Compose is available (version: $COMPOSE_VERSION)"
    else
        print_error "Docker Compose is not available"
        print_info "Install Docker Compose plugin: sudo apt-get install docker-compose-plugin"
        return 1
    fi
}

# Check Git
check_git() {
    print_header "Checking Git Installation"
    
    if command_exists git; then
        GIT_VERSION=$(git --version | awk '{print $3}')
        print_success "Git is installed (version: $GIT_VERSION)"
        
        # Check if we're in a git repository
        if git rev-parse --git-dir >/dev/null 2>&1; then
            print_success "Git repository is initialized"
            
            # Check remote
            if git remote get-url origin >/dev/null 2>&1; then
                REMOTE_URL=$(git remote get-url origin)
                print_success "Git remote is configured: $REMOTE_URL"
            else
                print_warning "Git remote is not configured"
                print_info "Add remote: git remote add origin https://github.com/yawningbrain/Project_SATURDAY.git"
            fi
        else
            print_warning "Not in a git repository"
        fi
    else
        print_error "Git is not installed"
        print_info "Install Git: sudo apt-get install git"
        return 1
    fi
}

# Check disk space
check_disk_space() {
    print_header "Checking Disk Space"
    
    AVAILABLE_SPACE=$(df -BG . | tail -1 | awk '{print $4}' | sed 's/G//')
    REQUIRED_SPACE=50
    
    if [ "$AVAILABLE_SPACE" -ge "$REQUIRED_SPACE" ]; then
        print_success "Sufficient disk space available (${AVAILABLE_SPACE}GB free, ${REQUIRED_SPACE}GB required)"
    else
        print_warning "Low disk space (${AVAILABLE_SPACE}GB free, ${REQUIRED_SPACE}GB recommended)"
        print_info "Consider freeing up space or using a different location"
    fi
}

# Check network connectivity
check_network() {
    print_header "Checking Network Connectivity"
    
    # Check internet connectivity
    if ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
        print_success "Internet connectivity is available"
    else
        print_error "No internet connectivity"
        print_info "Required for pulling Docker images and API access"
        return 1
    fi
    
    # Check Docker Hub connectivity
    if timeout 5 bash -c "cat < /dev/null > /dev/tcp/registry-1.docker.io/443" 2>/dev/null; then
        print_success "Docker Hub is accessible"
    else
        print_warning "Cannot reach Docker Hub (may be firewall/proxy issue)"
    fi
}

# Check GPU (optional)
check_gpu() {
    print_header "Checking GPU Support (Optional)"
    
    if command_exists nvidia-smi; then
        GPU_INFO=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n1)
        print_success "NVIDIA GPU detected: $GPU_INFO"
        
        # Check NVIDIA Container Toolkit
        if docker run --rm --gpus all nvidia/cuda:11.0-base nvidia-smi >/dev/null 2>&1; then
            print_success "NVIDIA Container Toolkit is configured"
        else
            print_warning "NVIDIA Container Toolkit may not be properly configured"
            print_info "Install: https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html"
        fi
    else
        print_warning "No NVIDIA GPU detected (CPU-only mode will be used)"
        print_info "GPU is optional but recommended for better performance"
    fi
}

# Check project structure
check_project_structure() {
    print_header "Checking Project Structure"
    
    REQUIRED_DIRS=("docs" "docker" "config" "secrets" "certs" "scripts")
    
    for dir in "${REQUIRED_DIRS[@]}"; do
        if [ -d "$dir" ]; then
            print_success "Directory exists: $dir"
        else
            print_error "Missing directory: $dir"
            print_info "Create it: mkdir -p $dir"
        fi
    done
    
    # Check for .gitignore
    if [ -f ".gitignore" ]; then
        print_success ".gitignore file exists"
    else
        print_warning ".gitignore file is missing"
    fi
}

# Check secrets directory
check_secrets() {
    print_header "Checking Secrets Directory"
    
    if [ -d "secrets" ]; then
        SECRET_COUNT=$(find secrets -type f ! -name ".gitkeep" 2>/dev/null | wc -l)
        if [ "$SECRET_COUNT" -eq 0 ]; then
            print_warning "No secret files found (expected for Phase 1)"
            print_info "Secret files will be created in Phase 2"
        else
            print_success "Secret files directory is set up ($SECRET_COUNT files)"
            print_info "Ensure secret files have correct permissions: chmod 600 secrets/*"
        fi
    else
        print_error "Secrets directory does not exist"
    fi
}

# Main execution
main() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════╗"
    echo "║  Project SATURDAY - Environment Check     ║"
    echo "╚════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    check_docker
    check_docker_compose
    check_git
    check_disk_space
    check_network
    check_gpu
    check_project_structure
    check_secrets
    
    # Summary
    print_header "Summary"
    echo -e "${GREEN}Passed:${NC} $PASSED"
    echo -e "${RED}Failed:${NC} $FAILED"
    echo -e "${YELLOW}Warnings:${NC} $WARNINGS"
    echo ""
    
    if [ $FAILED -eq 0 ]; then
        echo -e "${GREEN}✓ Environment is ready for deployment!${NC}"
        exit 0
    else
        echo -e "${RED}✗ Some checks failed. Please address the issues above.${NC}"
        exit 1
    fi
}

# Run main function
main
