#!/bin/bash
# Run before git commit/push: exit 1 if any secret file or .env is staged.
# Use as: ./scripts/check-no-secrets-staged.sh   or in a pre-commit hook.

RED='\033[0;31m'
NC='\033[0m'

FAIL=0

# Check for staged .env
if git diff --cached --name-only | grep -q '^\.env$'; then
  echo -e "${RED}ERROR: .env is staged. Do not commit .env. Unstage with: git reset HEAD .env${NC}"
  FAIL=1
fi

# Check for staged files under secrets/ (except .gitkeep)
if git diff --cached --name-only | grep -q '^secrets/'; then
  for f in $(git diff --cached --name-only | grep '^secrets/'); do
    [ "$f" = "secrets/.gitkeep" ] && continue
    echo -e "${RED}ERROR: $f is staged. Do not commit secret files. Unstage with: git reset HEAD $f${NC}"
    FAIL=1
  done
fi

if [ "$FAIL" -eq 1 ]; then
  echo ""
  echo "Secrets and .env are gitignored. If you see them staged, you may have run 'git add -f'. Unstage and do not push."
  exit 1
fi

exit 0
