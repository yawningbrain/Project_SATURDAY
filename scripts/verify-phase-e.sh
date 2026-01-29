#!/bin/bash
# Verify Mini-Phase E: n8n is reachable and usable; optionally cloud models in Open WebUI.
# Run from project root. Owner account creation is manual; this script checks reachability.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

FAIL=0

echo "Phase E verification: n8n reachable; optional cloud models."
echo ""

if curl -sf --connect-timeout 3 http://localhost:5678 >/dev/null 2>&1; then
  echo -e "${GREEN}PASS: n8n reachable at http://localhost:5678${NC}"
else
  echo -e "${RED}FAIL: n8n not reachable at http://localhost:5678${NC}"
  FAIL=1
fi

echo ""
echo "Manual step: Open http://localhost:5678 and create the n8n owner account if prompted."
echo ""

if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}Phase E (reachability) complete.${NC}"
  echo ""
  echo "Optional: To use cloud models in Open WebUI:"
  echo "  1. Add API keys to .env (e.g. OPENAI_API_KEY=..., ANTHROPIC_API_KEY=...)"
  echo "  2. Restart LiteLLM: docker compose restart litellm"
  echo "  3. In Open WebUI, confirm additional models (gpt-4o, claude-3-5-sonnet, etc.) appear."
  exit 0
else
  echo -e "${RED}Phase E not complete. Ensure n8n is running (docker compose ps n8n).${NC}"
  exit 1
fi
