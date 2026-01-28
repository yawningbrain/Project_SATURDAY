# System Architecture

## Overview

The Local AI Network Platform follows a layered architecture with clear separation of concerns, enabling modular deployment and easy maintenance.

## Architecture Layers

### 1. Client Layer
- **Access Method**: Web browsers on any device connected to local network
- **Entry Point**: `https://ai.local` (or subdomains for specific services)
- **Protocol**: HTTPS with self-signed certificates (mkcert)

### 2. DNS Layer
- **Component**: Pi-hole with dnsmasq (or router DNS configuration)
- **Function**: Resolves `ai.local` and subdomains to server IP address
- **Configuration**: Local DNS records mapping domains to `192.168.x.x`

### 3. Reverse Proxy Layer
- **Component**: Caddy
- **Function**: 
  - SSL termination (HTTPS)
  - Request routing to appropriate services
  - WebSocket support for real-time features
- **Routes**:
  - `ai.local` → Open WebUI (chat interface)
  - `api.ai.local` → LiteLLM proxy (API gateway)
  - `n8n.ai.local` → n8n (workflow automation)

### 4. Application Layer

#### Chat Interface: Open WebUI
- **Port**: 8080 (internal)
- **Function**: User-facing chat interface
- **Features**:
  - Multi-model support (local and cloud)
  - Conversation history
  - User authentication
  - MCP tool integration (via mcpo proxy)

#### API Gateway: LiteLLM
- **Port**: 4000 (internal)
- **Function**: Unified API for all LLM providers
- **Features**:
  - OpenAI-compatible endpoint
  - Provider abstraction (OpenAI, Anthropic, Google, Perplexity, Ollama)
  - Cost tracking
  - Fallback routing
  - Virtual API keys

#### Workflow Engine: n8n
- **Port**: 5678 (internal)
- **Function**: Visual workflow automation and AI agents
- **Features**:
  - LangChain integration
  - Webhook triggers
  - AI agent nodes
  - 400+ app integrations

#### Local LLM: Ollama
- **Port**: 11434 (internal)
- **Function**: Run LLMs locally without cloud dependency
- **Features**:
  - GPU acceleration support
  - Model management
  - OpenAI-compatible API
  - Multiple model support

### 5. Data Layer

#### PostgreSQL
- **Port**: 5432 (internal only)
- **Function**: Persistent storage
- **Databases**:
  - `litellm` - LiteLLM configuration and logs
  - `n8n` - n8n workflows and credentials
  - `aistack` - General application data

#### Qdrant
- **Port**: 6333 (internal only)
- **Function**: Vector database for RAG (Retrieval Augmented Generation)
- **Use Cases**:
  - Document embeddings
  - Semantic search
  - Context retrieval for LLMs

## Data Flow Patterns

### Pattern 1: Unified Model Access
```
User Request
    ↓
Open WebUI
    ↓
LiteLLM Proxy
    ↓
┌───┴───┬──────┬────────┬──────────┐
│       │      │        │          │
Ollama OpenAI Claude Gemini Perplexity
```

**Key Points**:
- All models appear as one unified API
- User can switch models mid-conversation
- Automatic failover if provider unavailable
- Cost tracking per model/provider

### Pattern 2: n8n Workflow Integration
```
Chat Message
    ↓
Webhook Trigger
    ↓
n8n Workflow
    ↓
┌───┴───┬──────┬────────┐
│       │      │        │
AI Agent External API Database
    ↓
Response
```

**Use Cases**:
- Automated document processing
- Scheduled AI tasks
- Multi-step agent workflows
- Integration with external services

### Pattern 3: RAG Pipeline
```
Document Upload
    ↓
n8n Workflow
    ↓
Text Splitter → Embeddings (Ollama) → Qdrant
                                    ↓
User Query → LiteLLM → Qdrant Retrieval → Context Injection → LLM Response
```

**Benefits**:
- Local document processing
- Private knowledge base
- Context-aware responses
- No data leaves network

### Pattern 4: MCP Integration (Future)
```
User Request (with tool hint)
    ↓
Chat UI
    ↓
LLM Decision
    ↓
MCP Client
    ↓
┌───┴───┬──────┬────────┐
│       │      │        │
Filesystem GitHub Custom API
    ↓
Tool Result → LLM → Response
```

## Network Architecture

### Docker Networks

**ai-frontend** (Bridge Network)
- Services: Caddy, Open WebUI, LiteLLM, n8n
- Purpose: Services accessible via reverse proxy
- External Access: Through Caddy only

**ai-backend** (Internal Network)
- Services: PostgreSQL, Qdrant, Ollama
- Purpose: Internal services not exposed externally
- Security: No external access, isolated from frontend

### Port Mapping

| Service | Internal Port | External Access |
|---------|--------------|-----------------|
| Caddy | 80, 443 | Yes (via host) |
| Open WebUI | 8080 | No (via Caddy) |
| LiteLLM | 4000 | No (via Caddy) |
| n8n | 5678 | No (via Caddy) |
| Ollama | 11434 | No (internal only) |
| PostgreSQL | 5432 | No (internal only) |
| Qdrant | 6333 | No (internal only) |

## Security Architecture

### Secret Management
- **Storage**: Docker secrets (file-based)
- **Location**: `secrets/` directory (excluded from git)
- **Access**: Services read secrets via `/run/secrets/` mount
- **Rotation**: Update secret files, restart services

### SSL/TLS
- **Method**: mkcert for local CA
- **Certificates**: Self-signed, browser-trusted
- **Distribution**: rootCA.pem to devices for trust
- **Renewal**: Manual (certificates valid for long periods)

### Network Isolation
- **Frontend**: Accessible via reverse proxy only
- **Backend**: Completely isolated, no external access
- **Database**: Internal network only
- **API Keys**: Never exposed to frontend, managed by LiteLLM

## Scalability Considerations

### Current Design
- **Target**: 10+ concurrent users
- **Models**: Multiple models can run simultaneously
- **Storage**: Docker volumes for persistence
- **Backup**: Automated daily backups (7-day retention)

### Future Enhancements
- Load balancing for multiple Ollama instances
- Redis for session management
- Horizontal scaling of LiteLLM proxy
- Distributed vector database setup

## Component Dependencies

```
Caddy
├── Depends on: Open WebUI, LiteLLM, n8n (for routing)
└── Provides: HTTPS, routing

Open WebUI
├── Depends on: Ollama, LiteLLM
└── Provides: Chat interface

LiteLLM
├── Depends on: PostgreSQL, Ollama, External APIs
└── Provides: Unified API gateway

n8n
├── Depends on: PostgreSQL, LiteLLM (for AI features)
└── Provides: Workflow automation

Ollama
└── Provides: Local LLM inference

PostgreSQL
└── Provides: Persistent storage

Qdrant
└── Provides: Vector storage
```

## Deployment Model

- **Method**: Docker Compose
- **Orchestration**: Single-file docker-compose.yml
- **Volumes**: Named volumes for data persistence
- **Updates**: Pull new images, restart services
- **Rollback**: Previous image tags, volume backups

## Monitoring and Observability

### Health Checks
- Docker health checks for all services
- Custom health check script (`scripts/health-check.sh`)
- Service dependency verification

### Logging
- Docker logs for all services
- Centralized logging (future: ELK stack)
- Error tracking and alerting

### Metrics (Future)
- LiteLLM cost tracking dashboard
- Ollama model performance metrics
- n8n workflow execution stats
- System resource usage
