# Project SATURDAY - Local AI Network Platform

A unified local AI interface accessible at `ai.local` that integrates Ollama, multiple cloud LLM providers (OpenAI, Claude, Gemini, Perplexity), n8n workflow automation, and MCP support - all accessible from any device on your local network.

## 🎯 Project Vision

Create a single, unified interface for everyone on your network to access AI capabilities, combining:
- **Local LLMs** via Ollama (privacy-first, no data leaves your network)
- **Cloud LLMs** via unified API (OpenAI, Claude, Gemini, Perplexity)
- **Workflow Automation** via n8n (create AI agents and automated workflows)
- **Tool Integration** via MCP (Model Context Protocol) for extended capabilities

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Client Devices (Network)                  │
│              Browser access via ai.local                     │
└───────────────────────────┬─────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    DNS Layer (Pi-hole/dnsmasq)               │
│              ai.local → Server IP (192.168.x.x)              │
└───────────────────────────┬─────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              Reverse Proxy (Caddy)                          │
│  ┌──────────────┬──────────────┬────────────────────────┐  │
│  │ ai.local     │ api.ai.local │ n8n.ai.local          │  │
│  │ → Chat UI    │ → LiteLLM    │ → n8n                 │  │
│  └──────────────┴──────────────┴────────────────────────┘  │
└───────────────────────────┬─────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              Application Layer (Docker Network)             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐   │
│  │Open WebUI│  │ LiteLLM   │  │   n8n    │  │  Ollama  │   │
│  │  :8080   │  │  :4000    │  │  :5678   │  │  :11434  │   │
│  └──────────┘  └─────┬─────┘  └──────────┘  └──────────┘   │
│                      │                                       │
│         ┌────────────┼────────────┐                         │
│         ▼            ▼            ▼                         │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                 │
│  │PostgreSQL│  │  Qdrant   │  │ External │                 │
│  │  :5432   │  │  :6333    │  │  APIs    │                 │
│  └──────────┘  └──────────┘  └──────────┘                 │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

### Prerequisites

- Linux-based system (Ubuntu/Debian recommended)
- Docker Engine 24.0+ and Docker Compose v2.0+
- Minimum 8GB RAM (16GB recommended)
- 50GB+ free disk space for models
- Network access for API keys (OpenAI, Anthropic, etc.)
- Optional: NVIDIA GPU with CUDA support

### Run the stack (Phase 2)

1. **Verify prerequisites (required, no skip)** — Docker must work without sudo:
   ```bash
   ./scripts/verify-phase-a.sh
   ```
   If it fails (e.g. permission denied), fix with the instructions it prints, then run it again. See [docs/setup-guide.md](docs/setup-guide.md) (Mini-Phase A).
2. **Optional full environment check**:
   ```bash
   ./scripts/setup.sh
   ```

2. **Create secrets and generate `.env`** (single source of truth: [docs/secrets-setup.md](docs/secrets-setup.md)):
   ```bash
   # Create secret files in secrets/, then:
   ./scripts/generate-env-from-secrets.sh
   ```

3. **Start services** (from project root):
   ```bash
   docker compose up -d
   ```

4. **Pull an Ollama model** (optional):
   ```bash
   docker exec ollama ollama pull llama3.2
   ```

