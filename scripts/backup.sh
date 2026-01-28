#!/bin/bash

# Project SATURDAY - Backup Script
# This script creates backups of Docker volumes and databases
# Note: This will be functional once Docker Compose is set up in Phase 2

set -e

# Configuration
BACKUP_DIR="${BACKUP_DIR:-./backups}"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Create backup directory
mkdir -p "$BACKUP_DIR"

print_info "Starting backup process..."
print_info "Backup directory: $BACKUP_DIR"
print_info "Date: $DATE"

# Check if Docker Compose file exists
if [ ! -f "docker/docker-compose.yml" ]; then
    print_warning "Docker Compose configuration not found"
    print_info "This script will be functional after Phase 2 setup"
    exit 0
fi

# Backup PostgreSQL databases
print_info "Backing up PostgreSQL databases..."
if docker compose -f docker/docker-compose.yml ps postgres | grep -q "Up"; then
    docker compose -f docker/docker-compose.yml exec -T postgres \
        pg_dumpall -U aistack > "$BACKUP_DIR/postgres_$DATE.sql" 2>/dev/null || \
        print_warning "PostgreSQL backup failed (service may not be running)"
    
    if [ -f "$BACKUP_DIR/postgres_$DATE.sql" ]; then
        gzip "$BACKUP_DIR/postgres_$DATE.sql"
        print_success "PostgreSQL backup created: postgres_$DATE.sql.gz"
    fi
else
    print_warning "PostgreSQL service is not running"
fi

# Backup Docker volumes (will be implemented in Phase 2)
print_info "Backup of Docker volumes will be available after Phase 2"
print_info "Expected volumes to backup:"
print_info "  - openwebui_data"
print_info "  - n8n_data"
print_info "  - qdrant_data"
print_info "  - ollama_data"
print_info "  - postgres_data"

# Cleanup old backups
print_info "Cleaning up backups older than $RETENTION_DAYS days..."
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
print_success "Old backups cleaned up"

print_success "Backup process completed!"
print_info "Backups stored in: $BACKUP_DIR"
