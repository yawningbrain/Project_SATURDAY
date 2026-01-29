# API Reference

## LiteLLM Proxy (OpenAI-compatible)

When the stack is running, LiteLLM exposes an OpenAI-compatible API.

- **Base URL (internal)**: `http://litellm:4000`
- **Base URL (from host, if published)**: `http://localhost:4000`
- **Base URL (via Caddy)**: `https://api.ai.local`

### Authentication

Send the LiteLLM master key in the `Authorization` header:

```http
Authorization: Bearer <LITELLM_MASTER_KEY>
```

The value of `LITELLM_MASTER_KEY` is set in your `.env` (from `secrets/litellm_master_key.txt`).

### Endpoints

- **Chat completions**: `POST /v1/chat/completions` — same request/response shape as OpenAI.
- **Models list**: `GET /v1/models` — returns all models defined in `config/litellm_config.yaml` (Ollama + cloud).

### Example (curl)

```bash
curl -X POST http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model":"llama3.2","messages":[{"role":"user","content":"Hello"}]}'
```

Use `https://api.ai.local` and the same headers when accessing via Caddy.

## Open WebUI

Open WebUI is a web app; it does not expose a separate REST API for direct use. Use the web interface at http://localhost:8080 (or https://ai.local) to chat. It talks to Ollama and LiteLLM using the configuration in `docker-compose.yml`.

## n8n

n8n exposes its own API and web UI. See [n8n API documentation](https://docs.n8n.io/api/) for workflow and execution endpoints. The web UI is at http://localhost:5678 (or https://n8n.ai.local).