5. **Open the chat UI**: [http://localhost:8080](http://localhost:8080) — create an admin user and start chatting.

To relaunch the stack after a reboot or outage: `./scripts/start.sh`.

For HTTPS and `ai.local` (Mini-Phase F), see [docs/setup-guide.md](docs/setup-guide.md) (mkcert, certs, DNS). After completing Phase F steps, run `./scripts/verify-phase-f.sh` to confirm Caddy and HTTPS work.

## 📁 Project Structure

```
Project_Saturday/
├── .gitignore
├── README.md
├── docker-compose.yml    # Run from project root
├── Caddyfile             # For HTTPS (ai.local, api.ai.local, n8n.ai.local)
├── .env.example
├── docs/
│   ├── architecture.md
│   ├── setup-guide.md
│   ├── secrets-setup.md
│   └── api-reference.md (optional)
├── config/
│   ├── litellm_config.yaml
│   └── init-db.sql
├── secrets/              # Secret files (gitignored)
├── certs/                # mkcert certs (gitignored)
├── scripts/
│   ├── setup.sh
│   ├── start.sh           # Relaunch stack after reboot or outage
│   ├── backup.sh
│   ├── health-check.sh
│   ├── check-no-secrets-staged.sh
│   ├── generate-env-from-secrets.sh
│   ├── create-litellm-virtual-key.sh
│   ├── verify-phase-a.sh
│   ├── verify-phase-b.sh
│   ├── verify-phase-c.sh
│   ├── verify-phase-e.sh
│   ├── verify-phase-f.sh
│   └── scan-hardcoded-secrets.sh
└── research_document.md
```

## 🔒 Security Notes

- **Single source of truth for secrets**: Store all secrets **only** in `secrets/`. Do not put secret values in `.env` by hand. Run `./scripts/generate-env-from-secrets.sh` to generate `.env` from `secrets/`. Both `secrets/` contents and `.env` are gitignored so they are never committed or pushed to GitHub.
- **Before commit/push**: Run `./scripts/check-no-secrets-staged.sh` and `./scripts/scan-hardcoded-secrets.sh` (and `git status`) to ensure no file under `secrets/` (except `.gitkeep`) and no `.env` is staged and no hardcoded secrets in config/ or scripts/. Do not force-add secrets.
- **SSL Certificates**: Generated locally using mkcert, stored in `certs/` (gitignored)
- **Docker Secrets**: Some values (webui, n8n, postgres for n8n) are mounted from `secrets/` as Docker secrets
- **Network Isolation**: Database and Ollama are not exposed externally

## 📚 Documentation

- [Architecture Details](docs/architecture.md) - System design and component interactions
- [Setup Guide](docs/setup-guide.md) - Step-by-step installation instructions
- [API Reference](docs/api-reference.md) - API endpoints and usage examples

## 🛠️ Technology Stack

- **Chat UI**: Open WebUI - Native Ollama support, MCP via mcpo proxy
- **API Gateway**: LiteLLM Proxy - Unified OpenAI-compatible API for 100+ providers
- **Local LLM**: Ollama - Industry standard, Docker-native, GPU support
- **Workflow Engine**: n8n - 400+ integrations, LangChain support
- **Reverse Proxy**: Caddy - Automatic HTTPS, WebSocket support
- **Vector DB**: Qdrant - High performance, Docker-native
- **Database**: PostgreSQL 16 - Production-ready

## 📝 Development Status

### Phase 0: Research and Planning ✅
- Architecture design completed
- Technology stack selected
- Integration patterns defined

### Phase 1: Foundation Setup ✅
- Git repository initialized and connected to GitHub
- Project structure and documentation
- Setup scripts (setup.sh, health-check.sh, backup.sh)

### Phase 2: Core Stack Deployment ✅
- [x] Secrets and config (litellm_config.yaml, init-db.sql, secrets-setup.md)
- [x] Docker Compose: Ollama + Open WebUI + PostgreSQL + LiteLLM
- [x] Caddy + SSL (Caddyfile, certs/) and DNS documentation
- [x] n8n service
- [x] Scripts and docs (health-check.sh, backup.sh, setup-guide, README)

### Phase 3: Integration (Planned)
- n8n workflow configuration
- Multi-provider testing
- RAG pipeline setup

### Phase 4: Enhancement (Planned)
- MCP integration
- User management
- Monitoring and backup

## 🤝 Contributing

This is a personal project, but contributions and suggestions are welcome!

## 📄 License

[To be determined]

## 🔗 Resources

- **LiteLLM**: [docs.litellm.ai](https://docs.litellm.ai)
- **Open WebUI**: [docs.openwebui.com](https://docs.openwebui.com)
- **Ollama**: [ollama.com](https://ollama.com)
- **n8n**: [docs.n8n.io](https://docs.n8n.io)
- **MCP**: [modelcontextprotocol.io](https://modelcontextprotocol.io)
