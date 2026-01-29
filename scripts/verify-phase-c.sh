#!/bin/bash
# Verify Mini-Phase C: Core stack is running; Open WebUI and n8n are reachable.
# Run from project root. Requires Docker without sudo (Phase A). Caddy may not be Up until Phase F.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

FAIL=0

echo "Phase C verification: core services Up, endpoints reachable."
echo ""

# Must be able to run Docker without sudo; otherwise we cannot verify services.
if ! docker compose ps >/dev/null 2>&1; then
  if docker compose ps 2>&1 | grep -q "permission denied"; then
    echo -e "${RED}FAIL: Docker permission denied. Phase C cannot be verified.${NC}"
    echo ""
    echo "Fix: Run Docker without sudo so we can confirm all services are Up."
    echo "  1. Add your user to the docker group:  sudo usermod -aG docker \$USER"
    echo "  2. Apply the group: log out and back in, or run: newgrp docker"
    echo "  3. Start the stack without sudo:  docker compose up -d"
    echo "  4. Run this script again:  ./scripts/verify-phase-c.sh"
    echo ""
    echo "Do not use sudo for docker compose; use it only for usermod."
    exit 1
  fi
fi

CORE_SERVICES="postgres ollama litellm open-webui n8n"
for svc in $CORE_SERVICES; do
  if docker compose ps "$svc" 2>/dev/null | grep -q "Up\|running"; then
    echo -e "${GREEN}PASS: $svc is Up${NC}"
  else
    echo -e "${RED}FAIL: $svc is not Up${NC}"
    FAIL=1
  fi
done

echo ""
echo "Endpoint checks (published ports):"

if curl -sf --connect-timeout 3 http://localhost:8080 >/dev/null 2>&1; then
  echo -e "${GREEN}PASS: Open WebUI reachable at http://localhost:8080${NC}"
else
  echo -e "${RED}FAIL: Open WebUI not reachable at http://localhost:8080${NC}"
  FAIL=1
fi

if curl -sf --connect-timeout 3 http://localhost:5678 >/dev/null 2>&1; then
  echo -e "${GREEN}PASS: n8n reachable at http://localhost:5678${NC}"
else
  echo -e "${RED}FAIL: n8n not reachable at http://localhost:5678${NC}"
  FAIL=1
fi

if docker compose ps caddy 2>/dev/null | grep -q "Up\|running"; then
  echo -e "${GREEN}PASS: Caddy is Up${NC}"
else
  echo -e "${YELLOW}INFO: Caddy not running (expected until Phase F—add certs to certs/ and restart)${NC}"
fi

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}Phase C complete. You can proceed to Mini-Phase D (first chat).${NC}"
  exit 0
else
  echo -e "${RED}Phase C not complete. Fix the items above.${NC}"
  exit 1
fi
