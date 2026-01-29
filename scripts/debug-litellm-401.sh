#!/usr/bin/env bash
# Diagnose LiteLLM 401: log runtime evidence to .cursor/debug.log (NDJSON).
# Run from project root. No secrets are written to the log.

set -e

cd "$(dirname "$0")/.." || exit 1

LOG_PATH="/home/yawningbrain/Desktop/Project_Saturday/.cursor/debug.log"
TS=$(date +%s)000

log() {
  printf '%s\n' "$1" >> "$LOG_PATH"
}

# H1: Is LITELLM_MASTER_KEY in .env present and non-empty?
master_key_len=0
if [ -f ".env" ] && grep -q '^LITELLM_MASTER_KEY=' .env 2>/dev/null; then
  master_key_len=$(awk -F= '/^LITELLM_MASTER_KEY=/ { print length($2) }' .env)
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H1\",\"message\":\"LITELLM_MASTER_KEY in .env\",\"data\":{\"present\":$([ "$master_key_len" -gt 0 ] && echo true || echo false),\"value_length\":$master_key_len}}"

# H2: What does docker compose config resolve for open-webui OPENAI_API_KEY?
compose_key_len=0
if docker compose config 2>/dev/null | grep -q "OPENAI_API_KEY"; then
  resolved=$(docker compose config 2>/dev/null | grep "OPENAI_API_KEY" | head -1 | sed -n 's/.*OPENAI_API_KEY: *\(.*\)/\1/p')
  [ -n "$resolved" ] && compose_key_len=${#resolved}
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H2\",\"message\":\"Compose resolved open-webui OPENAI_API_KEY\",\"data\":{\"value_length\":$compose_key_len}}"

# H3: What OPENAI_API_KEY does the running open-webui container have?
openwebui_key_len=0
if docker inspect open-webui --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | grep -q '^OPENAI_API_KEY='; then
  val=$(docker inspect open-webui --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | grep '^OPENAI_API_KEY=' | cut -d= -f2-)
  openwebui_key_len=${#val}
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H3\",\"message\":\"open-webui container OPENAI_API_KEY\",\"data\":{\"value_length\":$openwebui_key_len}}"

# H4: What LITELLM_MASTER_KEY does the litellm container have?
litellm_key_len=0
if docker inspect litellm --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | grep -q '^LITELLM_MASTER_KEY='; then
  val=$(docker inspect litellm --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | grep '^LITELLM_MASTER_KEY=' | cut -d= -f2-)
  litellm_key_len=${#val}
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H4\",\"message\":\"litellm container LITELLM_MASTER_KEY\",\"data\":{\"value_length\":$litellm_key_len}}"

# H5: Does LiteLLM accept the master key when sent as Authorization: Bearer?
# (If 200, key is valid and problem is likely Open WebUI not sending it or wrong format.)
curl_status=""
if [ -f ".env" ] && [ "$master_key_len" -gt 0 ]; then
  key=$(grep '^LITELLM_MASTER_KEY=' .env | cut -d= -f2- | tr -d '\r\n')
  curl_status=$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $key" "http://localhost:4000/v1/models" 2>/dev/null || echo "curl_failed")
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H5\",\"message\":\"GET /v1/models with Bearer master key\",\"data\":{\"http_status\":\"$curl_status\"}}"

# H6: Do open-webui and litellm have the same key? (hash comparison, no secret logged)
openwebui_hash=""
litellm_hash=""
if docker exec open-webui printenv OPENAI_API_KEY 2>/dev/null | grep -q .; then
  openwebui_hash=$(docker exec open-webui printenv OPENAI_API_KEY 2>/dev/null | sha256sum | cut -d' ' -f1)
fi
if docker exec litellm printenv LITELLM_MASTER_KEY 2>/dev/null | grep -q .; then
  litellm_hash=$(docker exec litellm printenv LITELLM_MASTER_KEY 2>/dev/null | sha256sum | cut -d' ' -f1)
fi
log "{\"timestamp\":$TS,\"hypothesisId\":\"H6\",\"message\":\"Keys match (sha256 of env)\",\"data\":{\"keys_match\":$([ \"$openwebui_hash\" = \"$litellm_hash\" ] && echo true || echo false)}}"

# H7: From inside open-webui, does GET /v1/models with Bearer $OPENAI_API_KEY return 200?
curl_from_container=$(docker exec open-webui sh -c 'curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $OPENAI_API_KEY" http://litellm:4000/v1/models' 2>/dev/null || echo "failed")
log "{\"timestamp\":$TS,\"hypothesisId\":\"H7\",\"message\":\"GET /v1/models from open-webui container with Bearer\",\"data\":{\"http_status\":\"$curl_from_container\"}}"

# H8: Caddy container running? (so open-webui can reach caddy:4001)
caddy_state=$(docker inspect caddy --format '{{.State.Status}}' 2>/dev/null || echo "no_container")
log "{\"timestamp\":$TS,\"hypothesisId\":\"H8a\",\"message\":\"Caddy container state\",\"data\":{\"state\":\"$caddy_state\",\"runId\":\"post-fix\"}}"

# H8b: GET /v1/models via Caddy :4001 without auth (Caddy injects Bearer -> expect 200)
no_auth_via_caddy=$(docker exec open-webui sh -c 'curl -s -o /dev/null -w "%{http_code}" http://caddy:4001/v1/models' 2>/dev/null || echo "failed")
log "{\"timestamp\":$TS,\"hypothesisId\":\"H8b\",\"message\":\"GET /v1/models via caddy:4001 (no auth, Caddy injects Bearer)\",\"data\":{\"http_status\":\"$no_auth_via_caddy\",\"runId\":\"post-fix\"}}"

echo "Diagnostic written to $LOG_PATH (no secrets logged)."
