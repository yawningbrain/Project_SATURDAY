#!/bin/bash

# Project SATURDAY - Backup Script
# Run from project root. Backs up PostgreSQL and optionally Docker volumes (7-day retention).

set -e

BACKUP_DIR="${BACKUP_DIR:-./backups}"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info()    { echo -e "${BLUE}ℹ${NC} $1"; }
print_success() { echo -e "${GREEN}✓${NC} $1"; }
print_warning() { echo -e "${YELLOW}⚠${NC} $1"; }

mkdir -p "$BACKUP_DIR"

print_info "Starting backup process..."
print_info "Backup directory: $BACKUP_DIR"
print_info "Date: $DATE"

COMPOSE_FILE="docker-compose.yml"
if [ ! -f "$COMPOSE_FILE" ]; then
    print_warning "Docker Compose file not found at $COMPOSE_FILE"
    print_info "Run this script from the project root."
    exit 0
fi

# PostgreSQL
print_info "Backing up PostgreSQL..."
if docker compose ps postgres 2>/dev/null | grep -q "Up"; then
    if docker compose exec -T postgres pg_dumpall -U aistack > "$BACKUP_DIR/postgres_$DATE.sql" 2>/dev/null; then
        gzip "$BACKUP_DIR/postgres_$DATE.sql"
        print_success "PostgreSQL backup created: postgres_$DATE.sql.gz"
    else
        print_warning "PostgreSQL backup failed"
    fi
else
    print_warning "PostgreSQL service is not running"
fi

# Volume backups (optional; requires volume names to exist)
for vol in openwebui_data n8n_data; do
    if docker volume inspect "$vol" >/dev/null 2>&1; then
        print_info "Backing up volume: $vol"
        if docker run --rm -v "$vol:/data" -v "$BACKUP_DIR:/backup" alpine tar czf "/backup/${vol}_$DATE.tar.gz" -C /data . 2>/dev/null; then
            print_success "Volume backup created: ${vol}_$DATE.tar.gz"
        else
            print_warning "Volume backup failed: $vol"
        fi
    fi
done

# Cleanup
print_info "Cleaning up backups older than $RETENTION_DAYS days..."
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
print_success "Old backups cleaned up"

print_success "Backup process completed!"
print_info "Backups stored in: $BACKUP_DIR"
