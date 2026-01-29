#!/usr/bin/env bash
# Create a LiteLLM virtual key for Open WebUI (official flow per docs.litellm.ai/docs/tutorials/openweb_ui).
# Run from project root. Requires stack running and .env with LITELLM_MASTER_KEY.
# Output: the key to paste in Open WebUI Settings → Connections.

set -e

cd "$(dirname "$0")/.." || exit 1

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ ! -f ".env" ] || ! grep -q '^LITELLM_MASTER_KEY=.' .env; then
  echo -e "${RED}Error: .env with LITELLM_MASTER_KEY required. Run ./scripts/generate-env-from-secrets.sh${NC}"
  exit 1
fi

# Model names from config/litellm_config.yaml (must match model_name in config)
MODELS='["gpt-4o","gpt-4o-mini","claude-3-5-sonnet","claude-3-opus","gemini-1.5-pro","gemini-2.0-flash","perplexity-sonar","llama3.2","deepseek-r1","codellama"]'

# One network that litellm is on (litellm can be on multiple; we need exactly one)
# Format range concatenates keys; use json and take first key so we get a single network name
NET_JSON=$(docker inspect litellm --format '{{json .NetworkSettings.Networks}}' 2>/dev/null)
NET=$(echo "$NET_JSON" | grep -oE '"[a-zA-Z0-9_-]+":' | head -1 | tr -d '":')
if [ -z "$NET" ]; then
  echo -e "${RED}Error: litellm container not running. Start stack: docker compose up -d${NC}"
  exit 1
fi

# Call LiteLLM /key/generate from a container that can reach litellm:4000
# Pass JSON via env var (file mount can fail in some Docker setups)
RESP=$(docker run --rm --network "$NET" --env-file .env \
  -e 'REQ_JSON={"models": '"$MODELS"'}' \
  curlimages/curl:latest \
  sh -c 'curl -s -w "\n%{http_code}" -X POST http://litellm:4000/key/generate \
   -H "Authorization: Bearer ${LITELLM_MASTER_KEY}" \
   -H "Content-Type: application/json" \
   -d "${REQ_JSON}"' 2>&1) || true

# Last line is http_code if we used -w "\n%{http_code}"
HTTP_CODE=$(echo "$RESP" | tail -1)
BODY=$(echo "$RESP" | sed '$d')

if [ -z "$BODY" ] || ! echo "$BODY" | grep -q '"key"'; then
  echo -e "${RED}Failed to create key.${NC}"
  echo "HTTP code: $HTTP_CODE"
  echo "Response: $BODY"
  echo ""
  echo "If response is empty: run 'docker pull curlimages/curl:latest' and try again."
  echo "If litellm is unreachable: ensure 'docker compose ps' shows litellm Up."
  exit 1
fi
RESP="$BODY"

# Extract key (handle "key": "sk-..." or "token": "sk-...")
KEY=$(echo "$RESP" | sed -n 's/.*"key"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -z "$KEY" ] && KEY=$(echo "$RESP" | sed -n 's/.*"token"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')

if [ -z "$KEY" ]; then
  echo -e "${RED}Could not parse key from response.${NC}"
  echo "$RESP"
  exit 1
fi

echo -e "${GREEN}Virtual key created.${NC}"
echo ""
echo "Add it in Open WebUI:"
echo "  1. Open http://localhost:8080 → Settings (gear) → Connections"
echo "  2. Under OpenAI (or Connections), Add connection / Edit"
echo "  3. URL: http://litellm:4000  (use http://caddy:4001 only if Caddy is running)"
echo "  4. API Key: paste the key below"
echo ""
echo -e "${YELLOW}$KEY${NC}"
echo ""
echo "Ref: https://docs.litellm.ai/docs/tutorials/openweb_ui"
