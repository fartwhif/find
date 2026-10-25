# Find — self-hosted SearXNG metasearch — find.esfbc.com

Private metasearch instance (SearXNG) with a JSON API and an MCP bridge for AI assistants.
Same deployment pattern as the other projects: single service container with a WireGuard
tunnel to the contabo VPS, nginx reverse proxy, Let's Encrypt.

## Layout

| Path | Purpose |
|------|---------|
| `Dockerfile` | `searxng/searxng:latest` + wireguard-tools/iproute2/bash (pulled from the sibling `searxng/base:searxng-builder` Void image — the runtime image has the package manager stripped) |
| `entrypoint.sh` | `wg-quick up wg0`, then `exec` the official SearXNG entrypoint (granian) |
| `wireguard/wg0.conf.template` | WG config; explicit routing table 51820 (WSL2 kernel lacks nf_conntrack_mark) |
| `searxng/config/` | → `/etc/searxng/` (settings.yml; merged over built-in defaults via `use_default_settings`) |
| `searxng/data/` | → `/var/cache/searxng/` (favicon cache etc., gitignored) |
| `.env` | WG keys + host port (gitignored) |

## Network

- WG address: `192.168.0.250/32` (highest assigned on contabo wg0 was `.249`)
- Peer `AllowedIPs`: `192.168.0.42/32` only (NOT `0.0.0.0/0` — the `192.168.0.0/20`
  tunnel subnet overlaps the home LAN `192.168.10.0/24`)
- VPS nginx: `find.esfbc.com` → `proxy_pass http://192.168.0.250:8080`, certbot webroot
- Local host port: `8400` (SearXNG UI + API directly, for troubleshooting)

## Services (docker compose)

- `find` — SearXNG, port 8080 in-container, `NET_ADMIN` for the tunnel
- `mcp` — `ghcr.io/aicrafted/searxng-mcp:latest` (stateless HTTP MCP bridge over the
  JSON API), bound to `127.0.0.1:32123` on the host only

## Key settings

- `search.formats: [html, json]` — JSON output for `/search?format=json`
  (the key is under `search:`, not `server:` — current SearXNG moved it;
  `server.formats` is ignored and JSON requests 403 without this)
- No limiter/valkey (private instance behind the tunnel; `limiter` stays false)

## MCP registration (omp)

`~/.omp/agent/mcp.json`:

```json
"searxng": {
  "type": "http",
  "url": "http://127.0.0.1:32123/mcp"
}
```

Tools: `web_search` (query, categories, engines, language, pageno, time_range, safesearch),
`web_search_info` (discover categories/engines on this instance).

## Operations

```bash
# rebuild + start
cd ~/projects/find && docker compose up -d --build

# container-side check
docker compose exec find .venv/bin/python -c "from searx import settings; print(settings['search']['formats'])"

# VPS peer check
ssh contabo 'wg show wg0 | grep -A3 mu69v'   # latest handshake must advance
```

Note: on every container (re)start the official entrypoint chowns `searxng/config/`
and `searxng/data/` to `searxng:searxng` (uid 977) (FORCE_OWNERSHIP, default true).
To edit files on the host: `sudo chown -R $(id -un): $(...)` back first (or edit via sudo).

## Verification done (2026-10-25)

- WG handshake established (contabo side, latest handshake advancing)
- `https://find.esfbc.com/` → 200 (HTML UI) via nginx → tunnel → container
- `https://find.esfbc.com/search?q=wireguard&format=json` → 200 `application/json` with results
- MCP: `initialize` + `tools/call web_search` via `127.0.0.1:32123/mcp` → results
