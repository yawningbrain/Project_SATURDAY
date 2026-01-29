#!/bin/bash
# Verify Mini-Phase F: Caddy and HTTPS — certs present, Caddy Up, HTTPS reachable.
# Run from project root. Phase F is optional; without it use http://localhost:8080 etc.
# Some fixes require user intervention (mkcert, cert generation, DNS/hosts, restart Caddy).

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

FAIL=0

echo "Phase F verification: Caddy and HTTPS (certs, Caddy Up, HTTPS)."
echo ""

# F1: Cert files exist
if [ -f "certs/ai.local.pem" ] && [ -f "certs/ai.local-key.pem" ]; then
  echo -e "${GREEN}PASS: certs/ai.local.pem and certs/ai.local-key.pem exist${NC}"
else
  echo -e "${RED}FAIL: Certificate files missing in certs/${NC}"
  echo ""
  echo "User intervention:"
  echo "  1. Install mkcert if needed (see setup-guide.md Mini-Phase F, F1)."
  echo "  2. From project root: mkdir -p certs"
  echo "  3. Generate certs: mkcert -cert-file certs/ai.local.pem -key-file certs/ai.local-key.pem \"ai.local\" \"*.ai.local\" localhost 127.0.0.1"
  echo "  4. Run this script again."
  FAIL=1
fi

# F2: Caddy container is Up
if docker compose ps caddy 2>/dev/null | grep -q "Up\|running"; then
  echo -e "${GREEN}PASS: Caddy is Up${NC}"
else
  echo -e "${RED}FAIL: Caddy is not Up${NC}"
  echo ""
  echo "User intervention:"
  echo "  1. Ensure certs exist (see above)."
  echo "  2. Start or recreate Caddy: docker compose up -d --force-recreate caddy"
  echo "  3. If Caddy keeps exiting, check: docker compose logs caddy"
  FAIL=1
fi

# F3: HTTPS responds (use --resolve so SNI matches Caddy's ai.local block; no DNS required)
if [ "$FAIL" -eq 0 ]; then
  CODE=$(curl -k -s -o /dev/null -w "%{http_code}" --connect-timeout 3 --resolve "ai.local:443:127.0.0.1" https://ai.local/ 2>/dev/null || echo "000")
  if [ "$CODE" = "200" ] || [ "$CODE" = "301" ] || [ "$CODE" = "302" ] || [ "$CODE" = "307" ] || [ "$CODE" = "308" ]; then
    echo -e "${GREEN}PASS: HTTPS responding for ai.local (code $CODE)${NC}"
  else
    echo -e "${RED}FAIL: HTTPS not responding for ai.local (code $CODE)${NC}"
    echo ""
    echo "User intervention:"
    echo "  1. Ensure Caddy is Up and certs exist."
    echo "  2. For browser access, ensure ai.local resolves to this host (e.g. /etc/hosts or Pi-hole):"
    echo "     192.168.x.x  ai.local api.ai.local n8n.ai.local"
    echo "  3. Then open https://ai.local, https://api.ai.local, https://n8n.ai.local"
    FAIL=1
  fi
fi

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}Phase F complete. Caddy and HTTPS are working.${NC}"
  echo ""
  echo "Open in browser: https://ai.local (Open WebUI), https://api.ai.local (LiteLLM), https://n8n.ai.local (n8n)."
  echo "If the browser cannot resolve ai.local, add this host's IP to /etc/hosts or your DNS."
  exit 0
else
  echo -e "${RED}Phase F not complete. Fix the items above (user steps may be required).${NC}"
  exit 1
fi
