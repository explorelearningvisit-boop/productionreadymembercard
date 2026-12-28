# Cloud Workstation MCP Servers & Security Guide

Central configuration lives in [mcp-servers.json](./mcp-servers.json).

## Configured Servers & Permission Boundaries

| Server | Package / Entrypoint | Scope & Least-Privilege Guard |
|---|---|---|
| `github` | `@modelcontextprotocol/server-github` | Reads `GITHUB_MCP_TOKEN` env var (use fine-grained PAT limited to `contents:read/write`, `actions:read`, `pull_requests:write` — omit org/admin delete). |
| `filesystem` | `@modelcontextprotocol/server-filesystem` | Strictly restricted to `/workspaces/productionreadymembercard`. Cannot read `~/.ssh`, `/` or container secrets. |
| `playwright` | `@playwright/mcp` (`--headless`) | Headless Chromium verification & screenshot capture inside the Codespace. |
| `context7` | `@upstash/context7-mcp` | Read-only live SDK/library documentation lookup. |
| `sequential-thinking` | `@modelcontextprotocol/server-sequential-thinking` | Local stateless reasoning scratchpad; no network or FS writes. |
| `sqlite` | `mcp_server_sqlite` | Scoped strictly to `.workstation/workstation.db`. |
| `postgres` | `@modelcontextprotocol/server-postgres` | Uses `WORKSTATION_POSTGRES_URL` env var; prefer a read-only dev role. |
| `badgym-workstation` | `mcp/badgym_project_mcp.py` | Read-only stdio server exposing `workstation_status`, `task_queue_status`, and `list_apk_builds`. |

## Setup & Validation
```bash
bash mcp/install-mcp.sh
python3 mcp/badgym_project_mcp.py --self-test
```

Never hardcode tokens inside `mcp/mcp-servers.json`; store secrets only in **GitHub Codespaces Secrets** (`https://github.com/settings/codespaces`).
