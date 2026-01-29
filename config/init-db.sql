-- Project SATURDAY: PostgreSQL initialization
-- Creates databases for LiteLLM and n8n and grants access to aistack user.
-- This script runs only on first start when the data volume is empty.

CREATE DATABASE litellm;
CREATE DATABASE n8n;
GRANT ALL PRIVILEGES ON DATABASE litellm TO aistack;
GRANT ALL PRIVILEGES ON DATABASE n8n TO aistack;
