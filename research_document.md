# Building a Unified Local AI Interface: Complete Implementation Plan

A self-hosted AI platform accessible at **ai.local** that unifies Ollama, OpenAI, Claude, Gemini, and Perplexity through a single interface with n8n workflow automation and Model Context Protocol support is achievable with proven open-source components. The recommended stack combines **LiteLLM** as the unified API gateway, **Open WebUI** or **LibreChat** as the frontend, **Ollama** for local models, and **Caddy** as the reverse proxy—all orchestrated via Docker Compose with Pi-hole handling local DNS resolution.

---

## Technical architecture overview

The architecture follows a layered approach separating concerns between user interface, API routing, model backends, workflow automation, and infrastructure services.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           CLIENT DEVICES                                 │
│              (Browser, Mobile, Desktop Apps on Local Network)            │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ HTTPS (ai.local)
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                         DNS RESOLUTION LAYER                             │
│                    Pi-hole / dnsmasq (ai.local → 192.168.x.x)           │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                              DOCKER HOST                                 │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                    CADDY REVERSE PROXY                             │  │
│  │     SSL Termination (mkcert) • WebSocket Support • Routing        │  │
│  │  ┌─────────────────┬─────────────────┬─────────────────────────┐  │  │
│  │  │ ai.local        │ api.ai.local    │ n8n.ai.local            │  │  │
│  │  │ → Open WebUI    │ → LiteLLM       │ → n8n                   │  │  │
│  │  └─────────────────┴─────────────────┴─────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
│                                    │                                     │
│  ┌─────────────────────────────────┴─────────────────────────────────┐  │
│  │                      AI-NETWORK (Docker Bridge)                    │  │
│  │                                                                    │  │
│  │  ┌──────────────┐    ┌──────────────┐    ┌──────────────────────┐ │  │
│  │  │  Open WebUI  │    │   LiteLLM    │    │        n8n           │ │  │
│  │  │   (Chat UI)  │───▶│   Proxy      │    │  (Workflow Engine)   │ │  │
│  │  │    :8080     │    │    :4000     │    │       :5678          │ │  │
│  │  └──────────────┘    └──────┬───────┘    └──────────────────────┘ │  │
│  │                             │                                      │  │
│  │         ┌───────────────────┼───────────────────┐                 │  │
│  │         ▼                   ▼                   ▼                 │  │
│  │  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐        │  │
│  │  │   Ollama     │    │   External   │    │   Vector DB  │        │  │
│  │  │  (Local LLM) │    │   Providers  │    │   (Qdrant)   │        │  │
│  │  │    :11434    │    │  (Cloud API) │    │    :6333     │        │  │
│  │  └──────────────┘    └──────────────┘    └──────────────┘        │  │
│  │                                                                    │  │
│  │  ┌──────────────────────────────────────────────────────────────┐ │  │
│  │  │                    PostgreSQL :5432                           │ │  │
│  │  │           (Persistent Storage for n8n, LiteLLM)              │ │  │
│  │  └──────────────────────────────────────────────────────────────┘ │  │
│  └────────────────────────────────────────────────────────────────────┘  │
│                                                                          │
│  ┌────────────────────────────────────────────────────────────────────┐  │
│  │                        DOCKER VOLUMES                              │  │
│  │  ollama_data │ openwebui_data │ postgres_data │ qdrant_data       │  │
│  └────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      EXTERNAL LLM PROVIDERS                              │
│     OpenAI API │ Anthropic API │ Google Gemini │ Perplexity API        │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Technology stack with justifications

