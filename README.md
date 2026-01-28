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

### Phase 1: Foundation Setup (Current)

1. **Verify Environment**:
   ```bash
   ./scripts/setup.sh
   ```

2. **Review Documentation**:
   - [Architecture Details](docs/architecture.md)
   - [Setup Guide](docs/setup-guide.md)

3. **Next Steps** (Coming in Phase 2):
   - Docker Compose configuration
   - Ollama setup and model management
   - LiteLLM proxy configuration
   - Open WebUI integration

## 📁 Project Structure

```
Project_Saturday/
├── .git/
├── .gitignore
├── README.md
├── docs/
│   ├── architecture.md
│   ├── setup-guide.md
│   └── api-reference.md
├── docker/
│   ├── docker-compose.yml
│   ├── docker-compose.override.yml
│   └── Caddyfile
├── config/
│   ├── litellm_config.yaml
│   └── init-db.sql
├── secrets/
│   └── .gitkeep (directory only, no actual secrets)
├── certs/
│   └── .gitkeep
├── scripts/
│   ├── setup.sh
│   ├── backup.sh
│   └── health-check.sh
└── research_document.md
```

## 🔒 Security Notes

- **Never commit secrets**: All API keys and passwords are stored in `secrets/` directory, excluded from git
- **SSL Certificates**: Generated locally using mkcert, stored in `certs/` directory
- **Docker Secrets**: API keys are managed via Docker secrets (file-based)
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

### Phase 1: Foundation Setup 🚧 (In Progress)
- [x] Git repository initialized
- [x] Project structure created
- [x] Documentation framework
- [ ] Setup scripts
- [ ] Remote repository connection

### Phase 2: Core Stack Deployment (Planned)
- Docker Compose configuration
- Ollama setup
- LiteLLM configuration
- Open WebUI integration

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
