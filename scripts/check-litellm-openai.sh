#!/bin/bash
# Diagnose why OpenAI models (gpt-4o, etc.) don't appear in Open WebUI.
# Run from project root. Fix: secrets/ -> .env -> restart litellm.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

FAIL=0

echo "Checking why OpenAI models might not appear..."
echo ""

# 1. Secret file exists and has content
if [ ! -f "secrets/openai_api_key.txt" ]; then
  echo -e "${RED}FAIL: secrets/openai_api_key.txt does not exist.${NC}"
  echo "  Create it and paste your OpenAI API key (sk-...), one line only."
  FAIL=1
elif [ ! -s "secrets/openai_api_key.txt" ]; then
  echo -e "${RED}FAIL: secrets/openai_api_key.txt is empty.${NC}"
  echo "  Add your OpenAI API key (sk-...) to the file, one line only."
  FAIL=1
else
  echo -e "${GREEN}PASS: secrets/openai_api_key.txt exists and has content${NC}"
fi

# 2. .env contains OPENAI_API_KEY with a value
if [ ! -f ".env" ]; then
  echo -e "${RED}FAIL: .env does not exist.${NC}"
  echo "  Run: ./scripts/generate-env-from-secrets.sh"
  FAIL=1
elif ! grep -q '^OPENAI_API_KEY=.' .env 2>/dev/null; then
  echo -e "${RED}FAIL: .env has no OPENAI_API_KEY= or value is empty.${NC}"
  echo "  Run: ./scripts/generate-env-from-secrets.sh"
  echo "  Then: docker compose restart litellm"
  FAIL=1
else
  echo -e "${GREEN}PASS: .env contains OPENAI_API_KEY=... (value set)${NC}"
fi

# 3. LiteLLM container has OPENAI_API_KEY (only if docker works)
if docker compose exec -T litellm printenv OPENAI_API_KEY 2>/dev/null | grep -q .; then
  echo -e "${GREEN}PASS: LiteLLM container has OPENAI_API_KEY set${NC}"
else
  echo -e "${YELLOW}INFO: Could not check LiteLLM container (run with Docker access).${NC}"
  echo "  If .env was updated, restart: docker compose restart litellm"
  echo "  Containers do not reload .env until restarted."
fi

echo ""
if [ "$FAIL" -eq 1 ]; then
  echo -e "${RED}Fix steps:${NC}"
  echo "  1. Put your OpenAI key in secrets/openai_api_key.txt (one line: sk-...)"
  echo "  2. Run: ./scripts/generate-env-from-secrets.sh"
  echo "  3. Run: docker compose restart litellm"
  echo "  4. In Open WebUI, refresh the model list or create a new chat and check the model dropdown."
  exit 1
fi

echo -e "${GREEN}If models still don't appear:${NC}"
echo "  1. Restart LiteLLM so it reloads .env: docker compose restart litellm"
echo "  2. In Open WebUI, hard refresh (Ctrl+Shift+R) or new chat and check the model dropdown."
echo "  3. Check LiteLLM logs: docker compose logs litellm"
exit 0