| Component | Recommendation | Justification |
|-----------|---------------|---------------|
| **API Gateway** | LiteLLM Proxy | Unified OpenAI-compatible API for **100+ providers**, virtual key management, cost tracking, fallbacks, load balancing, **8ms P95 latency** at 1K RPS |
| **Chat UI** | Open WebUI (primary) or LibreChat | Open WebUI: **45K+ GitHub stars**, native Ollama integration, multi-modal support, RAG built-in. LibreChat: Superior multi-provider support with native MCP |
| **Local LLM** | Ollama | Industry standard for local models, OpenAI-compatible API, easy model management, Docker-native with GPU passthrough |
| **Workflow Automation** | n8n | **400+ integrations**, native LangChain support, visual workflow builder, AI Agent nodes, self-hosted with Docker |
| **Reverse Proxy** | Caddy | Automatic HTTPS, built-in WebSocket support, simplest configuration, excellent performance |
| **Local DNS** | Pi-hole with dnsmasq | Wildcard subdomain support, web UI management, ad-blocking bonus, DHCP integration |
| **Vector Database** | Qdrant | High-performance, open-source, excellent Docker support, used in n8n AI Starter Kit |
| **Database** | PostgreSQL 16 | Production-ready, supported by all components, excellent backup tooling |
| **SSL Certificates** | mkcert | Zero-configuration local CA, browser-trusted certs, simple distribution to devices |

---

## Requirements document

### Functional requirements

**Core Chat Interface (FR-01 to FR-05)**
- FR-01: Users can select any available model from a unified dropdown menu
- FR-02: Conversations persist across sessions with full history search
- FR-03: Real-time streaming responses with markdown rendering
- FR-04: Multi-modal support for image analysis (vision models)
- FR-05: User authentication with role-based access control

**Model Management (FR-06 to FR-10)**
- FR-06: Seamless switching between local Ollama and cloud providers mid-conversation
- FR-07: Automatic failover when primary provider is unavailable
- FR-08: Cost tracking and budget limits per user/team
- FR-09: Custom model aliases (e.g., "fast" → gpt-4o-mini, "smart" → claude-3-opus)
- FR-10: Model parameter customization (temperature, context length)

**Workflow Automation (FR-11 to FR-14)**
- FR-11: Visual builder for AI agent workflows
- FR-12: Trigger workflows from chat interface or external webhooks
- FR-13: RAG pipeline for document processing
- FR-14: Scheduled AI tasks (summaries, reports)

**MCP Integration (FR-15 to FR-17)**
- FR-15: Connect to external tools via MCP servers
- FR-16: File system access through MCP
- FR-17: Custom MCP server deployment for internal APIs

### Technical requirements

**Infrastructure (TR-01 to TR-05)**
- TR-01: Accessible via `https://ai.local` from any device on local network
- TR-02: Docker Compose deployment with GPU support (NVIDIA CUDA)
- TR-03: Automated daily backups with **7-day retention**
- TR-04: All API keys stored as Docker secrets (file-based, never environment variables)
- TR-05: Internal network isolation—database and Ollama not exposed externally

**Performance (TR-06 to TR-08)**
- TR-06: API gateway latency < **50ms P95** for routing
- TR-07: Support **10 concurrent users** minimum
- TR-08: Model context up to **128K tokens** for supported models

**Security (TR-09 to TR-12)**
- TR-09: HTTPS required for all connections (self-signed via mkcert)
- TR-10: Authentication on all web interfaces
- TR-11: Rate limiting per virtual API key
- TR-12: Audit logging for all LLM requests

---

## Step-by-step implementation guide

### Phase 1: Infrastructure foundation (Days 1-2)

**Step 1.1: Prepare the host machine**
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER

# Install NVIDIA Container Toolkit (if GPU available)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker

# Install mkcert for local SSL
sudo apt install libnss3-tools
curl -JLO "https://dl.filippo.io/mkcert/latest?for=linux/amd64"
chmod +x mkcert-v*-linux-amd64
sudo mv mkcert-v*-linux-amd64 /usr/local/bin/mkcert
```

**Step 1.2: Configure local DNS (Pi-hole)**
```yaml
# docker-compose.pihole.yml
services:
  pihole:
    image: pihole/pihole:latest
    container_name: pihole
    ports:
      - "53:53/tcp"
      - "53:53/udp"
      - "8053:80/tcp"  # Admin UI
    environment:
      TZ: 'America/New_York'
      WEBPASSWORD: 'changeme'
    volumes:
      - ./pihole/etc-pihole:/etc/pihole
      - ./pihole/etc-dnsmasq.d:/etc/dnsmasq.d
    restart: unless-stopped
