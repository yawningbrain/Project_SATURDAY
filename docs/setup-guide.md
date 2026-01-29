# Setup Guide

This guide provides step-by-step instructions for setting up the Local AI Network Platform.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Phase 1: Foundation Setup](#phase-1-foundation-setup)
3. [Phase 2: Core Stack Deployment](#phase-2-core-stack-deployment) (Coming Soon)
4. [Phase 3: Integration](#phase-3-integration) (Coming Soon)
5. [Phase 4: Enhancement](#phase-4-enhancement) (Coming Soon)
6. [Troubleshooting](#troubleshooting)

## Prerequisites

### System Requirements

- **OS**: Linux (Ubuntu 22.04+ or Debian 12+ recommended)
- **RAM**: Minimum 8GB, 16GB+ recommended
- **Storage**: 50GB+ free space (for models and data)
- **CPU**: Multi-core processor (4+ cores recommended)
- **GPU**: Optional but recommended - NVIDIA GPU with CUDA support

### Software Requirements

- **Docker**: Version 24.0 or higher
- **Docker Compose**: Version 2.0 or higher (v2 plugin)
- **Git**: For version control
- **mkcert**: For local SSL certificates (installed in Phase 2)

### Network Requirements

- Static IP address on local network (recommended)
- Access to internet for:
  - Pulling Docker images
  - API keys for cloud LLM providers (OpenAI, Anthropic, Google, Perplexity)
- Router access for DNS configuration (optional, for ai.local resolution)

### API Keys Required (Phase 2)

You'll need API keys for cloud providers (optional, can start with Ollama only):
- OpenAI API key (optional)
- Anthropic API key (optional)
- Google Gemini API key (optional)
- Perplexity API key (optional)

## Mini-Phase A: Prerequisites (do not skip)

Before any later phase, Docker and Docker Compose must work **without sudo**. Phase A is done only when both of these succeed:

```bash
docker compose version
docker ps
```

If you see **permission denied** when running `docker ps`:

1. Add your user to the `docker` group:
   ```bash
   sudo usermod -aG docker $USER
   ```
2. Apply the new group (pick one):
   - **Log out and log back in**, or
   - Run `newgrp docker` in the same terminal, or
   - Reboot.
3. Verify again (from project root):
   ```bash
   ./scripts/verify-phase-a.sh
   ```
   The script exits 0 only when `docker compose version` and `docker ps` both work. Do not proceed to Mini-Phase B until it passes.

If the Docker **daemon** is not running:

```bash
sudo systemctl start docker
# Optional: enable at boot
sudo systemctl enable docker
```

## Phase 1: Foundation Setup

### Step 1.1: Verify Environment

Run the setup script to verify your environment:

```bash
cd /home/yawningbrain/Desktop/Project_Saturday
chmod +x scripts/setup.sh
./scripts/setup.sh
```

This script checks:
- Docker installation and version
- Docker Compose availability
- Available disk space
- Network connectivity
- GPU availability (if applicable)

### Step 1.2: Git Repository Setup

The repository is already initialized. To connect to the remote:

```bash
# Add remote repository
git remote add origin https://github.com/yawningbrain/Project_SATURDAY.git

# Verify remote
git remote -v

# Create initial commit (after adding files)
git add .
git commit -m "feat: initial project structure and documentation"

# Push to remote (first time)
git push -u origin main
```

### Step 1.3: Review Project Structure

Ensure all directories are created:

```bash
tree -L 2
```

Expected structure:
```
Project_Saturday/
├── docs/
├── docker/
├── config/
├── secrets/
├── certs/
└── scripts/
```

### Step 1.4: Prepare Secrets Directory

**Important**: Never commit actual secrets to git!

Create placeholder files (these will be used in Phase 2):

```bash
# These files are excluded from git via .gitignore
# You'll add actual values in Phase 2

touch secrets/litellm_master_key.txt
touch secrets/postgres_password.txt
touch secrets/openai_api_key.txt
touch secrets/anthropic_api_key.txt
touch secrets/gemini_api_key.txt
touch secrets/perplexity_api_key.txt
touch secrets/webui_secret.txt
touch secrets/n8n_encryption_key.txt

# Set restrictive permissions
chmod 600 secrets/*
```

## Phase 2: Core Stack Deployment

All commands in this phase are run from the **project root** (where `docker-compose.yml` and `Caddyfile` live).

### Step 2.1: Secrets (single source of truth: `secrets/` only)

All secrets live **only** in `secrets/`. Do not put secret values in `.env` by hand—`.env` is generated from `secrets/` and is gitignored so it is never committed.

1. **Create secret files** in `secrets/` (see [docs/secrets-setup.md](secrets-setup.md)):
   ```bash
   # Required
   openssl rand -base64 24 > secrets/postgres_password.txt
   openssl rand -hex 32 > secrets/litellm_master_key.txt
   openssl rand -hex 32 > secrets/webui_secret.txt
   openssl rand -hex 32 > secrets/n8n_encryption_key.txt
   chmod 600 secrets/*
   ```
   Optionally add cloud API keys to `secrets/openai_api_key.txt`, `secrets/anthropic_api_key.txt`, etc.

2. **Generate `.env` from `secrets/`** (do not edit `.env` for secret values):
   ```bash
   ./scripts/generate-env-from-secrets.sh
   ```
   This reads `secrets/*.txt` and writes `.env`. After adding or changing any secret in `secrets/`, re-run this script, then restart the stack or LiteLLM as needed.

### Step 2.2: Start the stack (Mini-Phase C, step-by-step)

Do each step and verify before continuing. **Use Docker without sudo** (Phase A must be complete: `./scripts/verify-phase-a.sh` passes). If you use `sudo docker compose up -d`, the Phase C verification script cannot confirm services and will fail until you fix Docker permissions and run the stack without sudo. Caddy may fail on first run (missing certs) until Phase F—the other services still run.

**C1 — Start services**

From project root, with Docker working **without sudo** (e.g. after `newgrp docker` or log out/in):

```bash
docker compose up -d
```

**C2 — Wait for Postgres, then check status**

Wait about 30 seconds for Postgres to become healthy, then:

```bash
docker compose ps
```

You should see `postgres`, `ollama`, `litellm`, `open-webui`, and `n8n` with status **Up** (or **running**). If `caddy` is not Up (e.g. missing certs), that is expected until Phase F; the rest of the stack is still valid.

**C3 — Health check**

```bash
./scripts/health-check.sh
```

Open WebUI (port 8080) and n8n (port 5678) should be reported reachable.

**C4 — Phase C verification**

```bash
./scripts/verify-phase-c.sh
```

All core services and both endpoints must pass. Only then is Phase C complete; proceed to Mini-Phase D (first chat).

To bring the stack back up after a server restart or outage, from project root run: `./scripts/start.sh`.

### Step 2.3: Pull an Ollama model (optional)

```bash
docker exec ollama ollama pull llama3.2
```

Then open **http://localhost:8080**, create an admin user, and chat using the Ollama model. To use cloud models (OpenAI, Claude, etc.), add the corresponding API keys to `.env` and restart LiteLLM: `docker compose restart litellm`.

### Mini-Phase F: Caddy and HTTPS (optional)

Complete this phase so Caddy starts and you can use **https://ai.local**, **https://api.ai.local**, **https://n8n.ai.local**. Until then, use **http://localhost:8080**, **http://localhost:4000**, **http://localhost:5678**. Some steps require **user intervention** (install mkcert, generate certs, DNS/hosts, restart Caddy).

**F1 — Install mkcert (user intervention)**

If mkcert is not installed:

```bash
# Linux example
sudo apt install libnss3-tools
curl -JLO "https://dl.filippo.io/mkcert/latest?for=linux/amd64"
chmod +x mkcert-*-linux-amd64 && sudo mv mkcert-*-linux-amd64 /usr/local/bin/mkcert
mkcert -install
```

**F2 — Generate certs into `certs/` (user intervention)**

From project root:

```bash
mkdir -p certs
mkcert -cert-file certs/ai.local.pem -key-file certs/ai.local-key.pem "ai.local" "*.ai.local" localhost 127.0.0.1
```

**F3 — DNS / hosts (user intervention)**

Ensure `ai.local` and `*.ai.local` resolve to this host. Options:

- **Pi-hole / Local DNS**: Add `ai.local` and `*.ai.local` → this machine’s IP.
- **This machine only**: Add to `/etc/hosts` (replace `192.168.x.x` with your server IP):
  ```text
  192.168.x.x  ai.local api.ai.local n8n.ai.local
  ```

**F4 — Start or restart Caddy**

Caddy is already in `docker-compose.yml`. After certs exist:

```bash
docker compose up -d
```

If Caddy was already running without certs, restart it so it picks up the certs:

```bash
docker compose up -d --force-recreate caddy
```

**F5 — Verify Phase F**

Run the Phase F verification script:

```bash
./scripts/verify-phase-f.sh
```

It checks that certs exist, Caddy is Up, and HTTPS responds. If any check fails, the script prints what to fix (including user steps). When it passes, open **https://ai.local**, **https://api.ai.local**, **https://n8n.ai.local** in a browser.

### Mini-Phase E: n8n and optional cloud models (step-by-step)

**E1 — Open n8n**

Open **http://localhost:5678** in a browser.

**E2 — Create owner account**

If n8n prompts for initial setup, create the owner account (email and password). The app uses the `n8n` database and secrets for encryption.

**E3 — Verify**

Confirm you can log in and see the n8n dashboard. Then run:

```bash
./scripts/verify-phase-e.sh
```

**E4 — Optional: cloud models in Open WebUI**

Store cloud API keys **only in `secrets/`** (e.g. `secrets/openai_api_key.txt`). Then:

1. Regenerate `.env` from `secrets/`: `./scripts/generate-env-from-secrets.sh`
2. **Restart LiteLLM** so the container reloads `.env`: `docker compose restart litellm`

**Recommended (official flow):** Use a LiteLLM **virtual key** and add a connection in Open WebUI ([LiteLLM + Open WebUI tutorial](https://docs.litellm.ai/docs/tutorials/openweb_ui)):

1. Create a virtual key: `./scripts/create-litellm-virtual-key.sh` (prints a key)
2. In Open WebUI: **Settings → Connections** → Add/Edit connection to LiteLLM:
   - **URL**: `http://litellm:4000` (or `http://caddy:4001` if using the Caddy gateway)
   - **API Key**: paste the key from step 1
3. Refresh or open a new chat; the model dropdown should list gpt-4o, claude-3-5-sonnet, etc.

**Alternative:** Open WebUI is also configured with `OPENAI_API_BASE_URL: http://caddy:4001/v1` so Caddy injects the LiteLLM master key for requests. If the model list still doesn't load, use the virtual-key flow above.

### Step 2.5: n8n (reference)

n8n is already in the compose file. After `docker compose up -d`, open **http://localhost:5678** (or https://n8n.ai.local if Caddy is used). Create an owner account; the app uses the `n8n` database and secrets for encryption.

### Verification

- **Open WebUI**: http://localhost:8080 (or https://ai.local after Phase F)
- **LiteLLM API**: http://localhost:4000 (or https://api.ai.local after Phase F)
- **n8n**: http://localhost:5678 (or https://n8n.ai.local after Phase F)
- **Ollama**: used internally by Open WebUI and LiteLLM

**Phase check order:** A → B → C → D (first chat) → E (n8n, cloud models) → F (Caddy/HTTPS). Run `./scripts/verify-phase-f.sh` after completing Mini-Phase F steps (certs, DNS, Caddy restart). To reach ai.local from a browser on this machine, add `127.0.0.1 ai.local api.ai.local n8n.ai.local` to `/etc/hosts` (see Phase F, F3).

### Phase 2 troubleshooting

- **LiteLLM**: If cloud models don’t appear, ensure the right keys are in `.env` and you ran `docker compose restart litellm`.
- **401 from LiteLLM / models list empty**: Use the official flow: create a virtual key with `./scripts/create-litellm-virtual-key.sh` and add a connection in Open WebUI (Settings → Connections) with URL `http://litellm:4000` or `http://caddy:4001` and that key. See [LiteLLM + Open WebUI](https://docs.litellm.ai/docs/tutorials/openweb_ui).
- **Anthropic "model not found"**: Anthropic retires older model IDs. The project config maps friendly names (e.g. `claude-3-5-sonnet`) to current active models. If you see `litellm.NotFoundError` for an Anthropic model, update `config/litellm_config.yaml` using [Anthropic model deprecations](https://docs.anthropic.com/en/docs/about-claude/model-deprecations) and [LiteLLM Anthropic](https://docs.litellm.ai/docs/providers/anthropic), then restart LiteLLM: `docker compose up -d --force-recreate litellm`.
- **Postgres connection**: If LiteLLM or n8n can’t connect, check `POSTGRES_PASSWORD` in `.env` and that Postgres is healthy: `docker compose ps postgres`.
- **Caddy fails / Phase F not complete**: Run `./scripts/verify-phase-f.sh`; it reports what’s missing. Ensure `certs/ai.local.pem` and `certs/ai.local-key.pem` exist (generate with mkcert—see Mini-Phase F), then `docker compose up -d --force-recreate caddy`. For browser access to https://ai.local, add DNS or `/etc/hosts` (see Phase F, F3).
- **n8n encryption**: Keep `secrets/n8n_encryption_key.txt` unchanged; losing it can prevent decrypting stored credentials.

## Phase 3: Integration

> **Status**: Coming Soon
> 
> This phase will cover:
> - n8n workflow configuration
> - Multi-provider testing
> - RAG pipeline setup
> - Basic workflow creation

## Phase 4: Enhancement

> **Status**: Coming Soon
> 
> This phase will cover:
> - MCP integration
> - User management and RBAC
> - Monitoring and backup automation
> - Performance optimization

## Troubleshooting

### Docker Issues

**Problem**: Docker not found
```bash
# Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
# Log out and back in for group changes to take effect
```

**Problem**: Permission denied for Docker
```bash
# Add user to docker group
sudo usermod -aG docker $USER
# Verify
groups
```

**Problem**: Docker Compose not found
```bash
# Docker Compose v2 is included with Docker Desktop
# For Linux, install as plugin:
sudo apt-get update
sudo apt-get install docker-compose-plugin
# Verify
docker compose version
```

### Git Issues

**Problem**: Remote repository connection failed
```bash
# Check remote URL
git remote -v

# Update remote URL if needed
git remote set-url origin https://github.com/yawningbrain/Project_SATURDAY.git

# Test connection
git fetch origin
```

**Problem**: Authentication required
```bash
# Use personal access token for HTTPS
# Or configure SSH keys for SSH authentication
```

### Disk Space

**Problem**: Insufficient disk space
```bash
# Check available space
df -h

# Clean Docker system
docker system prune -a

# Check Docker volumes
docker volume ls
```

### Network Issues

**Problem**: Cannot pull Docker images
```bash
# Check internet connectivity
ping 8.8.8.8

# Check DNS resolution
nslookup docker.io

# Test Docker connectivity
docker pull hello-world
```

## Next Steps

After completing Phase 1:

1. Review the [Architecture Documentation](architecture.md)
2. Wait for Phase 2 implementation guide
3. Prepare API keys for cloud providers (optional)
4. Ensure sufficient disk space for models

## Getting Help

- Check the [Troubleshooting](#troubleshooting) section above
- Review service logs: `docker compose logs [service-name]`
- Check health status: `./scripts/health-check.sh` (when available)
- Review component-specific documentation:
  - [LiteLLM Docs](https://docs.litellm.ai)
  - [Open WebUI Docs](https://docs.openwebui.com)
  - [Ollama Docs](https://ollama.com)
  - [n8n Docs](https://docs.n8n.io)
