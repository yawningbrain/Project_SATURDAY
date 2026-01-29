#!/bin/bash
# Scan config/ and scripts/ for likely hardcoded secrets (API keys, passwords, tokens).
# Run from project root. Exit 1 if any suspicious pattern is found.
# Excludes docs; placeholders in comments (e.g. "sk-...") may need to be in allowed patterns.

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

FAIL=0

echo "Scanning config/ and scripts/ for hardcoded secrets..."
echo ""

# sk- with 20+ alphanumeric (OpenAI/Anthropic-style keys), excluding docs
hits_sk=$(grep -r -E -n 'sk-[a-zA-Z0-9]{20,}' config/ scripts/ 2>/dev/null || true)
if [ -n "$hits_sk" ]; then
  echo -e "${RED}Possible hardcoded API key (sk-...):${NC}"
  echo "$hits_sk"
  echo ""
  FAIL=1
fi

# api_key: "value" where value is not os.environ
hits_api=$(grep -r -E -n 'api_key:\s*"[^"]+' config/ scripts/ 2>/dev/null || true)
if [ -n "$hits_api" ]; then
  bad_api=$(echo "$hits_api" | grep -v 'os\.environ' || true)
  if [ -n "$bad_api" ]; then
    echo -e "${RED}Possible hardcoded api_key:${NC}"
    echo "$bad_api"
    echo ""
    FAIL=1
  fi
fi

# password = "value" with non-empty value (literal assignment)
hits_pw=$(grep -r -E -n 'password\s*=\s*"[^"]+' config/ scripts/ --include='*.yml' --include='*.yaml' 2>/dev/null || true)
if [ -n "$hits_pw" ]; then
  echo -e "${RED}Possible hardcoded password:${NC}"
  echo "$hits_pw"
  echo ""
  FAIL=1
fi

if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}No hardcoded secrets found in config/ or scripts/.${NC}"
  exit 0
else
  echo -e "${RED}Remove or replace the above with env/file references (e.g. os.environ/..., secrets/).${NC}"
  exit 1
fi