```

```bash
# After Pi-hole starts, add local DNS entry
# Create /pihole/etc-dnsmasq.d/02-ai-local.conf:
address=/ai.local/192.168.1.100  # Replace with your server IP
```

**Step 1.3: Generate SSL certificates**
```bash
mkcert -install
mkdir -p certs
mkcert -cert-file certs/ai.local.pem -key-file certs/ai.local-key.pem \
  "ai.local" "*.ai.local" localhost 127.0.0.1

# Copy rootCA.pem to other devices for browser trust
mkcert -CAROOT  # Shows location of rootCA.pem
```

### Phase 2: Core AI stack deployment (Days 3-5)

**Step 2.1: Create project structure**
```bash
mkdir -p ~/ai-stack/{certs,secrets,config,backups}
cd ~/ai-stack

# Create secrets (never commit these)
echo "your-litellm-master-key" > secrets/litellm_master_key.txt
echo "your-postgres-password" > secrets/postgres_password.txt
echo "sk-your-openai-key" > secrets/openai_api_key.txt
echo "sk-ant-your-anthropic-key" > secrets/anthropic_api_key.txt
echo "your-gemini-key" > secrets/gemini_api_key.txt
echo "your-perplexity-key" > secrets/perplexity_api_key.txt
chmod 600 secrets/*
```

**Step 2.2: LiteLLM configuration**
```yaml
# config/litellm_config.yaml
model_list:
  # OpenAI Models
  - model_name: "gpt-4o"
    litellm_params:
      model: "openai/gpt-4o"
      api_key: "os.environ/OPENAI_API_KEY"
  - model_name: "gpt-4o-mini"
    litellm_params:
      model: "openai/gpt-4o-mini"
      api_key: "os.environ/OPENAI_API_KEY"

  # Anthropic Claude
  - model_name: "claude-3-5-sonnet"
    litellm_params:
      model: "anthropic/claude-3-5-sonnet-20241022"
      api_key: "os.environ/ANTHROPIC_API_KEY"
  - model_name: "claude-3-opus"
    litellm_params:
      model: "anthropic/claude-3-opus-20240229"
      api_key: "os.environ/ANTHROPIC_API_KEY"

  # Google Gemini
  - model_name: "gemini-1.5-pro"
    litellm_params:
      model: "gemini/gemini-1.5-pro"
      api_key: "os.environ/GEMINI_API_KEY"
  - model_name: "gemini-2.0-flash"
    litellm_params:
      model: "gemini/gemini-2.0-flash"
      api_key: "os.environ/GEMINI_API_KEY"

  # Perplexity (Online Search)
  - model_name: "perplexity-sonar"
    litellm_params:
      model: "perplexity/llama-3.1-sonar-large-128k-online"
      api_key: "os.environ/PERPLEXITY_API_KEY"

  # Local Ollama Models
  - model_name: "llama3.2"
    litellm_params:
      model: "ollama_chat/llama3.2"
      api_base: "http://ollama:11434"
  - model_name: "deepseek-r1"
    litellm_params:
      model: "ollama_chat/deepseek-r1:8b"
      api_base: "http://ollama:11434"
  - model_name: "codellama"
    litellm_params:
      model: "ollama_chat/codellama:13b"
      api_base: "http://ollama:11434"

# Fallback configuration
litellm_settings:
  drop_params: true
  num_retries: 3
  request_timeout: 120

router_settings:
  routing_strategy: "simple-shuffle"

fallbacks:
  - {"gpt-4o": ["claude-3-5-sonnet", "gemini-1.5-pro"]}
  - {"claude-3-5-sonnet": ["gpt-4o", "gemini-1.5-pro"]}

general_settings:
  master_key: "os.environ/LITELLM_MASTER_KEY"
  database_url: "os.environ/DATABASE_URL"
```

**Step 2.3: Main Docker Compose file**
```yaml
# docker-compose.yml
version: '3.8'

services:
  # === REVERSE PROXY ===
  caddy:
    image: caddy:2-alpine
    container_name: caddy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./certs:/certs:ro
      - caddy_data:/data
      - caddy_config:/config
    networks:
      - ai-frontend
    depends_on:
      - open-webui
      - litellm
      - n8n

  # === CHAT UI ===
  open-webui:
    image: ghcr.io/open-webui/open-webui:main
    container_name: open-webui
    restart: unless-stopped
    environment:
      - OLLAMA_BASE_URL=http://ollama:11434
      - OPENAI_API_BASE_URL=http://litellm:4000/v1
      - OPENAI_API_KEY=sk-litellm  # Any value works with LiteLLM
      - WEBUI_AUTH=true
      - WEBUI_SECRET_KEY_FILE=/run/secrets/webui_secret
    volumes:
      - openwebui_data:/app/backend/data
    networks:
      - ai-frontend
      - ai-backend
    secrets:
      - webui_secret
    depends_on:
      - ollama
      - litellm

  # === API GATEWAY ===
  litellm:
    image: ghcr.io/berriai/litellm:main-latest
    container_name: litellm
    restart: unless-stopped
    command: --config /app/config.yaml --port 4000
    environment:
      - LITELLM_MASTER_KEY_FILE=/run/secrets/litellm_master_key
      - DATABASE_URL=postgresql://aistack:${POSTGRES_PASSWORD}@postgres:5432/litellm
      - OPENAI_API_KEY_FILE=/run/secrets/openai_api_key
      - ANTHROPIC_API_KEY_FILE=/run/secrets/anthropic_api_key
      - GEMINI_API_KEY_FILE=/run/secrets/gemini_api_key
      - PERPLEXITY_API_KEY_FILE=/run/secrets/perplexity_api_key
    volumes:
      - ./config/litellm_config.yaml:/app/config.yaml:ro
    networks:
      - ai-frontend
      - ai-backend
    secrets:
      - litellm_master_key
      - openai_api_key
      - anthropic_api_key
      - gemini_api_key
      - perplexity_api_key
    depends_on:
      postgres:
        condition: service_healthy

  # === LOCAL LLM ===
  ollama:
    image: ollama/ollama:latest
    container_name: ollama
    restart: unless-stopped
    environment:
      - OLLAMA_HOST=0.0.0.0
      - OLLAMA_KEEP_ALIVE=24h
      - OLLAMA_NUM_PARALLEL=4
    volumes:
      - ollama_data:/root/.ollama
    networks:
      - ai-backend
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]

  # === WORKFLOW ENGINE ===
  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
    container_name: n8n
    restart: unless-stopped
    environment:
      - N8N_HOST=n8n.ai.local
      - N8N_PROTOCOL=https
      - WEBHOOK_URL=https://n8n.ai.local/
      - DB_TYPE=postgresdb
      - DB_POSTGRESDB_HOST=postgres
      - DB_POSTGRESDB_DATABASE=n8n
      - DB_POSTGRESDB_USER=aistack
      - DB_POSTGRESDB_PASSWORD_FILE=/run/secrets/postgres_password
      - N8N_ENCRYPTION_KEY_FILE=/run/secrets/n8n_encryption_key
    volumes:
      - n8n_data:/home/node/.n8n
    networks:
      - ai-frontend
      - ai-backend
    secrets:
      - postgres_password
      - n8n_encryption_key
    depends_on:
      postgres:
        condition: service_healthy

  # === VECTOR DATABASE ===
  qdrant:
    image: qdrant/qdrant:latest
    container_name: qdrant
    restart: unless-stopped
    volumes:
      - qdrant_data:/qdrant/storage
    networks:
      - ai-backend

  # === MAIN DATABASE ===
  postgres:
    image: postgres:16-alpine
    container_name: postgres
    restart: unless-stopped
    environment:
      - POSTGRES_USER=aistack
      - POSTGRES_PASSWORD_FILE=/run/secrets/postgres_password
      - POSTGRES_DB=aistack
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init-db.sql:/docker-entrypoint-initdb.d/init.sql:ro
    networks:
      - ai-backend
    secrets:
      - postgres_password
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U aistack"]
      interval: 10s
      timeout: 5s
      retries: 5

networks:
  ai-frontend:
    driver: bridge
  ai-backend:
    driver: bridge
    internal: true

volumes:
  caddy_data:
  caddy_config:
  openwebui_data:
  ollama_data:
  n8n_data:
  qdrant_data:
  postgres_data:

secrets:
  postgres_password:
    file: ./secrets/postgres_password.txt
  litellm_master_key:
    file: ./secrets/litellm_master_key.txt
  openai_api_key:
    file: ./secrets/openai_api_key.txt
  anthropic_api_key:
    file: ./secrets/anthropic_api_key.txt
  gemini_api_key:
    file: ./secrets/gemini_api_key.txt
  perplexity_api_key:
    file: ./secrets/perplexity_api_key.txt
  webui_secret:
    file: ./secrets/webui_secret.txt
  n8n_encryption_key:
    file: ./secrets/n8n_encryption_key.txt
```

**Step 2.4: Caddy reverse proxy configuration**
```caddyfile
# Caddyfile
{
    local_certs
}

ai.local {
    reverse_proxy open-webui:8080
    tls /certs/ai.local.pem /certs/ai.local-key.pem
}

api.ai.local {
    reverse_proxy litellm:4000
    tls /certs/ai.local.pem /certs/ai.local-key.pem
}

n8n.ai.local {
    reverse_proxy n8n:5678
    tls /certs/ai.local.pem /certs/ai.local-key.pem
}
```

**Step 2.5: Database initialization**
```sql
-- init-db.sql
CREATE DATABASE litellm;
CREATE DATABASE n8n;
GRANT ALL PRIVILEGES ON DATABASE litellm TO aistack;
GRANT ALL PRIVILEGES ON DATABASE n8n TO aistack;
```

**Step 2.6: Launch the stack**
```bash
# Pull initial Ollama models
docker compose up -d ollama
docker exec ollama ollama pull llama3.2
docker exec ollama ollama pull deepseek-r1:8b
docker exec ollama ollama pull codellama:13b

# Start full stack
docker compose up -d

# Verify all services
docker compose ps
docker compose logs -f  # Monitor startup
```

### Phase 3: n8n AI workflow configuration (Days 6-7)

**Step 3.1: Configure n8n LLM credentials**
1. Access `https://n8n.ai.local`
2. Navigate to **Settings → Credentials**
3. Add **HTTP Header Auth** credential for LiteLLM:
   - Name: `LiteLLM API`
   - Header Name: `Authorization`
   - Header Value: `Bearer your-litellm-master-key`

**Step 3.2: Create basic AI agent workflow**
```json
{
  "name": "AI Chat Agent",
  "nodes": [
    {
      "name": "Chat Trigger",
      "type": "@n8n/n8n-nodes-langchain.chatTrigger"
    },
    {
      "name": "AI Agent",
      "type": "@n8n/n8n-nodes-langchain.agent",
      "parameters": {
        "agent": "toolsAgent",
        "systemMessage": "You are a helpful assistant with access to tools."
      }
    },
    {
      "name": "OpenAI Chat Model",
      "type": "@n8n/n8n-nodes-langchain.lmChatOpenAi",
      "parameters": {
        "model": "gpt-4o",
        "options": {
          "baseURL": "http://litellm:4000/v1"
        }
      }
    },
    {
      "name": "Simple Memory",
      "type": "@n8n/n8n-nodes-langchain.memoryBufferWindow",
      "parameters": {
        "contextWindowLength": 10
      }
    }
  ]
}
```

### Phase 4: MCP integration (Days 8-10)

**Step 4.1: Deploy MCP servers as Docker containers**
```yaml
# docker-compose.mcp.yml (add to main compose)
services:
  mcp-filesystem:
    image: node:20-alpine
    container_name: mcp-filesystem
    command: npx -y @modelcontextprotocol/server-filesystem /data
    volumes:
      - ./shared-files:/data:ro
    networks:
      - ai-backend

  mcp-github:
    image: node:20-alpine
    container_name: mcp-github
    command: npx -y @modelcontextprotocol/server-github
    environment:
      - GITHUB_PERSONAL_ACCESS_TOKEN_FILE=/run/secrets/github_token
    networks:
      - ai-backend
    secrets:
      - github_token
```

**Step 4.2: Configure LibreChat for native MCP (alternative UI)**

If choosing LibreChat instead of Open WebUI for superior MCP support:

```yaml
# librechat.yaml
endpoints:
  custom:
    - name: "LiteLLM"
      apiKey: "${LITELLM_API_KEY}"
      baseURL: "http://litellm:4000/v1"
      models:
        default: ["gpt-4o", "claude-3-5-sonnet", "gemini-1.5-pro", "llama3.2"]

mcpServers:
  filesystem:
    command: npx
    args: ["-y", "@modelcontextprotocol/server-filesystem", "/data"]
  github:
    command: npx
    args: ["-y", "@modelcontextprotocol/server-github"]
    env:
      GITHUB_PERSONAL_ACCESS_TOKEN: "${GITHUB_TOKEN}"
```

---

## Development roadmap

### Phase 1: Foundation (Week 1)
| Day | Task | Deliverable |
|-----|------|-------------|
| 1-2 | Infrastructure setup | Docker, DNS, SSL certificates |
| 3-4 | Core stack deployment | Ollama, LiteLLM, PostgreSQL running |
| 5 | Chat UI setup | Open WebUI accessible at ai.local |

### Phase 2: Integration (Week 2)
| Day | Task | Deliverable |
|-----|------|-------------|
| 6-7 | n8n configuration | Workflow engine with LLM integration |
| 8 | Multi-provider testing | Verified routing to all 5 providers |
| 9-10 | RAG pipeline | Qdrant + document ingestion workflow |

### Phase 3: Enhancement (Week 3)
| Day | Task | Deliverable |
|-----|------|-------------|
| 11-12 | MCP integration | File system and GitHub MCP servers |
| 13 | User management | RBAC and virtual API keys |
| 14 | Monitoring & backup | Automated backups, health checks |

### Phase 4: Production hardening (Week 4)
| Day | Task | Deliverable |
|-----|------|-------------|
| 15-16 | Security audit | Firewall rules, penetration testing |
| 17-18 | Performance tuning | Load testing, optimization |
| 19-20 | Documentation | User guides, runbooks |

---

## Integration patterns between components

### Pattern 1: Unified model access through LiteLLM

```
User Request → Open WebUI → LiteLLM Proxy → {
                                              Ollama (local)
                                              OpenAI API
                                              Anthropic API
                                              Google API
                                              Perplexity API
                                            }
```

**Configuration**: Open WebUI uses LiteLLM's OpenAI-compatible endpoint (`http://litellm:4000/v1`). All models appear in one unified list regardless of provider.

### Pattern 2: n8n workflows triggered from chat

```
Chat Message → Open WebUI → Webhook → n8n Workflow → {
                                                       AI Agent processing
                                                       External API calls
                                                       Database operations
                                                     } → Response
```

### Pattern 3: RAG with Qdrant

```
Document Upload → n8n → Text Splitter → Embeddings (Ollama) → Qdrant
                                                                  ↓
User Query → LiteLLM → Qdrant Retrieval → Context Injection → LLM Response
```

### Pattern 4: MCP tool execution

```
User Request (with tool hint) → Chat UI → LLM → MCP Client → {
                                                               Filesystem Server
                                                               GitHub Server
                                                               Custom API Server
                                                             } → Tool Result → LLM → Response
```

---

## Potential challenges and solutions

| Challenge | Impact | Solution |
|-----------|--------|----------|
| **GPU memory exhaustion** | Ollama crashes with large models | Set `OLLAMA_MAX_LOADED_MODELS=1` for limited VRAM; use quantized models (Q4_0) |
| **DNS resolution on mobile** | ai.local not resolving on phones | Configure router DHCP to use Pi-hole; or use IP-based access |
| **SSL certificate trust** | Browser warnings on new devices | Distribute rootCA.pem via QR code or file share; install in device trust store |
| **LiteLLM database schema changes** | Upgrade breaks migrations | Pin LiteLLM version; backup database before upgrades |
| **n8n credential encryption** | Lost encryption key = lost credentials | Backup `N8N_ENCRYPTION_KEY` separately; document recovery procedure |
| **Docker socket security** | Container escape risk | Use rootless Docker or Podman; limit socket access to Traefik only |
| **API key rotation** | Service disruption during rotation | Use LiteLLM virtual keys; rotate underlying provider keys without UI changes |
| **Context window exceeded** | Truncated conversations | Implement conversation summarization; use models with larger contexts |
| **Concurrent request limits** | Throttled responses | Configure `OLLAMA_NUM_PARALLEL=4`; implement request queuing in LiteLLM |
| **MCP server crashes** | Tool calls fail silently | Implement health checks; use supervisor processes in containers |

---

## Configuration best practices

### API key management hierarchy

```
┌─────────────────────────────────────────────────────────┐
│                    Docker Secrets                        │
│    /run/secrets/openai_api_key (file-based, secure)     │
└────────────────────────┬────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────┐
│                  LiteLLM Proxy                           │
│    Reads secrets → Creates virtual keys per user/team   │
└────────────────────────┬────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────┐
│               Applications (Open WebUI, n8n)            │
│    Use virtual keys → Never see provider API keys       │
└─────────────────────────────────────────────────────────┘
```

### Recommended Ollama models for this stack

| Model | Size | Use Case | Pull Command |
|-------|------|----------|--------------|
| **llama3.2:3b** | 2GB | Fast general tasks | `ollama pull llama3.2:3b` |
| **llama3.1:8b** | 4.7GB | Balanced performance | `ollama pull llama3.1:8b` |
| **deepseek-r1:8b** | 4.9GB | Reasoning tasks | `ollama pull deepseek-r1:8b` |
| **qwen2.5-coder:7b** | 4.4GB | Code generation | `ollama pull qwen2.5-coder:7b` |
| **nomic-embed-text** | 274MB | Embeddings for RAG | `ollama pull nomic-embed-text` |

### Backup automation script

```bash
#!/bin/bash
# backup.sh - Run daily via cron

BACKUP_DIR="/path/to/backups"
DATE=$(date +%Y%m%d)

# PostgreSQL dump
docker exec postgres pg_dumpall -U aistack > "$BACKUP_DIR/postgres_$DATE.sql"

# Docker volumes
for vol in openwebui_data n8n_data qdrant_data; do
  docker run --rm -v ${vol}:/data -v $BACKUP_DIR:/backup \
    alpine tar czf /backup/${vol}_$DATE.tar.gz /data
done

# Cleanup old backups (keep 7 days)
find $BACKUP_DIR -name "*.sql" -mtime +7 -delete
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
```

---

## Key resources and repositories

**Core Components**
- LiteLLM: github.com/BerriAI/litellm — Docs: docs.litellm.ai
- Open WebUI: github.com/open-webui/open-webui — Docs: docs.openwebui.com
- LibreChat: github.com/danny-avila/LibreChat — Docs: librechat.ai/docs
- Ollama: github.com/ollama/ollama — Docs: ollama.com
- n8n: github.com/n8n-io/n8n — Docs: docs.n8n.io/advanced-ai

**MCP Protocol**
- Specification: modelcontextprotocol.io
- Official Servers: github.com/modelcontextprotocol/servers
- Python SDK: github.com/modelcontextprotocol/python-sdk
- TypeScript SDK: github.com/modelcontextprotocol/typescript-sdk

**Infrastructure**
- n8n AI Starter Kit: github.com/n8n-io/self-hosted-ai-starter-kit
- mkcert: github.com/FiloSottile/mkcert
- Caddy: caddyserver.com/docs
- Pi-hole: pi-hole.net

This implementation plan provides a production-ready foundation for a unified local AI interface. The modular architecture allows starting with core components and progressively adding MCP integrations, advanced workflows, and additional providers as needs evolve. The stack leverages battle-tested open-source projects with active communities, ensuring long-term maintainability and access to ongoing improvements.
