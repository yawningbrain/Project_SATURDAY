#!/bin/bash
# Verify Mini-Phase B: Secrets and .env are set; docker compose config succeeds.
# Run from project root. Exit 0 only when all checks pass.

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

FAIL=0

echo "Phase B verification: secrets, .env, and docker compose config."
echo ""

for f in secrets/postgres_password.txt secrets/litellm_master_key.txt secrets/webui_secret.txt secrets/n8n_encryption_key.txt; do
  if [ ! -f "$f" ] || [ ! -s "$f" ]; then
    echo -e "${RED}FAIL: $f missing or empty${NC}"
    FAIL=1
  else
    echo -e "${GREEN}PASS: $f exists and has content${NC}"
  fi
done

if [ ! -f .env ]; then
  echo -e "${RED}FAIL: .env missing${NC}"
  FAIL=1
elif ! grep -qE '^POSTGRES_PASSWORD=.+' .env || ! grep -qE '^LITELLM_MASTER_KEY=.+' .env; then
  echo -e "${RED}FAIL: .env missing POSTGRES_PASSWORD or LITELLM_MASTER_KEY${NC}"
  FAIL=1
else
  echo -e "${GREEN}PASS: .env exists with required vars set${NC}"
fi

if ! docker compose config -q 2>/dev/null; then
  echo -e "${RED}FAIL: docker compose config${NC}"
  echo "  Run: docker compose config (fix any errors)"
  FAIL=1
else
  echo -e "${GREEN}PASS: docker compose config${NC}"
fi

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}Phase B complete. You can proceed to Mini-Phase C.${NC}"
  exit 0
else
  echo -e "${RED}Phase B not complete. Fix the items above before Phase C.${NC}"
  exit 1
fi
