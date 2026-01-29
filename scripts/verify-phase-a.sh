#!/bin/bash
# Verify Mini-Phase A: Docker and Docker Compose are usable (no permission errors).
# Run from project root. Exit 0 only when both checks pass.

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

FAIL=0

echo "Phase A verification: Docker and Docker Compose must work without sudo."
echo ""

if ! docker compose version >/dev/null 2>&1; then
  echo -e "${RED}FAIL: docker compose version${NC}"
  echo "  Install Docker Compose (v2 plugin) or Docker Desktop."
  FAIL=1
else
  echo -e "${GREEN}PASS: docker compose version${NC} — $(docker compose version --short 2>/dev/null || docker compose version | head -1)"
fi

if ! docker ps >/dev/null 2>&1; then
  echo -e "${RED}FAIL: docker ps${NC}"
  echo "  Fix: Add your user to the docker group and log out and back in:"
  echo "    sudo usermod -aG docker \$USER"
  echo "  Or use: newgrp docker"
  echo "  Then run this script again: ./scripts/verify-phase-a.sh"
  FAIL=1
else
  echo -e "${GREEN}PASS: docker ps${NC} — Docker daemon is reachable"
fi

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}Phase A complete. You can proceed to Mini-Phase B.${NC}"
  exit 0
else
  echo -e "${RED}Phase A not complete. Fix the items above before Phase B.${NC}"
  exit 1
fi
