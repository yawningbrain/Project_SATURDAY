# Secrets Setup Guide

**Single source of truth: store all secrets only in `secrets/`.** Do not put secret values in `.env` or anywhere else. The script `scripts/generate-env-from-secrets.sh` reads `secrets/` and writes `.env` (which is gitignored). This keeps secrets in one place and reduces the risk of exposing them in a commit or push.

**Never commit `secrets/` contents or `.env`.** Both are excluded via `.gitignore`; do not force-add them. Before `git add` or `git push`, run `./scripts/check-no-secrets-staged.sh` and `./scripts/scan-hardcoded-secrets.sh`, and run `git status` to ensure no file under `secrets/` (except `.gitkeep`) and no `.env` is staged.

## Required Secret Files

Create these files under `secrets/` (e.g. `secrets/postgres_password.txt`). Use one value per file, no extra newlines. After creating or editing, run: `chmod 600 secrets/*`.

### 1. `postgres_password.txt`

- **Purpose**: Password for the PostgreSQL user `aistack` used by LiteLLM, n8n, and init scripts.
- **Used by**: PostgreSQL container (env), LiteLLM (DATABASE_URL), n8n (DB password).
- **How to generate**: Use a strong random password, e.g.  
  `openssl rand -base64 24`
- **Example**: One line containing only the password.

### 2. `litellm_master_key.txt`

- **Purpose**: Master key for LiteLLM proxy authentication. Clients (e.g. Open WebUI, n8n) send this as `Authorization: Bearer <key>`.
- **Used by**: LiteLLM proxy (LITELLM_MASTER_KEY or LITELLM_MASTER_KEY_FILE).
- **How to generate**: e.g.  
  `openssl rand -hex 32`
- **Example**: One line containing only the key.

### 3. `webui_secret.txt`

- **Purpose**: Open WebUI session/secret key for signing and encryption.
- **Used by**: Open WebUI container (WEBUI_SECRET_KEY or WEBUI_SECRET_KEY_FILE).
- **How to generate**: e.g.  
  `openssl rand -hex 32`
- **Example**: One line containing only the secret.

### 4. `n8n_encryption_key.txt`

- **Purpose**: n8n encryption key for encrypting credentials in the database.
- **Used by**: n8n container (N8N_ENCRYPTION_KEY or N8N_ENCRYPTION_KEY_FILE).
- **How to generate**: e.g.  
  `openssl rand -hex 32`
- **When needed**: Only when enabling the n8n service (Stage 2d).
- **Example**: One line containing only the key.

## Optional: Cloud API Keys

These are only required if you want to use cloud LLM providers through LiteLLM. Leave the file empty or omit the file if you do not use that provider; LiteLLM will skip models that have no key.

### 5. `openai_api_key.txt`

- **Purpose**: OpenAI API key (e.g. for gpt-4o, gpt-4o-mini). Store the key **only** here.
- **Used by**: Run `./scripts/generate-env-from-secrets.sh` to add it to `.env` as `OPENAI_API_KEY`; LiteLLM reads from `.env`.
- **How to obtain**: [OpenAI API keys](https://platform.openai.com/api-keys).
- **Format**: One line, e.g. `sk-...`

### 6. `anthropic_api_key.txt`

- **Purpose**: Anthropic API key (e.g. for Claude models). Store **only** here.
- **Used by**: Run `./scripts/generate-env-from-secrets.sh` to add to `.env` as `ANTHROPIC_API_KEY`.
- **How to obtain**: [Anthropic API keys](https://console.anthropic.com/).
- **Format**: One line, e.g. `sk-ant-...`

### 7. `gemini_api_key.txt`

- **Purpose**: Google Gemini API key. Store **only** here.
- **Used by**: Run `./scripts/generate-env-from-secrets.sh` to add to `.env` as `GEMINI_API_KEY`.
- **How to obtain**: [Google AI Studio](https://makersuite.google.com/app/apikey).
- **Format**: One line.

### 8. `perplexity_api_key.txt`

- **Purpose**: Perplexity API key (e.g. for sonar models). Store **only** here.
- **Used by**: Run `./scripts/generate-env-from-secrets.sh` to add to `.env` as `PERPLEXITY_API_KEY`.
- **How to obtain**: [Perplexity API](https://www.perplexity.ai/settings/api).
- **Format**: One line.

## Quick Setup (Required Only)

```bash
# From project root
mkdir -p secrets
openssl rand -base64 24 > secrets/postgres_password.txt
openssl rand -hex 32 > secrets/litellm_master_key.txt
openssl rand -hex 32 > secrets/webui_secret.txt
openssl rand -hex 32 > secrets/n8n_encryption_key.txt
chmod 600 secrets/*

# Generate .env from secrets/ (single source of truth)
./scripts/generate-env-from-secrets.sh
```

Add cloud API keys into `secrets/openai_api_key.txt`, etc., if you use those providers. Then run `./scripts/generate-env-from-secrets.sh` again and **restart LiteLLM** so it sees the new env: `docker compose restart litellm`. (Containers do not reload `.env` until restarted.)

## Where Each Secret Is Used

| Secret file               | Service(s)        | How it's used |
|---------------------------|-------------------|---------------|
| postgres_password.txt     | postgres, litellm, n8n | Written to `.env` by `generate-env-from-secrets.sh`; Postgres/LiteLLM use env; n8n uses Docker secret |
| litellm_master_key.txt    | litellm           | Written to `.env` by script |
| webui_secret.txt          | open-webui        | Docker secret (webui_secret) only; not in `.env` |
| n8n_encryption_key.txt    | n8n               | Docker secret (n8n_encryption_key) only; not in `.env` |
| openai_api_key.txt        | litellm           | Written to `.env` by script (if file exists and non-empty) |
| anthropic_api_key.txt     | litellm           | Written to `.env` by script (if file exists and non-empty) |
| gemini_api_key.txt        | litellm           | Written to `.env` by script (if file exists and non-empty) |
| perplexity_api_key.txt    | litellm           | Written to `.env` by script (if file exists and non-empty) |

## Security Notes

- Keep backups of `secrets/` in a secure location; losing `postgres_password` or `n8n_encryption_key` can prevent access to data.
- Rotate keys periodically; update the secret files and restart the affected containers.
- Do not log or echo secret values in scripts or documentation.
