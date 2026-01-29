#!/bin/bash
# Relaunch the Project SATURDAY stack (e.g. after reboot or outage).
# Run from project root. Requires Docker without sudo (Phase A) and .env from secrets/.

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

cd "$(dirname "$0")/.." || exit 1

if [ ! -f "docker-compose.yml" ]; then
  echo -e "${RED}Error: docker-compose.yml not found. Run from project root.${NC}"
  exit 1
fi

if [ ! -f ".env" ]; then
  echo -e "${RED}Error: .env not found.${NC}"
  echo "Secrets and .env are required. Create secret files in secrets/, then run:"
  echo "  ./scripts/generate-env-from-secrets.sh"
  echo "See docs/secrets-setup.md and docs/setup-guide.md."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo -e "${RED}Error: docker compose failed. Ensure Docker is installed and you can run it without sudo.${NC}"
  echo "Run: ./scripts/verify-phase-a.sh"
  exit 1
fi

docker compose up -d

echo ""
echo -e "${GREEN}Stack starting. Open http://localhost:8080 (or https://ai.local if Phase F is done).${NC}"
