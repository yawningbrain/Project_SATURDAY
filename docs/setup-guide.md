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

> **Status**: Coming Soon
> 
> This phase will cover:
> - Docker Compose configuration
> - Ollama setup and model management
> - LiteLLM proxy configuration
> - Open WebUI integration
> - SSL certificate generation
> - Initial service startup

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
